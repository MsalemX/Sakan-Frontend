import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../../core/models/housing_model.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/services/api_service.dart';

class AdminHousingDetailsScreen extends StatefulWidget {
  final HousingModel housing;
  final String token;

  const AdminHousingDetailsScreen({
    super.key,
    required this.housing,
    required this.token,
  });

  @override
  State<AdminHousingDetailsScreen> createState() =>
      _AdminHousingDetailsScreenState();
}

class _AdminHousingDetailsScreenState extends State<AdminHousingDetailsScreen> {
  late HousingModel _housing;
  bool _isLoading = false;
  late PageController _pageController;
  int _currentPage = 0;
  String? _fetchedOwnerName;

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
              (u is UserModel && u.id == _housing.ownerId) || 
              (u is Map && u['id'] == _housing.ownerId)
          );
          
          setState(() {
            if (owner is UserModel) {
              _fetchedOwnerName = owner.name;
            } else if (owner is Map) {
              _fetchedOwnerName = owner['name']?.toString();
            }
          });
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

  Future<void> _verify(bool status) async {
    setState(() => _isLoading = true);
    final result = await ApiService.verifyHousing(
      _housing.id,
      status,
      widget.token,
    );
    if (mounted) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result['message'])));
      if (result['success']) {
        Navigator.pop(
          context,
          true,
        ); // true indicates success, triggering a refresh
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<String> images = _housing.imageUrls;
    final bool hasImages = images.isNotEmpty;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF377375),
        body: Column(
          children: [
            // Top Image Section with Carousel and Thumbnails
            _buildImageHeader(context, _housing.imageUrls, hasImages),

            // Bottom Details Section
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(30),
                    topRight: Radius.circular(30),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTitleAndPrice(),
                      const SizedBox(height: 16),
                      _buildLocationInfo(),
                      const SizedBox(height: 24),
                      _buildCapacityInfo(),
                      const SizedBox(height: 24),
                      _buildSectionHeader('وصف السكن'),
                      const SizedBox(height: 8),
                      Text(
                        _housing.description.isNotEmpty
                            ? _housing.description
                            : 'لا يوجد وصف متاح.',
                        style: const TextStyle(
                          color: Color(0xFF4B5563),
                          fontSize: 14,
                          fontFamily: 'Cairo',
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildFeaturesSection(),
                      const SizedBox(height: 24),
                      _buildConditionsSection(),
                      const SizedBox(height: 24),
                      _buildServicesSection(),
                      const SizedBox(height: 24),
                      _buildAdministrativeInfo(),
                      const SizedBox(height: 24),
                      _buildMapSection(),
                      const SizedBox(height: 100), // Space for bottom bar
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: _buildBottomActions(),
      ),
    );
  }

  Widget _buildTitleAndPrice() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            _housing.title.isNotEmpty ? _housing.title : 'سكن بدون اسم',
            style: const TextStyle(
              color: Color(0xFF111827),
              fontSize: 24,
              fontFamily: 'Cairo',
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF377375).withOpacity(0.1),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Text(
            '${_housing.price} ريال',
            style: const TextStyle(
              color: Color(0xFF377375),
              fontSize: 18,
              fontFamily: 'Cairo',
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLocationInfo() {
    return Row(
      children: [
        const Icon(Icons.location_on_outlined, color: Colors.grey, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            _housing.city.isNotEmpty
                ? '${_housing.city}، ${_housing.address}'
                : 'الموقع غير محدد',
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 14,
              fontFamily: 'Cairo',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCapacityInfo() {
    return Row(
      children: [
        Expanded(
          child: _buildInfoTile(
            icon: Icons.people_outline,
            label: 'السعة الإجمالية',
            value: '${_housing.capacity}',
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildInfoTile(
            icon: Icons.person_add_alt_1_outlined,
            label: 'السعة المتبقية',
            value: '${_housing.remainingCapacity}',
            valueColor: const Color(0xFFF59E0B),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.grey, size: 24),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
              fontFamily: 'Cairo',
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? const Color(0xFF111827),
              fontSize: 18,
              fontFamily: 'Cairo',
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Color(0xFF111827),
        fontSize: 18,
        fontFamily: 'Cairo',
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildFeaturesSection() {
    final features = _housing.features ?? [];
    if (features.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('المميزات'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: features.map((f) => _buildChip(f)).toList(),
        ),
      ],
    );
  }

  Widget _buildChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF4B5563),
          fontSize: 13,
          fontFamily: 'Cairo',
        ),
      ),
    );
  }

  Widget _buildConditionsSection() {
    final conditions = _housing.conditions ?? [];
    if (conditions.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('شروط السكن'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: conditions.map((c) => _buildConditionChip(c)).toList(),
        ),
      ],
    );
  }

  Widget _buildConditionChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.red.withOpacity(0.1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.info_outline, color: Colors.red, size: 16),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.red,
              fontSize: 13,
              fontFamily: 'Cairo',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServicesSection() {
    final services = _housing.services ?? [];
    if (services.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('الخدمات الإضافية'),
        const SizedBox(height: 12),
        ...services.map((s) => _buildServiceRow(s)),
      ],
    );
  }

  Widget _buildServiceRow(dynamic service) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            service.name,
            style: const TextStyle(
              color: Color(0xFF111827),
              fontFamily: 'Cairo',
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            '${service.extraPrice} ر.ي',
            style: const TextStyle(
              color: Color(0xFF377375),
              fontFamily: 'Cairo',
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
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
        _buildSectionHeader('الموقع على الخريطة'),
        const SizedBox(height: 12),
        Container(
          height: 200,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: GoogleMap(
              initialCameraPosition: CameraPosition(target: latlng, zoom: 15),
              markers: {
                Marker(
                  markerId: const MarkerId('housing_loc'),
                  position: latlng,
                ),
              },
              liteModeEnabled: true, // Only for viewing
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
              myLocationButtonEnabled: false,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomActions() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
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
      child: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF377375)),
              )
            : Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _verify(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.close),
                      label: const Text(
                        'رفض',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _verify(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF377375),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text(
                        'موافقة',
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

  Widget _buildImageHeader(
    BuildContext context,
    List<String> images,
    bool hasImages,
  ) {
    return Column(
      children: [
        Container(
          height: 300,
          child: Stack(
            fit: StackFit.expand,
            children: [
              hasImages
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
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                color: Colors.grey[300],
                                child: const Icon(
                                  Icons.broken_image,
                                  color: Colors.grey,
                                  size: 50,
                                ),
                              ),
                        );
                      },
                    )
                  : Container(
                      color: Colors.grey[300],
                      child: const Icon(
                        Icons.broken_image,
                        color: Colors.grey,
                        size: 50,
                      ),
                    ),
              Positioned(
                top: 50,
                right: 20,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF377375).withOpacity(0.8),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_forward_ios,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 20,
                right: 20,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'قيد المراجعة',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Thumbnails
        if (hasImages && images.length > 1)
          Container(
            height: 60,
            margin: const EdgeInsets.symmetric(vertical: 10),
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
                    width: 60,
                    margin: const EdgeInsets.only(left: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _currentPage == index
                            ? Colors.white
                            : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.network(images[index], fit: BoxFit.cover),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildAdministrativeInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('معلومات إدارية'),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Column(
            children: [
              _buildAdminRow('رقم السكن:', '#${_housing.id}'),
              const Divider(height: 24),
              _buildAdminRow(
                'المالك:',
                _housing.ownerName ?? _fetchedOwnerName ?? '#${_housing.ownerId}',
              ),
              const Divider(height: 24),
              _buildAdminRow(
                'تاريخ الإضافة:',
                _housing.createdAt != null
                    ? '${_housing.createdAt!.year}/${_housing.createdAt!.month}/${_housing.createdAt!.day}'
                    : 'غير متوفر',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAdminRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.grey,
            fontFamily: 'Cairo',
            fontSize: 14,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF111827),
            fontFamily: 'Cairo',
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
