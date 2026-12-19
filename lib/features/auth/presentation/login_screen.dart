import 'package:flutter/material.dart';
import 'package:flutter_platform_widgets/flutter_platform_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:plan_karo_app/core/branding/app_branding.dart';
import 'package:plan_karo_app/features/auth/providers/auth_controller.dart';
import 'package:plan_karo_app/core/theme/app_theme.dart';
import 'package:plan_karo_app/core/providers/theme_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  bool _isLogin = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();

    if (email.isEmpty || password.isEmpty) return;
    if (!_isLogin && (firstName.isEmpty || lastName.isEmpty)) return;

    final emailRegex = RegExp(r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+");
    if (!emailRegex.hasMatch(email)) {
      _showError('Please enter a valid email address (e.g., name@gmail.com)');
      return;
    }

    final controller = ref.read(authControllerProvider.notifier);
    bool success;
    if (_isLogin) {
      success = await controller.login(email, password);
    } else {
      success = await controller.register(email, password, firstName, lastName);
    }

    if (success && mounted) {
      context.go('/');
    } else if (!success && mounted) {
      _showError(ref.read(authControllerProvider).error.toString());
    }
  }

  void _showError(String error) {
    final cleanError = error.contains('invalid_credentials') 
      ? 'Invalid email or password. Please try again.' 
      : error.replaceAll('Exception: ', '').split(',')[0].replaceAll('AuthApiException(message: ', '');
      
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(cleanError, style: GoogleFonts.jost(fontWeight: FontWeight.w500)),
        backgroundColor: Colors.red[800],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(20),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final themeMode = ref.watch(themeProvider);
    final isDark = themeMode == ThemeMode.dark || 
                 (themeMode == ThemeMode.system && MediaQuery.of(context).platformBrightness == Brightness.dark);
    
    final primaryColor = isDark ? AppTheme.darkPrimaryColor : AppTheme.primaryColor;
    final goldColor = isDark ? AppTheme.darkGoldColor : AppTheme.goldColor;
    final bgColor = isDark ? AppTheme.backgroundDark : const Color(0xFFF9FAFB);

    return PlatformScaffold(
      iosContentPadding: true,
      backgroundColor: bgColor,
      body: Container(
        color: bgColor,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 100),
              Hero(
                tag: 'logo',
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withValues(alpha: isDark ? 0.4 : 0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Icon(Icons.castle_rounded, 
                                   color: isDark ? Colors.black : const Color(0xFFFDE68A), size: 48),
                ),
              ),
              const SizedBox(height: 40),
              Text(
                AppBranding.name,
                style: GoogleFonts.bodoniModa(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : primaryColor,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                AppBranding.tagline,
                style: GoogleFonts.jost(
                  fontSize: 12,
                  letterSpacing: 6,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.grey[600] : Colors.grey[500],
                ),
              ),
              const SizedBox(height: 60),
              if (!_isLogin) ...[
                Row(
                  children: [
                    Expanded(
                      child: _buildInput(
                        controller: _firstNameController,
                        label: 'First Name',
                        icon: Icons.person_outline_rounded,
                        hasError: authState.hasError,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildInput(
                        controller: _lastNameController,
                        label: 'Last Name',
                        icon: Icons.person_outline_rounded,
                        hasError: authState.hasError,
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
              _buildInput(
                controller: _emailController,
                label: 'Email',
                icon: Icons.email_outlined,
                hasError: authState.hasError,
                isDark: isDark,
              ),
              const SizedBox(height: 20),
              _buildInput(
                controller: _passwordController,
                label: 'Password',
                icon: Icons.lock_outline_rounded,
                obscureText: true,
                hasError: authState.hasError,
                isDark: isDark,
              ),
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                child: PlatformElevatedButton(
                  onPressed: authState.isLoading ? null : _submit,
                  material: (_, _) => MaterialElevatedButtonData(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: isDark ? Colors.black : Colors.white,
                      elevation: isDark ? 0 : 4,
                      shadowColor: primaryColor.withValues(alpha: 0.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 22),
                    ),
                  ),
                  cupertino: (_, _) => CupertinoElevatedButtonData(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    borderRadius: BorderRadius.circular(16),
                    color: primaryColor,
                  ),
                  child: authState.isLoading
                      ? PlatformCircularProgressIndicator(
                          material: (_, _) => MaterialProgressIndicatorData(color: isDark ? Colors.black : Colors.white),
                        )
                      : Text(
                          _isLogin ? 'Sign In' : AppBranding.signupCta,
                          style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.1),
                        ),
                ),
              ),
              const SizedBox(height: 32),
              PlatformTextButton(
                onPressed: () => setState(() {
                  _isLogin = !_isLogin;
                  _emailController.clear();
                  _passwordController.clear();
                  _firstNameController.clear();
                  _lastNameController.clear();
                }),
                child: RichText(
                  text: TextSpan(
                    style: GoogleFonts.jost(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 14),
                    children: [
                      TextSpan(text: _isLogin ? "Don't have an account? " : "Already signed up? "),
                      TextSpan(
                        text: _isLogin ? 'Sign Up' : 'Log In',
                        style: TextStyle(
                          color: goldColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    bool hasError = false,
    required bool isDark,
  }) {
    final surfaceColor = isDark ? AppTheme.surfaceDark : Colors.white;
    
    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasError ? Colors.red.withValues(alpha: 0.5) : (isDark ? Colors.white.withValues(alpha: 0.05) : Colors.transparent),
          width: 1.5,
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: hasError 
                ? Colors.red.withValues(alpha: 0.05) 
                : Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: PlatformTextField(
        controller: controller,
        obscureText: obscureText,
        hintText: label,
        style: TextStyle(color: isDark ? Colors.white : Colors.black),
        material: (_, _) => MaterialTextFieldData(
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: hasError ? Colors.red[300] : (isDark ? Colors.grey[600] : Colors.grey[400])),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
            hintStyle: TextStyle(color: isDark ? Colors.grey[600] : Colors.grey[400]),
          ),
        ),
        cupertino: (_, _) => CupertinoTextFieldData(
          prefix: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Icon(icon, color: hasError ? Colors.red[300] : (isDark ? Colors.grey[600] : Colors.grey[400]), size: 20),
          ),
          padding: const EdgeInsets.all(20),
          placeholderStyle: TextStyle(color: isDark ? Colors.grey[600] : Colors.grey[400]),
          decoration: const BoxDecoration(
            border: Border.fromBorderSide(BorderSide.none),
          ),
        ),
      ),
    );
  }
}
