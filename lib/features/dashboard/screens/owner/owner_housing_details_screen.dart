import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../../core/models/housing_model.dart';
import '../../../../core/services/api_service.dart';
import './edit_housing_screen.dart';

class OwnerHousingDetailsScreen extends StatefulWidget {
  final HousingModel housing;
  final String token;

  const OwnerHousingDetailsScreen({
    super.key,
    required this.housing,
    required this.token,
  });

  @override
  State<OwnerHousingDetailsScreen> createState() =>
      _OwnerHousingDetailsScreenState();
}

class _OwnerHousingDetailsScreenState extends State<OwnerHousingDetailsScreen> {
  late PageController _pageController;
  int _currentPage = 0;
  bool _isLoading = false;
  late HousingModel _housing;
  bool _wasModified = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _housing = widget.housing;
    _fetchFullDetails();
  }

  Future<void> _fetchFullDetails() async {
    setState(() => _isLoading = true);
    final result = await ApiService.getHousingById(_housing.id, widget.token);
    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result['success']) {
          _housing = result['housing'];
          // Fallback: If ownerName is still null, try to find it in the user list
          // Although this is Owner view, keeping consistency with Admin view logic
          if (_housing.ownerName == null && _housing.ownerId != null) {
            _fetchOwnerNameFallback();
          }
        }
      });
    }
  }

  Future<void> _fetchOwnerNameFallback() async {
    final usersResult = await ApiService.getAllUsers(widget.token);
    if (mounted && usersResult['success']) {
      final dynamic usersData = usersResult['users'];
      if (usersData is List) {
        try {
          final owner = usersData.firstWhere(
            (u) =>
                (u is Map && u['id'].toString() == _housing.ownerId.toString()),
          );

          if (mounted) {
            setState(() {
              if (owner is Map) {
                // Since this is owner view, it might not be needed but good for consistency
              }
            });
          }
        } catch (e) {
          debugPrint('Error finding owner name in fallback: $e');
        }
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _refreshData() async {
    setState(() => _isLoading = true);
    final result = await ApiService.getHousingById(_housing.id, widget.token);
    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result['success']) {
          _housing = result['housing'];
          _wasModified = true;
          // Reset page if images changed
          if (_currentPage >= (_housing.images?.length ?? 0)) {
            _currentPage = 0;
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Image Section with Carousel and Thumbnails
                  _buildImageHeader(context),

                  // Information Card
                  _buildInfoCard(),

                  Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Description
                        _buildSectionTitle('وصف السكن'),
                        const SizedBox(height: 12),
                        Text(
                          _housing.description.isNotEmpty
                              ? _housing.description
                              : 'لا يوجد وصف متاح لهذا السكن حالياً...',
                          style: const TextStyle(
                            fontSize: 15,
                            fontFamily: 'Cairo',
                            color: Color(0xFF666666),
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 30),

                        // Features
                        if (_housing.features != null &&
                            _housing.features!.isNotEmpty) ...[
                          _buildSectionTitle('المميزات'),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: _housing.features!
                                .map((feature) => _buildChip(feature))
                                .toList(),
                          ),
                          const SizedBox(height: 30),
                        ],

                        // Conditions
                        if (_housing.conditions != null &&
                            _housing.conditions!.isNotEmpty) ...[
                          _buildSectionTitle('الشروط'),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: _housing.conditions!
                                .map((condition) => _buildConditionChip(condition))
                                .toList(),
                          ),
                          const SizedBox(height: 30),
                        ],

                        // Services
                        if (_housing.services != null &&
                            _housing.services!.isNotEmpty) ...[
                          _buildSectionTitle('الخدمات'),
                          const SizedBox(height: 12),
                          Column(
                            children: _housing.services!
                                .map(
                                  (service) => Padding(
                                    padding: const EdgeInsets.only(bottom: 8.0),
                                    child: _buildServiceRow(service),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 30),
                        ],

                        // Map Section
                        _buildMapSection(),
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_isLoading)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(
                  backgroundColor: Colors.transparent,
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF3E7C78)),
                ),
              ),
          ],
        ),
        bottomNavigationBar: _buildBottomActions(context),
      ),
    );
  }

  Widget _buildServiceRow(HousingServiceModel service) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF3E7C78).withOpacity(0.05),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFF3E7C78).withOpacity(0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            service.name,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 15,
              color: Color(0xFF3E7C78),
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            '${service.extraPrice} ر.ي',
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 14,
              color: Color(0xFF3E7C78),
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: _isLoading
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EditHousingScreen(
                            token: widget.token,
                            housing: _housing,
                          ),
                        ),
                      ).then((value) {
                        if (value == true && mounted) {
                          _refreshData();
                        }
                      });
                    },
              icon: const Icon(Icons.edit_outlined, size: 20),
              label: const Text(
                'تعديل السكن',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3E7C78),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 1,
            child: OutlinedButton.icon(
              onPressed: _isLoading ? null : () => _confirmDelete(context),
              icon: const Icon(Icons.delete_outline, size: 20),
              label: const Text(
                'حذف',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('حذف السكن', style: TextStyle(fontFamily: 'Cairo')),
          content: const Text(
            'هل أنت متأكد من رغبتك في حذف هذا السكن نهائياً؟',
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
      setState(() => _isLoading = true);
      final result = await ApiService.deleteHousing(
        widget.housing.id,
        widget.token,
      );
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message'] ?? 'تم الحذف',
              style: const TextStyle(fontFamily: 'Cairo'),
            ),
            backgroundColor: result['success'] ? Colors.green : Colors.red,
          ),
        );
        if (result['success']) {
          Navigator.pop(context, true); // Go back and indicate success
        }
      }
    }
  }

  Widget _buildImageHeader(BuildContext context) {
    final List<String> images = _housing.imageUrls;
    final bool hasImages = images.isNotEmpty;

    return Column(
      children: [
        Stack(
          children: [
            Container(
              height: 350,
              width: double.infinity,
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(40),
                  bottomRight: Radius.circular(40),
                ),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(40),
                  bottomRight: Radius.circular(40),
                ),
                child: hasImages
                    ? PageView.builder(
                        controller: _pageController,
                        onPageChanged: (index) {
                          setState(() {
                            _currentPage = index;
                          });
                        },
                        itemCount: images.length,
                        itemBuilder: (context, index) {
                          return Image.network(
                            images[index],
                            fit: BoxFit.cover,
                            key: ValueKey('header_${images[index]}'),
                            errorBuilder: (context, error, stackTrace) =>
                                _buildPlaceholder(),
                          );
                        },
                      )
                    : _buildPlaceholder(),
              ),
            ),
            // Back Button
            PositionedDirectional(
              top: 50,
              start: 20,
              child: GestureDetector(
                onTap: () => Navigator.pop(context, _wasModified),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new,
                    color: Color(0xFF3E7C78),
                    size: 20,
                  ),
                ),
              ),
            ),
            // Status Badge
            if (_housing.status != null)
              PositionedDirectional(
                bottom: 30,
                end: 30,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: _housing.isAccepted
                        ? const Color(0xFFD1F2EB)
                        : const Color(0xFFFEF9E7),
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    _housing.isAccepted ? 'مقبول' : 'قيد الانتظار',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF3E7C78),
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            // Page Indicator
            if (hasImages && images.length > 1)
              Positioned(
                bottom: 20,
                left: 0,
                right: 0,
                child: Row(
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
                            ? const Color(0xFF3E7C78)
                            : Colors.white.withOpacity(0.5),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        // Thumbnails Section
        if (hasImages && images.length > 1)
          Container(
            height: 80,
            margin: const EdgeInsets.only(top: 15),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: images.length,
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: () {
                    _pageController.animateToPage(
                      index,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  },
                  child: Container(
                    width: 70,
                    margin: const EdgeInsets.only(left: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _currentPage == index
                            ? const Color(0xFF3E7C78)
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        images[index],
                        fit: BoxFit.cover,
                        key: ValueKey('thumb_header_${images[index]}'),
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.grey[200],
                          child: const Icon(
                            Icons.image,
                            color: Colors.grey,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: Colors.grey[200],
      child: const Icon(Icons.home, size: 80, color: Colors.grey),
    );
  }

  Widget _buildInfoCard() {
    return Transform.translate(
      offset: const Offset(0, -20),
      child: Center(
        child: Container(
          width: 320,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(25),
            boxShadow: const [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                _housing.title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Cairo',
                  color: Color(0xFF3E7C78),
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF3E7C78).withOpacity(0.05),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(
                  '${_housing.price} ر.ي سنوياً',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Cairo',
                    color: Color(0xFF3E7C78),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            fontFamily: 'Cairo',
            color: Color(0xFF3E7C78),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 40,
          height: 3,
          decoration: BoxDecoration(
            color: const Color(0xFF3E7C78),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }

  Widget _buildChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF3E7C78).withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF3E7C78).withOpacity(0.1)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 13,
          color: Color(0xFF3E7C78),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildConditionChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.red.withOpacity(0.1)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 13,
          color: Colors.red,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildMapSection() {
    if (_housing.latitude == null || _housing.longitude == null) {
      return const SizedBox.shrink();
    }

    final latlng = LatLng(_housing.latitude!, _housing.longitude!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('الموقع على الخريطة'),
        const SizedBox(height: 12),
        Container(
          height: 200,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: const Color(0xFF3E7C78).withOpacity(0.1)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(25),
            child: GoogleMap(
              initialCameraPosition: CameraPosition(target: latlng, zoom: 15),
              markers: {
                Marker(
                  markerId: const MarkerId('housing_loc'),
                  position: latlng,
                ),
              },
              liteModeEnabled: true,
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
              myLocationButtonEnabled: false,
            ),
          ),
        ),
      ],
    );
  }
}
