import 'package:cloud_firestore/cloud_firestore.dart';

class ProductModel {
  final String id;
  final String name;
  final String mainCategory;
  final String category;
  final double price;
  final double oldPrice;
  final double rating;
  final int soldCount;
  final String image;
  final String assetPath;
  final List<String> gallery;
  final List<String> colors;
  final List<String> tags;
  final String stockNote;
  final String shippingNote;
  final List<String> sizes;
  final String description;
  final String material;
  final String careInstructions;
  final int reviewCount;
  final int stock;
  final bool isFeatured;
  final String imageFit;
  final String imageAlignment;

  const ProductModel({
    required this.id,
    required this.name,
    this.mainCategory = 'Women',
    required this.category,
    required this.price,
    this.oldPrice = 0,
    required this.rating,
    required this.soldCount,
    required this.image,
    this.assetPath = '',
    required this.gallery,
    required this.colors,
    required this.tags,
    required this.stockNote,
    required this.shippingNote,
    required this.sizes,
    required this.description,
    this.material = '',
    this.careInstructions = '',
    this.reviewCount = 0,
    this.stock = 0,
    this.isFeatured = false,
    this.imageFit = '',
    this.imageAlignment = '',
  });

  factory ProductModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data() ?? const <String, dynamic>{};
    final imageUrl = _stringValue(data['imageUrl']);
    final assetPath = _stringValue(
      data['assetPath'],
      fallback: _stringValue(data['imagePath']),
    );
    final images = _stringList(data['images']);
    final displayImage = imageUrl.isNotEmpty ? imageUrl : assetPath;
    final stock = _intValue(data['stock']);
    final rawCategory = _categoryValue(data);
    final normalizedCategory = _normalizedCategory(rawCategory);

    return ProductModel(
      id: _stringValue(data['id'], fallback: document.id),
      name: _stringValue(data['name']),
      mainCategory: _stringValue(
          data['mainCategory'],
          fallback: _mainCategoryFor(normalizedCategory)),
      category: normalizedCategory,
      price: _doubleValue(data['price']),
      oldPrice: _doubleValue(data['oldPrice']),
      rating: _doubleValue(data['rating']),
      soldCount: _intValue(data['soldCount']),
      image: displayImage,
      assetPath: assetPath,
      gallery: images.isNotEmpty
          ? images
          : displayImage.isNotEmpty
              ? [displayImage]
              : const [],
      colors: _stringList(data['colors']),
      tags: _stringList(data['tags']),
      stockNote: stock > 0 ? 'In stock' : 'Out of stock',
      shippingNote:
          _stringValue(data['shippingNote'], fallback: 'Standard shipping'),
      sizes: _stringList(data['sizes']),
      description: _stringValue(data['description']),
      material: _stringValue(data['material'],
          fallback: _stringValue(data['fabric'])),
      careInstructions: _stringValue(data['careInstructions'],
          fallback: _stringValue(data['care'])),
      reviewCount: _intValue(data['reviewCount']),
      stock: stock,
      isFeatured: data['isFeatured'] == true,
      imageFit: _stringValue(data['imageFit']),
      imageAlignment: _stringValue(data['imageAlignment']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'mainCategory': mainCategory,
      'category': category,
      'price': price,
      'oldPrice': oldPrice,
      'description': description,
      'material': material,
      'careInstructions': careInstructions,
      'reviewCount': reviewCount,
      'imageUrl': image.startsWith('http://') || image.startsWith('https://')
          ? image
          : '',
      'images': gallery
          .where((path) =>
              path.startsWith('http://') || path.startsWith('https://'))
          .toList(),
      'assetPath': assetPath,
      'imagePath': assetPath,
      'sizes': sizes,
      'colors': colors,
      'tags': tags,
      'stock': stock,
      'isFeatured': isFeatured,
      'rating': rating,
      'imageFit': imageFit,
      'imageAlignment': imageAlignment,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static double _doubleValue(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  static int _intValue(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String _stringValue(Object? value, {String fallback = ''}) {
    if (value == null) return fallback;
    final parsed = value.toString();
    return parsed.isEmpty ? fallback : parsed;
  }

  static List<String> _stringList(Object? value) {
    if (value is Iterable) {
      return value.map((item) => item.toString()).toList();
    }
    return const [];
  }

  static String _categoryValue(Map<String, dynamic> data) {
    final rawCategory = _stringValue(data['category'], fallback: '').trim();
    if (rawCategory.isNotEmpty) {
      return rawCategory;
    }

    final fallbackCat = _stringValue(data['cat'], fallback: '').trim();
    if (fallbackCat.isNotEmpty) {
      return fallbackCat;
    }

    final fallbackProductCategory =
        _stringValue(data['productCategory'], fallback: '').trim();
    if (fallbackProductCategory.isNotEmpty) {
      return fallbackProductCategory;
    }

    final categoriesValue = data['categories'];
    if (categoriesValue is Iterable && categoriesValue.isNotEmpty) {
      return categoriesValue.first.toString().trim();
    }

    return '';
  }

  static String _normalizedCategory(String value) {
    final trimmed = value.trim();
    final key = trimmed.toLowerCase();

    if (key == 'bag' ||
        key == 'bags' ||
        key == 'handbags' ||
        key == 'handbag' ||
        key == 'hand bags' ||
        key == 'women bags') {
      return 'Bags';
    }

    return trimmed;
  }

  static String _mainCategoryFor(String category) {
    return switch (category.trim()) {
      'Men Shirt' => 'Men',
      _ => 'Women',
    };
  }
}
