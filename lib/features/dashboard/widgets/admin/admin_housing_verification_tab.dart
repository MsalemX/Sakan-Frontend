import 'package:flutter/material.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/models/housing_model.dart';
import '../../screens/admin/admin_housing_details_screen.dart';

class AdminHousingVerificationTab extends StatefulWidget {
  final String token;

  const AdminHousingVerificationTab({super.key, required this.token});

  @override
  State<AdminHousingVerificationTab> createState() =>
      _AdminHousingVerificationTabState();
}

class _AdminHousingVerificationTabState
    extends State<AdminHousingVerificationTab> {
  List<HousingModel> _housings = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchHousings();
  }

  Future<void> _fetchHousings() async {
    setState(() => _isLoading = true);
    final result = await ApiService.getPendingHousings(widget.token);
    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result['success']) {
          _housings = List<HousingModel>.from(result['housings']);
        }
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF377375),
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            const SizedBox(height: 10),
            _buildDividerBar(),
            const SizedBox(height: 10),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : _housings.isEmpty
                  ? _buildEmptyState()
                  : _buildHousingsList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Text(
          'توثيق المساكن',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            fontFamily: 'Cairo',
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildDividerBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.arrow_left, color: Colors.white, size: 24),
          const SizedBox(width: 4),
          Expanded(
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.5),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.arrow_right, color: Colors.white, size: 24),
        ],
      ),
    );
  }

  Widget _buildHousingsList() {
    return RefreshIndicator(
      onRefresh: _fetchHousings,
      color: const Color(0xFF377375),
      child: GridView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.8,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
        ),
        itemCount: _housings.length,
        itemBuilder: (context, index) {
          final housing = _housings[index];
          return _buildHousingVerificationCard(housing);
        },
      ),
    );
  }

  Widget _buildHousingVerificationCard(HousingModel housing) {
    // Generate a placeholder image URL if none exists
    final imageUrl = housing.imageUrls.isNotEmpty
        ? housing.imageUrls.first
        : 'https://images.unsplash.com/photo-1545324418-cc1a3fa10c00?q=80&w=400&auto=format&fit=crop';

    debugPrint('Housing image URL: $imageUrl');

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AdminHousingDetailsScreen(
              housing: housing,
              token: widget.token,
            ),
          ),
        );
        if (result == true) {
          _fetchHousings();
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 3,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: Colors.grey[300],
                        child: const Icon(Icons.broken_image, color: Colors.grey),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: const BoxDecoration(
                          color: Color(0xFFF59E0B), // Orange color
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'قيد المراجعة',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        housing.title.isNotEmpty ? housing.title : 'سكن بدون اسم',
                        style: const TextStyle(
                          color: Color(0xFF1F2937),
                          fontFamily: 'Cairo',
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        housing.city.isNotEmpty ? housing.city : 'غير محدد',
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontFamily: 'Cairo',
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }



  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.house_siding_outlined, size: 80, color: Colors.white54),
          SizedBox(height: 16),
          Text(
            'لا توجد سكنات بانتظار التوثيق',
            style: TextStyle(
              color: Colors.white70,
              fontFamily: 'Cairo',
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}
