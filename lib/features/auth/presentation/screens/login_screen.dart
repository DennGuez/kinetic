import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/session_provider.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';
import '../../providers/auth_provider.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/brand_icons.dart';
import '../widgets/social_login_button.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;
  String? _activeSocialProvider;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _onLogin() async {
    if (!(_formKey.currentState?.validate() ?? false) ||
        _isSubmitting ||
        _activeSocialProvider != null) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      await ref
          .read(authServiceProvider)
          .signInWithEmail(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
      if (!mounted) {
        return;
      }
      context.go('/home');
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Login failed: $error')));
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _onSocialLogin(
    String provider,
    Future<void> Function() signIn,
  ) async {
    if (_isSubmitting || _activeSocialProvider != null) {
      return;
    }

    setState(() {
      _activeSocialProvider = provider;
    });

    try {
      await signIn();
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Social login failed: $error')));
    } finally {
      if (mounted) {
        setState(() {
          _activeSocialProvider = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    if (user != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.go('/home');
        }
      });
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background Image
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 400,
            child: Opacity(
              opacity: 0.2,
              child: Image.network(
                'https://lh3.googleusercontent.com/aida-public/AB6AXuAr_4VVBuh-NtYZ-DqzIUlvKqF3dH9brVfjzSys80r1FKMT0wD0yVB20aVGzyZd0gEzEdC3ofygvHPrAhp8hiOXZofSvzIgI08thcYjPSvpnZxqhJsduuWqn2mqDKYQRQHAdC4sOKvXqHLGE2jpXSNCUovkbUN0iWd1ymHsgSLXu0a6i4ZoaUcAokAMzzg0vhnDovSLUtHoVEsOxE48SSA4PTiBRF7RFAZt17f6uFUJyhn5fpZccHbE0TVi2Td_WedgXBZVQEMMsrY',
                fit: BoxFit.cover,
                colorBlendMode: BlendMode.screen,
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // App Bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: AppColors.onSurface,
                        ),
                        onPressed: () => context.pop(),
                      ),
                      const Spacer(),
                      Text(
                        'KINETIC',
                        style: AppTypography.headlineMd.copyWith(
                          fontFamily: 'Lexend',
                          color: AppColors.primary,
                          fontWeight: FontWeight.w900,
                          fontSize: 24,
                          letterSpacing: 2.0,
                        ),
                      ),
                      const SizedBox(width: 48), // Balance the row
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 24),
                          // Hero section
                          Text(
                            'Welcome Back',
                            style: AppTypography.displayLg.copyWith(
                              color: AppColors.tertiary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Precision performance starts here.',
                            style: AppTypography.bodyLg.copyWith(
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 40),

                          // Input fields
                          AuthTextField(
                            hintText: 'Email Address',
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            controller: _emailController,
                            validator: (val) {
                              if (val == null || val.isEmpty) {
                                return 'Please enter your email';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          AuthTextField(
                            hintText: 'Password',
                            prefixIcon: Icons.lock_outline,
                            isPassword: true,
                            controller: _passwordController,
                            validator: (val) {
                              if (val == null || val.isEmpty) {
                                return 'Please enter your password';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 32),

                          // Login Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isSubmitting ? null : _onLogin,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.onPrimary,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (_isSubmitting) ...[
                                    const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.onPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                  ],
                                  Text(
                                    _isSubmitting ? 'LOGGING IN' : 'LOGIN',
                                    style: AppTypography.labelBold.copyWith(
                                      color: AppColors.onPrimary,
                                      fontSize:
                                          16, // Override to slightly larger
                                    ),
                                  ),
                                  if (!_isSubmitting) ...[
                                    const SizedBox(width: 8),
                                    const Icon(Icons.arrow_forward),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),

                          // Divider
                          Row(
                            children: [
                              const Expanded(
                                child: Divider(color: AppColors.outlineVariant),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Text(
                                  'OR SIGN IN WITH',
                                  style: AppTypography.labelBold.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              const Expanded(
                                child: Divider(color: AppColors.outlineVariant),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Social Login
                          Row(
                            children: [
                              Expanded(
                                child: SocialLoginButton(
                                  text: 'GOOGLE',
                                  icon: const GoogleIcon(size: 20),
                                  isLoading: _activeSocialProvider == 'google',
                                  enabled: !_isSubmitting,
                                  onPressed: () => _onSocialLogin(
                                    'google',
                                    () => ref
                                        .read(authServiceProvider)
                                        .signInWithGoogle(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: SocialLoginButton(
                                  text: 'FACEBOOK',
                                  icon: const FacebookIcon(size: 20),
                                  isLoading:
                                      _activeSocialProvider == 'facebook',
                                  enabled: !_isSubmitting,
                                  onPressed: () => _onSocialLogin(
                                    'facebook',
                                    () => ref
                                        .read(authServiceProvider)
                                        .signInWithFacebook(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 48),

                          // Footer
                          Center(
                            child: GestureDetector(
                              onTap: () => context.push('/signup'),
                              child: RichText(
                                text: TextSpan(
                                  text: "Don't have an account? ",
                                  style: AppTypography.bodyLg.copyWith(
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: 'Sign up',
                                      style: AppTypography.bodyLg.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
