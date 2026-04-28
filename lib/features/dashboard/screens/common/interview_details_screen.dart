import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import 'package:sakan/core/models/housing_model.dart';
import 'package:sakan/core/models/interview_model.dart';
import 'package:sakan/core/services/api_service.dart';

class InterviewDetailsScreen extends StatefulWidget {
  final InterviewModel interview;
  final String token;
  final bool isOwner;

  const InterviewDetailsScreen({
    super.key,
    required this.interview,
    required this.token,
    this.isOwner = false,
  });

  @override
  State<InterviewDetailsScreen> createState() => _InterviewDetailsScreenState();
}

class _InterviewDetailsScreenState extends State<InterviewDetailsScreen> {
  late InterviewModel _interview;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _interview = widget.interview;
    _fetchHousingDetails();
  }

  Future<void> _fetchHousingDetails() async {
    final housing = _interview.housing ?? _interview.bookingRequest?.housing;
    final needsImages =
        housing != null && (housing.images == null || housing.images!.isEmpty);
    final needsOwnerName =
        housing != null &&
        (housing.ownerName == null || housing.ownerName!.isEmpty);

    if (needsImages || needsOwnerName) {
      final result = await ApiService.getHousingById(housing.id, widget.token);
      if (mounted && result['success']) {
        setState(() {
          _interview = InterviewModel(
            id: _interview.id,
            bookingRequestId: _interview.bookingRequestId,
            scheduledAt: _interview.scheduledAt,
            result: _interview.result,
            status: _interview.status,
            notes: _interview.notes,
            bookingRequest: _interview.bookingRequest,
            housing: result['housing'],
            student: _interview.student,
            studentName: _interview.studentName,
          );
        });
      }
    }
  }

  Future<void> _updateResult(String result) async {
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
        interviewId: _interview.id,
        result: result,
        notes: notesController.text,
        token: widget.token,
      );

      if (mounted) {
        if (apiResult['success']) {
          // Success - we might want to refresh the local interview object or just pop
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(apiResult['message']),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(
            context,
            true,
          ); // Return true to indicate status changed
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

  Future<void> _rescheduleInterview() async {
    if (!widget.isOwner) return;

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
      interviewId: _interview.id,
      date: finalDateTime.toIso8601String(),
      token: widget.token,
    );

    if (mounted) {
      if (result['success']) {
        // Update local object to reflect the new date immediately
        setState(() {
          _interview = InterviewModel(
            id: _interview.id,
            bookingRequestId: _interview.bookingRequestId,
            scheduledAt: finalDateTime.toIso8601String(),
            status: _interview.status,
            result: _interview.result,
            notes: _interview.notes,
            student: _interview.student,
            housing: _interview.housing,
            bookingRequest: _interview.bookingRequest,
          );
          _isLoading = false;
        });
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
    final housing = _interview.housing ?? _interview.bookingRequest?.housing;
    final String? imageUrl = housing?.imageUrls.isNotEmpty == true
        ? housing?.imageUrls.first
        : null;

    String dateString = 'تاريخ غير متاح';
    String timeString = '';
    try {
      final date = DateTime.tryParse(_interview.scheduledAt);
      if (date != null) {
        dateString = intl.DateFormat('d MMMM yyyy', 'ar').format(date);
        timeString =
            intl.DateFormat('hh:mm', 'ar').format(date) +
            (date.hour < 12 ? ' صباحاً' : ' مساءً');
      }
    } catch (_) {}

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF4A7674),
        body: Stack(
          children: [
            CustomScrollView(
              slivers: [
                _buildSliverAppBar(imageUrl),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildStatusCard(),
                        const SizedBox(height: 24),
                        _buildInfoSection('تفاصيل الموعد', [
                          _buildDetailRow(
                            Icons.calendar_today_outlined,
                            'التاريخ',
                            dateString,
                            isDateRow: true,
                          ),
                          _buildDetailRow(
                            Icons.access_time,
                            'الوقت',
                            timeString,
                          ),
                        ]),
                        const SizedBox(height: 24),
                        _buildInfoSection(
                          widget.isOwner ? 'بيانات الطالب' : 'بيانات المالك',
                          [
                            _buildDetailRow(
                              Icons.person_outline,
                              widget.isOwner ? 'اسم الطالب' : 'اسم المالك',
                              widget.isOwner
                                  ? _interview.studentDisplayName
                                  : (_interview.housing?.ownerName ??
                                        'مالك غير معروف'),
                            ),
                            if (widget.isOwner &&
                                _interview.student?['phone_number'] != null)
                              _buildDetailRow(
                                Icons.phone_android,
                                'رقم التواصل',
                                _interview.student!['phone_number'].toString(),
                              ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        _buildHousingCard(housing),
                        if (_interview.notes != null &&
                            _interview.notes!.isNotEmpty) ...[
                          const SizedBox(height: 24),
                          _buildInfoSection('ملاحظات المالك', [
                            Text(
                              _interview.notes!,
                              style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 14,
                                color: Colors.white70,
                              ),
                              textAlign: TextAlign.right,
                            ),
                          ]),
                        ],
                        const SizedBox(height: 120), // Space for bottom buttons
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (widget.isOwner &&
                (_interview.result == null ||
                    _interview.result == '' ||
                    _interview.result == 'pending' ||
                    _interview.result == 'none'))
              _buildBottomActions(),
            if (_isLoading)
              Container(
                color: Colors.black.withOpacity(0.4),
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
            // Back button
            Positioned(
              top: 40,
              right: 20,
              child: CircleAvatar(
                backgroundColor: const Color(0xFF4A7674).withOpacity(0.5),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(String? imageUrl) {
    return SliverAppBar(
      expandedHeight: 280,
      automaticallyImplyLeading: false,
      pinned: true,
      backgroundColor: const Color(0xFF3E7C78),
      flexibleSpace: FlexibleSpaceBar(
        background: Hero(
          tag: 'interview_image_${_interview.id}',
          child: imageUrl != null
              ? Image.network(imageUrl, fit: BoxFit.cover)
              : Container(
                  color: const Color(0xFF8BA9A7),
                  child: const Icon(
                    Icons.handshake_outlined,
                    size: 80,
                    color: Colors.white70,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    final bool isCompleted =
        _interview.result != null &&
        _interview.result != '' &&
        _interview.result != 'pending' &&
        _interview.result != 'none';
    final bool isPassed = _interview.result == 'passed';

    Color statusIconColor = Colors.white;
    String statusText = 'موعد مجدول';
    IconData statusIcon = Icons.calendar_month;

    if (isCompleted) {
      statusIconColor = isPassed ? Colors.greenAccent : Colors.redAccent;
      statusText = isPassed ? 'تم قبول الطالب' : 'تم الرفض';
      statusIcon = isPassed ? Icons.check_circle : Icons.cancel;
    } else {
      final status = _interview.status?.toLowerCase() ?? '';
      switch (status) {
        case 'scheduled':
          statusText = 'موعد مجدول';
          statusIcon = Icons.calendar_today;
          break;
        case 'pending':
          statusText = 'قيد الانتظار';
          statusIcon = Icons.hourglass_empty;
          break;
        case 'on_meeting':
          statusText = 'قيد المقابلة حالياً';
          statusIcon = Icons.videocam;
          break;
        case 'completed':
          statusText = 'تمت المقابلة';
          statusIcon = Icons.done_all;
          break;
        case 'cancelled':
          statusText = 'تم إلغاء الموعد';
          statusIcon = Icons.close;
          break;
        default:
          statusText = 'قيد الانتظار';
          statusIcon = Icons.hourglass_empty;
      }
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF8BA9A7),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(statusIcon, color: statusIconColor, size: 30),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'حالة المقابلة',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    color: Colors.white70,
                  ),
                ),
                Text(
                  statusText,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF8BA9A7),
        borderRadius: BorderRadius.circular(25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: Colors.white.withOpacity(0.1)),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    IconData icon,
    String label,
    String value, {
    bool isDateRow = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (isDateRow && widget.isOwner && _interview.status != 'completed')
            InkWell(
              onTap: _rescheduleInterview,
              child: const Padding(
                padding: EdgeInsets.only(right: 8.0, left: 16.0),
                child: Icon(
                  Icons.edit_calendar,
                  size: 20,
                  color: Colors.white70,
                ),
              ),
            ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13,
              color: Colors.white70,
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildHousingCard(HousingModel? housing) {
    if (housing == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF8BA9A7),
        borderRadius: BorderRadius.circular(25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'السكن المختار',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Hero(
                  tag: 'housing_image_${housing.id}',
                  child: housing.imageUrls.isNotEmpty
                      ? Image.network(
                          housing.imageUrls.first,
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          width: 100,
                          height: 100,
                          color: Colors.white.withOpacity(0.1),
                          child: const Icon(
                            Icons.apartment,
                            color: Colors.white70,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      housing.title,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),

                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3E7C78),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${housing.price} ر.ي / سنة',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF4A7674),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: () => _updateResult('failed'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.1),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                    side: BorderSide(color: Colors.white.withOpacity(0.3)),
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
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton(
                onPressed: () => _updateResult('passed'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3E7C78),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  elevation: 5,
                  shadowColor: Colors.black45,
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
    );
  }
}
