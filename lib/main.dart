import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/providers/auth_provider.dart';
import 'features/auth/login/presentation/login_screen.dart';
import 'features/dashboard/screens/admin/admin_dashboard_screen.dart';
import 'features/dashboard/screens/owner/owner_dashboard_screen.dart';
import 'features/dashboard/screens/student/student_dashboard_screen.dart';
import 'features/dashboard/screens/guest_dashboard_screen.dart';

import 'package:intl/date_symbol_data_local.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await NotificationService.initialize();
  await initializeDateFormatting('ar', null);
  runApp(
    MultiProvider(
      providers: [ChangeNotifierProvider(create: (_) => AuthProvider())],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'سكن',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3E7C78)),
        useMaterial3: true,
        fontFamily: 'Cairo',
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        if (auth.isLoading) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFF3E7C78)),
            ),
          );
        }

        if (!auth.isAuthenticated && !auth.isGuest) {
          return const LoginScreen();
        }

        if (auth.isGuest) {
          return const GuestDashboardScreen();
        }

        final role = auth.user?.role?.name;
        if (role == 'Admin') {
          return AdminDashboardScreen(user: auth.user!, token: auth.token!);
        } else if (role == 'Housing Owner') {
          return OwnerDashboardScreen(user: auth.user!, token: auth.token!);
        } else {
          return StudentDashboardScreen(user: auth.user!, token: auth.token!);
        }
      },
    );
  }
}
