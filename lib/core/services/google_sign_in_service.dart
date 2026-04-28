import 'dart:convert';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import '../models/user_model.dart';
import 'auth_service.dart';
import 'notification_service.dart';

/// نتيجة عملية تسجيل الدخول بـ Google
class GoogleSignInResult {
  final bool success;
  final String? token;
  final UserModel? user;
  final String? errorMessage;

  const GoogleSignInResult({
    required this.success,
    this.token,
    this.user,
    this.errorMessage,
  });
}

/// GoogleSignInService
///
/// مسؤول عن:
/// 1. بدء عملية تسجيل الدخول بـ Google
/// 2. جلب idToken من Google
/// 3. إرسال البيانات إلى Laravel API
/// 4. حفظ التوكن والمستخدم محلياً
class GoogleSignInService {
  // ─── إعداد GoogleSignIn ────────────────────────────────────────────────────
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    // هام جداً: استخدم هنا الـ "Web Client ID" من Google Cloud
    // لكي يتمكن جوجل من إصدار idToken للباكند
    clientId:
        '64833943515-0g5r2h7tt5hov2fenrese74qp0vnn0ps.apps.googleusercontent.com',
    scopes: ['email', 'profile'],
  );

  // ─── Base URL للـ Laravel API ───────────────────────────────────────────────
  // تم التحديث ليتوافق مع الـ IP الجديد الخاص بك
  static const String _baseUrl = 'http://10.145.122.77:8000/api';

  // ─── تسجيل الدخول بـ Google ─────────────────────────────────────────────────
  /// يبدأ عملية Google Sign-In الكاملة وينهيها بـ token من Laravel.
  ///
  /// الخطوات:
  /// 1. فتح نافذة Google للاختيار
  /// 2. جلب idToken من Google
  /// 3. إرسال البيانات إلى /api/auth/google
  /// 4. حفظ التوكن والمستخدم
  static Future<GoogleSignInResult> signIn() async {
    try {
      // --- الخطوة 1: بدء تسجيل الدخول بـ Google ---
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      // المستخدم ألغى عملية تسجيل الدخول
      if (googleUser == null) {
        return const GoogleSignInResult(
          success: false,
          errorMessage: 'تم إلغاء تسجيل الدخول.',
        );
      }

      // --- الخطوة 2: جلب Authentication من Google ---
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final String? idToken = googleAuth.idToken;

      // التأكد من وجود idToken
      if (idToken == null) {
        return const GoogleSignInResult(
          success: false,
          errorMessage: 'فشل جلب بيانات المصادقة من Google.',
        );
      }

      // --- الخطوة 3: إرسال البيانات إلى Laravel API ---
      final response = await http
          .post(
            Uri.parse('$_baseUrl/auth/google'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'id_token': idToken, // للتحقق الآمن في Laravel
              'name': googleUser.displayName ?? '',
              'email': googleUser.email,
              'google_id': googleUser.id,
              'avatar': googleUser.photoUrl, // صورة الملف الشخصي (قد تكون null)
              'fcm_token':
                  await NotificationService.getFCMToken(), // إرسال توكن الإشعارات
            }),
          )
          .timeout(const Duration(seconds: 30));

      final Map<String, dynamic> responseData = jsonDecode(response.body);

      // --- الخطوة 4: معالجة الاستجابة ---
      if (response.statusCode == 200 && responseData['success'] == true) {
        final String token = responseData['token'];
        final UserModel user = UserModel.fromJson(responseData['user']);

        // حفظ بيانات الجلسة محلياً
        await AuthService.saveAuthData(token, user);

        return GoogleSignInResult(success: true, token: token, user: user);
      } else {
        // تسجيل خروج من Google إذا فشل الـ API
        await _googleSignIn.signOut();

        return GoogleSignInResult(
          success: false,
          errorMessage: responseData['message'] ?? 'فشل تسجيل الدخول.',
        );
      }
    } on http.ClientException catch (e) {
      await _googleSignIn.signOut();
      return GoogleSignInResult(
        success: false,
        errorMessage: 'خطأ في الاتصال بالخادم: ${e.message}',
      );
    } catch (e) {
      await _googleSignIn.signOut();
      return GoogleSignInResult(
        success: false,
        errorMessage: 'حدث خطأ غير متوقع: $e',
      );
    }
  }

  // ─── تسجيل خروج من Google ──────────────────────────────────────────────────
  /// يُسجّل الخروج من Google ويمسح بيانات الجلسة المحلية.
  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    await AuthService.clearAuthData();
  }

  // ─── تسجيل دخول صامت (Auto Login) ─────────────────────────────────────────
  /// يحاول تسجيل دخول المستخدم تلقائياً إذا كان مسجلاً سابقاً.
  /// يُستدعى عند بدء التطبيق.
  ///
  /// Returns null إذا لم يكن المستخدم مسجلاً سابقاً بـ Google.
  static Future<GoogleSignInAccount?> signInSilently() async {
    return await _googleSignIn.signInSilently();
  }

  // ─── التحقق إذا كان المستخدم مسجل دخولاً حالياً ───────────────────────────
  static Future<bool> isSignedIn() async {
    return await _googleSignIn.isSignedIn();
  }
}
