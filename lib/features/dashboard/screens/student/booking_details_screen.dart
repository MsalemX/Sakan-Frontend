// ignore_for_file: unused_element

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import '../../../../core/models/booking_model.dart';
import '../../../../core/models/housing_model.dart';
import '../../../../core/services/api_service.dart';
import 'housing_details_screen.dart';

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
  late BookingRequestModel _currentBooking;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _currentBooking = widget.booking;
    _fetchHousingDetails();
  }

  Future<void> _fetchHousingDetails() async {
    final housing = _currentBooking.housing;
    if (housing == null) return;

    final needsImages = housing.images == null || housing.images!.isEmpty;
    final needsOwnerName =
        housing.ownerName == null || housing.ownerName!.isEmpty;
    final needsServices = housing.services == null || housing.services!.isEmpty;
    final hasUnresolvedServiceIds =
        _currentBooking.rawSelectedServiceIds?.isNotEmpty == true &&
        (_currentBooking.selectedServices == null ||
            _currentBooking.selectedServices!.isEmpty);

    if (needsImages ||
        needsOwnerName ||
        needsServices ||
        hasUnresolvedServiceIds) {
      final result = await ApiService.getHousingById(housing.id, widget.token);
      if (mounted && result['success']) {
        final HousingModel fetchedHousing = result['housing'];

        // Resolve raw service IDs → names using fetched housing services
        List<Map<String, dynamic>>? resolvedServices =
            _currentBooking.selectedServices;
        final rawIds = _currentBooking.rawSelectedServiceIds;

        if ((resolvedServices == null || resolvedServices.isEmpty) &&
            rawIds != null &&
            rawIds.isNotEmpty) {
          final housingToUse = fetchedHousing;
          if (housingToUse.services != null &&
              housingToUse.services!.isNotEmpty) {
            resolvedServices = housingToUse.services!
                .where((s) => s.id != null && rawIds.contains(s.id))
                .map((s) => {'name': s.name, 'extra_price': s.extraPrice})
                .toList();
          }
        }

        setState(() {
          _currentBooking = _currentBooking.copyWith(
            housing: fetchedHousing,
            selectedServices: resolvedServices,
          );
        });
      }
    }
  }

  Future<void> _cancelBooking() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text(
            'تأكيد الإلغاء',
            style: TextStyle(fontFamily: 'Cairo'),
          ),
          content: const Text(
            'هل أنت متأكد من رغبتك في إلغاء هذا الطلب؟',
            style: TextStyle(fontFamily: 'Cairo'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'تراجع',
                style: TextStyle(fontFamily: 'Cairo', color: Colors.grey),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'تأكيد الإلغاء',
                style: TextStyle(fontFamily: 'Cairo', color: Colors.red),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      setState(() => _isLoading = true);
      final result = await ApiService.cancelBooking(
        _currentBooking.id,
        widget.token,
      );
      if (mounted) {
        setState(() => _isLoading = false);
        if (result['success']) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم إلغاء الطلب بنجاح'),
              backgroundColor: Colors.green,
            ),
          );
          // Update local status and return to refresh list
          setState(() {
            _currentBooking = BookingRequestModel(
              id: _currentBooking.id,
              housingId: _currentBooking.housingId,
              userId: _currentBooking.userId,
              studentId: _currentBooking.studentId,
              status: 'cancelled',
              createdAt: _currentBooking.createdAt,
              housing: _currentBooking.housing,
              student: _currentBooking.student,
              startDate: _currentBooking.startDate,
              endDate: _currentBooking.endDate,
            );
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result['message'] ?? 'فشل إلغاء الطلب')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final housing = _currentBooking.housing;
    final String? imageUrl = housing?.imageUrls.isNotEmpty == true
        ? housing!.imageUrls.first
        : null;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF4A7674),
        body: Stack(
          children: [
            CustomScrollView(
              slivers: [
                _buildSliverAppBar(imageUrl, housing?.title),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildStatusHeader(),
                        const SizedBox(height: 24),

                        _buildHousingCard(housing, imageUrl),
                        const SizedBox(height: 24),
                        _buildDetailsCard(),
                        _buildServicesSection(),
                        if (_currentBooking.status == 'pending') ...[
                          const SizedBox(height: 32),
                          _buildCancelButton(),
                        ],
                        const SizedBox(height: 50),
                      ],
                    ),
                  ),
                ),
              ],
            ),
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
                  onPressed: () => Navigator.pop(context, true),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(String? imageUrl, String? title) {
    return SliverAppBar(
      expandedHeight: 250,
      automaticallyImplyLeading: false,
      pinned: true,
      backgroundColor: const Color(0xFF3E7C78),
      flexibleSpace: FlexibleSpaceBar(
        title: title != null
            ? Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              )
            : null,
        background: imageUrl != null
            ? Image.network(imageUrl, fit: BoxFit.cover)
            : Container(
                color: const Color(0xFF8BA9A7),
                child: const Icon(
                  Icons.apartment,
                  size: 80,
                  color: Colors.white70,
                ),
              ),
      ),
    );
  }

  Widget _buildStatusHeader() {
    Color statusColor;
    String statusText;
    IconData statusIcon;

    switch (_currentBooking.status) {
      case 'approved':
      case 'completed':
        statusColor = Colors.greenAccent;
        statusText = 'طلب مكتمل ومقبول';
        statusIcon = Icons.check_circle_outline;
        break;
      case 'rejected':
        statusColor = Colors.redAccent;
        statusText = 'طلب مرفوض';
        statusIcon = Icons.cancel_outlined;
        break;
      case 'cancelled':
        statusColor = Colors.white70;
        statusText = 'طلب ملغي';
        statusIcon = Icons.error_outline;
        break;
      case 'pending':
      default:
        statusColor = const Color(0xFFFFB74D);
        statusText = 'بانتظار موافقة المالك';
        statusIcon = Icons.hourglass_empty;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(24),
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
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(statusIcon, color: statusColor, size: 40),
          ),
          const SizedBox(height: 16),
          Text(
            statusText,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: 'Cairo',
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'حالة الطلب الحالية',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 13,
              fontFamily: 'Cairo',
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

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: Colors.white70),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 12,
                  color: Colors.white70,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHousingCard(HousingModel? housing, String? imageUrl) {
    if (housing == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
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
          const SizedBox(height: 16),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: housing.imageUrls.isNotEmpty
                    ? Image.network(
                        housing.imageUrls.first,
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        width: 80,
                        height: 80,
                        color: Colors.white.withOpacity(0.1),
                        child: const Icon(
                          Icons.apartment,
                          color: Colors.white70,
                        ),
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      housing.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Cairo',
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 32, color: Colors.white10),
          Center(
            child: TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => HousingDetailsScreen(
                      housing: housing,
                      token: widget.token,
                    ),
                  ),
                );
              },
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.arrow_back_ios, size: 14, color: Colors.white),
                  SizedBox(width: 8),
                  Text(
                    'عرض تفاصيل السكن',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Cairo',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsCard() {
    String dateString = 'تاريخ غير متوفر';
    if (_currentBooking.createdAt != null) {
      try {
        DateTime? date = DateTime.tryParse(_currentBooking.createdAt!);
        if (date == null) {
          final cleanDate = _currentBooking.createdAt!.split('.').first;
          date = DateTime.tryParse(cleanDate.replaceAll(' ', 'T'));
        }
        if (date != null) {
          dateString = intl.DateFormat('d MMMM yyyy', 'ar').format(date);
        }
      } catch (_) {}
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF8BA9A7),
        borderRadius: BorderRadius.circular(25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'تفاصيل الطلب',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          _buildInfoRow('رقم الطلب', '#${_currentBooking.id}'),
          const Divider(height: 24, color: Colors.white10),
          _buildInfoRow('تاريخ التقديم', dateString),
          const Divider(height: 24, color: Colors.white10),
          _buildInfoRow(
            'السعر السنوي',
            '${_currentBooking.housing?.price ?? 0} ر.ي',
          ),
          if (_currentBooking.startDate != null) ...[
            const Divider(height: 24, color: Colors.white10),
            _buildInfoRow('تاريخ البداية المتوقع', _currentBooking.startDate!),
          ],
        ],
      ),
    );
  }

  Widget _buildServicesSection() {
    final services = _currentBooking.selectedServices ?? [];
    if (services.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: _buildInfoSection('الخدمات المختارة', [
        ...services.map((s) {
          final name = s['name']?.toString() ?? '';
          final price = (s['extra_price'] as num?)?.toDouble() ?? 0.0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '+ $price ر.ي',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    color: Colors.greenAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      name,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ]),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            fontFamily: 'Cairo',
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
            fontFamily: 'Cairo',
          ),
        ),
      ],
    );
  }

  Widget _buildCancelButton() {
    return ElevatedButton(
      onPressed: _cancelBooking,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white.withOpacity(0.1),
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: const BorderSide(color: Colors.redAccent, width: 1),
        ),
      ),
      child: const Text(
        'إلغاء الطلب',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          fontFamily: 'Cairo',
        ),
      ),
    );
  }
}
