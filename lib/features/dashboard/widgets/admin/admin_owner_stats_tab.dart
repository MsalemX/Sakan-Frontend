import 'package:flutter/material.dart';
import '../../../../core/services/api_service.dart';

class AdminOwnerStatsTab extends StatefulWidget {
  final String token;

  const AdminOwnerStatsTab({super.key, required this.token});

  @override
  State<AdminOwnerStatsTab> createState() => _AdminOwnerStatsTabState();
}

class _AdminOwnerStatsTabState extends State<AdminOwnerStatsTab> {
  List<dynamic> _ownerStats = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchStats();
  }

  Future<void> _fetchStats() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await ApiService.getOwnerStats(widget.token);

    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result['success']) {
          _ownerStats = result['stats'];
        } else {
          _errorMessage = result['message'];
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF377375),
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Colors.white))
                  : _ownerStats.isEmpty
                      ? _buildEmptyState()
                      : _buildStatsList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _fetchStats,
          ),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'إحصائيات الملاك',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Cairo',
                ),
              ),
              Text(
                'تتبع أداء جميع ملاك السكن في النظام',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontFamily: 'Cairo',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: _ownerStats.length,
      itemBuilder: (context, index) {
        final stat = _ownerStats[index];
        return _buildOwnerCard(stat);
      },
    );
  }

  Widget _buildOwnerCard(dynamic stat) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF377375).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'ID: ${stat['owner_id']}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF377375),
                  ),
                ),
              ),
              const Spacer(),
              Text(
                stat['owner_name'] ?? 'مالك سكن',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Cairo',
                  color: Color(0xFF1F2937),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 20),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 15,
            mainAxisSpacing: 15,
            childAspectRatio: 2.2,
            children: [
              _buildStatItem(
                'إجمالي السكنات',
                '${stat['total_housings']}',
                Icons.home_work_outlined,
                const Color(0xFFDBEAFE),
                const Color(0xFF2563EB),
              ),
              _buildStatItem(
                'طلبات موافق عليها',
                '${stat['approved_requests']}',
                Icons.check_circle_outline,
                const Color(0xFFD1FAE5),
                const Color(0xFF059669),
              ),
              _buildStatItem(
                'المقابلات المنظمة',
                '${stat['interviews']}',
                Icons.calendar_month_outlined,
                const Color(0xFFF3E8FF),
                const Color(0xFF9333EA),
              ),
              _buildStatItem(
                'التقييمات المستلمة',
                '${stat['ratings']}',
                Icons.star_outline,
                const Color(0xFFFEF3C7),
                const Color(0xFFD97706),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color bgColor, Color iconColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor.withOpacity(0.3),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: iconColor,
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10,
                  fontFamily: 'Cairo',
                  color: Colors.black54,
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
          Icon(icon, color: iconColor, size: 20),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.bar_chart, size: 80, color: Colors.white70),
          const SizedBox(height: 16),
          Text(
            _errorMessage ?? 'لا توجد بيانات متاحة حالياً',
            style: const TextStyle(
              color: Colors.white,
              fontFamily: 'Cairo',
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}
