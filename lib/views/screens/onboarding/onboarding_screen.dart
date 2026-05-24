import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../services/onboarding_service.dart';
import '../auth/login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  static const routeName = '/onboarding';

  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _index = 0;

  static const _pages = [
    _OnboardingPageData(
      title: 'Discover Your Style',
      subtitle:
          'Explore trendy fashion collections for women, men, kids, shoes, bags, and accessories.',
      assetPath: '',
      heroIcon: Icons.checkroom_rounded,
      accentIcon: Icons.auto_awesome_rounded,
      gradientColors: [Color(0xFFFF6DAA), Color(0xFFE91E63)],
      productImages: [
        'assets/products/women_dress/blush_floral_women_dress_002.jpeg',
        'assets/products/bags/pink_elegant_handbag_005.jpg',
      ],
      features: [
        'Latest fashion products',
        'Category-based shopping',
        'Beautiful product images',
        'Easy product discovery',
      ],
    ),
    _OnboardingPageData(
      title: 'Shop with Confidence',
      subtitle:
          'Browse product details, choose sizes, save favorites, and add items to cart with ease.',
      assetPath: '',
      heroIcon: Icons.shopping_bag_rounded,
      accentIcon: Icons.favorite_rounded,
      gradientColors: [Color(0xFFFF9ABB), Color(0xFFD81B60)],
      productImages: [
        'assets/products/women_dress/lavender_party_women_dress_003.jpeg',
        'assets/products/shoes/pink_heel_women_shoes_002.jpeg',
      ],
      features: [
        'Product details',
        'Size selection',
        'Wishlist',
        'Add to cart',
        'Smart shopping experience',
      ],
    ),
    _OnboardingPageData(
      title: 'Fast Checkout & Easy Orders',
      subtitle:
          'Enjoy smooth checkout, manage your profile, and track your order history effortlessly.',
      assetPath: '',
      heroIcon: Icons.local_shipping_rounded,
      accentIcon: Icons.verified_rounded,
      gradientColors: [Color(0xFFFFC46B), Color(0xFFE91E63)],
      productImages: [
        'assets/products/kids_wear/pink_floral_kids_dress_002.avif',
        'assets/products/shoes/pink_kids_sneakers_012.jpg',
      ],
      features: [
        'Secure login',
        'Smooth checkout',
        'Order history',
        'Profile management',
        'Better shopping experience',
      ],
    ),
  ];

  Future<void> _finish() async {
    await OnboardingService.markSeen();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, LoginScreen.routeName);
  }

  void _next() {
    if (_index == _pages.length - 1) {
      _finish();
      return;
    }
    _controller.nextPage(
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _index == _pages.length - 1;

    return Scaffold(
      body: _OnboardingBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: _SkipButton(onPressed: _finish),
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: _pages.length,
                        onPageChanged: (value) => setState(() => _index = value),
                        itemBuilder: (context, index) {
                          return _OnboardingPage(
                            data: _pages[index],
                            isActive: index == _index,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    _PageIndicator(count: _pages.length, index: _index),
                    const SizedBox(height: 18),
                    _PremiumButton(
                      text: isLast ? 'Get Started' : 'Next',
                      onPressed: _next,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.data,
    required this.isActive,
  });

  final _OnboardingPageData data;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isCompact = size.height < 700;
    final titleStyle = Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: AppColors.primaryDark,
          fontSize: isCompact ? 25 : 30,
          fontWeight: FontWeight.w900,
          letterSpacing: 0,
          height: 1.08,
        );

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 260),
      opacity: isActive ? 1 : 0.55,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(0, isCompact ? 4 : 10, 0, 8),
        child: Column(
          children: [
            _PremiumHeroVisual(data: data, isCompact: isCompact),
            SizedBox(height: isCompact ? 18 : 28),
            Text(data.title, textAlign: TextAlign.center, style: titleStyle),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                data.subtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.text.withValues(alpha: 0.78),
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            SizedBox(height: isCompact ? 18 : 24),
            _FeatureChips(features: data.features),
          ],
        ),
      ),
    );
  }
}

class _PremiumHeroVisual extends StatelessWidget {
  const _PremiumHeroVisual({
    required this.data,
    required this.isCompact,
  });

  final _OnboardingPageData data;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final heroWidth = width.clamp(0, 430).toDouble();
    final heroHeight = isCompact ? 278.0 : 328.0;

    return SizedBox(
      width: heroWidth,
      height: heroHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            top: 28,
            child: _GlassPanel(
              child: Stack(
                children: [
                  Positioned(
                    top: -42,
                    right: -28,
                    child: _BlurCircle(
                      size: 154,
                      color: data.gradientColors.first.withValues(alpha: 0.24),
                    ),
                  ),
                  Positioned(
                    bottom: -48,
                    left: -28,
                    child: _BlurCircle(
                      size: 170,
                      color: const Color(0xFFFFC46B).withValues(alpha: 0.26),
                    ),
                  ),
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 18),
                      child: _AssetHeroImage(
                        assetPath: data.assetPath,
                        fallback: _FashionFallbackScene(data: data),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Positioned(
            left: 10,
            top: 8,
            child: _FloatingBadge(
              icon: Icons.favorite_rounded,
              label: 'Loved',
              color: AppColors.primary,
            ),
          ),
          const Positioned(
            right: 8,
            top: 42,
            child: _FloatingIcon(
              icon: Icons.auto_awesome_rounded,
              color: Color(0xFFFFB84D),
            ),
          ),
          Positioned(
            right: 12,
            bottom: 14,
            child: _MiniProductCard(
              imagePath: data.productImages.last,
              icon: Icons.shopping_bag_rounded,
            ),
          ),
          Positioned(
            left: 16,
            bottom: 24,
            child: _MiniProductCard(
              imagePath: data.productImages.first,
              icon: data.accentIcon,
              small: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _AssetHeroImage extends StatelessWidget {
  const _AssetHeroImage({
    required this.assetPath,
    required this.fallback,
  });

  final String assetPath;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    if (assetPath.trim().isEmpty) {
      return fallback;
    }

    return Image.asset(
      assetPath,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}

class _FashionFallbackScene extends StatelessWidget {
  const _FashionFallbackScene({required this.data});

  final _OnboardingPageData data;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          top: 18,
          child: Container(
            width: 210,
            height: 210,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  data.gradientColors.first.withValues(alpha: 0.82),
                  data.gradientColors.last.withValues(alpha: 0.88),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: data.gradientColors.last.withValues(alpha: 0.24),
                  blurRadius: 38,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 48,
          child: Container(
            width: 116,
            height: 116,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.88),
              border: Border.all(color: Colors.white, width: 5),
            ),
            child: Icon(
              data.heroIcon,
              color: AppColors.primaryDark,
              size: 58,
            ),
          ),
        ),
        Positioned(
          bottom: 28,
          child: Container(
            width: 168,
            height: 132,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(76),
                bottom: Radius.circular(28),
              ),
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.95),
                  const Color(0xFFFFD6E8),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 34,
                  top: 24,
                  child: Icon(
                    data.accentIcon,
                    color: AppColors.primary.withValues(alpha: 0.72),
                    size: 28,
                  ),
                ),
                Positioned(
                  right: 34,
                  top: 34,
                  child: Container(
                    width: 34,
                    height: 58,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE91E63).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Positioned(
                  left: 46,
                  right: 46,
                  bottom: 18,
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Positioned(
          left: 50,
          top: 80,
          child: _TinyFashionIcon(icon: Icons.checkroom_rounded),
        ),
        const Positioned(
          right: 48,
          top: 116,
          child: _TinyFashionIcon(icon: Icons.diamond_rounded),
        ),
      ],
    );
  }
}

class _FeatureChips extends StatelessWidget {
  const _FeatureChips({required this.features});

  final List<String> features;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: features.map((feature) => _FeatureChip(feature: feature)).toList(),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.feature});

  final String feature;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Text(
        feature,
        style: const TextStyle(
          color: AppColors.primaryDark,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class _PremiumButton extends StatelessWidget {
  const _PremiumButton({
    required this.text,
    required this.onPressed,
  });

  final String text;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [Color(0xFFFF5C9F), AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.28),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 17),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}

class _SkipButton extends StatelessWidget {
  const _SkipButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primaryDark,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
      ),
      child: const Text(
        'Skip',
        style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0),
      ),
    );
  }
}

class _PageIndicator extends StatelessWidget {
  const _PageIndicator({
    required this.count,
    required this.index,
  });

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        count,
        (dotIndex) {
          final isActive = dotIndex == index;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            width: isActive ? 30 : 8,
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.primary
                  : AppColors.primary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(999),
            ),
          );
        },
      ),
    );
  }
}

class _GlassPanel extends StatelessWidget {
  const _GlassPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(38),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(38),
            gradient: LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0.82),
                Colors.white.withValues(alpha: 0.44),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.9),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDark.withValues(alpha: 0.12),
                blurRadius: 34,
                offset: const Offset(0, 20),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _FloatingBadge extends StatelessWidget {
  const _FloatingBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return _FloatingSurface(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingIcon extends StatelessWidget {
  const _FloatingIcon({
    required this.icon,
    required this.color,
  });

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return _FloatingSurface(
      padding: const EdgeInsets.all(11),
      child: Icon(icon, color: color, size: 24),
    );
  }
}

class _MiniProductCard extends StatelessWidget {
  const _MiniProductCard({
    required this.imagePath,
    required this.icon,
    this.small = false,
  });

  final String imagePath;
  final IconData icon;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final side = small ? 72.0 : 86.0;

    return _FloatingSurface(
      padding: const EdgeInsets.all(7),
      child: SizedBox(
        width: side,
        height: side,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                imagePath,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: const Color(0xFFFFEEF6),
                  child: Icon(icon, color: AppColors.primaryDark, size: 30),
                ),
              ),
              Positioned(
                right: 6,
                bottom: 6,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.88),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FloatingSurface extends StatelessWidget {
  const _FloatingSurface({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.92)),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDark.withValues(alpha: 0.12),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _TinyFashionIcon extends StatelessWidget {
  const _TinyFashionIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.76),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.09),
            blurRadius: 12,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Icon(icon, color: AppColors.primaryDark, size: 21),
    );
  }
}

class _OnboardingBackground extends StatelessWidget {
  const _OnboardingBackground({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFFFFF8FB),
            Color(0xFFFFE4F0),
            Color(0xFFFFD2E6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            top: -62,
            right: -34,
            child: _SoftCircle(size: 190, color: Color(0x44E91E63)),
          ),
          const Positioned(
            top: 160,
            left: -72,
            child: _SoftCircle(size: 168, color: Color(0x28FFB84D)),
          ),
          const Positioned(
            bottom: 64,
            right: -60,
            child: _SoftCircle(size: 150, color: Color(0x2EC2185B)),
          ),
          Positioned(
            left: 28,
            top: 94,
            child: Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white.withValues(alpha: 0.72),
              size: 24,
            ),
          ),
          Positioned(
            right: 58,
            bottom: 162,
            child: Icon(
              Icons.diamond_rounded,
              color: const Color(0xFFFFB84D).withValues(alpha: 0.55),
              size: 20,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _SoftCircle extends StatelessWidget {
  const _SoftCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _BlurCircle extends StatelessWidget {
  const _BlurCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.heroIcon,
    required this.accentIcon,
    required this.gradientColors,
    required this.productImages,
    required this.features,
  });

  final String title;
  final String subtitle;
  final String assetPath;
  final IconData heroIcon;
  final IconData accentIcon;
  final List<Color> gradientColors;
  final List<String> productImages;
  final List<String> features;
}
