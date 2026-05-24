import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../data/datasources/local/shop_data.dart';
import '../data/models/cart_item_model.dart';
import '../data/models/category_model.dart';
import '../data/models/order_model.dart';
import '../data/models/product_model.dart';
import '../services/shop_firestore_service.dart';

class ShopViewModel extends ChangeNotifier {
  final ShopFirestoreService _shopService = ShopFirestoreService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  StreamSubscription<List<ProductModel>>? _productsSubscription;
  StreamSubscription<List<CartItemModel>>? _cartSubscription;
  StreamSubscription<User?>? _authSubscription;
  String? _uid;

  List<ProductModel> _products = [];
  List<ProductModel> _featuredProducts = [];
  final List<CartItemModel> _cart = [];
  List<CartItemModel> _checkoutItems = [];
  final Set<String> _wishlistIds = {};
  String _selectedMainCategory = 'All';
  String _selectedCategory = 'all';
  String _searchQuery = '';
  bool _isLoadingProducts = true;
  bool _isLoadingFeaturedProducts = true;
  bool _isCancellingOrder = false;
  String? _productsError;
  String? _featuredProductsError;

  ShopViewModel() {
    _listenToProducts();
    _listenToAuth();
  }

  List<CategoryModel> get categories =>
      List<CategoryModel>.from(ShopData.categories);
  List<ProductModel> get allProducts => List.unmodifiable(_products);
  List<ProductModel> get featuredProducts =>
      List.unmodifiable(_featuredProducts);
  List<CartItemModel> get cartItems => List.unmodifiable(_cart);
  List<CartItemModel> get selectedItems =>
      _cart.where((item) => item.isSelected).toList();
  List<CartItemModel> get checkoutItems => List.unmodifiable(_checkoutItems);
  String get selectedMainCategory => _selectedMainCategory;
  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  bool get isLoadingProducts => _isLoadingProducts;
  bool get isLoadingFeaturedProducts => _isLoadingFeaturedProducts;
  bool get isCancellingOrder => _isCancellingOrder;
  String? get productsError => _productsError;
  String? get featuredProductsError => _featuredProductsError;

  List<ProductModel> get filteredProducts => _products.where((p) {
        final categoryOk =
            _selectedCategory == 'all' ||
            p.category.trim().toLowerCase() ==
                _selectedCategory.trim().toLowerCase();
        final q = _searchQuery.trim().toLowerCase();
        final searchOk = q.isEmpty ||
            p.name.toLowerCase().contains(q) ||
            p.category.toLowerCase().contains(q) ||
            p.description.toLowerCase().contains(q);
        return categoryOk && searchOk;
      }).toList();

  List<ProductModel> get homeFeaturedProducts =>
      List<ProductModel>.unmodifiable(_featuredProducts);

  List<ProductModel> get homeProducts {
    final q = _searchQuery.trim().toLowerCase();
    final source = _featuredProducts.isNotEmpty ? _featuredProducts : _products;
    final filtered = source.where((product) {
      final mainCategoryOk = _selectedMainCategory == 'All' ||
          product.mainCategory == _selectedMainCategory;
      final searchOk = q.isEmpty ||
          product.name.toLowerCase().contains(q) ||
          product.category.toLowerCase().contains(q) ||
          product.description.toLowerCase().contains(q);
      return mainCategoryOk && searchOk;
    }).toList();

    return q.isEmpty ? _mixProductsByCategory(filtered) : filtered;
  }

  List<ProductModel> get wishlistProducts =>
      _products.where((p) => _wishlistIds.contains(p.id)).toList();

  void selectCategory(String id) {
    _selectedCategory = id;
    debugPrint('Selected category: $id');
    notifyListeners();
  }

  void selectMainCategory(String category) {
    _selectedMainCategory = category;
    debugPrint('Home selected category: $_selectedMainCategory');
    _updateFeaturedProductsFromLoadedProducts();
    notifyListeners();
  }

  void setSearchQuery(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  bool isWishlisted(String id) => _wishlistIds.contains(id);
  void toggleWishlist(String id) {
    _wishlistIds.contains(id) ? _wishlistIds.remove(id) : _wishlistIds.add(id);
    notifyListeners();
  }

  bool isInCart(String id) => _cart.any((e) => e.product.id == id);
  Future<void> addToCart(ProductModel product, {String? size}) async {
    final itemId = _cartItemId(product.id, size);
    final i =
        _cart.indexWhere((e) => e.product.id == product.id && e.size == size);
    final quantity = i >= 0 ? _cart[i].quantity + 1 : 1;
    if (i >= 0) {
      _cart[i].quantity = quantity;
    } else {
      _cart.add(CartItemModel(product: product, size: size, itemId: itemId));
    }
    notifyListeners();
    final uid = _uid;
    if (uid == null) return;
    await _shopService.upsertCartItem(
      uid: uid,
      product: product,
      itemId: itemId,
      size: size,
      quantity: quantity,
    );
  }

  Future<void> incrementCartItem(CartItemModel item) async {
    item.quantity += 1;
    notifyListeners();
    await _saveCartItem(item);
  }

  Future<void> decrementCartItem(CartItemModel item) async {
    final uid = _uid;
    if (item.quantity > 1) {
      item.quantity -= 1;
      notifyListeners();
      await _saveCartItem(item);
      return;
    }
    _cart.remove(item);
    notifyListeners();
    if (uid == null) return;
    await _shopService.deleteCartItem(uid: uid, itemId: _itemIdFor(item));
  }

  Future<void> removeCartItem(CartItemModel item) async {
    _cart.remove(item);
    _checkoutItems.removeWhere((entry) => _sameCartItem(entry, item));
    notifyListeners();
    final uid = _uid;
    if (uid == null) return;
    await _shopService.deleteCartItem(uid: uid, itemId: _itemIdFor(item));
  }

  double get subtotal => _cart.fold(0, (s, e) => s + e.total);
  double get shipping => _cart.isEmpty ? 0 : 150;
  double get discount => subtotal > 5000 ? 250 : 0;
  double get grandTotal => subtotal + shipping - discount;
  int get selectedItemCount =>
      selectedItems.fold(0, (quantity, item) => quantity + item.quantity);
  bool get hasSelectedItems => selectedItems.isNotEmpty;
  bool get areAllCartItemsSelected =>
      _cart.isNotEmpty && _cart.every((item) => item.isSelected);
  double get selectedSubtotal =>
      selectedItems.fold(0.0, (total, item) => total + item.total);
  double get selectedShipping => selectedItems.isEmpty ? 0 : 150;
  double get selectedDiscount => selectedSubtotal > 5000 ? 250 : 0;
  double get selectedGrandTotal =>
      selectedSubtotal + selectedShipping - selectedDiscount;
  double get checkoutSubtotal =>
      _checkoutItems.fold(0.0, (total, item) => total + item.total);
  double get checkoutShipping => _checkoutItems.isEmpty ? 0 : 150;
  double get checkoutDiscount => checkoutSubtotal > 5000 ? 250 : 0;
  double get checkoutGrandTotal =>
      checkoutSubtotal + checkoutShipping - checkoutDiscount;

  void toggleItemSelection(CartItemModel item) {
    item.isSelected = !item.isSelected;
    notifyListeners();
  }

  void selectAllItems(bool selected) {
    for (final item in _cart) {
      item.isSelected = selected;
    }
    notifyListeners();
  }

  void setCheckoutItems(List<CartItemModel> items) {
    _checkoutItems = List<CartItemModel>.from(items);
    notifyListeners();
  }

  Future<void> clearCart() async {
    _cart.clear();
    _checkoutItems = [];
    notifyListeners();
    final uid = _uid;
    if (uid == null) return;
    await _shopService.clearCart(uid);
  }

  Future<void> _removeOrderedItems(List<CartItemModel> orderedItems) async {
    final uid = _uid;
    _cart.removeWhere(
      (cartItem) => orderedItems.any((ordered) => _sameCartItem(cartItem, ordered)),
    );
    _checkoutItems = [];
    notifyListeners();
    if (uid == null) return;
    for (final item in orderedItems) {
      await _shopService.deleteCartItem(uid: uid, itemId: _itemIdFor(item));
    }
  }

  Future<void> placeOrder({
    required String deliveryName,
    required String phone,
    required String address,
    required String paymentMethod,
  }) async {
    final uid = _uid;
    if (uid == null) {
      throw StateError('Please login first.');
    }
    final orderItems = _checkoutItems.isNotEmpty
        ? List<CartItemModel>.from(_checkoutItems)
        : List<CartItemModel>.from(selectedItems);

    if (orderItems.isEmpty) {
      throw StateError('Your cart is empty.');
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Please login first.');
    }
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    final userData = userDoc.data();
    final resolvedDeliveryName = deliveryName.trim().isNotEmpty
        ? deliveryName.trim()
        : (userData?['name'] ?? user.displayName ?? user.email ?? 'Customer')
            .toString()
            .trim();
    final resolvedPhone = phone.trim().isNotEmpty
        ? phone.trim()
        : (userData?['phone'] ?? '').toString().trim();
    final resolvedAddress = address.trim().isNotEmpty
        ? address.trim()
        : (userData?['address'] ?? '').toString().trim();

    debugPrint('Placing order for uid: $uid');
    debugPrint('Resolved deliveryName: $resolvedDeliveryName');
    debugPrint('Resolved phone/address: $resolvedPhone / $resolvedAddress');
    debugPrint('Cart items count: ${orderItems.length}');

    if (resolvedDeliveryName.isEmpty ||
        resolvedPhone.isEmpty ||
        resolvedAddress.isEmpty) {
      throw StateError('Please enter delivery details.');
    }

    final orderSubtotal =
        orderItems.fold(0.0, (total, item) => total + item.total);
    final orderDeliveryFee = orderItems.isEmpty ? 0.0 : 150.0;
    final orderDiscount = orderSubtotal > 5000 ? 250.0 : 0.0;

    final orderId = await _shopService.createOrder(
      userId: uid,
      userEmail: user.email ?? '',
      items: orderItems,
      subtotal: orderSubtotal,
      deliveryFee: orderDeliveryFee,
      total: orderSubtotal + orderDeliveryFee - orderDiscount,
      customerName: resolvedDeliveryName,
      deliveryName: resolvedDeliveryName,
      phone: resolvedPhone,
      address: resolvedAddress,
      paymentMethod: paymentMethod,
    );

    debugPrint('Order saved id: $orderId');
    await _removeOrderedItems(orderItems);
    debugPrint('Selected cart items removed after order');
  }

  Stream<List<OrderModel>> orderHistoryStream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Stream.empty();
    }
    return _shopService.ordersForUserStream(uid);
  }

  Future<void> cancelOrder(String orderId) async {
    if (_isCancellingOrder) return;
    _isCancellingOrder = true;
    notifyListeners();
    try {
      await _shopService.cancelOrder(orderId);
    } finally {
      _isCancellingOrder = false;
      notifyListeners();
    }
  }

  void _listenToProducts() {
    _productsSubscription = _shopService.productsStream().listen(
      (products) {
        _products = products;
        debugPrint('Loaded products count: ${products.length}');
        debugPrint('Selected category: $_selectedCategory');
        for (final product in products) {
          debugPrint('Loaded product category: ${product.category} for ${product.name}');
        }
        _productsError = null;
        _isLoadingProducts = false;
        _updateFeaturedProductsFromLoadedProducts();
        _featuredProductsError = null;
        _isLoadingFeaturedProducts = false;
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('Product loading failed: $error');
        _productsError = 'Unable to load products. Please try again.';
        _featuredProductsError = 'Unable to load featured products.';
        _isLoadingProducts = false;
        _isLoadingFeaturedProducts = false;
        notifyListeners();
      },
    );
  }

  void _updateFeaturedProductsFromLoadedProducts() {
    _featuredProducts =
        _products.where((product) => product.isFeatured).toList();
    debugPrint('Home selected category: $_selectedMainCategory');
    debugPrint('Total products loaded: ${_products.length}');
    debugPrint('Featured products count: ${_featuredProducts.length}');
  }

  List<ProductModel> _mixProductsByCategory(List<ProductModel> products) {
    final grouped = <String, List<ProductModel>>{};
    for (final product in products) {
      grouped.putIfAbsent(product.category, () => []).add(product);
    }

    final mixed = <ProductModel>[];
    var hasMoreProducts = true;
    var index = 0;

    while (hasMoreProducts) {
      hasMoreProducts = false;
      for (final categoryProducts in grouped.values) {
        if (index < categoryProducts.length) {
          mixed.add(categoryProducts[index]);
          hasMoreProducts = true;
        }
      }
      index++;
    }

    return mixed;
  }

  void _listenToAuth() {
    _startCartListener(_auth.currentUser?.uid);
    _authSubscription = _auth.authStateChanges().listen((user) {
      _startCartListener(user?.uid);
    });
  }

  void _startCartListener(String? uid) {
    _uid = uid;
    _cartSubscription?.cancel();
    _cart.clear();
    if (uid == null) {
      notifyListeners();
      return;
    }
    _cartSubscription = _shopService.cartItemsStream(uid).listen((items) {
      final previousSelections = {
        for (final item in _cart) _itemIdFor(item): item.isSelected,
      };
      _cart
        ..clear()
        ..addAll(items.map((item) {
          item.isSelected = previousSelections[_itemIdFor(item)] ?? true;
          return item;
        }));
      _checkoutItems = _checkoutItems
          .where((checkoutItem) =>
              _cart.any((cartItem) => _sameCartItem(cartItem, checkoutItem)))
          .toList();
      notifyListeners();
    });
  }

  Future<void> _saveCartItem(CartItemModel item) async {
    final uid = _uid;
    if (uid == null) return;
    await _shopService.upsertCartItem(
      uid: uid,
      product: item.product,
      itemId: _itemIdFor(item),
      size: item.size,
      quantity: item.quantity,
    );
  }

  String _itemIdFor(CartItemModel item) {
    return item.itemId ?? _cartItemId(item.product.id, item.size);
  }

  bool _sameCartItem(CartItemModel a, CartItemModel b) {
    return _itemIdFor(a) == _itemIdFor(b);
  }

  String _cartItemId(String productId, String? size) {
    final normalizedSize = (size == null || size.isEmpty) ? 'default' : size;
    return '${productId}_$normalizedSize'
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
  }

  @override
  void dispose() {
    _productsSubscription?.cancel();
    _cartSubscription?.cancel();
    _authSubscription?.cancel();
    super.dispose();
  }
}
