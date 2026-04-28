import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import 'package:sakan/core/models/booking_model.dart';
import 'package:sakan/core/models/interview_model.dart';
import 'package:sakan/core/models/user_model.dart';
import 'package:sakan/core/services/api_service.dart';
import 'package:sakan/features/dashboard/screens/common/interview_details_screen.dart';
import 'package:sakan/features/dashboard/screens/shared/notifications_screen.dart';

class OwnerHomeTab extends StatefulWidget {
  final UserModel user;
  final String token;

  const OwnerHomeTab({super.key, required this.user, required this.token});

  @override
  State<OwnerHomeTab> createState() => _OwnerHomeTabState();
}

class _OwnerHomeTabState extends State<OwnerHomeTab> {
  bool _isLoading = true;
  int _housingsCount = 0;
  int _bookingsCount = 0;
  int _interviewsCount = 0;
  double _averageRating = 4.8;
  List<InterviewModel> _interviews = [];
  List<BookingRequestModel> _recentBookings = [];
  int _activeTab = 0; // 0 for Booking Requests, 1 for Upcoming Interviews

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  Future<void> _fetchDashboardData() async {
    setState(() => _isLoading = true);
    try {
      // 1. Fetch Housings
      final housingsResult = await ApiService.getHousings(widget.token);
      if (housingsResult['success']) {
        _housingsCount = (housingsResult['housings'] as List).length;
      }

      // 2. Fetch Bookings
      final bookingsResult = await ApiService.getBookingRequests(widget.token);
      if (bookingsResult['success']) {
        _recentBookings = bookingsResult['bookings'];
        _bookingsCount = _recentBookings.length;
      }

      // 3. Fetch Interviews
      final interviewsResult = await ApiService.getInterviews(
        widget.token,
        isOwner: true,
      );
      if (interviewsResult['success']) {
        _interviews = interviewsResult['interviews'];
        _interviewsCount = _interviews.length;
      }
    } catch (e) {
      debugPrint('Error fetching dashboard data: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchDashboardData,
      color: const Color(0xFF3E7C78),
      child: Container(
        color: const Color(0xFF3E7C78),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 50),
              _buildHeader(),
              const SizedBox(height: 30),
              _buildStatsGrid(),
              const SizedBox(height: 30),
              _buildActivitySection(),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const NotificationsScreen(),
              ),
            );
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: Color(0xFF3E7C78),
              size: 24,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text(
                'مرحباً بك',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontFamily: 'Cairo',
                ),
              ),
              Text(
                'أهلاً بك، ${widget.user.name.split(' ').first}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Cairo',
                ),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        Stack(
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withOpacity(0.5),
                  width: 1,
                ),
              ),
              child: CircleAvatar(
                radius: 25,
                backgroundColor: Colors.white24,
                backgroundImage: widget.user.profileImage != null
                    ? NetworkImage(
                        ApiService.getImageUrl(widget.user.profileImage)!,
                      )
                    : null,
                child: widget.user.profileImage == null
                    ? const Icon(Icons.person, color: Colors.white, size: 30)
                    : null,
              ),
            ),
            Positioned(
              right: 0,
              bottom: 5,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: Colors.greenAccent[400],
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 15,
      mainAxisSpacing: 15,
      childAspectRatio: 1.1,
      children: [
        _buildStatCard(
          'إجمالي المساكن',
          _housingsCount.toString(),
          Icons.business_rounded,
          const Color(0xFFE3F2FD),
          const Color(0xFF2196F3),
        ),
        _buildStatCard(
          'الطلبات النشطة',
          _bookingsCount.toString(),
          Icons.assignment_turned_in_rounded,
          const Color(0xFFFFF3E0),
          const Color(0xFFFF9800),
        ),
        _buildStatCard(
          'التقييمات',
          _averageRating.toString(),
          Icons.star_rounded,
          const Color(0xFFFFF8E1),
          const Color(0xFFFFC107),
        ),
        _buildStatCard(
          'المقابلات',
          _interviewsCount.toString(),
          Icons.videocam_rounded,
          const Color(0xFFF3E5F5),
          const Color(0xFF9C27B0),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color bgColor,
    Color iconColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              fontFamily: 'Cairo',
              color: Color(0xFF2D3142),
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 12,
              fontFamily: 'Cairo',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivitySection() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: () {},
              child: const Text(
                'عرض الكل',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Cairo',
                  fontSize: 14,
                ),
              ),
            ),
            const Text(
              'نظرة عامة على النشاط',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'Cairo',
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _activeTab = 1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _activeTab == 1
                          ? Colors.white
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'المقابلات القادمة',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.bold,
                        color: _activeTab == 1
                            ? const Color(0xFF3E7C78)
                            : Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _activeTab = 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _activeTab == 0
                          ? Colors.white
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'طلبات الحجز',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.bold,
                        color: _activeTab == 0
                            ? const Color(0xFF3E7C78)
                            : Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _buildActivityContent(),
      ],
    );
  }

  Widget _buildActivityContent() {
    if (_activeTab == 0) {
      return _buildBookingsList();
    } else {
      return _buildInterviewsList();
    }
  }

  Widget _buildBookingsList() {
    final pending = _recentBookings
        .where((b) => b.status == 'pending')
        .toList();

    if (pending.isEmpty) {
      return _buildEmptyState(
        'لا توجد طلبات حجز جديدة حالياً',
        Icons.snippet_folder_rounded,
      );
    }

    return Column(
      children: pending
          .take(3)
          .map((booking) => _buildBookingMinimalCard(booking))
          .toList(),
    );
  }

  Widget _buildInterviewsList() {
    final upcoming = _interviews
        .where((i) => i.result == null || i.result == '')
        .toList();

    if (upcoming.isEmpty) {
      return _buildEmptyState(
        'لا توجد مقابلات قادمة حالياً',
        Icons.calendar_today_rounded,
      );
    }

    return Column(
      children: upcoming
          .take(3)
          .map((interview) => _buildInterviewMinimalCard(interview))
          .toList(),
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.grey[300], size: 50),
          const SizedBox(height: 15),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingMinimalCard(BookingRequestModel booking) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: booking.housing?.imageUrls.isNotEmpty == true
                ? Image.network(
                    booking.housing!.imageUrls.first,
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                  )
                : Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.timer_outlined,
                      color: Colors.orange,
                      size: 20,
                    ),
                  ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  booking.studentName ?? 'طالب جديد',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Cairo',
                    fontSize: 14,
                  ),
                ),
                Text(
                  booking.housing?.title ?? '',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                    fontFamily: 'Cairo',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInterviewMinimalCard(InterviewModel interview) {
    DateTime? date = DateTime.tryParse(interview.scheduledAt);
    String dateStr = date != null
        ? intl.DateFormat('d MMMM - hh:mm', 'ar').format(date)
        : interview.scheduledAt;

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => InterviewDetailsScreen(
              interview: interview,
              token: widget.token,
              isOwner: true,
            ),
          ),
        );
        if (result == true) {
          _fetchDashboardData();
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: interview.housing?.imageUrls.isNotEmpty == true
                  ? Image.network(
                      interview.housing!.imageUrls.first,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                    )
                  : (interview.bookingRequest?.housing?.imageUrls.isNotEmpty ==
                            true
                        ? Image.network(
                            interview.bookingRequest!.housing!.imageUrls.first,
                            width: 40,
                            height: 40,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3E7C78).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.event,
                              color: Color(0xFF3E7C78),
                              size: 20,
                            ),
                          )),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    interview.studentDisplayName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Cairo',
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    dateStr,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                      fontFamily: 'Cairo',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
