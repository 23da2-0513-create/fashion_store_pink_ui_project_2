import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_text_field.dart';
import '../../../viewmodels/auth_viewmodel.dart';
import '../home/main_shell.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  static const routeName = '/register';
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_passwordController.text.trim() !=
        _confirmPasswordController.text.trim()) {
      _showError('Passwords do not match.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final authViewModel = context.read<AuthViewModel>();
      await authViewModel.registerWithEmail(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Registration successful')),
      );
      Navigator.pushReplacementNamed(context, MainShell.routeName);
    } on FirebaseAuthException catch (error) {
      final message = getAuthErrorMessage(error);
      debugPrint('FirebaseAuthException code: ${error.code}');
      debugPrint('FirebaseAuthException message: ${error.message}');
      _showError(message);
    } on FirebaseException catch (error) {
      debugPrint('FirebaseException plugin: ${error.plugin}');
      debugPrint('FirebaseException code: ${error.code}');
      debugPrint('FirebaseException message: ${error.message}');
      _showError(
          'Registration failed: [${error.plugin}/${error.code}] ${error.message}');
    } catch (error) {
      debugPrint('Registration error: $error');
      _showError('Registration failed: $error');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String getAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered. Please login instead.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'operation-not-allowed':
        return 'Email/Password login is not enabled in Firebase Console.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      default:
        return 'Registration failed: ${e.message ?? e.code}';
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: _RegisterDecorativeBackground(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: _RegisterFormCard(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _RegisterHeader(),
                          const SizedBox(height: 26),
                          const Text('Full Name'),
                          const SizedBox(height: 8),
                          AppTextField(
                            controller: _nameController,
                            hintText: 'Enter Full Name',
                            prefixIcon: Icons.person_outline,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Enter your name'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          const Text('Email'),
                          const SizedBox(height: 8),
                          AppTextField(
                            controller: _emailController,
                            hintText: 'Enter Email',
                            prefixIcon: Icons.email_outlined,
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Email is required.';
                              }
                              if (!v.contains('@')) return 'Enter a valid email.';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          const Text('Password'),
                          const SizedBox(height: 8),
                          AppTextField(
                            controller: _passwordController,
                            hintText: 'Enter Password',
                            prefixIcon: Icons.lock_outline,
                            obscureText: true,
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Password is required.';
                              }
                              if (v.length < 6) return 'Minimum 6 characters.';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          const Text('Confirm Password'),
                          const SizedBox(height: 8),
                          AppTextField(
                            controller: _confirmPasswordController,
                            hintText: 'Confirm Password',
                            prefixIcon: Icons.lock_outline,
                            obscureText: true,
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Confirm password is required.';
                              }
                              if (v != _passwordController.text) {
                                return 'Passwords do not match.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 28),
                          AppButton(
                            label: _isLoading ? 'Signing up...' : 'Sign Up',
                            onPressed: _submit,
                            backgroundColor: AppColors.primaryDark,
                            foregroundColor: Colors.white,
                          ),
                          const SizedBox(height: 22),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('Already have an account? '),
                              GestureDetector(
                                onTap: () => Navigator.pushReplacementNamed(
                                    context, LoginScreen.routeName),
                                child: const Text(
                                  'Login',
                                  style: TextStyle(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w800,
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
            ),
          ),
        ),
      );
}

class _RegisterHeader extends StatelessWidget {
  const _RegisterHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 62,
          height: 62,
          decoration: const BoxDecoration(
            color: Color(0xFFFFEEF6),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.checkroom_rounded,
            color: AppColors.primaryDark,
            size: 32,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Create Account',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w900,
              ),
        ),
        const SizedBox(height: 6),
        Text(
          'Join Fashion Store and start building your favorite looks',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.muted,
                height: 1.35,
              ),
        ),
      ],
    );
  }
}

class _RegisterFormCard extends StatelessWidget {
  const _RegisterFormCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.13),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _RegisterDecorativeBackground extends StatelessWidget {
  const _RegisterDecorativeBackground({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFFFFF7FB),
            Color(0xFFFFD9EA),
            Color(0xFFFFEEF6),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -58,
            left: -34,
            child: _RegisterDecorCircle(
              size: 168,
              color: AppColors.primary.withValues(alpha: 0.17),
            ),
          ),
          Positioned(
            bottom: -46,
            right: -40,
            child: _RegisterDecorCircle(
              size: 154,
              color: AppColors.orange.withValues(alpha: 0.14),
            ),
          ),
          Positioned(
            top: 104,
            right: 34,
            child: Icon(
              Icons.shopping_bag_rounded,
              color: AppColors.primaryDark.withValues(alpha: 0.13),
              size: 34,
            ),
          ),
          Positioned(
            bottom: 132,
            left: 34,
            child: Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.orange.withValues(alpha: 0.26),
              size: 30,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _RegisterDecorCircle extends StatelessWidget {
  const _RegisterDecorCircle({required this.size, required this.color});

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
