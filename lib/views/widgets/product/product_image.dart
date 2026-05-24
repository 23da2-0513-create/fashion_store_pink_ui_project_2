import 'package:flutter/material.dart';

class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    this.image = '',
    this.imageUrl = '',
    this.assetPath = '',
    this.width,
    this.height,
    this.fit,
    this.alignment,
    this.category = '',
    this.imageFit = '',
    this.imageAlignment = '',
  });

  final String image;
  final String imageUrl;
  final String assetPath;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final AlignmentGeometry? alignment;
  final String category;
  final String imageFit;
  final String imageAlignment;

  @override
  Widget build(BuildContext context) {
    final source = (imageUrl.isNotEmpty
            ? imageUrl
            : assetPath.isNotEmpty
                ? assetPath
                : image)
        .trim();
    final resolvedFit = fit ?? _resolveFit();
    final resolvedAlignment = alignment ?? _resolveAlignment();

    if (source.isEmpty || source.contains('AssetManifest.bin.json')) {
      return _placeholder();
    }

    if (source.startsWith('http://') || source.startsWith('https://')) {
      return Center(
        child: Image.network(
          source,
          width: width,
          height: height,
          fit: resolvedFit,
          alignment: resolvedAlignment,
          filterQuality: FilterQuality.medium,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return _loading();
          },
          errorBuilder: (_, __, ___) => _placeholder(),
        ),
      );
    }

    return Center(
      child: Image.asset(
        source,
        width: width,
        height: height,
        fit: resolvedFit,
        alignment: resolvedAlignment,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => _placeholder(),
      ),
    );
  }

  Widget _loading() {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFFFEEF6),
      alignment: Alignment.center,
      child: const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFFFEEF6),
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_not_supported_outlined,
        color: Colors.grey,
      ),
    );
  }

  BoxFit _resolveFit() {
    final normalizedFit = imageFit.trim().toLowerCase();
    if (normalizedFit == 'cover') return BoxFit.cover;
    if (normalizedFit == 'contain') return BoxFit.contain;

    final normalizedCategory = category.trim().toLowerCase();
    if (normalizedCategory == 'women dress' ||
        normalizedCategory == 'kids wear') {
      return BoxFit.cover;
    }
    if (normalizedCategory == 'shoes' ||
        normalizedCategory == 'bags' ||
        normalizedCategory == 'accessories') {
      return BoxFit.contain;
    }
    return BoxFit.contain;
  }

  AlignmentGeometry _resolveAlignment() {
    final normalizedAlignment = imageAlignment.trim().toLowerCase();
    if (normalizedAlignment == 'top') return Alignment.topCenter;
    if (normalizedAlignment == 'bottom') return Alignment.bottomCenter;
    return Alignment.center;
  }
}
