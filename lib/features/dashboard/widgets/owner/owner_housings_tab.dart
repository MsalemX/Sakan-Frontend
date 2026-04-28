import 'package:flutter/material.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/models/housing_model.dart';
import '../../screens/owner/add_housing_screen.dart';
import '../../screens/owner/owner_housing_details_screen.dart';
import '../../screens/shared/notifications_screen.dart';


class OwnerHousingsTab extends StatefulWidget {
  final String token;

  const OwnerHousingsTab({super.key, required this.token});

  @override
  State<OwnerHousingsTab> createState() => _OwnerHousingsTabState();
}

class _OwnerHousingsTabState extends State<OwnerHousingsTab> {
  List<HousingModel> _housings = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchOwnerHousings();
  }

  Future<void> _fetchOwnerHousings() async {
    setState(() => _isLoading = true);
    final result = await ApiService.getOwnerHousings(widget.token);
    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result['success']) {
          _housings = result['housings'];
        }
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF3E7C78), // Main background color
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 20, left: 10),
        child: SizedBox(
          width: 70,
          height: 70,
          child: FloatingActionButton(
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddHousingScreen(token: widget.token),
                ),
              );
              if (result == true) _fetchOwnerHousings();
            },
            backgroundColor: Colors.white,
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(35),
              side: BorderSide(color: Colors.grey[300]!, width: 2),
            ),
            child: const Icon(
              Icons.add,
              color: Color(0xFFB5C9C7),
              size: 40,
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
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
                  const SizedBox(width: 40), // Keep title centered
                  const Text(
                    'مساكني',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF3E7C78),
                    ),
                  ),
                  // Notification Bell - Left side (end of Row in RTL)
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
                                color: Color(0xFFFF8C42),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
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
    );
  }

  Widget _buildHousingsList() {
    return RefreshIndicator(
      onRefresh: _fetchOwnerHousings,
      color: const Color(0xFF3E7C78),
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: _housings.length,
        separatorBuilder: (context, index) => const SizedBox(height: 20),
        itemBuilder: (context, index) {
          final housing = _housings[index];
          return _buildHousingCard(housing);
        },
      ),
    );
  }

  Widget _buildHousingCard(HousingModel housing) {
    return InkWell(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => OwnerHousingDetailsScreen(
              housing: housing,
              token: widget.token,
            ),
          ),
        );
        if (result == true) {
          _fetchOwnerHousings();
        }
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end, // RTL focus
          children: [
            // Housing Image with Status Badge
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                  child: (housing.images?.isNotEmpty ?? false)
                      ? Image.network(
                          housing.imageUrls[0],
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                                height: 180,
                                width: double.infinity,
                                color: Colors.grey[200],
                                child: const Icon(Icons.broken_image, size: 50),
                              ),
                        )
                      : Container(
                          height: 180,
                          width: double.infinity,
                          color: Colors.grey[200],
                          child: const Icon(Icons.home, size: 50),
                        ),
                ),
                // Status Badge
                if (housing.status != null)
                  PositionedDirectional(
                    top: 0,
                    end: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(
                        color: housing.isAccepted
                            ? const Color(0xFFD1F2EB)
                            : const Color(0xFFFEF9E7),
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                        ),
                      ),
                      child: Text(
                        housing.isAccepted
                            ? 'مقبول'
                            : 'قيد الانتظار',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF3E7C78),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Title with Underline
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        housing.title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Cairo',
                          color: Color(0xFF3E7C78),
                        ),
                        textAlign: TextAlign.right,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 200, // Slightly longer line
                        height: 1.5,
                        color: const Color(0xFF3E7C78),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Description (Fallback text if empty)
                  Text(
                    housing.description.isNotEmpty
                        ? housing.description
                        : 'لا يوجد وصف متاح لهذا السكن حالياً...',
                    style: const TextStyle(
                      fontSize: 14,
                      fontFamily: 'Cairo',
                      color: Color(0xFF3E7C78),
                    ),
                    textAlign: TextAlign.right,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 16),
                  // Price
                  Text(
                    '${housing.price} ر.ي',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Cairo',
                      color: Color(0xFF3E7C78),
                    ),
                  ),
                ],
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
          const Icon(Icons.home_work_outlined, size: 80, color: Colors.white70),
          const SizedBox(height: 16),
          const Text(
            'لا توجد مساكن مضافة حالياً',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Cairo',
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'ابدأ بإضافة أول سكن لك بالضغط على زر +',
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

