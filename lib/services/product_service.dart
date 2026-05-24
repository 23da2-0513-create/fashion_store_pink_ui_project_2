import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../data/constants/product_categories.dart';

class ProductService {
  ProductService({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  static const allowedCategories = ProductCategories.allowed;

  Future<String> createProduct({
    required String name,
    required String category,
    required double price,
    required int stock,
    required String description,
    String shortDescription = '',
    double oldPrice = 0,
    XFile? imageFile,
    String imageUrl = '',
    String imagePath = '',
    List<String> images = const [],
    List<String> sizes = const [],
    List<String> colors = const [],
    double rating = 4.5,
    int reviewCount = 0,
    bool isFeatured = false,
  }) async {
    final cleanName = _cleanProductName(name);
    final cleanCategory = category.trim();
    final resolvedPrice = price;
    final resolvedStock = stock;
    final cleanImageUrl = imageUrl.trim();
    final cleanImagePath = imagePath.trim();

    _validateProductInput(
      name: cleanName,
      category: cleanCategory,
      price: resolvedPrice,
      stock: resolvedStock,
      imageFile: imageFile,
      imageUrl: cleanImageUrl,
      imagePath: cleanImagePath,
    );

    final productId = _safeFileName(cleanName);
    final productRef = _firestore.collection('products').doc(productId);
    var resolvedImageUrl = cleanImageUrl;

    if (imageFile != null) {
      final bytes = await imageFile.readAsBytes();
      final storagePath = 'products/$cleanCategory/$productId.jpg';
      final ref = _storage
          .ref()
          .child('products')
          .child(cleanCategory)
          .child('$productId.jpg');
      final metadata = SettableMetadata(
        contentType: imageFile.mimeType ?? 'image/jpeg',
        customMetadata: {
          'productId': productId,
          'category': cleanCategory,
          'sourceName': imageFile.name,
        },
      );

      debugPrint('Uploading product image to Storage path: $storagePath');
      await ref.putData(bytes, metadata);
      resolvedImageUrl = await ref.getDownloadURL();
      debugPrint('Product image uploaded: $resolvedImageUrl');
    }

    final mainCategory = ProductCategories.mainCategoryFor(cleanCategory);
    final resolvedSizes = sizes.isNotEmpty
        ? sizes
        : ProductCategories.sizesFor(cleanCategory);
    final gallery = <String>[
      if (resolvedImageUrl.isNotEmpty) resolvedImageUrl,
      ...images.where((image) => image.trim().isNotEmpty),
    ];

    await productRef.set({
      'id': productId,
      'name': cleanName,
      'mainCategory': mainCategory,
      'category': cleanCategory,
      'price': resolvedPrice,
      'oldPrice': oldPrice,
      'description': description.trim(),
      'shortDescription': shortDescription.trim(),
      'imageUrl': resolvedImageUrl,
      'imagePath': cleanImagePath,
      'assetPath': cleanImagePath,
      'images': gallery,
      'stock': resolvedStock,
      'sizes': resolvedSizes,
      'colors': colors,
      'rating': rating,
      'reviewCount': reviewCount,
      'isFeatured': isFeatured,
      'imageFit': 'contain',
      'imageAlignment': 'center',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    debugPrint('Product saved to Firestore products/$productId');
    debugPrint('Product category saved exactly: $cleanCategory');
    return productId;
  }

  void _validateProductInput({
    required String name,
    required String category,
    required double price,
    required int stock,
    required XFile? imageFile,
    required String imageUrl,
    required String imagePath,
  }) {
    if (name.isEmpty) {
      throw ArgumentError('Product name cannot be empty.');
    }
    if (category.isEmpty || !ProductCategories.isAllowed(category)) {
      throw ArgumentError('Product category must be one of: ${allowedCategories.join(', ')}.');
    }
    if (price <= 0) {
      throw ArgumentError('Product price must be a valid number.');
    }
    if (stock < 0) {
      throw ArgumentError('Stock must be a valid number.');
    }
    if (imageFile == null && imageUrl.isEmpty && imagePath.isEmpty) {
      throw ArgumentError('Product image must be selected or provided.');
    }
  }

  String _cleanProductName(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  String _safeFileName(String value) {
    final normalized = value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    if (normalized.isEmpty) {
      throw ArgumentError('Product name must contain letters or numbers.');
    }
    return normalized;
  }

}
