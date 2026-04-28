import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/google_sign_in_service.dart';

class AuthProvider extends ChangeNotifier {
  UserModel? _user;
  String? _token;
  bool _isLoading = true;
  bool _isGoogleLoading = false; // حالة تحميل مستقلة لـ Google
  bool _isGuest = false;

  UserModel? get user => _user;
  String? get token => _token;
  bool get isLoading => _isLoading;
  bool get isGoogleLoading => _isGoogleLoading;
  bool get isAuthenticated => _token != null;
  bool get isGuest => _isGuest;

  AuthProvider() {
    _loadAuthData();
  }

  /// تحميل بيانات المصادقة من الذاكرة المحلية عند بدء التطبيق.
  Future<void> _loadAuthData() async {
    _token = await AuthService.getToken();
    _user = await AuthService.getUser();
    _isLoading = false;
    notifyListeners();
  }

  /// تسجيل الدخول العادي (Email + Password).
  Future<void> login(String token, UserModel user) async {
    _token = token;
    _user = user;
    _isGuest = false;
    await AuthService.saveAuthData(token, user);
    notifyListeners();
  }

  /// الدخول كضيف
  void loginAsGuest() {
    _isGuest = true;
    _token = null;
    _user = null;
    notifyListeners();
  }

  /// تسجيل الدخول بـ Google.
  ///
  /// يعيد رسالة خطأ إذا فشل، أو null إذا نجح.
  Future<String?> googleLogin() async {
    _isGoogleLoading = true;
    notifyListeners();

    final result = await GoogleSignInService.signIn();

    _isGoogleLoading = false;

    if (result.success && result.token != null && result.user != null) {
      _token = result.token;
      _user = result.user;
      _isGuest = false;
      notifyListeners();
      return null; // نجح تسجيل الدخول
    } else {
      notifyListeners();
      return result.errorMessage ?? 'فشل تسجيل الدخول بـ Google.';
    }
  }

  /// تحديث بيانات المستخدم (مثلاً بعد تعديل الملف الشخصي).
  Future<void> updateUser(UserModel updatedUser) async {
    _user = updatedUser;
    if (_token != null) {
      await AuthService.saveAuthData(_token!, updatedUser);
    }
    notifyListeners();
  }

  /// تسجيل الخروج الكامل (يمسح الجلسة ويُسجّل الخروج من Google إذا لزم).
  Future<void> logout() async {
    _token = null;
    _user = null;
    _isGuest = false;
    // تسجيل الخروج من Google إذا كان مسجلاً
    await GoogleSignInService.signOut();
    notifyListeners();
  }
}

