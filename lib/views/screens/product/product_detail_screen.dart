import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/models/cart_item_model.dart';
import '../../../data/models/product_model.dart';
import '../../../viewmodels/shop_viewmodel.dart';
import '../../widgets/product/product_image.dart';
import '../checkout/checkout_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  static const routeName = '/product-detail';

  const ProductDetailScreen({super.key});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final PageController _pageController = PageController();
  int _currentImage = 0;
  int _quantity = 1;
  String? _selectedSize;
  bool _isDescriptionExpanded = false;
  bool _isAddingToCart = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is! ProductModel) {
      return const Scaffold(
        body: Center(child: Text('Product details unavailable')),
      );
    }

    final product = args;
    final vm = context.watch<ShopViewModel>();
    final gallery = _galleryFor(product);
    final stockNote = product.stockNote.toLowerCase();
    final isInStock = product.stock > 0 || !stockNote.contains('out of stock');
    final maxQuantity = product.stock > 0 ? product.stock : 99;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8FB),
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Go back',
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Product Details'),
        actions: [
          IconButton(
            tooltip: 'Wishlist',
            onPressed: () => vm.toggleWishlist(product.id),
            icon: Icon(
              vm.isWishlisted(product.id)
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: AppColors.primaryDark,
            ),
          ),
          IconButton(
            tooltip: 'Share',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Share coming soon')),
              );
            },
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _ProductImageSection(
                    gallery: gallery,
                    currentImage: _currentImage,
                    pageController: _pageController,
                    product: product,
                    onPageChanged: (index) =>
                        setState(() => _currentImage = index),
                    onThumbnailTap: (index) {
                      setState(() => _currentImage = index);
                      _pageController.animateToPage(
                        index,
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  _ProductInfoCard(
                    product: product,
                    isInStock: isInStock,
                    descriptionExpanded: _isDescriptionExpanded,
                    onToggleDescription: () => setState(
                      () => _isDescriptionExpanded = !_isDescriptionExpanded,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _SizeSection(
                    sizes: product.sizes.isNotEmpty
                        ? product.sizes
                        : const ['S', 'M', 'L', 'XL'],
                    selectedSize: _selectedSize,
                    isEnabled: isInStock,
                    onSelected: (size) => setState(() => _selectedSize = size),
                  ),
                  const SizedBox(height: 14),
                  _QuantitySection(
                    quantity: _quantity,
                    maxQuantity: maxQuantity,
                    isEnabled: isInStock,
                    onChanged: (quantity) => setState(() => _quantity = quantity),
                  ),
                  const SizedBox(height: 14),
                  const _DeliveryInfoSection(),
                  const SizedBox(height: 96),
                ]),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: _BottomActionBar(
          isAdding: _isAddingToCart,
          isInStock: isInStock,
          onAddToCart: () => _handleAddToCart(
            context: context,
            viewModel: vm,
            product: product,
            goToCheckout: false,
          ),
          onBuyNow: () => _handleAddToCart(
            context: context,
            viewModel: vm,
            product: product,
            goToCheckout: true,
          ),
        ),
      ),
    );
  }

  List<String> _galleryFor(ProductModel product) {
    final images = <String>[
      ...product.gallery,
      if (product.image.isNotEmpty) product.image,
      if (product.assetPath.isNotEmpty) product.assetPath,
    ];
    final seen = <String>{};
    return images
        .map((image) => image.trim())
        .where((image) => image.isNotEmpty && seen.add(image))
        .toList();
  }

  Future<void> _handleAddToCart({
    required BuildContext context,
    required ShopViewModel viewModel,
    required ProductModel product,
    required bool goToCheckout,
  }) async {
    if (_isAddingToCart) return;
    final stockNote = product.stockNote.toLowerCase();
    if (product.stock == 0 && stockNote.contains('out of stock')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This product is out of stock')),
      );
      return;
    }
    const requiresSize = true;
    if (requiresSize && (_selectedSize == null || _selectedSize!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a size')),
      );
      return;
    }

    setState(() => _isAddingToCart = true);
    try {
      for (var i = 0; i < _quantity; i++) {
        await viewModel.addToCart(product, size: _selectedSize);
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Added to cart successfully')),
      );

      if (goToCheckout) {
        viewModel.setCheckoutItems([
          CartItemModel(
            product: product,
            quantity: _quantity,
            size: _selectedSize,
            itemId: _cartItemId(product.id, _selectedSize),
          ),
        ]);
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CheckoutScreen()),
        );
      }
    } finally {
      if (mounted) setState(() => _isAddingToCart = false);
    }
  }

  String _cartItemId(String productId, String? size) {
    final normalizedSize = (size == null || size.isEmpty) ? 'default' : size;
    return '${productId}_$normalizedSize'
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
  }
}

class _ProductImageSection extends StatelessWidget {
  const _ProductImageSection({
    required this.gallery,
    required this.currentImage,
    required this.pageController,
    required this.product,
    required this.onPageChanged,
    required this.onThumbnailTap,
  });

  final List<String> gallery;
  final int currentImage;
  final PageController pageController;
  final ProductModel product;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onThumbnailTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final imageHeight = constraints.maxWidth < 500 ? 330.0 : 440.0;

        return Column(
          children: [
            Container(
              height: imageHeight,
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: gallery.isEmpty
                    ? ProductImage(
                        image: product.image,
                        assetPath: product.assetPath,
                        fit: BoxFit.contain,
                        category: product.category,
                        imageFit: 'contain',
                      )
                    : PageView.builder(
                        controller: pageController,
                        itemCount: gallery.length,
                        onPageChanged: onPageChanged,
                        itemBuilder: (context, index) {
                          return ProductImage(
                            image: gallery[index],
                            fit: BoxFit.contain,
                            category: product.category,
                            imageFit: 'contain',
                          );
                        },
                      ),
              ),
            ),
            if (gallery.length > 1) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 72,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: gallery.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final selected = index == currentImage;
                    return GestureDetector(
                      onTap: () => onThumbnailTap(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 72,
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                            width: selected ? 1.6 : 1,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: ProductImage(
                            image: gallery[index],
                            fit: BoxFit.contain,
                            category: product.category,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ProductInfoCard extends StatelessWidget {
  const _ProductInfoCard({
    required this.product,
    required this.isInStock,
    required this.descriptionExpanded,
    required this.onToggleDescription,
  });

  final ProductModel product;
  final bool isInStock;
  final bool descriptionExpanded;
  final VoidCallback onToggleDescription;

  @override
  Widget build(BuildContext context) {
    final hasOldPrice = product.oldPrice > product.price && product.oldPrice > 0;
    final discount = hasOldPrice
        ? (((product.oldPrice - product.price) / product.oldPrice) * 100).round()
        : 0;
    final description = product.description.trim().isNotEmpty
        ? product.description.trim()
        : 'No product description available.';

    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  product.name.trim().isEmpty ? 'Fashion Product' : product.name,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                      ),
                ),
              ),
              const SizedBox(width: 10),
              _StockChip(isInStock: isInStock),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            product.category.trim().isEmpty ? product.mainCategory : product.category,
            style: const TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Rs. ${product.price.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: AppColors.primaryDark,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (hasOldPrice) ...[
                const SizedBox(width: 10),
                Text(
                  'Rs. ${product.oldPrice.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: AppColors.muted,
                    decoration: TextDecoration.lineThrough,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                _DiscountBadge(discount: discount),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.star_rounded,
                  size: 19, color: Color(0xFFF5B400)),
              const SizedBox(width: 4),
              Text(
                product.rating > 0 ? product.rating.toStringAsFixed(1) : 'New',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              const SizedBox(width: 8),
              Text(
                product.reviewCount > 0
                    ? '(${product.reviewCount} reviews)'
                    : product.soldCount > 0
                        ? '${product.soldCount} sold'
                        : 'No reviews yet',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            description,
            maxLines: descriptionExpanded ? null : 3,
            overflow: descriptionExpanded
                ? TextOverflow.visible
                : TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  height: 1.45,
                  color: AppColors.text,
                ),
          ),
          if (description.length > 120)
            TextButton(
              onPressed: onToggleDescription,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryDark,
                padding: EdgeInsets.zero,
              ),
              child: Text(descriptionExpanded ? 'Read Less' : 'Read More'),
            ),
          if (product.material.trim().isNotEmpty ||
              product.careInstructions.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            if (product.material.trim().isNotEmpty)
              _DetailLine(
                label: 'Material',
                value: product.material.trim(),
              ),
            if (product.careInstructions.trim().isNotEmpty)
              _DetailLine(
                label: 'Care',
                value: product.careInstructions.trim(),
              ),
          ],
        ],
      ),
    );
  }
}

class _SizeSection extends StatelessWidget {
  const _SizeSection({
    required this.sizes,
    required this.selectedSize,
    required this.isEnabled,
    required this.onSelected,
  });

  final List<String> sizes;
  final String? selectedSize;
  final bool isEnabled;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Select Size', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: sizes
                .map(
                  (size) => ChoiceChip(
                    label: Tooltip(
                      message: 'Select size',
                      child: Text(size),
                    ),
                    selected: selectedSize == size,
                    selectedColor: AppColors.primary,
                    disabledColor: const Color(0xFFF5EFF3),
                    labelStyle: TextStyle(
                      color: !isEnabled
                          ? AppColors.muted
                          : selectedSize == size
                              ? Colors.white
                              : AppColors.text,
                      fontWeight: FontWeight.w800,
                    ),
                    onSelected: isEnabled ? (_) => onSelected(size) : null,
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _QuantitySection extends StatelessWidget {
  const _QuantitySection({
    required this.quantity,
    required this.maxQuantity,
    required this.isEnabled,
    required this.onChanged,
  });

  final int quantity;
  final int maxQuantity;
  final bool isEnabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Quantity', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  isEnabled ? 'Available stock: $maxQuantity' : 'Out of stock',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          _QtyButton(
            icon: Icons.remove,
            tooltip: 'Decrease quantity',
            onTap: isEnabled && quantity > 1
                ? () => onChanged(quantity - 1)
                : null,
          ),
          Container(
            width: 44,
            height: 34,
            alignment: Alignment.center,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEEF6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$quantity',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          _QtyButton(
            icon: Icons.add,
            tooltip: 'Increase quantity',
            onTap: isEnabled && quantity < maxQuantity
                ? () => onChanged(quantity + 1)
                : null,
          ),
        ],
      ),
    );
  }
}

class _DeliveryInfoSection extends StatelessWidget {
  const _DeliveryInfoSection();

  @override
  Widget build(BuildContext context) {
    return const _SectionCard(
      child: Column(
        children: [
          _BenefitTile(
            icon: Icons.local_shipping_outlined,
            title: 'Delivery within 2 - 4 days',
          ),
          _BenefitTile(
            icon: Icons.payments_outlined,
            title: 'Cash on Delivery Available',
          ),
          _BenefitTile(
            icon: Icons.assignment_return_outlined,
            title: '7 Days Easy Return',
          ),
          _BenefitTile(
            icon: Icons.lock_outline_rounded,
            title: 'Secure checkout',
          ),
        ],
      ),
    );
  }
}

class _BottomActionBar extends StatelessWidget {
  const _BottomActionBar({
    required this.isAdding,
    required this.isInStock,
    required this.onAddToCart,
    required this.onBuyNow,
  });

  final bool isAdding;
  final bool isInStock;
  final VoidCallback onAddToCart;
  final VoidCallback onBuyNow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border.withValues(alpha: 0.75))),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Tooltip(
              message: 'Add this product to cart',
              child: OutlinedButton.icon(
                onPressed: isAdding || !isInStock ? null : onAddToCart,
                icon: isAdding
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.shopping_bag_outlined),
                label: Text(isAdding ? 'Adding...' : 'Add to Cart'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryDark,
                  side: const BorderSide(color: AppColors.primaryDark),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Tooltip(
              message: 'Buy this product now',
              child: FilledButton(
                onPressed: isAdding || !isInStock ? null : onBuyNow,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Buy Now'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _StockChip extends StatelessWidget {
  const _StockChip({required this.isInStock});

  final bool isInStock;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isInStock ? const Color(0xFFEAF8EE) : const Color(0xFFFFECEC),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isInStock ? 'In Stock' : 'Out of Stock',
        style: TextStyle(
          color: isInStock ? AppColors.success : const Color(0xFFD32F2F),
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _DiscountBadge extends StatelessWidget {
  const _DiscountBadge({required this.discount});

  final int discount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFEEF6),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '-$discount%',
        style: const TextStyle(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w900,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 78,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitTile extends StatelessWidget {
  const _BenefitTile({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFFFEEF6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primaryDark, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 17,
              color: onTap == null ? AppColors.muted : AppColors.primaryDark,
            ),
          ),
        ),
      ),
    );
  }
}
