import 'package:flutter/material.dart';
import '../../../../core/models/user_model.dart';
import '../../widgets/owner/owner_home_tab.dart';
import '../../widgets/owner/owner_housings_tab.dart';
import '../../widgets/owner/owner_bookings_tab.dart';
import '../../widgets/owner/owner_interviews_tab.dart';
import '../../widgets/shared/profile_tab.dart';

class OwnerDashboardScreen extends StatefulWidget {
  final UserModel user;
  final String token;

  const OwnerDashboardScreen({
    super.key,
    required this.user,
    required this.token,
  });

  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      OwnerHomeTab(user: widget.user, token: widget.token),
      OwnerHousingsTab(token: widget.token),
      OwnerBookingsTab(token: widget.token),
      OwnerInterviewsTab(token: widget.token),
      ProfileTab(user: widget.user, token: widget.token),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FC),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: IndexedStack(
          index: _currentIndex,
          children: tabs,
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(30),
            topRight: Radius.circular(30),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(30),
            topRight: Radius.circular(30),
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: (index) => setState(() => _currentIndex = index),
              type: BottomNavigationBarType.fixed,
              selectedItemColor: const Color(0xFF3E7C78),
              unselectedItemColor: Colors.grey[400],
              backgroundColor: Colors.white,
              elevation: 0,
              selectedLabelStyle: const TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
              unselectedLabelStyle: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 12,
              ),
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home_outlined),
                  activeIcon: Icon(Icons.home),
                  label: 'الرئيسية',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.apartment_outlined),
                  activeIcon: Icon(Icons.apartment),
                  label: 'مساكني',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.receipt_long_outlined),
                  activeIcon: Icon(Icons.receipt_long),
                  label: 'الطلبات',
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
        ),
      ),
    );
  }
}
