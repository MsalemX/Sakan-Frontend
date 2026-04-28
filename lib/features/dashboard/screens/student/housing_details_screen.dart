import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart' as intl_lib;
import '../../../../core/models/housing_model.dart';
import '../../../../core/models/rating_model.dart';
import '../../../../core/models/booking_model.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../widgets/student/booking_dialog.dart';
import '../../widgets/student/rating_dialog.dart';
import '../../widgets/student/full_screen_image_gallery.dart';

class HousingDetailsScreen extends StatefulWidget {
  final HousingModel housing;
  final String token;

  const HousingDetailsScreen({
    super.key,
    required this.housing,
    required this.token,
  });

  @override
  State<HousingDetailsScreen> createState() => _HousingDetailsScreenState();
}

class _HousingDetailsScreenState extends State<HousingDetailsScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  List<RatingModel> _ratings = [];
  double _averageRating = 0.0;
  bool _isLoadingRatings = false;
  bool _isAlreadyRequested = false;
  bool _isFavorite = false;
  bool _isConditionsExpanded = false;

  @override
  void initState() {
    super.initState();
    _fetchRatings();
    _checkBookingStatus();
  }

  Future<void> _checkBookingStatus() async {
    if (widget.token.isEmpty) return;
    try {
      // Use getBookingRequests to get the most accurate state of all requests
      final result = await ApiService.getBookingRequests(widget.token);
      if (mounted && result['success']) {
        final List<BookingRequestModel> bookings = result['bookings'];

        // Find if an active request for this specific housing exists
        final bool exists = bookings.any((b) {
          final int bookingHousingId = b.housingId != 0
              ? b.housingId
              : (b.housing?.id ?? 0);
          final bool idMatches =
              bookingHousingId != 0 && bookingHousingId == widget.housing.id;

          // Request is considered "active" if it's not cancelled
          final String status = b.status.toLowerCase();
          final bool isInactive = status == 'cancelled' || status == 'ملغي';

          return idMatches && !isInactive;
        });

        setState(() {
          _isAlreadyRequested = exists;
        });
      }
    } catch (e) {
      debugPrint('Error checking booking status: $e');
    }
  }

  Future<void> _fetchRatings() async {
    if (!mounted) return;
    setState(() => _isLoadingRatings = true);
    final results = await Future.wait([
      ApiService.getRatings(widget.housing.id, widget.token),
      ApiService.getAverageRating(widget.housing.id, widget.token),
    ]);

    if (mounted) {
      setState(() {
        _isLoadingRatings = false;
        if (results[0]['success']) {
          _ratings = results[0]['ratings'];
        }
        if (results[1]['success']) {
          _averageRating = results[1]['average'];
        }
      });
    }
  }

  Future<void> _deleteRating(int ratingId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text(
            'حذف التقييم',
            style: TextStyle(fontFamily: 'Cairo'),
          ),
          content: const Text(
            'هل أنت متأكد من رغبتك في حذف هذا التقييم؟',
            style: TextStyle(fontFamily: 'Cairo'),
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
              child: const Text(
                'حذف',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      final result = await ApiService.deleteRating(ratingId, widget.token);
      if (mounted) {
        if (result['success']) {
          _fetchRatings();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم حذف التقييم بنجاح'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message'] ?? 'فشل حذف التقييم'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _openMapApp() async {
    if (widget.housing.latitude == null || widget.housing.longitude == null) {
      return;
    }
    final url =
        'https://www.google.com/maps/search/?api=1&query=${widget.housing.latitude},${widget.housing.longitude}';
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF4A7674),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'تفاصيل السكن',
          style: TextStyle(
            fontFamily: 'Cairo',
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,
              color: _isFavorite ? Colors.red : Colors.white,
            ),
            onPressed: () => setState(() => _isFavorite = !_isFavorite),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            _buildImageSlider(),
            const SizedBox(height: 24),
            _buildInfoCard(),
            const SizedBox(height: 24),
            _buildDescriptionSection(),
            const SizedBox(height: 24),
            _buildConditionsSection(),
            const SizedBox(height: 24),
            _buildRatingsSection(),
            const SizedBox(height: 24),
            _buildMapSection(),
            const SizedBox(height: 24),
            _buildFeaturesSection(),
            const SizedBox(height: 24),
            _buildCapacitySection(),
            const SizedBox(height: 24),
            _buildServicesSection(),
            const SizedBox(height: 100),
          ],
        ),
      ),
      bottomSheet: _buildBottomAction(context),
    );
  }

  Widget _buildImageSlider() {
    final images = widget.housing.imageUrls;
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: 250,
            width: double.infinity,
            child: images.isNotEmpty
                ? PageView.builder(
                    controller: _pageController,
                    onPageChanged: (index) =>
                        setState(() => _currentPage = index),
                    itemCount: images.length,
                    itemBuilder: (context, index) => GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => FullScreenImageGallery(
                              images: images,
                              initialIndex: index,
                            ),
                          ),
                        );
                      },
                      child: Image.network(images[index], fit: BoxFit.cover),
                    ),
                  )
                : Container(
                    color: Colors.grey[200],
                    child: const Icon(
                      Icons.apartment,
                      size: 80,
                      color: Colors.grey,
                    ),
                  ),
          ),
        ),
        if (images.length > 1) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              images.length,
              (index) => Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _currentPage == index
                      ? Colors.white
                      : Colors.white.withOpacity(0.3),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildInfoCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: List.generate(5, (index) {
                    return Icon(
                      index < _averageRating.floor()
                          ? Icons.star
                          : Icons.star_border,
                      color: Colors.amber,
                      size: 16,
                    );
                  }),
                ),
                Text(
                  '${_averageRating.toStringAsFixed(1)} (${_ratings.length} تقييم)',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontFamily: 'Cairo',
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  widget.housing.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Cairo',
                  ),
                ),
                Text(
                  '${widget.housing.price} ر.ي / سنة',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontFamily: 'Cairo',
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDescriptionSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Text(
          'الوصف',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            fontFamily: 'Cairo',
          ),
        ),
        const SizedBox(height: 12),
        Text(
          widget.housing.description,
          textAlign: TextAlign.right,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 14,
            fontFamily: 'Cairo',
            height: 1.6,
          ),
        ),
      ],
    );
  }

  Widget _buildConditionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Text(
          'شروط السكن',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            fontFamily: 'Cairo',
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          onTap: () =>
              setState(() => _isConditionsExpanded = !_isConditionsExpanded),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF8BA9A7),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  _isConditionsExpanded ? Icons.expand_less : Icons.expand_more,
                  color: Colors.white,
                ),
                const Text(
                  'عرض الشروط والأحكام',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_isConditionsExpanded && widget.housing.conditions != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: widget.housing.conditions!
                  .map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• $c',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
      ],
    );
  }

  /// Helper to check if a rating belongs to the current student.
  /// Compares both `studentId` and `userId` (backend sometimes sends either)
  /// against the logged-in user's student ID and user ID.
  bool _isMyRating(RatingModel rating, dynamic user) {
    if (user == null) return false;
    final int? myStudentId = user.student?.id;
    final int? myUserId = user.id is int ? user.id : null;
    // Match by student_id (most reliable)
    if (myStudentId != null &&
        myStudentId != 0 &&
        rating.studentId == myStudentId) {
      return true;
    }
    // Fallback: match by user_id stored in the rating
    if (myUserId != null &&
        rating.userId != null &&
        rating.userId == myUserId) {
      return true;
    }
    return false;
  }

  Widget _buildRatingsSection() {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final bool isStudent = user?.role?.name == 'Student';
    // Check if the current student already has a rating
    final bool hasMyRating = _ratings.any((r) => _isMyRating(r, user));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (isStudent && !hasMyRating)
              TextButton.icon(
                onPressed: () async {
                  final result = await showDialog<bool>(
                    context: context,
                    builder: (context) => RatingDialog(
                      housing: widget.housing,
                      token: widget.token,
                    ),
                  );
                  if (result == true) _fetchRatings();
                },
                icon: const Icon(Icons.add, size: 18, color: Colors.white),
                label: const Text(
                  'أضف تقييم',
                  style: TextStyle(color: Colors.white, fontFamily: 'Cairo'),
                ),
              ),
            const Text(
              'التقييمات والآراء',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'Cairo',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_isLoadingRatings)
          const Center(child: CircularProgressIndicator(color: Colors.white))
        else if (_ratings.isEmpty)
          const Center(
            child: Text(
              'لا توجد تقييمات حالياً',
              style: TextStyle(color: Colors.white70, fontFamily: 'Cairo'),
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _ratings.length > 2 ? 2 : _ratings.length,
            itemBuilder: (context, index) => _buildRatingItem(_ratings[index]),
          ),
        if (_ratings.length > 2)
          TextButton(
            onPressed: () {},
            child: const Text(
              'عرض الكل',
              style: TextStyle(color: Colors.white, fontFamily: 'Cairo'),
            ),
          ),
      ],
    );
  }

  Widget _buildRatingItem(RatingModel rating) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final bool isMyRating = _isMyRating(rating, user);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (isMyRating)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  IconButton(
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.zero,
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                      size: 20,
                    ),
                    onPressed: () => _deleteRating(rating.id),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.zero,
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: Color(0xFF3E7C78),
                      size: 20,
                    ),
                    onPressed: () async {
                      final result = await showDialog<bool>(
                        context: context,
                        builder: (context) => RatingDialog(
                          housing: widget.housing,
                          token: widget.token,
                          existingRating: rating,
                        ),
                      );
                      if (result == true) _fetchRatings();
                    },
                  ),
                  const Spacer(),
                  const Text(
                    'تقييمك',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 10,
                      color: Color(0xFF3E7C78),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: List.generate(
                  5,
                  (index) => Icon(
                    index < rating.rating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 14,
                  ),
                ),
              ),
              Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        rating.studentName ?? 'طالبة',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Cairo',
                        ),
                      ),
                      Text(
                        rating.createdAt != null
                            ? intl_lib.DateFormat(
                                'yyyy/MM/dd',
                              ).format(rating.createdAt!)
                            : '',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  CircleAvatar(
                    backgroundColor: const Color(0xFF3E7C78),
                    child: Text(
                      (rating.studentName ?? 'ط')[0],
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            rating.comment ?? '',
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 13, fontFamily: 'Cairo'),
          ),
        ],
      ),
    );
  }

  Widget _buildMapSection() {
    if (widget.housing.latitude == null || widget.housing.longitude == null) {
      return const SizedBox.shrink();
    }
    final location = LatLng(
      widget.housing.latitude!,
      widget.housing.longitude!,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Text(
          'الموقع',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            fontFamily: 'Cairo',
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: 180,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(target: location, zoom: 15),
              markers: {
                Marker(markerId: const MarkerId('h'), position: location),
              },
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _openMapApp,
            icon: const Icon(Icons.map, color: Colors.white),
            label: const Text(
              'فتح في الخرائط',
              style: TextStyle(color: Colors.white, fontFamily: 'Cairo'),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.white54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturesSection() {
    final features = widget.housing.features ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Text(
          'الميزات',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            fontFamily: 'Cairo',
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.1,
          ),
          itemCount: features.length,
          itemBuilder: (context, index) => _buildFeatureItem(features[index]),
        ),
      ],
    );
  }

  Widget _buildFeatureItem(String label) {
    IconData icon = Icons.check_circle_outline;
    final lowerLabel = label.toLowerCase();
    if (lowerLabel.contains('واي فاي') ||
        lowerLabel.contains('wifi') ||
        lowerLabel.contains('انترنت')) {
      icon = Icons.wifi;
    } else if (lowerLabel.contains('أمن') ||
        lowerLabel.contains('حماية') ||
        lowerLabel.contains('safe')) {
      icon = Icons.shield_outlined;
    } else if (lowerLabel.contains('مكيف') ||
        lowerLabel.contains('تبريد') ||
        lowerLabel.contains('ac')) {
      icon = Icons.ac_unit;
    } else if (lowerLabel.contains('مطبخ') || lowerLabel.contains('kitchen')) {
      icon = Icons.restaurant_menu;
    } else if (lowerLabel.contains('تلفاز') || lowerLabel.contains('tv')) {
      icon = Icons.tv;
    } else if (lowerLabel.contains('غسالة') || lowerLabel.contains('washing')) {
      icon = Icons.local_laundry_service;
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF8BA9A7),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontFamily: 'Cairo',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCapacitySection() {
    final capacity = widget.housing.capacity;
    final remaining = widget.housing.remainingCapacity;
    if (capacity == null && remaining == null) return const SizedBox.shrink();

    final int total = capacity ?? 0;
    final int rem = remaining ?? 0;
    final int occupied = total - rem;
    final double ratio = total > 0 ? (occupied / total).clamp(0.0, 1.0) : 0.0;

    Color barColor;
    if (ratio >= 0.9) {
      barColor = Colors.redAccent;
    } else if (ratio >= 0.6) {
      barColor = Colors.orangeAccent;
    } else {
      barColor = Colors.greenAccent;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Text(
          'الطاقة الاستيعابية',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            fontFamily: 'Cairo',
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF8BA9A7),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildCapacityChip(Icons.people_outline, 'السعة الكلية', '$total طالبة'),
                  Container(width: 1, height: 40, color: Colors.white24),
                  _buildCapacityChip(Icons.person_add_outlined, 'المقاعد المتبقية', '$rem مقعد', highlight: rem == 0),
                  Container(width: 1, height: 40, color: Colors.white24),
                  _buildCapacityChip(Icons.how_to_reg_outlined, 'المحجوزة', '$occupied مقعد'),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    '${(ratio * 100).toInt()}%',
                    style: TextStyle(
                      color: barColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Cairo',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: ratio,
                        backgroundColor: Colors.white24,
                        valueColor: AlwaysStoppedAnimation<Color>(barColor),
                        minHeight: 10,
                      ),
                    ),
                  ),
                ],
              ),
              if (rem == 0)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text(
                    '⚠️ لا توجد مقاعد متاحة حالياً',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontFamily: 'Cairo',
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCapacityChip(IconData icon, String label, String value, {bool highlight = false}) {
    return Column(
      children: [
        Icon(icon, color: highlight ? Colors.redAccent : Colors.white, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: highlight ? Colors.redAccent : Colors.white,
            fontFamily: 'Cairo',
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontFamily: 'Cairo',
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildServicesSection() {
    final services = widget.housing.services ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Text(
          'الخدمات المتاحة',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            fontFamily: 'Cairo',
          ),
        ),
        const SizedBox(height: 12),
        ...services.map(
          (s) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF8BA9A7),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3E7C78),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      s.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Cairo',
                      ),
                    ),
                    Text(
                      '+ ${s.extraPrice} ر.ي',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontFamily: 'Cairo',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomAction(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF4A7674),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            offset: const Offset(0, -5),
            blurRadius: 10,
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 55,
        child: ElevatedButton(
          onPressed: _isAlreadyRequested
              ? null
              : () async {
                  final auth = Provider.of<AuthProvider>(context, listen: false);
                  if (auth.isGuest) {
                    _showGuestDialog(context);
                    return;
                  }
                  
                  final result = await showDialog<bool>(
                    context: context,
                    builder: (context) => BookingDialog(
                      housing: widget.housing,
                      token: widget.token,
                    ),
                  );
                  if (mounted && result == true) {
                    setState(() => _isAlreadyRequested = true);
                    _checkBookingStatus();
                  }
                },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF8BA9A8),
            disabledBackgroundColor: Colors.grey[400],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          child: Text(
            _isAlreadyRequested ? 'تم الحجز بأنتظار رد المالك' : 'طلب حجز سكن',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: 'Cairo',
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  void _showGuestDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('تسجيل الدخول مطلوب', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold, color: Color(0xFF3E7C78))),
          content: const Text('لا يمكنك الحجز أو تقييم السكن كضيف. يرجى تسجيل الدخول أو إنشاء حساب جديد للمتابعة.', style: TextStyle(fontFamily: 'Cairo')),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Provider.of<AuthProvider>(context, listen: false).logout();
              },
              child: const Text('تسجيل الدخول', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold, color: Color(0xFF3E7C78))),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                Provider.of<AuthProvider>(context, listen: false).logout();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3E7C78),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('إنشاء حساب', style: TextStyle(fontFamily: 'Cairo', color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
