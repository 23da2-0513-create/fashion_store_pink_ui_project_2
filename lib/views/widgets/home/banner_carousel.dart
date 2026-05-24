import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../screens/product/product_listing_screen.dart';

class BannerCarousel extends StatefulWidget {
  const BannerCarousel({super.key});

  @override
  State<BannerCarousel> createState() => _BannerCarouselState();
}

class _BannerCarouselState extends State<BannerCarousel> {
  final PageController _controller = PageController();
  Timer? _timer;
  int _currentPage = 0;

  static const List<_BannerData> _banners = [
    _BannerData(
      title: 'Spring Collection',
      subtitle: 'New Arrivals',
      cta: 'Shop Now',
      imageAsset: 'assets/images/banners/spring_collection.png',
      accent: Color(0xFFE50046),
      scrim: Color(0xFFB8175E),
    ),
    _BannerData(
      title: 'Summer Sale',
      subtitle: 'Up to 50% Off',
      cta: 'Explore Now',
      imageAsset: 'assets/images/banners/summer_sale.png',
      accent: Color(0xFFFF5B6D),
      scrim: Color(0xFFE24C4B),
    ),
    _BannerData(
      title: "Men's Trend",
      subtitle: 'New Shirts & Shoes',
      cta: 'Discover',
      imageAsset: 'assets/images/banners/mens_trend.png',
      accent: Color(0xFF6D254C),
      scrim: Color(0xFF321225),
    ),
    _BannerData(
      title: 'Kids Fashion',
      subtitle: 'Cute & Comfortable Styles',
      cta: 'View Collection',
      imageAsset: 'assets/images/banners/kids_fashion.png',
      accent: Color(0xFFD81B60),
      scrim: Color(0xFFD9577D),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_controller.hasClients) return;
      final next = (_currentPage + 1) % _banners.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 620),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = width < 520
              ? 210.0
              : width < 900
                  ? 260.0
                  : 316.0;

          return Column(
            children: [
              Container(
                height: height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(width < 520 ? 24 : 30),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryDark.withValues(alpha: 0.16),
                      blurRadius: 28,
                      offset: const Offset(0, 16),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(width < 520 ? 24 : 30),
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _banners.length,
                    onPageChanged: (index) =>
                        setState(() => _currentPage = index),
                    itemBuilder: (context, index) => AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        double scale = 1;
                        if (_controller.position.haveDimensions) {
                          final page =
                              _controller.page ?? _currentPage.toDouble();
                          scale = (1 - ((page - index).abs() * 0.035))
                              .clamp(0.965, 1.0);
                        }
                        return Transform.scale(scale: scale, child: child);
                      },
                      child: _HeroBanner(data: _banners[index]),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _banners.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOut,
                    width: _currentPage == index ? 26 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: _currentPage == index
                          ? AppColors.primary
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _currentPage == index
                            ? AppColors.primary
                            : AppColors.border,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      );
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.data});

  final _BannerData data;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 560;
          final titleSize = isCompact ? 28.0 : 48.0;
          final contentMaxWidth = isCompact ? 230.0 : 440.0;

          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                data.imageAsset,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, __, ___) => _ImageFallback(data: data),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      data.scrim.withValues(alpha: 0.86),
                      data.scrim.withValues(alpha: 0.48),
                      data.scrim.withValues(alpha: 0.10),
                      Colors.transparent,
                    ],
                    stops: const [0, 0.38, 0.68, 1],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.18),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              Positioned(
                left: isCompact ? 18 : 42,
                top: isCompact ? 20 : 38,
                bottom: isCompact ? 20 : 38,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: contentMaxWidth),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Text(
                          data.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                  ),
                        ),
                      ),
                      SizedBox(height: isCompact ? 10 : 14),
                      Text(
                        data.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  fontSize: titleSize,
                                  fontStyle: FontStyle.italic,
                                  fontWeight: FontWeight.w800,
                                  height: 0.96,
                                  letterSpacing: 0,
                                  shadows: [
                                    Shadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.22),
                                      blurRadius: 18,
                                      offset: const Offset(0, 7),
                                    ),
                                  ],
                                ),
                      ),
                      SizedBox(height: isCompact ? 14 : 22),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: data.accent,
                          padding: EdgeInsets.symmetric(
                            horizontal: isCompact ? 16 : 24,
                            vertical: isCompact ? 11 : 15,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () => Navigator.pushNamed(
                          context,
                          ProductListingScreen.routeName,
                        ),
                        child: Text(
                          data.cta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      );
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback({required this.data});

  final _BannerData data;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              data.scrim,
              data.accent,
              const Color(0xFFFFD6E7),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      );
}

class _BannerData {
  const _BannerData({
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.imageAsset,
    required this.accent,
    required this.scrim,
  });

  final String title;
  final String subtitle;
  final String cta;
  final String imageAsset;
  final Color accent;
  final Color scrim;
}
