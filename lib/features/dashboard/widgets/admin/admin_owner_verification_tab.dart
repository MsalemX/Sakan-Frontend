import 'package:flutter/material.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/models/user_model.dart';
import '../../screens/admin/admin_owner_details_screen.dart';

class AdminOwnerVerificationTab extends StatefulWidget {
  final String token;

  const AdminOwnerVerificationTab({super.key, required this.token});

  @override
  State<AdminOwnerVerificationTab> createState() =>
      _AdminOwnerVerificationTabState();
}

class _AdminOwnerVerificationTabState extends State<AdminOwnerVerificationTab> {
  List<UserModel> _owners = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchPendingOwners();
  }

  Future<void> _fetchPendingOwners() async {
    setState(() => _isLoading = true);
    final result = await ApiService.getPendingOwners(widget.token);
    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result['success']) {
          _owners = result['owners'];
          // Only show message if it's mock data or connection error
          if (result['message'] != null &&
              (result.containsKey('is_mock') ||
                  result['message'].toString().contains('خطأ'))) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(result['message'])));
          }
        }
      });
    }
  }

  Future<void> _handleApproval(int userId, bool approve) async {
    setState(() => _isLoading = true);
    final result = approve
        ? await ApiService.approveOwner(userId, widget.token)
        : await ApiService.rejectOwner(userId, widget.token);
    if (mounted) {
      if (result['success']) {
        _fetchPendingOwners();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(result['message'])));
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(result['message'])));
      }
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
            const SizedBox(height: 10),
            _buildSearchBar(),
            const SizedBox(height: 20),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : _owners.isEmpty
                  ? _buildEmptyState()
                  : _buildOwnersList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Align(
        alignment: Alignment.centerRight,
        child: Text(
          'طلبات توثيق الملاك',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            fontFamily: 'Cairo',
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const TextField(
          textAlign: TextAlign.right,
          decoration: InputDecoration(
            hintText: 'بحث عن طلب...',
            hintStyle: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 16,
              color: Colors.grey,
            ),
            prefixIcon: Icon(Icons.search, size: 24, color: Color(0xFF377375)),
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          ),
        ),
      ),
    );
  }

  Widget _buildOwnersList() {
    return RefreshIndicator(
      onRefresh: _fetchPendingOwners,
      color: const Color(0xFF377375),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        itemCount: _owners.length,
        separatorBuilder: (context, index) => const SizedBox(height: 20),
        itemBuilder: (context, index) {
          final owner = _owners[index];
          return _buildOwnerCard(owner);
        },
      ),
    );
  }

  Widget _buildOwnerCard(UserModel owner) {
    return InkWell(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AdminOwnerDetailsScreen(
              owner: owner,
              token: widget.token,
            ),
          ),
        );
        if (result == true) {
          _fetchPendingOwners();
        }
      },
      borderRadius: BorderRadius.circular(32),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'قيد المراجعة',
                    style: TextStyle(
                      color: Color(0xFFD97706),
                      fontSize: 12,
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              owner.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Cairo',
                                fontSize: 20,
                                color: Color(0xFF1F2937),
                              ),
                            ),
                            Text(
                              owner.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 13,
                                fontFamily: 'Cairo',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE5E7EB),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.business,
                          color: Color(0xFF377375),
                          size: 32,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  _buildInfoRow(
                    'السجل التجاري',
                    owner.housingOwner?.commercialRegister ?? '48468464846',
                  ),
                  const SizedBox(height: 8),
                  _buildInfoRow(
                    'تاريخ الطلب',
                    '12 أكتوبر 2023',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFF377375),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF377375).withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: () => _handleApproval(owner.id, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        ' التوثيق',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () => _handleApproval(owner.id, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'رفض الطلب',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.left,
            style: const TextStyle(
              color: Color(0xFF1F2937),
              fontSize: 14,
              fontFamily: 'Cairo',
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          label,
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 13,
            fontFamily: 'Cairo',
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_search_outlined, size: 80, color: Colors.white54),
          SizedBox(height: 16),
          Text(
            'لا توجد طلبات توثيق حالياً',
            style: TextStyle(
              color: Colors.white70,
              fontFamily: 'Cairo',
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}
