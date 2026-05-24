import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/user_model.dart';
import '../../../services/user_service.dart';
import '../../../viewmodels/shop_viewmodel.dart';
import '../../widgets/home/banner_carousel.dart';
import '../../widgets/product/product_card.dart';
import '../cart/cart_screen.dart';
import '../product/product_listing_screen.dart';
import '../profile/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  _HomeSort _sort = _HomeSort.newest;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ShopViewModel>();
    final allHomeProducts = _sortedProducts(vm.homeProducts);
    final products = allHomeProducts.take(8).toList();
    final isSearching = vm.searchQuery.trim().isNotEmpty;

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, viewport) {
          final horizontalPadding = viewport.maxWidth < 600 ? 16.0 : 26.0;

          return SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    14,
                    horizontalPadding,
                    28,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _HomeHeader(),
                      const SizedBox(height: 14),
                      _SearchBar(
                        controller: _searchController,
                        onChanged: vm.setSearchQuery,
                        onClear: () {
                          _searchController.clear();
                          vm.setSearchQuery('');
                        },
                        onSortSelected: (sort) {
                          setState(() => _sort = sort);
                        },
                        sort: _sort,
                      ),
                      const SizedBox(height: 14),
                      _CategoryTabs(
                        selectedMainCategory: vm.selectedMainCategory,
                        onSelect: vm.selectMainCategory,
                      ),
                      const SizedBox(height: 18),
                      const BannerCarousel(),
                      const SizedBox(height: 22),
                      _FeaturedSectionHeader(
                        isSearching: isSearching,
                        count: allHomeProducts.length,
                        onSeeAll: () => Navigator.pushNamed(
                          context,
                          ProductListingScreen.routeName,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (vm.isLoadingFeaturedProducts)
                        const _FeaturedLoadingGrid()
                      else if (vm.featuredProductsError != null)
                        _EmptyProductsState(
                          title: 'Unable to load featured products',
                          message:
                              'Unable to load featured products: ${vm.featuredProductsError}',
                        )
                      else if (products.isEmpty)
                        _EmptyProductsState(
                          title: isSearching
                              ? 'No products found'
                              : 'No featured products available',
                          message: isSearching
                              ? 'Try a different product name or category.'
                              : 'Try another category or add featured items.',
                        )
                      else
                        _ResponsiveProductGrid(products: products),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<ProductModel> _sortedProducts(List<ProductModel> products) {
    final sorted = List<ProductModel>.from(products);
    switch (_sort) {
      case _HomeSort.priceLow:
        sorted.sort((a, b) => a.price.compareTo(b.price));
        break;
      case _HomeSort.priceHigh:
        sorted.sort((a, b) => b.price.compareTo(a.price));
        break;
      case _HomeSort.newest:
        break;
    }
    return sorted;
  }
}

enum _HomeSort { newest, priceLow, priceHigh }

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.65)),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.07),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            _HeaderIconButton(
              tooltip: 'Open menu',
              icon: Icons.notifications_none_rounded,
              onPressed: () {},
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isMobile = constraints.maxWidth < 360;
                  final titleSize = isMobile ? 32.0 : 40.0;
                  final underlineWidth = isMobile ? 64.0 : 92.0;

                  return Column(
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Fashion Store',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: GoogleFonts.greatVibes(
                            color: AppColors.primary,
                            fontSize: titleSize,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.8,
                            shadows: const [
                              Shadow(
                                color: Color(0x33E91E63),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        width: underlineWidth,
                        height: 3,
                        margin: const EdgeInsets.only(top: 1),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            _HeaderIconButton(
              tooltip: 'View cart',
              icon: Icons.shopping_bag_outlined,
              badgeCount: context.watch<ShopViewModel>().cartItems.length,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CartScreen()),
              ),
            ),
            const SizedBox(width: 4),
            _HeaderProfileButton(
              onPressed: () => Navigator.pushNamed(
                context,
                ProfileScreen.routeName,
              ),
            ),
          ],
        ),
      );
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.badgeCount = 0,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final int badgeCount;

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        children: [
          SizedBox(
            width: 42,
            height: 42,
            child: IconButton(
              tooltip: tooltip,
              onPressed: onPressed,
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFFFFF7FB),
                foregroundColor: AppColors.primaryDark,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                  side: const BorderSide(color: AppColors.border),
                ),
              ),
              icon: Icon(icon, size: 22),
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              right: -2,
              top: -4,
              child: Container(
                height: 18,
                constraints: const BoxConstraints(minWidth: 18),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Text(
                  badgeCount > 9 ? '9+' : '$badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
        ],
      );
}

class _HeaderProfileButton extends StatelessWidget {
  const _HeaderProfileButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    if (FirebaseAuth.instance.currentUser == null) {
      return _ProfileIconButton(onPressed: onPressed);
    }
    return StreamBuilder<UserModel>(
        stream: UserService().streamCurrentUserProfile(),
        builder: (context, snapshot) {
          final imageUrl = snapshot.data?.profileImageUrl ?? '';
          return _ProfileIconButton(
            onPressed: onPressed,
            imageUrl: imageUrl,
            updatedAt: snapshot.data?.updatedAt,
          );
        },
      );
  }
}

class _ProfileIconButton extends StatelessWidget {
  const _ProfileIconButton({
    required this.onPressed,
    this.imageUrl = '',
    this.updatedAt,
  });

  final VoidCallback onPressed;
  final String imageUrl;
  final Timestamp? updatedAt;

  @override
  Widget build(BuildContext context) {
    final displayImageUrl = _versionedImageUrl(imageUrl, updatedAt);

    return SizedBox(
      width: 42,
      height: 42,
      child: IconButton(
        tooltip: 'View profile',
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: const Color(0xFFFFF7FB),
          foregroundColor: AppColors.primaryDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
            side: const BorderSide(color: AppColors.border),
          ),
        ),
        icon: displayImageUrl.isNotEmpty
            ? ClipOval(
                child: CircleAvatar(
                  key: ValueKey(displayImageUrl),
                  radius: 13,
                  backgroundColor: const Color(0xFFFFEEF6),
                  backgroundImage: NetworkImage(displayImageUrl),
                  onBackgroundImageError: (_, __) {
                    debugPrint('Home profile image failed to load.');
                  },
                  child: const SizedBox.shrink(),
                ),
              )
            : const Icon(Icons.person_outline_rounded, size: 23),
      ),
    );
  }

  String _versionedImageUrl(String url, Timestamp? timestamp) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return '';
    final version = timestamp?.millisecondsSinceEpoch;
    if (version == null) return trimmed;
    final separator = trimmed.contains('?') ? '&' : '?';
    return '$trimmed${separator}v=$version';
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
    required this.onSortSelected,
    required this.sort,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final ValueChanged<_HomeSort> onSortSelected;
  final _HomeSort sort;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF2C9DC)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 10),
          const Tooltip(
            message: 'Search products',
            child: Icon(Icons.search_rounded, color: AppColors.primaryDark),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              textAlignVertical: TextAlignVertical.center,
              decoration: InputDecoration(
                hintText: 'Search products...',
                hintStyle:
                    TextStyle(color: AppColors.muted.withValues(alpha: 0.82)),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              if (value.text.isEmpty) return const SizedBox(width: 4);
              return IconButton(
                tooltip: 'Clear search',
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded, size: 20),
              );
            },
          ),
          PopupMenuButton<_HomeSort>(
            tooltip: 'Sort products',
            initialValue: sort,
            onSelected: onSortSelected,
            icon: const Icon(Icons.tune_rounded, size: 22),
            itemBuilder: (context) => const [
              PopupMenuItem(value: _HomeSort.newest, child: Text('Newest')),
              PopupMenuItem(
                value: _HomeSort.priceLow,
                child: Text('Price: Low to High'),
              ),
              PopupMenuItem(
                value: _HomeSort.priceHigh,
                child: Text('Price: High to Low'),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

class _CategoryTabs extends StatelessWidget {
  const _CategoryTabs({
    required this.selectedMainCategory,
    required this.onSelect,
  });

  final String selectedMainCategory;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    const tabs = ['All', 'Women', 'Men', 'Kids'];
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white),
      ),
      child: Row(
        children: tabs
            .map(
              (tab) => Expanded(
                child: _HeaderTab(
                  label: tab,
                  selected: selectedMainCategory == tab,
                  onTap: () => onSelect(tab),
                  tooltip: _tooltipForTab(tab),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  String _tooltipForTab(String tab) {
    return switch (tab) {
      'Women' => 'View women products',
      'Men' => 'View men products',
      'Kids' => 'View kids products',
      _ => 'View all products',
    };
  }
}

class _FeaturedSectionHeader extends StatelessWidget {
  const _FeaturedSectionHeader({
    required this.onSeeAll,
    required this.isSearching,
    required this.count,
  });

  final VoidCallback onSeeAll;
  final bool isSearching;
  final int count;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isSearching ? 'Search Results' : 'Featured Products',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                      ),
                ),
              ),
              TextButton(
                onPressed: onSeeAll,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryDark,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                child: const Text(
                  'See All',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          if (isSearching)
            Text(
              '$count products found',
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      );
}

class _ResponsiveProductGrid extends StatelessWidget {
  const _ResponsiveProductGrid({required this.products});

  final List<ProductModel> products;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final crossAxisCount = width < 900 ? 2 : 4;
          final childAspectRatio = width < 900 ? 0.68 : 0.78;
          return GridView.builder(
            itemCount: products.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 10,
              mainAxisSpacing: 12,
              childAspectRatio: childAspectRatio,
            ),
            itemBuilder: (_, i) => ProductCard(product: products[i]),
          );
        },
      );
}

class _FeaturedLoadingGrid extends StatelessWidget {
  const _FeaturedLoadingGrid();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final crossAxisCount = width < 900 ? 2 : 4;
          final childAspectRatio = width < 900 ? 0.68 : 0.78;
          return GridView.builder(
            itemCount: crossAxisCount * 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 10,
              mainAxisSpacing: 12,
              childAspectRatio: childAspectRatio,
            ),
            itemBuilder: (_, __) => const _LoadingProductCard(),
          );
        },
      );
}

class _LoadingProductCard extends StatelessWidget {
  const _LoadingProductCard();

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                height: 170,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7FA),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(child: CircularProgressIndicator()),
                ),
              ),
              Container(
                height: 12,
                margin: const EdgeInsets.fromLTRB(0, 10, 34, 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              Container(
                height: 12,
                margin: const EdgeInsets.fromLTRB(12, 0, 72, 12),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ],
          ),
        ),
      );
}

class _EmptyProductsState extends StatelessWidget {
  const _EmptyProductsState({
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.06),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFFFEEF7),
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      );
}

class _HeaderTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String tooltip;

  const _HeaderTab({
    required this.label,
    required this.onTap,
    required this.tooltip,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.10),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : const [],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                      color: selected ? AppColors.primaryDark : AppColors.text,
                    ),
              ),
              const SizedBox(height: 5),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: selected ? 34 : 0,
                height: 3,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF2539),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        ),
        ),
      );
}
