import 'package:flutter/material.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/models/housing_model.dart';
import '../../screens/student/housing_details_screen.dart';

class BrowseHousingsTab extends StatefulWidget {
  final String token;

  const BrowseHousingsTab({super.key, required this.token});

  @override
  State<BrowseHousingsTab> createState() => _BrowseHousingsTabState();
}

class _BrowseHousingsTabState extends State<BrowseHousingsTab> {
  final TextEditingController _searchController = TextEditingController();
  List<HousingModel> _allHousings = [];
  List<HousingModel> _filteredHousings = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchHousings();
  }

  Future<void> _fetchHousings() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final result = await ApiService.getHousings(widget.token);
    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result['success']) {
          final List<HousingModel> housings = result['housings'];
          _allHousings = housings;
          _filteredHousings = List.from(_allHousings);
        } else {
          _errorMessage = result['message'];
        }
      });
    }
  }

  void _onSearchChanged(String value) {
    setState(() {
      if (value.isEmpty) {
        _filteredHousings = List.from(_allHousings);
      } else {
        final query = value.toLowerCase();
        _filteredHousings = _allHousings.where((h) {
          return h.title.toLowerCase().contains(query) ||
              h.city.toLowerCase().contains(query) ||
              h.address.toLowerCase().contains(query);
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF4A7674), // Premium background color
      child: Column(
        children: [
          _buildSearchHeader(),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  )
                : _errorMessage != null
                ? _buildErrorState()
                : _filteredHousings.isEmpty
                ? _buildEmptyState()
                : _buildHousingsList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchHeader() {
    return Container(
      padding: const EdgeInsets.only(top: 50, left: 24, right: 24, bottom: 24),
      decoration: const BoxDecoration(
        color: Color(0xFFC7D6D5), // Light teal top section
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const Text(
            'تصفح كافة السكنات',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              fontFamily: 'Cairo',
              color: Color(0xFF3E7C78),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            textAlign: TextAlign.right,
            decoration: InputDecoration(
              hintText: 'ابحث عن مدينة، عنوان، أو اسم السكن...',
              hintStyle: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 13,
                color: Color(0xFF7A9E9C),
              ),
              suffixIcon: const Icon(Icons.search, color: Color(0xFF3E7C78)),
              prefixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.clear,
                        size: 20,
                        color: Color(0xFF3E7C78),
                      ),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.white.withOpacity(0.9),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                vertical: 0,
                horizontal: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHousingsList() {
    return RefreshIndicator(
      onRefresh: _fetchHousings,
      color: const Color(0xFF3E7C78),
      child: ListView.separated(
        padding: const EdgeInsets.all(24),
        itemCount: _filteredHousings.length,
        separatorBuilder: (context, index) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final housing = _filteredHousings[index];
          return _buildHousingCard(housing);
        },
      ),
    );
  }

  Widget _buildHousingCard(HousingModel housing) {
    final firstImageUrl = housing.imageUrls.isNotEmpty
        ? housing.imageUrls.first
        : null;

    return Container(
      decoration: BoxDecoration(
        color: const Color(
          0xFF8BA9A7,
        ), // Light teal/grey color matching HomeTab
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
          // Image Section
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(25),
                ),
                child: SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: Hero(
                    tag: 'housing_${housing.id}',
                    child: firstImageUrl != null
                        ? Image.network(
                            firstImageUrl,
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
                    '${housing.price} ر.ي / سنة',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      fontFamily: 'Cairo',
                    ),
                  ),
                ),
              ),
            ],
          ),
          // Info Section
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  housing.title,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Cairo',
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 12),
                if (housing.features != null && housing.features!.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.end,
                    children: housing.features!
                        .take(3)
                        .map(
                          (f) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3E7C78).withOpacity(0.3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              f,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Cairo',
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                const SizedBox(height: 15),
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
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 0,
                    ),
                    child: const Text(
                      'عرض التفاصيل',
                      style: TextStyle(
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
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 60, color: Colors.white70),
            const SizedBox(height: 16),
            const Text(
              'حدث خطأ أثناء جلب البيانات',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontFamily: 'Cairo',
                fontSize: 18,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'خطأ غير معروف',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontFamily: 'Cairo',
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _fetchHousings,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF3E7C78),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'إعادة المحاولة',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Cairo',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.search_off_outlined,
              size: 60,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'لم نجد أي سكن يطابق بحثك',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontFamily: 'Cairo',
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'جرب كلمات بحث أخرى أو امسح البحث',
            style: TextStyle(
              color: Colors.white70,
              fontFamily: 'Cairo',
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
