import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import 'package:sakan/core/models/interview_model.dart';
import 'package:sakan/core/services/api_service.dart';
import 'package:sakan/features/dashboard/screens/common/interview_details_screen.dart';

class InterviewsTab extends StatefulWidget {
  final String token;

  const InterviewsTab({super.key, required this.token});

  @override
  State<InterviewsTab> createState() => _InterviewsTabState();
}

class _InterviewsTabState extends State<InterviewsTab> {
  List<InterviewModel> _interviews = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchInterviews();
  }

  Future<void> _fetchInterviews() async {
    setState(() => _isLoading = true);
    final result = await ApiService.getInterviews(widget.token);
    if (mounted) {
      if (result['success']) {
        final List<InterviewModel> interviews = List<InterviewModel>.from(
          result['interviews'],
        );
        interviews.sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

        setState(() {
          _interviews = interviews;
          _isLoading = false;
        });

        // Background fetch for missing housing details to get images
        for (int i = 0; i < _interviews.length; i++) {
          final housing = _interviews[i].housing;
          if (housing != null &&
              (housing.images == null || housing.images!.isEmpty)) {
            _fetchHousingDetailsForInterview(i);
          }
        }
      } else {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _fetchHousingDetailsForInterview(int index) async {
    if (index >= _interviews.length) return;
    final interview = _interviews[index];
    final housing = interview.housing;
    if (housing == null) return;

    final result = await ApiService.getHousingById(housing.id, widget.token);
    if (mounted && result['success']) {
      setState(() {
        _interviews[index] = InterviewModel(
          id: interview.id,
          bookingRequestId: interview.bookingRequestId,
          scheduledAt: interview.scheduledAt,
          result: interview.result,
          status: interview.status,
          notes: interview.notes,
          student: interview.student,
          studentName: interview.studentName,
          housing: result['housing'],
          bookingRequest: interview.bookingRequest,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: Container(
              color: const Color(0xFF4A7674),
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : TabBarView(
                      children: [
                        _buildInterviewsList(
                          _interviews
                              .where(
                                (i) =>
                                    i.result != 'passed' &&
                                    i.result != 'failed',
                              )
                              .toList(),
                          'لا توجد مقابلات قادمة',
                        ),
                        _buildInterviewsList(
                          _interviews
                              .where(
                                (i) =>
                                    i.result == 'passed' ||
                                    i.result == 'failed',
                              )
                              .toList(),
                          'لا توجد مقابلات سابقة',
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.only(top: 50),
      color: const Color(0xFFC7D6D5), // Light teal background as seen in image
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Icon(Icons.arrow_back, color: Color(0xFF4A7674)),
                const Text(
                  'المقابلات',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Cairo',
                    color: Color(0xFF4A7674),
                  ),
                ),
                const SizedBox(width: 24),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const TabBar(
            indicatorColor: Color(0xFF4A7674),
            indicatorWeight: 4,
            labelColor: Color(0xFF4A7674),
            unselectedLabelColor: Colors.grey,
            labelStyle: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              fontFamily: 'Cairo',
            ),
            unselectedLabelStyle: TextStyle(fontSize: 16, fontFamily: 'Cairo'),
            tabs: [
              Tab(text: 'القادمة'),
              Tab(text: 'السابقة'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInterviewsList(
    List<InterviewModel> interviews,
    String emptyMsg,
  ) {
    if (interviews.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.handshake_outlined,
              size: 60,
              color: Colors.white.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text(
              emptyMsg,
              style: const TextStyle(
                color: Colors.white70,
                fontFamily: 'Cairo',
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchInterviews,
      color: const Color(0xFF4A7674),
      child: ListView.separated(
        padding: const EdgeInsets.all(24),
        itemCount: interviews.length,
        separatorBuilder: (context, index) => const SizedBox(height: 24),
        itemBuilder: (context, index) {
          return _buildInterviewCard(interviews[index]);
        },
      ),
    );
  }

  Widget _buildStatusBadge(String? status, String? result) {
    String label = 'غير محدد';
    Color color = Colors.grey;
    IconData icon = Icons.info_outline;

    if (result == 'passed') {
      label = 'تم القبول';
      color = Colors.green;
      icon = Icons.check_circle;
    } else if (result == 'failed') {
      label = 'تم الرفض';
      color = Colors.red;
      icon = Icons.cancel;
    } else {
      switch (status) {
        case 'scheduled':
          label = 'مجدولة';
          color = const Color(0xFF3E7C78);
          icon = Icons.calendar_today;
          break;
        case 'pending':
          label = 'قيد الانتظار';
          color = Colors.orange;
          icon = Icons.hourglass_empty;
          break;
        case 'on_meeting':
          label = 'قيد المقابلة';
          color = Colors.purple;
          icon = Icons.videocam;
          break;
        case 'completed':
          label = 'تمت المقابلة';
          color = Colors.teal;
          icon = Icons.done_all;
          break;
        case 'cancelled':
          label = 'ملغاة';
          color = Colors.red;
          icon = Icons.close;
          break;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInterviewCard(InterviewModel interview) {
    final housing = interview.housing ?? interview.bookingRequest?.housing;
    final housingTitle = housing?.title ?? 'سكن غير معروف';
    final String? imageUrl = housing?.imageUrls.isNotEmpty == true
        ? housing?.imageUrls.first
        : null;

    final String rawDate = interview.scheduledAt;
    String dateString = 'تاريخ غير متوفر';
    String timeString = '';

    if (rawDate.isNotEmpty) {
      try {
        DateTime? date = DateTime.tryParse(rawDate);
        if (date == null) {
          final cleanDate = rawDate.split('.').first;
          date = DateTime.tryParse(cleanDate.replaceAll(' ', 'T'));
        }

        if (date != null) {
          dateString = intl.DateFormat('d MMMM yyyy', 'ar').format(date);
          timeString =
              intl.DateFormat('hh:mm', 'ar').format(date) +
              (date.hour < 12 ? ' صباحاً' : ' مساءً');
        } else {
          if (!rawDate.contains('T') &&
              !rawDate.contains(':') &&
              rawDate.length > 5) {
            dateString = rawDate;
          } else {
            dateString = 'تاريخ غير معروف';
          }
        }
      } catch (e) {
        debugPrint('Interview date parsing error: $e');
        dateString = rawDate.length > 5 ? rawDate : 'تاريخ غير معروف';
      }
    }

    final String combined = timeString.isNotEmpty
        ? '$dateString، $timeString'
        : dateString;

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => InterviewDetailsScreen(
              interview: interview,
              token: widget.token,
              isOwner: false,
            ),
          ),
        );
        if (result == true) {
          _fetchInterviews();
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(15),
                  ),
                  child: SizedBox(
                    height: 160,
                    width: double.infinity,
                    child: imageUrl != null
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                                  color: Colors.grey[200],
                                  child: const Icon(
                                    Icons.apartment,
                                    size: 50,
                                    color: Colors.grey,
                                  ),
                                ),
                          )
                        : Container(
                            color: Colors.grey[200],
                            child: const Icon(
                              Icons.apartment,
                              size: 50,
                              color: Colors.grey,
                            ),
                          ),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: _buildStatusBadge(interview.status, interview.result),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    housingTitle,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Cairo',
                      color: Color(0xFF4A7674),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Text(
                        combined,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                          fontFamily: 'Cairo',
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.calendar_today,
                        size: 14,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(thickness: 1),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 45,
                    child: ElevatedButton(
                      onPressed: () async {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => InterviewDetailsScreen(
                              interview: interview,
                              token: widget.token,
                              isOwner: false,
                            ),
                          ),
                        );
                        if (result == true) {
                          _fetchInterviews();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF3E7C78),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'تفاصيل المقابلة',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Cairo',
                          color: Colors.white,
                        ),
                      ),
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
