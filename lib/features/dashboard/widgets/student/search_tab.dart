import 'package:flutter/material.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/models/housing_model.dart';
import 'booking_dialog.dart';

class SearchTab extends StatefulWidget {
  final String token;

  const SearchTab({super.key, required this.token});

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  final TextEditingController _searchController = TextEditingController();
  List<HousingModel> _allHousings = [];
  List<HousingModel> _filteredHousings = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchHousings();
  }

  Future<void> _fetchHousings() async {
    setState(() => _isLoading = true);
    final result = await ApiService.getHousings(widget.token);
    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result['success']) {
          final List<HousingModel> housings = result['housings'];
          // Filter only approved/accepted housings
          _allHousings = housings.where((h) => h.isAccepted).toList();
          _filteredHousings = List.from(_allHousings);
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
    return Column(
      children: [
        const SizedBox(height: 40),
        _buildSearchHeader(),
        Expanded(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF3E7C78)),
                )
              : _filteredHousings.isEmpty
              ? _buildEmptyState()
              : _buildHousingsList(),
        ),
      ],
    );
  }

  Widget _buildSearchHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'السكنات',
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
            decoration: InputDecoration(
              hintText: 'ابحث عن مدينة، عنوان، أو اسم السكن...',
              hintStyle: const TextStyle(fontFamily: 'Cairo', fontSize: 13),
              prefixIcon: const Icon(Icons.search, color: Color(0xFF3E7C78)),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 20),
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.grey[100],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 2,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: Stack(
              children: [
                Container(
                  height: 200,
                  width: double.infinity,
                  color: Colors.grey[100],
                  child: firstImageUrl != null
                      ? Image.network(
                          firstImageUrl,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return const Center(
                              child: CircularProgressIndicator(
                                color: Color(0xFF3E7C78),
                                strokeWidth: 2,
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) =>
                              const Center(
                                child: Icon(
                                  Icons.image_not_supported_outlined,
                                  size: 50,
                                  color: Colors.grey,
                                ),
                              ),
                        )
                      : const Center(
                          child: Icon(
                            Icons.image_outlined,
                            size: 50,
                            color: Colors.grey,
                          ),
                        ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3E7C78).withOpacity(0.9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${housing.price} ر.ي',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Cairo',
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  housing.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Cairo',
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: Color(0xFF3E7C78),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${housing.city}، ${housing.address}',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 13,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (housing.features != null &&
                    housing.features!.isNotEmpty) ...[
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: housing.features!
                        .take(3)
                        .map(
                          (f) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3E7C78).withOpacity(0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              f,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF3E7C78),
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Cairo',
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  housing.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                    fontFamily: 'Cairo',
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _showBookingDialog(housing),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3E7C78),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: const Text(
                      'عرض التفاصيل والطلب',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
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

  void _showBookingDialog(HousingModel housing) {
    showDialog(
      context: context,
      builder: (context) =>
          BookingDialog(housing: housing, token: widget.token),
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
              color: Colors.grey[100],
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.search_off_outlined,
              size: 60,
              color: Colors.grey[400],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'لم نجد أي سكن يطابق بحثك',
            style: TextStyle(
              color: Color(0xFF3E7C78),
              fontWeight: FontWeight.bold,
              fontFamily: 'Cairo',
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'جرب كلمات بحث أخرى أو امسح البحث',
            style: TextStyle(
              color: Colors.grey[500],
              fontFamily: 'Cairo',
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
