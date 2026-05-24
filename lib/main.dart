import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/shop_viewmodel.dart';
import 'services/onboarding_service.dart';
import 'views/screens/auth/login_screen.dart';
import 'views/screens/auth/register_screen.dart';
import 'views/screens/cart/cart_screen.dart';
import 'views/screens/home/main_shell.dart';
import 'views/screens/orders/order_history_screen.dart';
import 'views/screens/onboarding/onboarding_screen.dart';
import 'views/screens/product/product_detail_screen.dart';
import 'views/screens/product/product_listing_screen.dart';
import 'views/screens/profile/address_book_screen.dart';
import 'views/screens/profile/feedback_screen.dart';
import 'views/screens/profile/help_support_screen.dart';
import 'views/screens/profile/messages_screen.dart';
import 'views/screens/profile/payment_methods_screen.dart';
import 'views/screens/profile/profile_screen.dart';
import 'views/screens/profile/settings_screen.dart';
import 'views/screens/wishlist/wishlist_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const FashionStoreApp());
}

class FashionStoreApp extends StatelessWidget {
  const FashionStoreApp({super.key});

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ShopViewModel()),
          ChangeNotifierProvider(create: (_) => AuthViewModel()),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Fashion Store Pink UI',
          theme: AppTheme.lightTheme(),
          home: const AuthGate(),
          routes: {
            LoginScreen.routeName: (_) => const LoginScreen(),
            RegisterScreen.routeName: (_) => const RegisterScreen(),
            MainShell.routeName: (_) => const MainShell(),
            OnboardingScreen.routeName: (_) => const OnboardingScreen(),
            CartScreen.routeName: (_) => const CartScreen(),
            OrderHistoryScreen.routeName: (_) => const OrderHistoryScreen(),
            ProductListingScreen.routeName: (_) => const ProductListingScreen(),
            ProductDetailScreen.routeName: (_) => const ProductDetailScreen(),
            ProfileScreen.routeName: (_) => const ProfileScreen(),
            WishlistScreen.routeName: (_) => const WishlistScreen(),
            AddressBookScreen.routeName: (_) => const AddressBookScreen(),
            PaymentMethodsScreen.routeName: (_) =>
                const PaymentMethodsScreen(),
            SettingsScreen.routeName: (_) => const SettingsScreen(),
            HelpSupportScreen.routeName: (_) => const HelpSupportScreen(),
            MessagesScreen.routeName: (_) => const MessagesScreen(),
            FeedbackScreen.routeName: (_) => const FeedbackScreen(),
          },
        ),
      );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: OnboardingService.hasSeenOnboarding(),
      builder: (context, onboardingSnapshot) {
        if (!onboardingSnapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (onboardingSnapshot.data != true) {
          return const OnboardingScreen();
        }

        return StreamBuilder<User?>(
          stream: FirebaseAuth.instance.authStateChanges(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                  body: Center(child: CircularProgressIndicator()));
            }
            if (snapshot.hasData) {
              return const MainShell();
            }
            return const LoginScreen();
          },
        );
      },
    );
  }
}
