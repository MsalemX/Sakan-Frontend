import 'dart:convert';
import 'package:flutter/material.dart';
import '../../../../core/models/booking_model.dart';
import '../../../../core/models/housing_model.dart';
import '../../../../core/services/api_service.dart';

class BookingDetailsScreen extends StatefulWidget {
  final BookingRequestModel booking;
  final String token;

  const BookingDetailsScreen({
    super.key,
    required this.booking,
    required this.token,
  });

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  bool _isLoading = false;
  late BookingRequestModel _booking;

  @override
  void initState() {
    super.initState();
    _booking = widget.booking;
    _fetchHousingDetails();
  }

  Future<void> _fetchHousingDetails() async {
    final housing = _booking.housing;
    if (housing == null) return;

    final needsImages = housing.images == null || housing.images!.isEmpty;
    final needsServices = housing.services == null || housing.services!.isEmpty;
    final hasUnresolvedServiceIds = 
        _booking.rawSelectedServiceIds?.isNotEmpty == true && 
        (_booking.selectedServices == null || _booking.selectedServices!.isEmpty);

    if (needsImages || needsServices || hasUnresolvedServiceIds) {
       final result = await ApiService.getHousingById(housing.id, widget.token);
       if (mounted && result['success']) {
         final HousingModel fetchedHousing = result['housing'];
         
         // Resolve raw service IDs -> names using fetched housing services
         List<Map<String, dynamic>>? resolvedServices = _booking.selectedServices;
         final rawIds = _booking.rawSelectedServiceIds;
         
         if ((resolvedServices == null || resolvedServices.isEmpty) && 
             rawIds != null && 
             rawIds.isNotEmpty) {
           final hServices = fetchedHousing.services;
           if (hServices != null && hServices.isNotEmpty) {
             resolvedServices = hServices
                 .where((s) => s.id != null && rawIds.contains(s.id))
                 .map((s) => {'name': s.name, 'extra_price': s.extraPrice})
                 .toList();
           }
         }

         setState(() {
           _booking = BookingRequestModel(
             id: _booking.id,
             housingId: _booking.housingId,
             userId: _booking.userId,
             studentId: _booking.studentId,
             startDate: _booking.startDate,
             endDate: _booking.endDate,
             status: _booking.status,
             studentName: _booking.studentName,
             createdAt: _booking.createdAt,
             student: _booking.student,
             housing: fetchedHousing,
             selectedServices: (resolvedServices != null && resolvedServices.isNotEmpty) 
                 ? resolvedServices 
                 : _booking.selectedServices,
             rawSelectedServiceIds: rawIds,
           );
         });
       }
    }
  }

  Future<void> _updateStatus(String status) async {
    setState(() => _isLoading = true);
    final result = await ApiService.updateBookingStatus(
      _booking.id,
      status,
      widget.token,
    );
    if (mounted) {
      if (result['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'])),
        );
        Navigator.pop(context, true);
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'])),
        );
      }
    }
  }

  Future<void> _updateInterviewResult(String result) async {
    // Note: To update interview result, we ideally need the interview ID.
    // If it's not in the booking model, we might need to fetch it first.
    // However, the backend updateResult snippet shows it takes interview ID.
    // For now, let's look for it in the booking data if available.
    
    final notesController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(
            result == 'passed' ? 'تأكيد قبول الطالب' : 'تأكيد رفض الطلب',
            style: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold),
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
              child: const Text('إلغاء', style: TextStyle(fontFamily: 'Cairo', color: Colors.grey)),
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
      // We need the interview ID. Usually it's returned or associated.
      // If we don't have it, we might need a specific endpoint to update by request_id.
      // Based on the user's snippet: updateResult(id) where id is interview ID.
      // We'll try to find it in the booking data or use a fallback.
      int? interviewId;
      final raw = _booking.toJson();
      if (raw['interview'] != null) interviewId = raw['interview']['id'];
      
      if (interviewId == null) {
        // Fallback: If we don't have interview ID, we might need to fetch full request details
        // or the backend needs to support update by request_id.
        // For now, try updateBookingStatus as fallback if it's just a status change.
        final res = await ApiService.updateBookingStatus(_booking.id, result == 'passed' ? 'approved' : 'rejected', widget.token);
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'])));
          if (res['success']) Navigator.pop(context, true);
        }
        return;
      }

      final res = await ApiService.updateInterviewResult(
        interviewId: interviewId,
        result: result,
        notes: notesController.text,
        token: widget.token,
      );

      if (mounted) {
        if (res['success']) {
          Navigator.pop(context, true);
        } else {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res['message'])));
        }
      }
    }
  }

  Future<void> _scheduleInterview() async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: Color(0xFF3E7C78),
          ),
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
    final result = await ApiService.scheduleInterview(
      requestId: _booking.id,
      date: finalDateTime.toIso8601String(),
      token: widget.token,
    );

    if (mounted) {
      if (result['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تحديد موعد المقابلة وتحديث حالة الطلب')),
        );
        Navigator.pop(context, true);
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'])),
        );
      }
    }
  }

  Future<void> _removeStudent() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تأكيد إخراج الطالبة', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
          content: Text(
            'هل أنت متأكد من إخراج الطالبة "${_booking.studentDisplayName}" من السكن؟\nسيتم حذف الحجز وزيادة المقاعد المتبقية.',
            style: const TextStyle(fontFamily: 'Cairo'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('تراجع', style: TextStyle(fontFamily: 'Cairo')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              child: const Text('إخراج', style: TextStyle(fontFamily: 'Cairo', color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      final housingId = _booking.housing?.id ?? _booking.housingId;
      final studentId = _booking.studentId ?? _booking.student?.id;

      if (housingId == 0 || studentId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تعذر تحديد بيانات الطالبة أو السكن'), backgroundColor: Colors.red),
          );
        }
        return;
      }

      setState(() => _isLoading = true);

      // 1. Try the dedicated remove-student API (handles capacity update on backend)
      final result = await ApiService.removeStudentFromHousing(
        housingId: housingId,
        studentId: studentId,
        token: widget.token,
      );

      // 2. If it fails (e.g. status mismatch: backend expects 'active' but status is 'approved'),
      //    fall back to rejecting the booking so it's removed from student's view.
      if (!result['success']) {
        final fallback = await ApiService.updateBookingStatus(
          _booking.id,
          'rejected',
          widget.token,
        );
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(fallback['success']
                  ? 'تم إخراج الطالبة بنجاح'
                  : (result['message'] ?? 'فشل إخراج الطالبة')),
              backgroundColor: fallback['success'] ? Colors.green : Colors.red,
            ),
          );
          if (fallback['success']) Navigator.pop(context, true);
        }
        return;
      }

      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    }
  }

  void _viewDocument(String title, String? imageData) {
    if (imageData == null || imageData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا توجد صورة متاحة لهذا المستند')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: Color(0xFF3E7C78),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                  const Spacer(),
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              constraints: const BoxConstraints(maxHeight: 500),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
                child: _buildImageWidget(imageData),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageWidget(String imageData) {
    // URL
    if (imageData.startsWith('http')) {
      return InteractiveViewer(
        child: Image.network(
          ApiService.getImageUrl(imageData) ?? imageData,
          fit: BoxFit.contain,
          loadingBuilder: (ctx, child, progress) {
            if (progress == null) return child;
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: Color(0xFF3E7C78)),
              ),
            );
          },
          errorBuilder: (ctx, err, st) => const Padding(
            padding: EdgeInsets.all(40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.broken_image_outlined, size: 60, color: Colors.grey),
                SizedBox(height: 8),
                Text('تعذر تحميل الصورة', style: TextStyle(fontFamily: 'Cairo', color: Colors.grey)),
              ],
            ),
          ),
        ),
      );
    }

    // Try Base64
    try {
      final bytes = base64Decode(imageData);
      return InteractiveViewer(
        child: Image.memory(bytes, fit: BoxFit.contain),
      );
    } catch (_) {}

    // Try as storage path
    final url = ApiService.getImageUrl(imageData);
    if (url != null) {
      return InteractiveViewer(
        child: Image.network(
          url,
          fit: BoxFit.contain,
          errorBuilder: (ctx, err, st) => const Padding(
            padding: EdgeInsets.all(40),
            child: Icon(Icons.broken_image_outlined, size: 60, color: Colors.grey),
          ),
        ),
      );
    }

    return const Padding(
      padding: EdgeInsets.all(40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.image_not_supported_outlined, size: 60, color: Colors.grey),
          SizedBox(height: 8),
          Text('صيغة غير مدعومة', style: TextStyle(fontFamily: 'Cairo', color: Colors.grey)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF4A7674),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: Text(
            'تفاصيل طلب حجز #${_booking.id}',
            style: const TextStyle(
              fontFamily: 'Cairo',
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Colors.white))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSectionHeader(Icons.person_outline, 'بيانات الطالب'),
                    const SizedBox(height: 12),
                    _buildInfoCard([
                      _buildInfoRow('الاسم', _booking.studentDisplayName),
                      _buildInfoRow('الجنسية', _booking.student?.nationality ?? 'غير متوفر'),
                      _buildInfoRow('رقم الجوال', _booking.student?.phoneNumber ?? 'غير متوفر'),
                      _buildInfoRow('العنوان', _booking.student?.address ?? 'غير متوفر'),
                    ]),
                    
                    if (_booking.selectedServices != null && _booking.selectedServices!.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      _buildSectionHeader(Icons.room_service_outlined, 'الخدمات المختارة'),
                      const SizedBox(height: 12),
                      _buildInfoCard(
                        _booking.selectedServices!.map((service) {
                          final name = service['name']?.toString() ?? 'خدمة غير معروفة';
                          final price = (service['extra_price'] as num?)?.toDouble() ?? 0.0;
                          return _buildInfoRow(name, '+ $price ر.ي');
                        }).toList(),
                      ),
                    ],

                    const SizedBox(height: 24),
                    _buildSectionHeader(Icons.apartment_outlined, 'السكن المطلوب'),
                    const SizedBox(height: 12),
                    _buildHousingInfoCard(_booking.housing),

                    const SizedBox(height: 24),
                    _buildSectionHeader(Icons.school_outlined, 'المعلومات الأكاديمية'),
                    const SizedBox(height: 12),
                    _buildInfoCard([
                      _buildInfoRow('الجامعة', _booking.student?.universityName ?? 'غير متوفر'),
                      _buildInfoRow('التخصص', _booking.student?.major ?? 'غير متوفر'),
                      _buildInfoRow('المستوى الدراسي', _booking.student?.academicLevel ?? 'غير متوفر'),
                      _buildInfoRow('الرقم الجامعي', _booking.student?.id?.toString() ?? 'غير متوفر'),
                    ]),

                    const SizedBox(height: 24),
                    _buildSectionHeader(Icons.description_outlined, 'الوثائق'),
                    const SizedBox(height: 12),
                    _buildDocumentItem(
                      'البطاقة الشخصية',
                      Icons.badge_outlined,
                      const Color(0xFFE3F2FD),
                      Colors.blue,
                      _booking.student?.personalIdImage,
                    ),
                    const SizedBox(height: 12),
                    _buildDocumentItem(
                      'البطاقة الجامعية',
                      Icons.account_box_outlined,
                      const Color(0xFFE8F5E9),
                      Colors.green,
                      _booking.student?.universityCardImage,
                    ),
                    const SizedBox(height: 12),
                    _buildDocumentItem(
                      'إثبات القيد',
                      Icons.verified_outlined,
                      const Color(0xFFFFF8E1),
                      Colors.orange,
                      _booking.student?.proofOfEnrollment,
                    ),
                    const SizedBox(height: 12),
                    _buildDocumentItem(
                      'بطاقة الأب',
                      Icons.family_restroom_outlined,
                      const Color(0xFFFFEBEE),
                      Colors.red,
                      _booking.student?.fatherIdImage,
                    ),
                    
                    const SizedBox(height: 120),
                  ],
                ),
              ),
        bottomSheet: _booking.status == 'pending'
            ? Container(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 34),
                decoration: BoxDecoration(
                  color: const Color(0xFF8BA9A7),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -5)),
                  ],
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _updateStatus('rejected'),
                        icon: const Icon(Icons.close),
                        label: const Text('رفض', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withOpacity(0.1),
                          foregroundColor: Colors.redAccent,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                            side: const BorderSide(color: Colors.redAccent, width: 1),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _scheduleInterview(),
                        icon: const Icon(Icons.event),
                        label: const Text('تحديد مقابلة', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF3E7C78),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : _booking.status == 'on_meeting'
                ? Container(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 34),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8BA9A7),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -5)),
                      ],
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(30),
                        topRight: Radius.circular(30),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _updateInterviewResult('failed'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              side: const BorderSide(color: Colors.red),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            ),
                            child: const Text('رسوب', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () => _updateInterviewResult('passed'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            ),
                            child: const Text('اجتياز', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  )
                : _booking.status == 'approved' || _booking.status == 'completed'
                ? Container(
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 34),
                    decoration: BoxDecoration(
                      color: const Color(0xFF8BA9A7),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -5)),
                      ],
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(30),
                        topRight: Radius.circular(30),
                      ),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _removeStudent,
                        icon: const Icon(Icons.person_remove_outlined),
                        label: const Text(
                          'إخراج الطالبة من السكن',
                          style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        ),
                      ),
                    ),
                  )
                : null,
      ),
    );
  }

  Widget _buildSectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF8BA9A7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.05))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontFamily: 'Cairo', fontSize: 14, color: Colors.white70),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.left,
              style: const TextStyle(fontFamily: 'Cairo', fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentItem(
    String title,
    IconData icon,
    Color iconBg,
    Color iconColor,
    String? imageData,
  ) {
    final bool hasImage = imageData != null && imageData.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF8BA9A7),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: iconBg.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                Text(
                  hasImage ? 'متوفرة ✓' : 'غير متوفرة',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 12,
                    color: hasImage ? Colors.greenAccent : Colors.white54,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.visibility_outlined,
              color: hasImage ? Colors.white : Colors.white24,
            ),
            tooltip: hasImage ? 'عرض الصورة' : 'لا توجد صورة',
            onPressed: () => _viewDocument(title, imageData),
          ),
        ],
      ),
    );
  }

  Widget _buildHousingInfoCard(HousingModel? housing) {
    if (housing == null) return const SizedBox.shrink();
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF8BA9A7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: housing.imageUrls.isNotEmpty
                ? Image.network(housing.imageUrls.first, width: 80, height: 80, fit: BoxFit.cover)
                : Container(width: 80, height: 80, color: Colors.white.withOpacity(0.1), child: const Icon(Icons.apartment, size: 30, color: Colors.white38)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  housing.title,
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                  textAlign: TextAlign.right,
                ),
                Text(
                  '${housing.city} - ${housing.address}',
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 13, color: Colors.white70),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${housing.price} ر.ي / سنة',
                  style: const TextStyle(fontFamily: 'Cairo', fontSize: 14, fontWeight: FontWeight.bold, color: Colors.greenAccent),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
