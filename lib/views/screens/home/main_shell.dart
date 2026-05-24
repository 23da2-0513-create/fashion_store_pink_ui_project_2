import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../cart/cart_screen.dart';
import '../product/product_listing_screen.dart';
import '../profile/profile_screen.dart';
import 'home_screen.dart';

class MainShell extends StatefulWidget {
  static const routeName = '/main';
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  final _screens = const [
    HomeScreen(),
    ProductListingScreen(fromShell: true),
    CartScreen(),
    ProfileScreen(fromShell: true)
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        body: _screens[_index],
        bottomNavigationBar: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: Colors.white,
            indicatorColor: AppColors.primary.withValues(alpha: 0.12),
            labelTextStyle: WidgetStateProperty.resolveWith(
              (states) => TextStyle(
                color: states.contains(WidgetState.selected)
                    ? AppColors.primary
                    : AppColors.text,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
            iconTheme: WidgetStateProperty.resolveWith(
              (states) => IconThemeData(
                color: states.contains(WidgetState.selected)
                    ? AppColors.primary
                    : AppColors.text,
                size: 28,
              ),
            ),
          ),
          child: NavigationBar(
            height: 74,
            selectedIndex: _index,
            onDestinationSelected: (v) => setState(() => _index = v),
            destinations: const [
              NavigationDestination(
                  icon: Tooltip(message: 'Open menu', child: Icon(Icons.home_filled)), label: 'Home'),
              NavigationDestination(
                  icon: Tooltip(message: 'Search products', child: Icon(Icons.grid_view_rounded)), label: 'Categories'),
              NavigationDestination(
                  icon: Tooltip(message: 'View cart', child: Icon(Icons.shopping_cart_rounded)), label: 'Cart'),
              NavigationDestination(icon: Tooltip(message: 'View profile', child: Icon(Icons.person)), label: 'Profile'),
            ],
          ),
        ),
      );
}
