import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../data/constants/product_categories.dart';

class ProductSeedService {
  static Future<void> seedProductsIfEmpty() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    debugPrint('Starting asset product seed...');
    debugPrint('Current user uid: ${currentUser?.uid}');
    debugPrint('Current user email: ${currentUser?.email}');

    if (currentUser == null) {
      throw StateError('Please login before seeding products.');
    }

    try {
      final productsRef = FirebaseFirestore.instance.collection('products');
      final existingProducts = await productsRef.limit(100).get();
      final validProductsCount =
          existingProducts.docs.where(_isValidProductDocument).length;
      debugPrint('Existing valid products count: $validProductsCount');

      if (validProductsCount > 0) {
        debugPrint(
            'Product seed skipped: products collection already has valid data.');
        return;
      }

      await _writeProducts(productsRef);
    } on FirebaseException catch (error) {
      debugPrint(
          'Product seed failed: [${error.plugin}/${error.code}] ${error.message}');
      rethrow;
    } catch (error) {
      debugPrint('Product seed failed: $error');
      rethrow;
    }
  }

  static Future<void> reseedProductsFromAssets() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    debugPrint('Starting asset product seed...');
    debugPrint('Current user uid: ${currentUser?.uid}');
    debugPrint('Current user email: ${currentUser?.email}');

    if (currentUser == null) {
      throw StateError('Please login before seeding products.');
    }

    try {
      final productsRef = FirebaseFirestore.instance.collection('products');
      final existingProducts = await productsRef.get();
      debugPrint(
          'Deleting existing products count: ${existingProducts.docs.length}');

      var batch = FirebaseFirestore.instance.batch();
      var operations = 0;
      for (final doc in existingProducts.docs) {
        batch.delete(doc.reference);
        operations++;
        if (operations == 450) {
          await batch.commit();
          batch = FirebaseFirestore.instance.batch();
          operations = 0;
        }
      }
      if (operations > 0) {
        await batch.commit();
      }

      await _writeProducts(productsRef);
    } on FirebaseException catch (error) {
      debugPrint(
          'Product seed failed: [${error.plugin}/${error.code}] ${error.message}');
      rethrow;
    } catch (error) {
      debugPrint('Product seed failed: $error');
      rethrow;
    }
  }

  static Future<void> seedNewUploadedProducts() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    debugPrint('Starting new uploaded product seed...');
    debugPrint('Current user uid: ${currentUser?.uid}');
    debugPrint('Current user email: ${currentUser?.email}');

    if (currentUser == null) {
      throw StateError('Please login before seeding products.');
    }

    try {
      final productsRef = FirebaseFirestore.instance.collection('products');
      var addedCount = 0;

      for (final product in _newUploadedProducts) {
        final productWithDisplayFields =
            _productWithImageDisplayFields(product);
        final productId = productWithDisplayFields['id'] as String;
        final productRef = productsRef.doc(productId);
        final existing = await productRef.get();
        if (existing.exists) {
          debugPrint('Updating image display fields: $productId');
          await productRef.set({
            'imageFit': productWithDisplayFields['imageFit'],
            'imageAlignment': productWithDisplayFields['imageAlignment'],
          }, SetOptions(merge: true));
          continue;
        }

        debugPrint('Writing product: $productId');
        await productRef.set({
          ...productWithDisplayFields,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        addedCount++;
      }

      debugPrint(
          'New uploaded product seed successful: $addedCount products added');
    } catch (error) {
      debugPrint('Seed failed: $error');
      rethrow;
    }
  }

  static Future<void> seedNewBagProducts() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    debugPrint('Starting bag product seed...');
    debugPrint('Current user uid: ${currentUser?.uid}');
    debugPrint('Current user email: ${currentUser?.email}');

    if (currentUser == null) {
      throw StateError('Please login before seeding bag products.');
    }

    try {
      final productsRef = FirebaseFirestore.instance.collection('products');
      var addedCount = 0;

      for (final product in _newBagProducts) {
        final productWithDisplayFields =
            _productWithImageDisplayFields(product);
        final productId = productWithDisplayFields['id'] as String;

        debugPrint('Writing bag product: $productId');
        await productsRef.doc(productId).set({
          ...productWithDisplayFields,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        addedCount++;
      }

      debugPrint('Bag product seed successful: $addedCount products added');
    } on FirebaseException catch (error) {
      debugPrint(
          'Bag product seed failed: [${error.plugin}/${error.code}] ${error.message}');
      rethrow;
    } catch (error) {
      debugPrint('Bag product seed failed: $error');
      rethrow;
    }
  }

  static Future<void> _writeProducts(
    CollectionReference<Map<String, dynamic>> productsRef,
  ) async {
    final products = _buildProducts();
    debugPrint('Found product images count: ${products.length}');
    final batch = FirebaseFirestore.instance.batch();

    for (final product in products) {
      final productWithDisplayFields = _productWithImageDisplayFields(product);
      final productId = productWithDisplayFields['id'] as String;
      debugPrint('Writing product: $productId');
      batch.set(productsRef.doc(productId), {
        ...productWithDisplayFields,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
    debugPrint('Product seed successful: ${products.length} products added.');
  }

  static bool _isValidProductDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    return data['id'] != null &&
        data['name'] != null &&
        data['mainCategory'] != null &&
        data['category'] != null &&
        data['price'] != null &&
        data['imageUrl'] != null &&
        data['assetPath'] != null &&
        data['isFeatured'] != null;
  }

  static List<Map<String, Object?>> _buildProducts() {
    final counters = <String, int>{};
    final products = <Map<String, Object?>>[];

    for (final assetPath in _assetPaths) {
      final classification = _classify(assetPath);
      final prefix = _idPrefixFor(classification.category);
      final sequence = (counters[prefix] ?? 0) + 1;
      counters[prefix] = sequence;
      final name = _nameFor(assetPath, classification, sequence);
      final price = _priceFor(classification.category, sequence);

      products.add({
        'id': '${prefix}_${sequence.toString().padLeft(3, '0')}',
        'name': name,
        'mainCategory': classification.mainCategory,
        'category': classification.category,
        'price': price,
        'oldPrice': (price * 1.18).round(),
        'description': 'Stylish ${name.toLowerCase()} for modern fashion wear.',
        'imageUrl': '',
        'images': const [],
        'assetPath': assetPath,
        'sizes': _sizesFor(classification.category),
        'stock': 12 + (sequence % 10),
        'isFeatured': sequence <= 3 || sequence % 5 == 0,
        'rating': 4.2 + ((sequence % 7) * 0.1),
      });
    }

    return products;
  }

  static _ProductClassification _classify(String assetPath) {
    final path = assetPath.toLowerCase();
    final hasKids = path.contains('kids') ||
        path.contains('child') ||
        path.contains('children') ||
        path.contains('baby');
    final hasMen = path.contains('/men/') ||
        path.contains('mens') ||
        path.contains("men's") ||
        path.contains('men_shirt') ||
        path.contains('_men_');
    final hasWomen = path.contains('women') ||
        path.contains('ladies') ||
        path.contains('dress') ||
        path.contains('dresses') ||
        path.contains('women_dress') ||
        path.contains('_women_');

    final mainCategory = hasKids
        ? 'Kids'
        : hasMen
            ? 'Men'
            : 'Women';

    if (path.contains('bag') ||
        path.contains('handbag') ||
        path.contains('purse')) {
      return _ProductClassification(mainCategory, 'Bags');
    }
    if (path.contains('accessor') ||
        path.contains('watch') ||
        path.contains('glasses') ||
        path.contains('sunglasses') ||
        path.contains('jewelry')) {
      return _ProductClassification(mainCategory, 'Accessories');
    }
    if (path.contains('cosmetic') ||
        path.contains('makeup') ||
        path.contains('cream') ||
        path.contains('skincare') ||
        path.contains('face') ||
        path.contains('lipstick') ||
        path.contains('perfume')) {
      return _ProductClassification(mainCategory, ProductCategories.cosmetic);
    }
    if (path.contains('shoe') ||
        path.contains('footwear') ||
        path.contains('sneaker') ||
        path.contains('oxford') ||
        path.contains('running')) {
      return _ProductClassification(mainCategory, 'Shoes');
    }
    if (hasKids) {
      return _ProductClassification(mainCategory, 'Kids Wear');
    }
    if (hasMen || path.contains('shirt')) {
      return const _ProductClassification('Men', 'Men Shirt');
    }
    if (hasWomen ||
        path.contains('top') ||
        path.contains('crop') ||
        path.contains('short') ||
        path.contains('romper')) {
      return const _ProductClassification('Women', 'Women Dress');
    }

    return const _ProductClassification('Women', 'Accessories');
  }

  static String _idPrefixFor(String category) {
    return switch (category) {
      'Women Dress' => 'women_dress',
      'Men Shirt' => 'men_shirt',
      'Kids Wear' => 'kids_wear',
      'Shoes' => 'shoes',
      'Bags' => 'bag',
      'Accessories' => 'accessory',
      ProductCategories.cosmetic => 'cosmetic',
      _ => 'product',
    };
  }

  static Map<String, Object?> _productWithImageDisplayFields(
    Map<String, Object?> product,
  ) {
    final productId = (product['id'] ?? '').toString();
    final category = (product['category'] ?? '').toString();
    final override = _imageDisplayOverrides[productId];

    return {
      ...product,
      'imagePath': product['imagePath'] ?? product['assetPath'] ?? '',
      'imageFit':
          product['imageFit'] ?? override?.fit ?? _imageFitFor(category),
      'imageAlignment': product['imageAlignment'] ??
          override?.alignment ??
          _imageAlignmentFor(category),
    };
  }

  static String _imageFitFor(String category) {
    return switch (category) {
      'Women Dress' => 'cover',
      'Kids Wear' => 'cover',
      'Shoes' => 'contain',
      'Bags' => 'contain',
      'Accessories' => 'contain',
      ProductCategories.cosmetic => 'contain',
      _ => 'contain',
    };
  }

  static String _imageAlignmentFor(String category) {
    return switch (category) {
      'Women Dress' => 'center',
      'Kids Wear' => 'center',
      _ => 'center',
    };
  }

  static List<String> _sizesFor(String category) {
    return switch (category) {
      'Women Dress' => const ['S', 'M', 'L', 'XL'],
      'Men Shirt' => const ['S', 'M', 'L', 'XL', 'XXL'],
      'Kids Wear' => const ['2Y', '4Y', '6Y', '8Y', '10Y'],
      'Shoes' => const ['39', '40', '41', '42', '43', '44'],
      'Bags' => const ['One Size'],
      'Accessories' => const ['One Size'],
      ProductCategories.cosmetic => const ['One Size'],
      _ => const ['One Size'],
    };
  }

  static int _priceFor(String category, int sequence) {
    return switch (category) {
      'Women Dress' => 3500 + ((sequence * 470) % 5000),
      'Men Shirt' => 2500 + ((sequence * 390) % 3500),
      'Kids Wear' => 1800 + ((sequence * 310) % 3200),
      'Shoes' => 5000 + ((sequence * 690) % 7000),
      'Bags' => 3000 + ((sequence * 540) % 6000),
      'Accessories' => 1500 + ((sequence * 430) % 5500),
      ProductCategories.cosmetic => 1800 + ((sequence * 360) % 4200),
      _ => 3000,
    };
  }

  static String _nameFor(
    String assetPath,
    _ProductClassification classification,
    int sequence,
  ) {
    final filename = assetPath.split('/').last.split('.').first;
    final genericName =
        '${classification.category} ${sequence.toString().padLeft(2, '0')}';
    if (filename.toLowerCase().contains('whatsapp')) return genericName;

    final words = filename
        .replaceAll(RegExp(r'^product[_-]?'), '')
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .replaceAll(RegExp(r'\b\S*\d\S*\b'), ' ')
        .replaceAll(RegExp(r'\b[a-f0-9]{10,}\b', caseSensitive: false), ' ')
        .replaceAll(
            RegExp(r'\b(jpg|jpeg|png|webp|model|cma)\b', caseSensitive: false),
            ' ')
        .replaceAllMapped(RegExp(r'([a-z])([A-Z])'),
            (match) => '${match.group(1)} ${match.group(2)}')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (words.length < 4 || !RegExp(r'[a-zA-Z]{3,}').hasMatch(words)) {
      return genericName;
    }

    final title = words
        .split(' ')
        .where((word) => word.isNotEmpty)
        .map((word) =>
            '${word[0].toUpperCase()}${word.length > 1 ? word.substring(1) : ''}')
        .join(' ');

    return _withCategoryHint(title, classification.category);
  }

  static String _withCategoryHint(String title, String category) {
    final lowerTitle = title.toLowerCase();
    if (category == 'Women Dress' &&
        !RegExp(r'(dress|top|short|romper)').hasMatch(lowerTitle)) {
      return '$title Dress';
    }
    if (category == 'Men Shirt' && !lowerTitle.contains('shirt')) {
      return '$title Shirt';
    }
    if (category == 'Kids Wear' &&
        !RegExp(r'(kids|dress|short|shoe|wear)').hasMatch(lowerTitle)) {
      return 'Kids $title';
    }
    if (category == 'Shoes' &&
        !RegExp(r'(shoe|sneaker|oxford)').hasMatch(lowerTitle)) {
      return '$title Shoes';
    }
    if (category == 'Bags' &&
        !RegExp(r'(bag|handbag|purse)').hasMatch(lowerTitle)) {
      return '$title Bag';
    }
    if (category == 'Accessories' &&
        !RegExp(r'(watch|sunglasses|perfume|accessory|jewelry|belt|wallet|cufflinks)')
            .hasMatch(lowerTitle)) {
      return '$title Accessory';
    }
    if (category == ProductCategories.cosmetic &&
        !RegExp(r'(cosmetic|cream|skincare|makeup|lipstick|perfume|face)')
            .hasMatch(lowerTitle)) {
      return '$title Cosmetic';
    }
    return title;
  }

  static const List<String> _assetPaths = [
    'assets/products/women_dress/red_ruched_women_dress_001.jpeg',
    'assets/products/women_dress/blush_floral_women_dress_002.jpeg',
    'assets/products/women_dress/lavender_party_women_dress_003.jpeg',
    'assets/products/women_dress/white_summer_women_dress_004.jpeg',
    'assets/products/women_dress/black_evening_women_dress_005.jpeg',
    'assets/products/women_dress/peach_ruffle_women_dress_006.jpeg',
    'assets/products/women_dress/pink_casual_women_dress_007.jpeg',
    'assets/products/women_dress/blue_denim_women_dress_008.jpeg',
    'assets/products/women_dress/cream_layered_women_dress_009.jpeg',
    'assets/products/women_dress/rose_print_women_dress_010.jpeg',
    'assets/products/men_shirt/white_formal_men_shirt_001.jpeg',
    'assets/products/men_shirt/blue_casual_men_shirt_002.jpeg',
    'assets/products/men_shirt/black_slim_fit_men_shirt_003.jpeg',
    'assets/products/men_shirt/navy_checked_men_shirt_004.jpeg',
    'assets/products/men_shirt/maroon_cotton_men_shirt_005.jpeg',
    'assets/products/kids_wear/beige_party_kids_dress_001.jpg',
    'assets/products/kids_wear/pink_floral_kids_dress_002.avif',
    'assets/products/kids_wear/lace_formal_kids_dress_003.webp',
    'assets/products/kids_wear/beige_floral_kids_dress_004.webp',
    'assets/products/kids_wear/printed_casual_kids_dress_005.jfif',
    'assets/products/kids_wear/denim_kids_shorts_006.avif',
    'assets/products/kids_wear/cotton_kids_shorts_007.webp',
    'assets/products/kids_wear/casual_kids_outfit_008.webp',
    'assets/products/kids_wear/summer_kids_shorts_009.jfif',
    'assets/products/kids_wear/navy_kids_shorts_010.jpeg',
    'assets/products/shoes/beige_wedge_women_shoes_001.jpeg',
    'assets/products/shoes/pink_heel_women_shoes_002.jpeg',
    'assets/products/shoes/white_sneaker_women_shoes_003.jpeg',
    'assets/products/shoes/black_flat_women_shoes_004.jpeg',
    'assets/products/shoes/tan_sandal_women_shoes_005.jpeg',
    'assets/products/shoes/black_formal_men_shoes_006.jpg',
    'assets/products/shoes/brown_leather_men_shoes_007.webp',
    'assets/products/shoes/cognac_oxford_men_shoes_008.webp',
    'assets/products/shoes/black_casual_men_shoes_009.webp',
    'assets/products/shoes/tan_formal_men_shoes_010.avif',
    'assets/products/shoes/blue_kids_sneakers_011.jpg',
    'assets/products/shoes/pink_kids_sneakers_012.jpg',
    'assets/products/shoes/storm_kids_shoes_013.webp',
    'assets/products/shoes/sport_kids_shoes_014.webp',
    'assets/products/shoes/freeze_kids_shoes_015.jpg',
    'assets/products/accessories/silver_men_watch_001.jpeg',
    'assets/products/accessories/black_leather_men_belt_002.jpeg',
    'assets/products/accessories/brown_leather_men_wallet_003.jpeg',
    'assets/products/accessories/classic_men_sunglasses_004.jpeg',
    'assets/products/accessories/black_stone_men_cufflinks_005.jpeg',
  ];

  static const List<Map<String, Object?>> _newUploadedProducts = [
    {
      'id': 'women_dress_011',
      'name': 'Mustard Layered Women Kurti',
      'mainCategory': 'Women',
      'category': 'Women Dress',
      'price': 6200,
      'oldPrice': 7440,
      'description':
          'Elegant mustard layered kurti set for graceful everyday and festive fashion.',
      'imageUrl': '',
      'images': [],
      'assetPath':
          'assets/products/women_dress/mustard_layered_women_kurti_011.jpg',
      'sizes': ['S', 'M', 'L', 'XL'],
      'stock': 18,
      'isFeatured': true,
      'rating': 4.7,
    },
    {
      'id': 'women_dress_012',
      'name': 'Blue Printed Women Dupatta Set',
      'mainCategory': 'Women',
      'category': 'Women Dress',
      'price': 6800,
      'oldPrice': 8160,
      'description':
          'Beautiful blue printed dupatta set with a relaxed boutique silhouette.',
      'imageUrl': '',
      'images': [],
      'assetPath':
          'assets/products/women_dress/blue_printed_women_dupatta_set_012.jpg',
      'sizes': ['S', 'M', 'L', 'XL'],
      'stock': 16,
      'isFeatured': true,
      'rating': 4.8,
    },
    {
      'id': 'women_dress_013',
      'name': 'Floral Chiffon Women Top',
      'mainCategory': 'Women',
      'category': 'Women Dress',
      'price': 4500,
      'oldPrice': 5400,
      'description':
          'Soft floral chiffon women top styled for premium casual outfits.',
      'imageUrl': '',
      'images': [],
      'assetPath':
          'assets/products/women_dress/floral_chiffon_women_top_013.jpg',
      'sizes': ['S', 'M', 'L', 'XL'],
      'stock': 20,
      'isFeatured': false,
      'rating': 4.5,
    },
    {
      'id': 'women_dress_014',
      'name': 'Royal Blue Anarkali Women Dress',
      'mainCategory': 'Women',
      'category': 'Women Dress',
      'price': 7900,
      'oldPrice': 9480,
      'description':
          'Royal blue anarkali dress with elegant festive detailing.',
      'imageUrl': '',
      'images': [],
      'assetPath':
          'assets/products/women_dress/royal_blue_anarkali_women_dress_014.jpg',
      'sizes': ['S', 'M', 'L', 'XL'],
      'stock': 14,
      'isFeatured': true,
      'rating': 4.8,
    },
    {
      'id': 'women_dress_015',
      'name': 'Navy Embroidered Women Anarkali',
      'mainCategory': 'Women',
      'category': 'Women Dress',
      'price': 8200,
      'oldPrice': 9840,
      'description':
          'Navy embroidered anarkali dress with a premium flowing finish.',
      'imageUrl': '',
      'images': [],
      'assetPath':
          'assets/products/women_dress/navy_embroidered_women_anarkali_015.jpg',
      'sizes': ['S', 'M', 'L', 'XL'],
      'stock': 13,
      'isFeatured': true,
      'rating': 4.9,
    },
    {
      'id': 'women_dress_016',
      'name': 'Blue Lace Dupatta Women Dress',
      'mainCategory': 'Women',
      'category': 'Women Dress',
      'price': 7600,
      'oldPrice': 9120,
      'description':
          'Blue lace dupatta women dress with refined festive embroidery.',
      'imageUrl': '',
      'images': [],
      'assetPath':
          'assets/products/women_dress/blue_lace_dupatta_women_dress_016.jpg',
      'sizes': ['S', 'M', 'L', 'XL'],
      'stock': 15,
      'isFeatured': false,
      'rating': 4.7,
    },
    {
      'id': 'kids_wear_011',
      'name': 'Teal Floral Kids Dress',
      'mainCategory': 'Kids',
      'category': 'Kids Wear',
      'price': 3600,
      'oldPrice': 4320,
      'description':
          'Teal floral kids dress with a festive layered skirt and bright trim.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/kids_wear/teal_floral_kids_dress_011.jpg',
      'sizes': ['2Y', '4Y', '6Y', '8Y', '10Y'],
      'stock': 19,
      'isFeatured': true,
      'rating': 4.6,
    },
    {
      'id': 'kids_wear_012',
      'name': 'Blue Casual Boys Outfit',
      'mainCategory': 'Kids',
      'category': 'Kids Wear',
      'price': 3200,
      'oldPrice': 3840,
      'description':
          'Blue casual boys outfit with a comfortable shirt and jogger style.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/kids_wear/blue_casual_boys_outfit_012.jpg',
      'sizes': ['2Y', '4Y', '6Y', '8Y', '10Y'],
      'stock': 21,
      'isFeatured': false,
      'rating': 4.5,
    },
    {
      'id': 'kids_wear_013',
      'name': 'Floral Boys Shirt Outfit',
      'mainCategory': 'Kids',
      'category': 'Kids Wear',
      'price': 2900,
      'oldPrice': 3480,
      'description':
          'Smart floral boys shirt outfit for casual and party wear.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/kids_wear/floral_boys_shirt_outfit_013.jpg',
      'sizes': ['2Y', '4Y', '6Y', '8Y', '10Y'],
      'stock': 22,
      'isFeatured': false,
      'rating': 4.4,
    },
    {
      'id': 'kids_wear_014',
      'name': 'Green Silk Kids Lehenga',
      'mainCategory': 'Kids',
      'category': 'Kids Wear',
      'price': 4400,
      'oldPrice': 5280,
      'description':
          'Green silk kids lehenga with bright pink festive detailing.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/kids_wear/green_silk_kids_lehenga_014.jpg',
      'sizes': ['2Y', '4Y', '6Y', '8Y', '10Y'],
      'stock': 15,
      'isFeatured': true,
      'rating': 4.7,
    },
    {
      'id': 'kids_wear_015',
      'name': 'Black Net Kids Lehenga',
      'mainCategory': 'Kids',
      'category': 'Kids Wear',
      'price': 4800,
      'oldPrice': 5760,
      'description':
          'Black net kids lehenga with gold embroidery for special occasions.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/kids_wear/black_net_kids_lehenga_015.jpg',
      'sizes': ['2Y', '4Y', '6Y', '8Y', '10Y'],
      'stock': 12,
      'isFeatured': true,
      'rating': 4.8,
    },
    {
      'id': 'kids_wear_016',
      'name': 'Red Checked Kids Dress',
      'mainCategory': 'Kids',
      'category': 'Kids Wear',
      'price': 3400,
      'oldPrice': 4080,
      'description': 'Red checked kids dress with a playful modern silhouette.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/kids_wear/red_checked_kids_dress_016.jpg',
      'sizes': ['2Y', '4Y', '6Y', '8Y', '10Y'],
      'stock': 17,
      'isFeatured': false,
      'rating': 4.5,
    },
    {
      'id': 'kids_wear_017',
      'name': 'Burgundy Kids Kurta Set',
      'mainCategory': 'Kids',
      'category': 'Kids Wear',
      'price': 3900,
      'oldPrice': 4680,
      'description':
          'Burgundy kids kurta set with traditional festive styling.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/kids_wear/burgundy_kids_kurta_set_017.jpg',
      'sizes': ['2Y', '4Y', '6Y', '8Y', '10Y'],
      'stock': 16,
      'isFeatured': false,
      'rating': 4.6,
    },
    {
      'id': 'kids_wear_018',
      'name': 'Cream Kids Sherwani Set',
      'mainCategory': 'Kids',
      'category': 'Kids Wear',
      'price': 4600,
      'oldPrice': 5520,
      'description':
          'Cream kids sherwani set with a refined formal ethnic look.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/kids_wear/cream_kids_sherwani_set_018.jpg',
      'sizes': ['2Y', '4Y', '6Y', '8Y', '10Y'],
      'stock': 14,
      'isFeatured': true,
      'rating': 4.7,
    },
    {
      'id': 'shoes_016',
      'name': 'Pink Velcro Kids Sneakers',
      'mainCategory': 'Kids',
      'category': 'Shoes',
      'price': 6400,
      'oldPrice': 7680,
      'description': 'Pink velcro kids sneakers with soft sporty cushioning.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/shoes/pink_velcro_kids_sneakers_016.jpg',
      'sizes': ['39', '40', '41', '42', '43', '44'],
      'stock': 18,
      'isFeatured': true,
      'rating': 4.6,
    },
    {
      'id': 'shoes_017',
      'name': 'Pink Leopard Kids Sneakers',
      'mainCategory': 'Kids',
      'category': 'Shoes',
      'price': 6700,
      'oldPrice': 8040,
      'description':
          'Pink leopard kids sneakers with a bold chunky sole design.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/shoes/pink_leopard_kids_sneakers_017.jpg',
      'sizes': ['39', '40', '41', '42', '43', '44'],
      'stock': 17,
      'isFeatured': true,
      'rating': 4.7,
    },
    {
      'id': 'shoes_018',
      'name': 'LED Light Kids Sneakers',
      'mainCategory': 'Kids',
      'category': 'Shoes',
      'price': 8900,
      'oldPrice': 10680,
      'description':
          'LED light kids sneakers with colorful sporty statement details.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/shoes/led_light_kids_sneakers_018.jpg',
      'sizes': ['39', '40', '41', '42', '43', '44'],
      'stock': 13,
      'isFeatured': true,
      'rating': 4.8,
    },
    {
      'id': 'shoes_019',
      'name': 'Pink Sport Kids Shoes',
      'mainCategory': 'Kids',
      'category': 'Shoes',
      'price': 5900,
      'oldPrice': 7080,
      'description':
          'Pink sport kids shoes with breathable knit texture and cushioned sole.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/shoes/pink_sport_kids_shoes_019.jpg',
      'sizes': ['39', '40', '41', '42', '43', '44'],
      'stock': 19,
      'isFeatured': false,
      'rating': 4.5,
    },
    {
      'id': 'cosmetic_001',
      'name': 'Flamingo Body Hair Removal Cream',
      'mainCategory': 'Women',
      'category': ProductCategories.cosmetic,
      'price': 2400,
      'oldPrice': 2880,
      'description':
          'Gentle Flamingo body hair removal cream for a polished self-care routine.',
      'imageUrl': '',
      'images': [],
      'assetPath':
          'assets/products/accessories/flamingo_body_hair_removal_cream_006.jpg',
      'sizes': ['One Size'],
      'stock': 24,
      'isFeatured': false,
      'rating': 4.3,
    },
    {
      'id': 'cosmetic_002',
      'name': 'Chest Massage Cream',
      'mainCategory': 'Women',
      'category': ProductCategories.cosmetic,
      'price': 2800,
      'oldPrice': 3360,
      'description':
          'Chest massage cream for women with a soft moisturizing formula.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/accessories/chest_massage_cream_007.jpg',
      'sizes': ['One Size'],
      'stock': 20,
      'isFeatured': false,
      'rating': 4.2,
    },
    {
      'id': 'cosmetic_003',
      'name': 'Pink Chest Massage Cream',
      'mainCategory': 'Women',
      'category': ProductCategories.cosmetic,
      'price': 3000,
      'oldPrice': 3600,
      'description':
          'Pink chest massage cream with a compact beauty-care jar and box.',
      'imageUrl': '',
      'images': [],
      'assetPath':
          'assets/products/accessories/pink_chest_massage_cream_008.jpg',
      'sizes': ['One Size'],
      'stock': 18,
      'isFeatured': false,
      'rating': 4.3,
    },
    {
      'id': 'cosmetic_004',
      'name': 'Meglow Skincare Combo',
      'mainCategory': 'Women',
      'category': ProductCategories.cosmetic,
      'price': 5200,
      'oldPrice': 6240,
      'description':
          'Meglow skincare combo with face wash, brightening cream, and body lotion.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/accessories/meglow_skincare_combo_009.jpg',
      'sizes': ['One Size'],
      'stock': 14,
      'isFeatured': true,
      'rating': 4.5,
    },
    {
      'id': 'cosmetic_005',
      'name': 'Fair Lovely Ayurvedic Cream',
      'mainCategory': 'Women',
      'category': ProductCategories.cosmetic,
      'price': 1900,
      'oldPrice': 2280,
      'description':
          'Fair Lovely Ayurvedic cream for a simple daily beauty-care routine.',
      'imageUrl': '',
      'images': [],
      'assetPath':
          'assets/products/accessories/fair_lovely_ayurvedic_cream_010.jpg',
      'sizes': ['One Size'],
      'stock': 26,
      'isFeatured': false,
      'rating': 4.2,
    },
    {
      'id': 'cosmetic_006',
      'name': 'White Tone Face Cream',
      'mainCategory': 'Women',
      'category': ProductCategories.cosmetic,
      'price': 2100,
      'oldPrice': 2520,
      'description':
          'White Tone face cream in a compact beauty-care tube and box pack.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/accessories/white_tone_face_cream_011.jpg',
      'sizes': ['One Size'],
      'stock': 25,
      'isFeatured': false,
      'rating': 4.2,
    },
    {
      'id': 'accessory_012',
      'name': 'Rimless Square Sunglasses',
      'mainCategory': 'Women',
      'category': 'Accessories',
      'price': 4200,
      'oldPrice': 5040,
      'description':
          'Rimless square sunglasses with sleek gold-tone arms and dark lenses.',
      'imageUrl': '',
      'images': [],
      'assetPath':
          'assets/products/accessories/rimless_square_sunglasses_012.jpg',
      'sizes': ['One Size'],
      'stock': 16,
      'isFeatured': true,
      'rating': 4.6,
    },
    {
      'id': 'accessory_013',
      'name': 'Black Square Sunglasses',
      'mainCategory': 'Women',
      'category': 'Accessories',
      'price': 3900,
      'oldPrice': 4680,
      'description':
          'Black square sunglasses with slim gold arms for everyday styling.',
      'imageUrl': '',
      'images': [],
      'assetPath':
          'assets/products/accessories/black_square_sunglasses_013.jpg',
      'sizes': ['One Size'],
      'stock': 18,
      'isFeatured': false,
      'rating': 4.5,
    },
    {
      'id': 'accessory_014',
      'name': 'Classic Aviator Sunglasses',
      'mainCategory': 'Women',
      'category': 'Accessories',
      'price': 4600,
      'oldPrice': 5520,
      'description':
          'Classic aviator sunglasses with a premium dark lens finish.',
      'imageUrl': '',
      'images': [],
      'assetPath':
          'assets/products/accessories/classic_aviator_sunglasses_014.jpg',
      'sizes': ['One Size'],
      'stock': 15,
      'isFeatured': false,
      'rating': 4.5,
    },
    {
      'id': 'accessory_015',
      'name': 'Green Aviator Sunglasses',
      'mainCategory': 'Women',
      'category': 'Accessories',
      'price': 4400,
      'oldPrice': 5280,
      'description':
          'Green aviator sunglasses with slim metal styling and tinted lenses.',
      'imageUrl': '',
      'images': [],
      'assetPath':
          'assets/products/accessories/green_aviator_sunglasses_015.jpg',
      'sizes': ['One Size'],
      'stock': 17,
      'isFeatured': false,
      'rating': 4.4,
    },
    {
      'id': 'accessory_016',
      'name': 'Resist Green Aviator Sunglasses',
      'mainCategory': 'Women',
      'category': 'Accessories',
      'price': 5200,
      'oldPrice': 6240,
      'description':
          'Resist green aviator sunglasses with a premium eyewear display case.',
      'imageUrl': '',
      'images': [],
      'assetPath':
          'assets/products/accessories/resist_green_aviator_sunglasses_016.jpg',
      'sizes': ['One Size'],
      'stock': 13,
      'isFeatured': true,
      'rating': 4.7,
    },
    {
      'id': 'accessory_017',
      'name': 'Brown Round Sunglasses',
      'mainCategory': 'Women',
      'category': 'Accessories',
      'price': 3500,
      'oldPrice': 4200,
      'description':
          'Brown round sunglasses with a soft fashion-forward lens shape.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/accessories/brown_round_sunglasses_017.jpg',
      'sizes': ['One Size'],
      'stock': 21,
      'isFeatured': false,
      'rating': 4.3,
    },
    {
      'id': 'accessory_018',
      'name': 'Brown Polarized Aviator Sunglasses',
      'mainCategory': 'Women',
      'category': 'Accessories',
      'price': 5700,
      'oldPrice': 6840,
      'description':
          'Brown polarized aviator sunglasses with a warm gold frame.',
      'imageUrl': '',
      'images': [],
      'assetPath':
          'assets/products/accessories/brown_polarized_aviator_sunglasses_018.jpg',
      'sizes': ['One Size'],
      'stock': 12,
      'isFeatured': true,
      'rating': 4.8,
    },
    {
      'id': 'accessory_019',
      'name': 'Beach Pilot Sunglasses',
      'mainCategory': 'Women',
      'category': 'Accessories',
      'price': 4800,
      'oldPrice': 5760,
      'description':
          'Beach pilot sunglasses with warm tinted lenses for sunny styling.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/accessories/beach_pilot_sunglasses_019.jpg',
      'sizes': ['One Size'],
      'stock': 15,
      'isFeatured': false,
      'rating': 4.5,
    },
  ];

  static const List<Map<String, Object?>> _newBagProducts = [
    {
      'id': 'bag_001',
      'name': 'Navy Signature Handbag Set',
      'mainCategory': 'Women',
      'category': 'Bags',
      'price': 7800,
      'oldPrice': 9500,
      'description':
          'Premium navy handbag set with matching pouch pieces and polished gold-tone details.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/bags/navy_signature_handbag_set_001.jpg',
      'sizes': ['One Size'],
      'stock': 14,
      'isFeatured': true,
      'rating': 4.8,
      'imageFit': 'cover',
      'imageAlignment': 'center',
    },
    {
      'id': 'bag_002',
      'name': 'Classic Black Handbag Set',
      'mainCategory': 'Women',
      'category': 'Bags',
      'price': 6200,
      'oldPrice': 7600,
      'description':
          'Classic black handbag set with coordinated purse pieces for smart everyday styling.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/bags/classic_black_handbag_set_002.jpg',
      'sizes': ['One Size'],
      'stock': 18,
      'isFeatured': true,
      'rating': 4.7,
      'imageFit': 'cover',
      'imageAlignment': 'center',
    },
    {
      'id': 'bag_003',
      'name': 'Black Structured Handbag',
      'mainCategory': 'Women',
      'category': 'Bags',
      'price': 5400,
      'oldPrice': 6500,
      'description':
          'Structured black handbag with a neat shoulder strap and compact formal silhouette.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/bags/black_structured_handbag_003.jpg',
      'sizes': ['One Size'],
      'stock': 16,
      'isFeatured': false,
      'rating': 4.5,
      'imageFit': 'cover',
      'imageAlignment': 'center',
    },
    {
      'id': 'bag_004',
      'name': 'Black Butterfly Charm Handbag',
      'mainCategory': 'Women',
      'category': 'Bags',
      'price': 6900,
      'oldPrice': 8200,
      'description':
          'Elegant black handbag with butterfly charm detail and a detachable shoulder strap.',
      'imageUrl': '',
      'images': [],
      'assetPath':
          'assets/products/bags/black_butterfly_charm_handbag_004.jpg',
      'sizes': ['One Size'],
      'stock': 15,
      'isFeatured': true,
      'rating': 4.8,
      'imageFit': 'cover',
      'imageAlignment': 'center',
    },
    {
      'id': 'bag_005',
      'name': 'Pink Elegant Handbag',
      'mainCategory': 'Women',
      'category': 'Bags',
      'price': 5200,
      'oldPrice': 6400,
      'description':
          'Stylish pink handbag with soft scalloped edges and a charming pom-pom accent.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/bags/pink_elegant_handbag_005.jpg',
      'sizes': ['One Size'],
      'stock': 20,
      'isFeatured': true,
      'rating': 4.7,
      'imageFit': 'cover',
      'imageAlignment': 'center',
    },
    {
      'id': 'bag_006',
      'name': 'Colorful Woven Tote Bag',
      'mainCategory': 'Women',
      'category': 'Bags',
      'price': 8600,
      'oldPrice': 10500,
      'description':
          'Vibrant woven tote bag with colorful geometric texture and leather-style handles.',
      'imageUrl': '',
      'images': [],
      'assetPath': 'assets/products/bags/colorful_woven_tote_bag_006.jpg',
      'sizes': ['One Size'],
      'stock': 12,
      'isFeatured': false,
      'rating': 4.6,
      'imageFit': 'cover',
      'imageAlignment': 'center',
    },
  ];

  static const Map<String, _ImageDisplayOverride> _imageDisplayOverrides = {
    'women_dress_011': _ImageDisplayOverride('contain', 'center'),
    'women_dress_012': _ImageDisplayOverride('contain', 'center'),
    'women_dress_014': _ImageDisplayOverride('contain', 'center'),
    'women_dress_015': _ImageDisplayOverride('contain', 'center'),
    'women_dress_016': _ImageDisplayOverride('contain', 'center'),
    'kids_wear_011': _ImageDisplayOverride('contain', 'center'),
    'kids_wear_012': _ImageDisplayOverride('contain', 'center'),
    'kids_wear_013': _ImageDisplayOverride('contain', 'center'),
    'kids_wear_014': _ImageDisplayOverride('contain', 'center'),
    'kids_wear_015': _ImageDisplayOverride('contain', 'center'),
    'kids_wear_016': _ImageDisplayOverride('contain', 'center'),
    'kids_wear_017': _ImageDisplayOverride('contain', 'center'),
    'kids_wear_018': _ImageDisplayOverride('contain', 'center'),
    'shoes_016': _ImageDisplayOverride('cover', 'center'),
    'shoes_017': _ImageDisplayOverride('cover', 'center'),
    'shoes_018': _ImageDisplayOverride('contain', 'center'),
    'shoes_019': _ImageDisplayOverride('cover', 'center'),
    'cosmetic_001': _ImageDisplayOverride('contain', 'center'),
    'cosmetic_002': _ImageDisplayOverride('cover', 'center'),
    'cosmetic_003': _ImageDisplayOverride('contain', 'center'),
    'cosmetic_004': _ImageDisplayOverride('contain', 'center'),
    'cosmetic_005': _ImageDisplayOverride('contain', 'center'),
    'cosmetic_006': _ImageDisplayOverride('contain', 'center'),
    'accessory_012': _ImageDisplayOverride('contain', 'center'),
    'accessory_013': _ImageDisplayOverride('cover', 'center'),
    'accessory_014': _ImageDisplayOverride('contain', 'center'),
    'accessory_015': _ImageDisplayOverride('cover', 'center'),
    'accessory_016': _ImageDisplayOverride('contain', 'center'),
    'accessory_017': _ImageDisplayOverride('cover', 'center'),
    'accessory_018': _ImageDisplayOverride('cover', 'center'),
    'accessory_019': _ImageDisplayOverride('cover', 'center'),
  };
}

class _ImageDisplayOverride {
  const _ImageDisplayOverride(this.fit, this.alignment);

  final String fit;
  final String alignment;
}

class _ProductClassification {
  const _ProductClassification(this.mainCategory, this.category);

  final String mainCategory;
  final String category;
}
