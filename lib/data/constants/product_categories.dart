import 'package:flutter/material.dart';

import '../models/category_model.dart';

class ProductCategories {
  static const womenDress = 'Women Dress';
  static const menShirt = 'Men Shirt';
  static const bags = 'Bags';
  static const shoes = 'Shoes';
  static const accessories = 'Accessories';
  static const cosmetic = 'Cosmetic';

  static const allowed = <String>[
    womenDress,
    menShirt,
    bags,
    shoes,
    accessories,
    cosmetic,
  ];

  static const filters = <CategoryModel>[
    CategoryModel(id: 'all', title: 'All', icon: Icons.apps_rounded),
    CategoryModel(
      id: womenDress,
      title: womenDress,
      icon: Icons.checkroom_rounded,
    ),
    CategoryModel(id: menShirt, title: menShirt, icon: Icons.style_rounded),
    CategoryModel(id: bags, title: bags, icon: Icons.shopping_bag_outlined),
    CategoryModel(id: shoes, title: shoes, icon: Icons.shopping_bag_rounded),
    CategoryModel(id: accessories, title: accessories, icon: Icons.watch_outlined),
    CategoryModel(id: cosmetic, title: cosmetic, icon: Icons.spa_rounded),
  ];

  static bool isAllowed(String category) => allowed.contains(category.trim());

  static String mainCategoryFor(String category) {
    return switch (category.trim()) {
      menShirt => 'Men',
      _ => 'Women',
    };
  }

  static List<String> sizesFor(String category) {
    return switch (category.trim()) {
      womenDress => const ['S', 'M', 'L', 'XL'],
      menShirt => const ['S', 'M', 'L', 'XL', 'XXL'],
      shoes => const ['39', '40', '41', '42', '43', '44'],
      bags || accessories || cosmetic => const ['One Size'],
      _ => const ['One Size'],
    };
  }
}
