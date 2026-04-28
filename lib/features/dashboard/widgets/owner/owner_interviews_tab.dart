import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import 'package:sakan/core/models/interview_model.dart';
import 'package:sakan/core/services/api_service.dart';
import 'package:sakan/features/dashboard/screens/common/interview_details_screen.dart';

class OwnerInterviewsTab extends StatefulWidget {
  final String token;

  const OwnerInterviewsTab({super.key, required this.token});

  @override
  State<OwnerInterviewsTab> createState() => _OwnerInterviewsTabState();
}

class _OwnerInterviewsTabState extends State<OwnerInterviewsTab> {
  List<InterviewModel> _interviews = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchInterviews();
  }

  Future<void> _fetchInterviews() async {
    setState(() => _isLoading = true);
    final result = await ApiService.getInterviews(widget.token, isOwner: true);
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'فشل جلب المقابلات'),
            backgroundColor: Colors.red,
          ),
        );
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

  Future<void> _updateResult(InterviewModel interview, String result) async {
    final TextEditingController notesController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(
            result == 'passed' ? 'تأكيد قبول الطالب' : 'تأكيد رفض الطلب',
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                result == 'passed'
                    ? 'هل أنت متأكد من قبول الطالب؟ سيتم إنشاء حجز رسمي لهذا المسكن.'
                    : 'هل أنت متأكد من رفض الطلب بعد المقابلة؟',
                style: const TextStyle(fontFamily: 'Cairo'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: notesController,
                maxLines: 3,
                textAlign: TextAlign.right,
                decoration: const InputDecoration(
                  hintText: 'ملاحظات إضافية (اختياري)',
                  hintStyle: TextStyle(fontFamily: 'Cairo', fontSize: 13),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'إلغاء',
                style: TextStyle(fontFamily: 'Cairo', color: Colors.grey),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                'تأكيد',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  color: result == 'passed' ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      setState(() => _isLoading = true);
      final apiResult = await ApiService.updateInterviewResult(
        interviewId: interview.id,
        result: result,
        notes: notesController.text,
        token: widget.token,
      );

      if (mounted) {
        if (apiResult['success']) {
          _fetchInterviews();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(apiResult['message']),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(apiResult['message']),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _rescheduleInterview(InterviewModel interview) async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: Color(0xFF3E7C78)),
        ),
        child: child!,
      ),
    );

    if (pickedDate == null) return;

    TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
    );

    if (pickedTime == null) return;

    final finalDateTime = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    setState(() => _isLoading = true);
    final result = await ApiService.updateInterviewDate(
      interviewId: interview.id,
      date: finalDateTime.toIso8601String(),
      token: widget.token,
    );

    if (mounted) {
      if (result['success']) {
        _fetchInterviews();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تأجيل المقابلة بنجاح'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: Colors.red,
          ),
        );
      }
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
              color: const Color(0xFF3E7C78),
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
                          'لا توجد مقابلات مجدولة',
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
      color: const Color(0xFFB5C9C7),
      child: Column(
        children: [
          const Text(
            'إدارة المقابلات',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              fontFamily: 'Cairo',
              color: Color(0xFF3E7C78),
            ),
          ),
          const SizedBox(height: 16),
          const TabBar(
            indicatorColor: Color(0xFF3E7C78),
            indicatorWeight: 4,
            labelColor: Color(0xFF3E7C78),
            unselectedLabelColor: Colors.grey,
            labelStyle: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              fontFamily: 'Cairo',
            ),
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
      color: const Color(0xFF3E7C78),
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: interviews.length,
        separatorBuilder: (context, index) => const SizedBox(height: 15),
        itemBuilder: (context, index) => _buildInterviewCard(interviews[index]),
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
          color = const Color(0xFF3E7C78); // Blue-ish Teal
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
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2), width: 1),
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
    final studentName = interview.studentDisplayName;
    final String? imageUrl = housing?.imageUrls.isNotEmpty == true
        ? housing?.imageUrls.first
        : null;

    String dateString = 'تاريخ غير متوفر';
    try {
      final date = DateTime.tryParse(interview.scheduledAt);
      if (date != null) {
        dateString =
            intl.DateFormat('d MMMM yyyy - hh:mm', 'ar').format(date) +
            (date.hour < 12 ? ' صباحاً' : ' مساءً');
      } else {
        dateString = interview.scheduledAt;
      }
    } catch (_) {
      dateString = interview.scheduledAt;
    }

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
          _fetchInterviews();
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(15),
                  ),
                  child: imageUrl != null
                      ? Image.network(
                          imageUrl,
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                height: 160,
                                width: double.infinity,
                                color: Colors.grey[200],
                                child: const Icon(
                                  Icons.apartment,
                                  size: 50,
                                  color: Colors.grey,
                                ),
                              ),
                        )
                      : Container(
                          height: 160,
                          width: double.infinity,
                          color: Colors.grey[200],
                          child: const Icon(
                            Icons.apartment,
                            size: 50,
                            color: Colors.grey,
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
                    studentName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Cairo',
                      color: Color(0xFF3E7C78),
                    ),
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    housing?.title ?? '',
                    style: const TextStyle(fontFamily: 'Cairo', fontSize: 13),
                    textAlign: TextAlign.right,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (interview.status != 'completed')
                        InkWell(
                          onTap: () => _rescheduleInterview(interview),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8.0),
                            child: Icon(
                              Icons.edit_calendar,
                              size: 16,
                              color: Color(0xFF3E7C78),
                            ),
                          ),
                        ),
                      const Spacer(),
                      Text(
                        dateString,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          color: Colors.grey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.access_time,
                        size: 14,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if ((interview.result == null || interview.result == '') &&
                (interview.status == 'scheduled' ||
                    interview.status == 'pending' ||
                    interview.status == 'on_meeting'))
              Padding(
                padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _updateResult(interview, 'failed'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'رفض الطلب',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _updateResult(interview, 'passed'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'قبول الطالب',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.bold,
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
