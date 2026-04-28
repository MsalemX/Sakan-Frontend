import 'package:flutter/material.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/models/booking_model.dart';
import '../../screens/owner/booking_details_screen.dart';
import '../../screens/shared/notifications_screen.dart';

class OwnerBookingsTab extends StatefulWidget {
  final String token;

  const OwnerBookingsTab({super.key, required this.token});

  @override
  State<OwnerBookingsTab> createState() => _OwnerBookingsTabState();
}

class _OwnerBookingsTabState extends State<OwnerBookingsTab> {
  List<BookingRequestModel> _bookings = [];
  List<BookingRequestModel> _filteredBookings = [];
  bool _isLoading = false;
  String _currentFilter = 'all';
  
  static const Map<String, String> statusLabels = {
    'all': 'الكل',
    'pending': 'قيد الانتظار',
    'on_meeting': 'تحت المقابلة',
    'approved': 'المقبول',
    'rejected': 'المرفوض',
    'cancelled': 'ملغي',
  };
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchBookings();
    _searchController.addListener(_applyFilters);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchBookings() async {
    setState(() => _isLoading = true);
    final result = await ApiService.getBookingRequests(widget.token);
    debugPrint('Fetched Bookings Success: ${result['success']}');
    if (mounted) {
      if (result['success']) {
        final List<BookingRequestModel> bookings = List<BookingRequestModel>.from(result['bookings']);
        setState(() {
          _bookings = bookings;
          _isLoading = false;
          _applyFilters();
        });

        // Background fetch for missing housing details to get images
        for (int i = 0; i < _bookings.length; i++) {
          final housing = _bookings[i].housing;
          if (housing != null && (housing.images == null || housing.images!.isEmpty)) {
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
        _applyFilters();
      });
    }
  }

  void _applyFilters() {
    debugPrint('Applying filters: Filter=$_currentFilter, Total=${_bookings.length}');
    setState(() {
      _filteredBookings = _bookings.where((booking) {
        // Status filter
        bool matchesStatus = true;
        if (_currentFilter != 'all') {
          matchesStatus = booking.status == _currentFilter;
        }

        // Search filter
        final query = _searchController.text.toLowerCase();
        bool matchesSearch = booking.housing?.title.toLowerCase().contains(query) ?? true;
        if (booking.studentDisplayName.toLowerCase().contains(query)) {
          matchesSearch = true;
        }
        
        return matchesStatus && matchesSearch;
      }).toList();
      debugPrint('Filtered count: ${_filteredBookings.length}');
    });
  }

  Future<void> _updateStatus(int id, String status) async {
    setState(() => _isLoading = true);
    final result = await ApiService.updateBookingStatus(
      id,
      status,
      widget.token,
    );
    if (mounted) {
      if (result['success']) {
        _fetchBookings();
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

  Future<void> _scheduleInterview(BookingRequestModel booking) async {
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
      requestId: booking.id,
      date: finalDateTime.toIso8601String(),
      token: widget.token,
    );

    if (mounted) {
      if (result['success']) {
        _fetchBookings();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تحديد موعد المقابلة وتحديث حالة الطلب')),
        );
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'])),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF3E7C78), // Main background color
      body: Column(
        children: [
          // Top Bar
          Container(
            padding: const EdgeInsets.only(top: 10, bottom: 10, left: 24, right: 24),
            decoration: const BoxDecoration(
              color: Color(0xFFB5C9C7), // Light teal-gray top bar
            ),
            child: SafeArea(
              bottom: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Notification Bell - Left side (in RTL app structure)
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const NotificationsScreen()),
                      );
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Icon(
                            Icons.notifications_outlined,
                            color: Color(0xFF3E7C78),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFFFF8C42), // Orange dot as in image
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Text(
                    'الطلبات',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF3E7C78),
                    ),
                  ),
                  const SizedBox(width: 40), // Placeholder to keep title centered
                ],
              ),
            ),
          ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.all(20),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
              ),
              child: TextField(
                controller: _searchController,
                textAlign: TextAlign.right,
                decoration: InputDecoration(
                  hintText: 'ابحث عن اسم صاحب الطلب',
                  hintStyle: const TextStyle(
                    fontFamily: 'Cairo',
                    color: Colors.grey,
                  ),
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ),
          ),

          // Filter Tabs
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                children: statusLabels.entries.map((entry) {
                  return _buildFilterTab(entry.key);
                }).toList().reversed.toList(), // Reversed to keep "All" on the right in RTL
              ),
            ),
          ),
          
          const SizedBox(height: 10),

          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  )
                : _filteredBookings.isEmpty
                ? _buildEmptyState()
                : _buildBookingsList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTab(String statusKey) {
    bool isActive = _currentFilter == statusKey;
    final label = statusLabels[statusKey] ?? statusKey;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _currentFilter = statusKey;
            _applyFilters();
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFF3E7C78) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: isActive ? Colors.white : Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _buildBookingsList() {
    return RefreshIndicator(
      onRefresh: _fetchBookings,
      color: const Color(0xFF3E7C78),
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: _filteredBookings.length,
        separatorBuilder: (context, index) => const SizedBox(height: 15),
        itemBuilder: (context, index) {
          final booking = _filteredBookings[index];
          return _buildBookingCard(booking);
        },
      ),
    );
  }

  Widget _buildBookingCard(BookingRequestModel booking) {
    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => BookingDetailsScreen(
              booking: booking,
              token: widget.token,
            ),
          ),
        );
        if (result == true) _fetchBookings();
      },
      child: Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'الطلب رقم ${booking.id}',
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF3E7C78),
                            ),
                          ),
                          Text(
                            'تاريخ الطلب: ${booking.createdAt?.split('T')[0] ?? 'غير متوفر'}',
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Icon Box
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: (booking.housing?.imageUrls.isNotEmpty == true)
                        ? Image.network(
                            booking.housing!.imageUrls.first,
                            width: 50,
                            height: 50,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              width: 50,
                              height: 50,
                              color: const Color(0xFFFFB74D).withOpacity(0.2),
                              child: const Icon(Icons.apartment, color: Color(0xFFFFB74D)),
                            ),
                          )
                        : Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFB74D).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.description_outlined,
                              color: Color(0xFFFFB74D),
                              size: 30,
                            ),
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                // Status Badge (Aligned to left/start)
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    _buildStatusBadge(booking.status),
                  ],
                ),
                
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(),
                ),
                
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        booking.housing?.title ?? 'سكن غير معروف',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 14,
                          color: Color(0xFF3E7C78),
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.right,
                      ),
                    ),
                    const Text(
                      ' :السكن',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      booking.studentDisplayName,
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        color: Color(0xFF3E7C78),
                      ),
                    ),
                    const Text(
                      ' :مقدم الطلب',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
                
                // If pending, show action buttons (optional, not strictly in user image but good for UX)
                if (booking.status == 'pending') ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      _buildActionCircle(Icons.close, Colors.red, () => _updateStatus(booking.id, 'rejected')),
                      const SizedBox(width: 12),
                      _buildActionCircle(Icons.calendar_month, Colors.green, () => _scheduleInterview(booking)),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ));
  }

  Widget _buildActionCircle(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg;
    Color text;
    String label;

    switch (status) {
      case 'approved':
        bg = const Color(0xFFE8F5E9);
        text = Colors.green;
        label = 'مقبول';
        break;
      case 'on_meeting':
        bg = const Color(0xFFE3F2FD);
        text = Colors.blue;
        label = 'تحت المقابلة';
        break;
      case 'rejected':
        bg = const Color(0xFFFFEBEE);
        text = Colors.red;
        label = 'مرفوض';
        break;
      case 'cancelled':
        bg = Colors.grey[200]!;
        text = Colors.grey;
        label = 'ملغي';
        break;
      case 'pending':
      default:
        bg = const Color(0xFFFFF8E1);
        text = Colors.orange;
        label = 'قيد الانتظار';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: text,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.pending_actions, size: 80, color: Colors.white70),
          const SizedBox(height: 16),
          const Text(
            'لا توجد طلبات مطابقة',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Cairo',
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
