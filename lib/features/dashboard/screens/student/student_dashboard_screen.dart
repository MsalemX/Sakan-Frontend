import 'package:flutter/material.dart';
import '../../../../core/models/user_model.dart';
import '../../widgets/student/home_tab.dart';
import '../../widgets/student/browse_housings_tab.dart';
import '../../widgets/student/bookings_tab.dart';
import '../../widgets/student/interviews_tab.dart';
import '../../widgets/shared/profile_tab.dart';

class StudentDashboardScreen extends StatefulWidget {
  final UserModel user;
  final String token;

  const StudentDashboardScreen({
    super.key,
    required this.user,
    required this.token,
  });

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      HomeTab(
        user: widget.user, 
        token: widget.token,
        onViewAll: () => setState(() => _currentIndex = 1),
      ),
      BrowseHousingsTab(token: widget.token),
      BookingsTab(token: widget.token),
      InterviewsTab(token: widget.token),
      ProfileTab(user: widget.user, token: widget.token),
    ];

    return Scaffold(
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: IndexedStack(
          index: _currentIndex,
          children: tabs,
        ),
      ),
      bottomNavigationBar: Directionality(
        textDirection: TextDirection.rtl,
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFF3E7C78),
          unselectedItemColor: Colors.grey,
          selectedLabelStyle: const TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.bold,
          ),
          unselectedLabelStyle: const TextStyle(fontFamily: 'Cairo'),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'الرئيسية',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.explore_outlined),
              activeIcon: Icon(Icons.explore),
              label: 'تصفح السكنات',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today_outlined),
              activeIcon: Icon(Icons.calendar_today),
              label: 'حجوزاتي',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.handshake_outlined),
              activeIcon: Icon(Icons.handshake),
              label: 'المقابلات',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'حسابي',
            ),
          ],
        ),
      ),
    );
  }
}
