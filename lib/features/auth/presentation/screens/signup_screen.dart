import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';
import '../../providers/auth_provider.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/social_login_button.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onSignUp() {
    if (_formKey.currentState?.validate() ?? false) {
      // Email signup not yet wired up.
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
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
                'https://lh3.googleusercontent.com/aida-public/AB6AXuD0FCyUyDdCOD5wDOMaq5MaQMPEMLBvKh7-CidnZpnNBvxL5h8k5nLCtIEnuSmSdqF4hwrZ639XaumalsMIG-02lI3mbNKXxY-_xeGSpbqvKKyQPiQFjY1IBp90WBQ90mFU7bXO_-W1cHS-2WvsbhJIqqOsJJErKSdHE4LJPvxFj0QaT-C0GA_m6HwXF_waOj5eBTOXjpwkDJCF3DvWRSiH4KdHDmMWCSgDHGb_tvfG09YTDmgohlzKxLl15pVlm4CFIFGdSqSEvq8',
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
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
                        onPressed: () => context.pop(),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            'Create Account',
                            style: AppTypography.bodyLg.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        'KINETIC',
                        style: AppTypography.labelBold.copyWith(
                          color: AppColors.primary,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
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
                          const SizedBox(height: 16),
                          // Hero section
                          Text(
                            'Join the Elite',
                            style: AppTypography.displayLg.copyWith(color: AppColors.tertiary),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Start your performance journey today.',
                            style: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant),
                          ),
                          const SizedBox(height: 40),
                          
                          // Input fields
                          AuthTextField(
                            hintText: 'Full Name',
                            prefixIcon: Icons.person_outline,
                            keyboardType: TextInputType.name,
                            controller: _nameController,
                            validator: (val) {
                              if (val == null || val.isEmpty) return 'Please enter your name';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          AuthTextField(
                            hintText: 'Email Address',
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            controller: _emailController,
                            validator: (val) {
                              if (val == null || val.isEmpty) return 'Please enter your email';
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
                              if (val == null || val.isEmpty) return 'Please enter your password';
                              return null;
                            },
                          ),
                          const SizedBox(height: 32),
                          
                          // Sign Up Button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _onSignUp,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.onPrimary,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'SIGN UP',
                                    style: AppTypography.labelBold.copyWith(
                                      color: AppColors.onPrimary,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.arrow_forward),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          
                          // Divider
                          Row(
                            children: [
                              const Expanded(child: Divider(color: AppColors.outlineVariant)),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Text(
                                  'OR SIGN UP WITH',
                                  style: AppTypography.labelBold.copyWith(color: AppColors.onSurfaceVariant),
                                ),
                              ),
                              const Expanded(child: Divider(color: AppColors.outlineVariant)),
                            ],
                          ),
                          const SizedBox(height: 24),
                          
                          // Social Login
                          Row(
                            children: [
                              Expanded(
                                child: SocialLoginButton(
                                  text: 'GOOGLE',
                                  icon: Image.network(
                                    'https://lh3.googleusercontent.com/aida-public/AB6AXuBElQSMofeaKhC02v1m8KrFKG-zQ4vnCvnbEZXqYyI6kQn0fzrUtIYDs0ICS28Shrx3mhgU44GNqbxMIWn0rbtaoDhoWaProraiGakAw9EqfGMyK0e9LOfzNnzl-TcofwKN2MyaHKBnFG8GBDuYZG-R-Gh26hNzzsrgxi1sYFJLF2ZjEn_VjK0bckDAn8ODb95sA6WumWI1l92AcXIYUnB0piXKMoNwGPLJAsvA1fKWqizgyRopmIbPM3WNZi49Ql8PE3LtotEMXLY',
                                    width: 20,
                                    height: 20,
                                  ),
                                  onPressed: () => ref.read(authServiceProvider).signInWithGoogle(),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: SocialLoginButton(
                                  text: 'FACEBOOK',
                                  icon: const Icon(Icons.facebook, color: Colors.blue, size: 20),
                                  onPressed: () => ref.read(authServiceProvider).signInWithFacebook(),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 48),
                          
                          // Footer
                          Center(
                            child: GestureDetector(
                              onTap: () => context.go('/login'),
                              child: RichText(
                                text: TextSpan(
                                  text: "Already have an account? ",
                                  style: AppTypography.bodyLg.copyWith(color: AppColors.onSurfaceVariant),
                                  children: [
                                    TextSpan(
                                      text: 'Login',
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
