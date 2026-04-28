import 'package:flutter/material.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/models/housing_model.dart';
import '../../../../core/services/api_service.dart';
import '../../screens/student/housing_details_screen.dart';
import '../../screens/shared/notifications_screen.dart';

class HomeTab extends StatefulWidget {
  final UserModel user;
  final String token;
  final VoidCallback? onViewAll;

  const HomeTab({
    super.key,
    required this.user,
    required this.token,
    this.onViewAll,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  List<HousingModel> _recentHousings = [];
  Map<int, double> _averageRatings = {};
  bool _isLoading = true;
  bool _hasUnreadNotifications = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchData();
    _checkNotifications();
  }

  Future<void> _checkNotifications() async {
    try {
      final result = await ApiService.getNotifications(widget.token);
      if (mounted && result['success']) {
        final notifications = result['notifications'] as List;
        final unread = notifications.any((n) => n.readAt == null);
        setState(() {
          _hasUnreadNotifications = unread;
        });
      }
    } catch (e) {
      debugPrint('Error checking notifications in home_tab: $e');
    }
  }

  Future<void> _fetchData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await ApiService.getHousings(widget.token);
      if (result['success']) {
        List<HousingModel> allHousings = result['housings'];
        // Filter for approved/accepted housings and sort by creation date (newest first)
        final approvedHousings = allHousings
            .where((h) => h.isAccepted)
            .toList();

        // Sorting by ID descending as a proxy for 'newest' if createdAt is null or same
        approvedHousings.sort((a, b) {
          if (a.createdAt != null && b.createdAt != null) {
            return b.createdAt!.compareTo(a.createdAt!);
          }
          return b.id.compareTo(a.id);
        });

        // Take last 5
        _recentHousings = approvedHousings.take(5).toList();

        // Fetch average ratings for these 5 housings in parallel
        if (_recentHousings.isNotEmpty) {
          final ratingFutures = _recentHousings.map(
            (h) => ApiService.getAverageRating(h.id, widget.token),
          );
          final ratingResults = await Future.wait(ratingFutures);

          for (int i = 0; i < _recentHousings.length; i++) {
            if (ratingResults[i]['success']) {
              _averageRatings[_recentHousings[i].id] =
                  ratingResults[i]['average'];
            }
          }
        }
      } else {
        _errorMessage = result['message'];
      }
    } catch (e) {
      _errorMessage = 'حدث خطأ في جلب البيانات: $e';
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(
        0xFF4A7674,
      ), // Match the background color in the image
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchData,
          color: const Color(0xFF3E7C78),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                const SizedBox(height: 30),
                _buildSectionTitle(),
                const SizedBox(height: 15),
                _isLoading
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(50.0),
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                      )
                    : _errorMessage != null
                    ? _buildErrorState()
                    : _recentHousings.isEmpty
                    ? _buildEmptyState()
                    : _buildHousingsList(),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.only(top: 50, left: 24, right: 24, bottom: 24),
      decoration: const BoxDecoration(
        color: Color(
          0xFFC7D6D5,
        ), // Light teal top section matching BrowseHousingsTab
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.9),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: InkWell(
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NotificationsScreen(),
                  ),
                );
                // When we return, assume read or re-check
                if (mounted) {
                  setState(() {
                    _hasUnreadNotifications = false;
                  });
                  // Optionally re-check to be sure
                  _checkNotifications();
                }
              },
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                children: [
                  const Icon(
                    Icons.notifications_outlined,
                    color: Color(0xFF3E7C78),
                  ),
                  if (_hasUnreadNotifications)
                    Positioned(
                      right: 2,
                      top: 2,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'اكتشف سكنك المثالي',
                style: TextStyle(
                  color: Color(0xFF3E7C78),
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Cairo',
                ),
              ),
              Text(
                'البحث عن أفضل سكن للطالبات',
                style: TextStyle(
                  color: Color(0xFF7A9E9C),
                  fontSize: 12,
                  fontFamily: 'Cairo',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: widget.onViewAll,
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  Icon(Icons.arrow_back_ios, color: Colors.white, size: 12),
                  SizedBox(width: 4),
                  Text(
                    'مشاهدة الكل',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Text(
            'اخر سكنات مضافة',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: 'Cairo',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHousingsList() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      itemCount: _recentHousings.length,
      separatorBuilder: (context, index) => const SizedBox(height: 20),
      itemBuilder: (context, index) {
        final housing = _recentHousings[index];
        return _buildHousingCard(housing);
      },
    );
  }

  Widget _buildHousingCard(HousingModel housing) {
    final avgRating = _averageRatings[housing.id] ?? 0.0;
    final String? firstImageUrl = housing.imageUrls.isNotEmpty
        ? housing.imageUrls.first
        : null;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF8BA9A7), // Light teal/grey color
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image Section
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: Stack(
              children: [
                SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: firstImageUrl != null
                      ? Image.network(
                          firstImageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                color: Colors.grey[200],
                                child: const Icon(Icons.apartment, size: 50),
                              ),
                        )
                      : Container(
                          color: Colors.grey[200],
                          child: const Icon(Icons.apartment, size: 50),
                        ),
                ),
                // Price Tag
                Positioned(
                  top: 15,
                  left: 15,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3E7C78).withOpacity(0.9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${housing.price} ر.ي',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        fontFamily: 'Cairo',
                      ),
                    ),
                  ),
                ),
                // Rating Overlay
                Positioned(
                  bottom: 15,
                  right: 15,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          avgRating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Info Section
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3E7C78),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'متاح الآن',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  housing.title,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Cairo',
                  ),
                ),
                const SizedBox(height: 10),
                const Divider(color: Colors.white24, thickness: 1),
                const SizedBox(height: 10),
                Text(
                  housing.description,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontFamily: 'Cairo',
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 15),
                // Feature tag (dynamic based on conditions or title)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3E7C78).withOpacity(0.8),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${housing.title} للطالبات فقط',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontFamily: 'Cairo',
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.female, color: Colors.white, size: 18),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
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
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3E7C78),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'عرض التفاصيل',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Cairo',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 50),
            const SizedBox(height: 10),
            Text(
              _errorMessage ?? 'حدث خطأ غير معروف',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontFamily: 'Cairo',
              ),
            ),
            TextButton(
              onPressed: _fetchData,
              child: const Text(
                'إعادة المحاولة',
                style: TextStyle(color: Colors.white, fontFamily: 'Cairo'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(50.0),
        child: Column(
          children: [
            Icon(Icons.home_work_outlined, color: Colors.white54, size: 60),
            SizedBox(height: 16),
            Text(
              'لا توجد سكنات متاحة حالياً',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
                fontFamily: 'Cairo',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
