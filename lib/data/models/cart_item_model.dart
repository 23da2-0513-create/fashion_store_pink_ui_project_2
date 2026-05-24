import 'product_model.dart';

class CartItemModel {
  final ProductModel product;
  int quantity;
  final String? size;
  final String? itemId;
  final String assetPath;
  final double rating;
  final String category;
  bool isSelected;

  CartItemModel({
    required this.product,
    this.quantity = 1,
    this.size,
    this.itemId,
    String? assetPath,
    double? rating,
    String? category,
    this.isSelected = true,
  })  : assetPath = assetPath ?? product.assetPath,
        rating = _ratingValue(rating ?? product.rating),
        category = category ?? product.category;

  factory CartItemModel.fromMap(
    Map<String, dynamic> data, {
    String? documentId,
  }) {
    final imageUrl = _stringValue(data['imageUrl']);
    final assetPath = _stringValue(data['assetPath']);
    final displayImage = imageUrl.isNotEmpty ? imageUrl : assetPath;
    final category = _stringValue(data['category']);
    final rating = _ratingValue(_doubleValue(data['rating'], fallback: 4.5));

    return CartItemModel(
      itemId: documentId,
      product: ProductModel(
        id: _stringValue(data['productId']),
        name: _stringValue(data['name']),
        category: category,
        price: _doubleValue(data['price']),
        rating: rating,
        soldCount: 0,
        image: displayImage,
        assetPath: assetPath,
        gallery: displayImage.isNotEmpty ? [displayImage] : const [],
        colors: const [],
        tags: const [],
        stockNote: 'In cart',
        shippingNote: '',
        sizes: const [],
        description: '',
      ),
      assetPath: assetPath,
      rating: rating,
      category: category,
      size: _nullableString(data['size']),
      quantity: _intValue(data['quantity']),
      isSelected: _boolValue(data['isSelected'], fallback: true),
    );
  }

  double get total => product.price * quantity;

  factory CartItemModel.fromFirestore(
      String documentId, Map<String, dynamic> data) {
    return CartItemModel.fromMap(data, documentId: documentId);
  }

  Map<String, dynamic> toMap() {
    final isNetworkImage = product.image.startsWith('http://') ||
        product.image.startsWith('https://');

    return {
      'productId': product.id,
      'name': product.name,
      'category': category,
      'price': product.price,
      'rating': rating,
      'imageUrl': isNetworkImage ? product.image : '',
      'assetPath': assetPath.isNotEmpty
          ? assetPath
          : product.assetPath.isNotEmpty
              ? product.assetPath
              : isNetworkImage
                  ? ''
                  : product.image,
      'size': size,
      'quantity': quantity,
    };
  }

  static double _doubleValue(Object? value, {double fallback = 0}) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static int _intValue(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 1;
  }

  static String _stringValue(Object? value) {
    return value?.toString() ?? '';
  }

  static String? _nullableString(Object? value) {
    if (value == null) return null;
    final parsed = value.toString();
    return parsed.isEmpty ? null : parsed;
  }

  static bool _boolValue(Object? value, {bool fallback = false}) {
    if (value is bool) return value;
    return fallback;
  }

  static double _ratingValue(double value) {
    return value > 0 ? value : 4.5;
  }
}
