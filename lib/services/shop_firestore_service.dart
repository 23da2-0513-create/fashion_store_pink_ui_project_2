import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../data/models/cart_item_model.dart';
import '../data/models/order_model.dart';
import '../data/models/product_model.dart';

class ShopFirestoreService {
  ShopFirestoreService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<List<ProductModel>> productsStream() {
    return _firestore
        .collection('products')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ProductModel.fromFirestore(doc))
              .toList(),
        );
  }

  Stream<List<ProductModel>> featuredProductsStream({String? mainCategory}) {
    return getFeaturedProducts(mainCategory: mainCategory);
  }

  Stream<List<ProductModel>> getFeaturedProducts(
      {String? mainCategory}) async* {
    Query<Map<String, dynamic>> query =
        _firestore.collection('products').where('isFeatured', isEqualTo: true);

    if (mainCategory != null &&
        mainCategory.isNotEmpty &&
        mainCategory != 'All') {
      query = query.where('mainCategory', isEqualTo: mainCategory);
    }

    try {
      await for (final snapshot in query.snapshots()) {
        final products = snapshot.docs
            .map((doc) => ProductModel.fromFirestore(doc))
            .toList();
        debugPrint('Featured products count: ${products.length}');
        yield products;
      }
    } catch (error) {
      debugPrint('Firestore featured query error: $error');
      yield* _firestore.collection('products').snapshots().map((snapshot) {
        final products = snapshot.docs
            .map((doc) => ProductModel.fromFirestore(doc))
            .toList();
        debugPrint('Total products loaded: ${products.length}');
        final filtered = products.where((product) {
          final categoryOk = mainCategory == null ||
              mainCategory.isEmpty ||
              mainCategory == 'All' ||
              product.mainCategory == mainCategory;
          return product.isFeatured && categoryOk;
        }).toList();
        debugPrint('Featured products count: ${filtered.length}');
        return filtered;
      });
    }
  }

  Stream<List<CartItemModel>> cartItemsStream(String uid) {
    return _cartItems(uid)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => CartItemModel.fromFirestore(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> upsertCartItem({
    required String uid,
    required ProductModel product,
    required String itemId,
    required String? size,
    required int quantity,
  }) {
    final isNetworkImage = product.image.startsWith('http://') ||
        product.image.startsWith('https://');
    final localAssetPath = product.assetPath.isNotEmpty
        ? product.assetPath
        : isNetworkImage
            ? ''
            : product.image;
    final rating = product.rating > 0 ? product.rating : 4.5;
    return _cartItems(uid).doc(itemId).set({
      'productId': product.id,
      'name': product.name,
      'category': product.category,
      'imageUrl': isNetworkImage ? product.image : '',
      'assetPath': localAssetPath,
      'price': product.price,
      'rating': rating,
      'size': size,
      'quantity': quantity,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteCartItem({
    required String uid,
    required String itemId,
  }) {
    return _cartItems(uid).doc(itemId).delete();
  }

  Future<String> createOrder({
    required String userId,
    required String userEmail,
    required List<CartItemModel> items,
    required double subtotal,
    required double deliveryFee,
    required double total,
    required String customerName,
    required String deliveryName,
    required String phone,
    required String address,
    required String paymentMethod,
  }) async {
    final orderRef = _firestore.collection('orders').doc();
    debugPrint('Placing order for uid: $userId');
    debugPrint('Cart items count: ${items.length}');
    await orderRef.set({
      'orderId': orderRef.id,
      'userId': userId,
      'userEmail': userEmail,
      'customerName': customerName,
      'deliveryName': deliveryName,
      'phone': phone,
      'address': address,
      'items': items.map((item) => item.toMap()).toList(),
      'subtotal': subtotal,
      'deliveryFee': deliveryFee,
      'total': total,
      'paymentMethod': paymentMethod.isNotEmpty
          ? paymentMethod
          : 'Cash on Delivery',
      'status': 'Pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    debugPrint('Order saved id: ${orderRef.id}');
    return orderRef.id;
  }

  Future<void> clearCart(String uid) async {
    final snapshot = await _cartItems(uid).get();
    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Future<void> cancelOrder(String orderId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw Exception('Please login first');
    }

    final orderRef = _firestore.collection('orders').doc(orderId);
    final doc = await orderRef.get();

    if (!doc.exists) {
      throw Exception('Order not found');
    }

    final data = doc.data()!;
    if (data['userId'] != uid) {
      throw Exception('You can only cancel your own order');
    }

    final status = (data['status'] ?? '').toString();
    if (status == 'Delivered') {
      throw Exception('Delivered orders cannot be cancelled');
    }
    if (status == 'Cancelled') {
      throw Exception('Order is already cancelled');
    }

    debugPrint('Cancelling order id: $orderId for uid: $uid');
    await orderRef.update({
      'status': 'Cancelled',
      'cancelledAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    debugPrint('Order cancelled id: $orderId');
  }

  Stream<List<OrderModel>> ordersForUserStream(String uid) {
    debugPrint('Current user uid: $uid');
    debugPrint('Loading orders from top-level orders collection');
    return _firestore
        .collection('orders')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
      debugPrint('Orders snapshot count: ${snapshot.docs.length}');
      for (final doc in snapshot.docs) {
        debugPrint('Order doc id: ${doc.id}, userId: ${doc.data()['userId']}');
      }
      final orders = snapshot.docs
          .map((doc) => OrderModel.fromFirestore(doc))
          .toList();
      orders.sort((a, b) {
        final aDate = a.createdAt;
        final bDate = b.createdAt;
        return bDate.compareTo(aDate);
      });
      debugPrint('Orders count: ${orders.length}');
      return orders;
    });
  }

  CollectionReference<Map<String, dynamic>> _cartItems(String uid) {
    return _firestore.collection('carts').doc(uid).collection('items');
  }
}
