import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/auth_provider.dart';

/// SocialLoginButtons
///
/// ويدجت يعرض أزرار تسجيل الدخول الاجتماعي (Google حالياً).
/// يتفاعل مع AuthProvider لبدء عملية تسجيل الدخول.
class SocialLoginButtons extends StatelessWidget {
  const SocialLoginButtons({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ─── فاصل "أو" ───────────────────────────────────────────────────────
        Row(
          children: [
            const Expanded(child: Divider(color: Color(0xFFCCCCCC))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'أو',
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontFamily: 'Cairo',
                  fontSize: 13,
                ),
              ),
            ),
            const Expanded(child: Divider(color: Color(0xFFCCCCCC))),
          ],
        ),
        const SizedBox(height: 16),

        // ─── زر Google Sign-In ─────────────────────────────────────────────
        Consumer<AuthProvider>(
          builder: (context, authProvider, _) {
            return _GoogleSignInButton(
              isLoading: authProvider.isGoogleLoading,
              onPressed: () => _handleGoogleSignIn(context),
            );
          },
        ),
      ],
    );
  }

  /// معالج حدث الضغط على زر Google
  Future<void> _handleGoogleSignIn(BuildContext context) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    // بدء تسجيل الدخول بـ Google
    final String? errorMessage = await authProvider.googleLogin();

    // التأكد من أن الـ widget لا يزال موجوداً في الشجرة
    if (!context.mounted) return;

    if (errorMessage != null) {
      // عرض رسالة الخطأ للمستخدم
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  errorMessage,
                  style: const TextStyle(fontFamily: 'Cairo'),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
    // إذا نجح تسجيل الدخول، AuthProvider سيُخطر المستمعين وسينتقل التطبيق تلقائياً
  }
}

// ─── زر Google المخصص ──────────────────────────────────────────────────────
class _GoogleSignInButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onPressed;

  const _GoogleSignInButton({
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFFDDDDDD), width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: Colors.white,
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF3E7C78)),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // أيقونة Google (من assets أو SVG)
                  Image.asset(
                    'assets/icons/google.png',
                    width: 24,
                    height: 24,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'تسجيل الدخول بـ Google',
                    style: TextStyle(
                      color: Color(0xFF444444),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Cairo',
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
