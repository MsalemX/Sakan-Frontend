import 'package:flutter/material.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/models/booking_model.dart';
import '../../screens/student/booking_details_screen.dart';
import 'package:intl/intl.dart' as intl;

class BookingsTab extends StatefulWidget {
  final String token;

  const BookingsTab({super.key, required this.token});

  @override
  State<BookingsTab> createState() => _BookingsTabState();
}

class _BookingsTabState extends State<BookingsTab> {
  List<BookingRequestModel> _bookings = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchBookings();
  }

  Future<void> _fetchBookings() async {
    setState(() => _isLoading = true);
    final result = await ApiService.getMyBookings(widget.token);

    if (mounted) {
      if (result['success']) {
        final List<BookingRequestModel> bookings =
            List<BookingRequestModel>.from(result['bookings']);
        // Sort bookings by date (newest first)
        bookings.sort(
          (a, b) => (b.createdAt ?? '').compareTo(a.createdAt ?? ''),
        );

        setState(() {
          _bookings = bookings;
          _isLoading = false;
        });

        // Background fetch for missing housing details
        for (int i = 0; i < _bookings.length; i++) {
          final housing = _bookings[i].housing;
          if (housing != null &&
              (housing.images == null || housing.images!.isEmpty)) {
            _fetchHousingDetailsForBooking(i);
          }
        }
      } else {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _fetchHousingDetailsForBooking(int index) async {
    if (index >= _bookings.length) return;
    final booking = _bookings[index];
    final housing = booking.housing;
    if (housing == null) return;

    final result = await ApiService.getHousingById(housing.id, widget.token);
    if (mounted && result['success']) {
      setState(() {
        _bookings[index] = booking.copyWith(housing: result['housing']);
      });
    }
  }

  Future<void> _cancelBooking(int bookingId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text(
            'إلغاء الطلب',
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
      final result = await ApiService.cancelBooking(bookingId, widget.token);
      if (mounted) {
        if (result['success']) {
          _fetchBookings();
        } else {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(result['message'])));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      initialIndex: 0, // Show "All" by default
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
                        _buildBookingsList(
                          _bookings,
                          'لا توجد طلبات حجز حالياً',
                        ),
                        _buildBookingsList(
                          _bookings
                              .where((b) => b.status == 'pending')
                              .toList(),
                          'لا توجد طلبات قيد الانتظار',
                        ),
                        _buildBookingsList(
                          _bookings
                              .where(
                                (b) =>
                                    b.status == 'completed' ||
                                    b.status == 'approved',
                              )
                              .toList(),
                          'لا توجد طلبات مكتملة',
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
      color: const Color(0xFF8BA9A7), // Mid-teal header
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Text(
                  'طلبات الحجز',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Cairo',
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const TabBar(
            indicatorColor: Color(0xFF4A7674),
            indicatorWeight: 4,
            labelColor: Color(0xFF4A7674),
            unselectedLabelColor: Colors.white70,
            labelStyle: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              fontFamily: 'Cairo',
            ),
            unselectedLabelStyle: TextStyle(fontSize: 16, fontFamily: 'Cairo'),
            tabs: [
              Tab(text: 'الكل'),
              Tab(text: 'قيد الانتظار'),
              Tab(text: 'المكتملة'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBookingsList(
    List<BookingRequestModel> bookings,
    String emptyMsg,
  ) {
    if (bookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.calendar_today_outlined,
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
      onRefresh: _fetchBookings,
      color: const Color(0xFF4A7674),
      child: ListView.separated(
        padding: const EdgeInsets.all(24),
        itemCount: bookings.length,
        separatorBuilder: (context, index) => const SizedBox(height: 24),
        itemBuilder: (context, index) => _buildBookingCard(bookings[index]),
      ),
    );
  }

  Widget _buildBookingCard(BookingRequestModel booking) {
    final housing = booking.housing;
    final housingTitle = housing?.title ?? 'سكن غير معروف';
    final String? imageUrl = housing?.imageUrls.isNotEmpty == true
        ? housing!.imageUrls.first
        : null;

    // Debug info for the user to help us if it still fails
    debugPrint(
      'Booking ID: ${booking.id}, createdAt: ${booking.createdAt}, Title: $housingTitle, Image: $imageUrl',
    );

    String dateString = 'تاريخ غير متوفر';
    if (booking.createdAt != null && booking.createdAt!.isNotEmpty) {
      try {
        DateTime? date = DateTime.tryParse(booking.createdAt!);
        if (date == null) {
          final cleanDate = booking.createdAt!.split('.').first;
          date = DateTime.tryParse(cleanDate.replaceAll(' ', 'T'));
        }

        if (date != null) {
          dateString = intl.DateFormat('d MMMM yyyy', 'ar').format(date);
        } else {
          // If we can't parse it but it's not a technical string, use it as is
          if (!booking.createdAt!.contains('T') &&
              !booking.createdAt!.contains(':') &&
              booking.createdAt!.length > 5) {
            dateString = booking.createdAt!;
          } else {
            dateString = 'تاريخ غير معروف';
          }
        }
      } catch (e) {
        debugPrint('Booking date parsing error: $e');
        dateString = booking.createdAt!.length > 5
            ? booking.createdAt!
            : 'تاريخ غير معروف';
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF8BA9A7).withOpacity(0.5), // Card base background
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Image Section
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(25),
                ),
                child: SizedBox(
                  height: 180,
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
              // Status Badge
              Positioned(
                top: 16,
                right: 16,
                child: _buildStatusBadge(booking.status),
              ),
            ],
          ),
          // Details Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Color(0xFF90B1AF), // Lighter teal as per image
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'رقم الطلب #${booking.id}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF4A7674),
                    fontFamily: 'Cairo',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  housingTitle,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Cairo',
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Text(
                      'تاريخ الطلب: $dateString',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF4A7674),
                        fontFamily: 'Cairo',
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.calendar_today,
                      size: 14,
                      color: Color(0xFF4A7674),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    // Detail Button
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => BookingDetailsScreen(
                                  booking: booking,
                                  token: widget.token,
                                ),
                              ),
                            );
                            if (result == true) {
                              _fetchBookings();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF4A7674),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'تفاصيل الطلب',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Cairo',
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Cancel Button
                    if (booking.status == 'pending')
                      Expanded(
                        flex: 1,
                        child: SizedBox(
                          height: 50,
                          child: OutlinedButton(
                            onPressed: () => _cancelBooking(booking.id),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: Color(0xFF4A7674),
                                width: 1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              backgroundColor: Colors.white.withOpacity(0.2),
                            ),
                            child: FittedBox(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'إلغاء',
                                    style: TextStyle(
                                      color: Colors.redAccent,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'Cairo',
                                    ),
                                  ),
                                  SizedBox(width: 4),
                                  Container(
                                    padding: EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      color: Colors.redAccent,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.close,
                                      size: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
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
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    String text;
    IconData icon = Icons.access_time;

    switch (status) {
      case 'approved':
      case 'completed':
        color = Colors.green;
        text = 'مكتمل';
        icon = Icons.check_circle;
        break;
      case 'rejected':
        color = Colors.red;
        text = 'مرفوض';
        icon = Icons.cancel;
        break;
      case 'cancelled':
        color = Colors.grey;
        text = 'ملغي';
        icon = Icons.close;
        break;
      case 'pending':
      default:
        color = const Color(0xFFFFB74D); // Orange
        text = 'قيد الانتظار';
        icon = Icons.access_time;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              fontFamily: 'Cairo',
            ),
          ),
          const SizedBox(width: 4),
          Icon(icon, size: 14, color: Colors.white),
        ],
      ),
    );
  }
}
