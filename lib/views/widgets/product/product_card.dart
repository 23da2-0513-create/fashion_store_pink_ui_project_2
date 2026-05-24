import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/product_model.dart';
import '../../../viewmodels/shop_viewmodel.dart';
import '../../screens/product/product_detail_screen.dart';
import 'product_image.dart';

class ProductCard extends StatelessWidget {
  final ProductModel product;
  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ShopViewModel>();
    final liked = vm.isWishlisted(product.id);
    final formattedPrice =
        NumberFormat.currency(locale: 'en_LK', symbol: 'Rs. ', decimalDigits: 0)
            .format(product.price);
    final productImage = product.image.trim();
    final isNetworkImage = productImage.startsWith('http://') ||
        productImage.startsWith('https://');
    final assetPath = product.assetPath.isNotEmpty
        ? product.assetPath
        : isNetworkImage
            ? ''
            : productImage;
    final rating = product.rating > 0 ? product.rating : 4.5;
    final imageFit = _resolveCardImageFit(product);
    final imageAlignment = _resolveCardImageAlignment(product);

    return Tooltip(
      message: 'View product details',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.pushNamed(
            context,
            ProductDetailScreen.routeName,
            arguments: product,
          ),
          child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.07)),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEEF6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: ProductImage(
                              imageUrl: isNetworkImage ? productImage : '',
                              assetPath: assetPath,
                              width: double.infinity,
                              height: double.infinity,
                              fit: imageFit,
                              alignment: imageAlignment,
                              category: product.category,
                              imageFit: product.imageFit,
                              imageAlignment: product.imageAlignment,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Tooltip(
                          message: 'Add to favorites',
                          child: InkResponse(
                            onTap: () => vm.toggleWishlist(product.id),
                            radius: 16,
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.96),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.08),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Icon(
                                liked ? Icons.favorite : Icons.favorite_border,
                                size: 17,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: Color(0xFFFFC107),
                                size: 14,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                rating.toStringAsFixed(1),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.text,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  product.name.trim().isEmpty
                      ? 'Fashion Product'
                      : product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                      ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        formattedPrice,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.primaryDark,
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    SizedBox(
                      width: 34,
                      height: 34,
                      child: Tooltip(
                        message: 'Add to cart',
                        child: OutlinedButton(
                          onPressed: () => vm.addToCart(product),
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            backgroundColor: const Color(0xFFFFF7FA),
                            foregroundColor: const Color(0xFFE53935),
                            side: BorderSide(
                              color: AppColors.primary.withValues(alpha: 0.14),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Icon(
                            Icons.add_shopping_cart_rounded,
                            size: 17,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }

  BoxFit _resolveCardImageFit(ProductModel product) {
    return BoxFit.cover;
  }

  AlignmentGeometry _resolveCardImageAlignment(ProductModel product) {
    final normalizedAlignment = product.imageAlignment.trim().toLowerCase();
    if (normalizedAlignment == 'top') return Alignment.topCenter;
    if (normalizedAlignment == 'bottom') return Alignment.bottomCenter;

    final normalizedCategory = product.category.trim().toLowerCase();
    if (normalizedCategory == 'women dress' ||
        normalizedCategory == 'kids wear') {
      return Alignment.topCenter;
    }

    return Alignment.center;
  }
}
