import 'package:flutter/material.dart';
import '../../../../core/models/user_model.dart';
import '../../widgets/admin/admin_home_tab.dart';
import '../../widgets/admin/admin_users_tab.dart';
import '../../widgets/admin/admin_housing_verification_tab.dart';
import '../../widgets/admin/admin_owner_verification_tab.dart';
import '../../widgets/admin/admin_owner_stats_tab.dart';
import '../../widgets/shared/profile_tab.dart';

class AdminDashboardScreen extends StatefulWidget {
  final UserModel user;
  final String token;

  const AdminDashboardScreen({
    super.key,
    required this.user,
    required this.token,
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      AdminHomeTab(token: widget.token),
      AdminUsersTab(token: widget.token),
      AdminOwnerStatsTab(token: widget.token),
      AdminOwnerVerificationTab(token: widget.token),
      AdminHousingVerificationTab(token: widget.token),
      ProfileTab(user: widget.user, token: widget.token),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: IndexedStack(
          index: _currentIndex,
          children: tabs,
        ),
        bottomNavigationBar: Container(
          height: 90,
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                0,
                Icons.dashboard_outlined,
                Icons.dashboard,
                'نظرة عامة',
              ),
              _buildNavItem(
                1,
                Icons.people_outline,
                Icons.people,
                'المستخدمين',
              ),

              _buildNavItem(
                3,
                Icons.verified_outlined,
                Icons.verified,
                'توثيق ملاك',
              ),
              _buildNavItem(4, Icons.house_outlined, Icons.house, 'توثيق سكن'),
              _buildNavItem(5, Icons.person_outline, Icons.person, 'حسابي'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    int index,
    IconData icon,
    IconData activeIcon,
    String label,
  ) {
    bool isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF377375) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isSelected ? activeIcon : icon,
              color: isSelected ? Colors.white : Colors.grey[400],
              size: 26,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? const Color(0xFF377375) : Colors.grey[600],
              fontSize: 10,
              fontFamily: 'Cairo',
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
