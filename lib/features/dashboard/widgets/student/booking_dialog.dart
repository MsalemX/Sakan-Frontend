import 'package:flutter/material.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/models/housing_model.dart';
import 'package:intl/intl.dart' as intl_lib;

class BookingDialog extends StatefulWidget {
  final HousingModel housing;
  final String token;

  const BookingDialog({super.key, required this.housing, required this.token});

  @override
  State<BookingDialog> createState() => _BookingDialogState();
}

class _BookingDialogState extends State<BookingDialog> {
  bool _isLoading = false;
  final Set<int> _selectedServiceIds = {};

  void _submit() async {
    setState(() => _isLoading = true);

    final result = await ApiService.createBookingRequest(
      housingId: widget.housing.id,
      serviceIds: _selectedServiceIds.toList(),
      token: widget.token,
    );

    if (mounted) {
      setState(() => _isLoading = false);
      if (result['success']) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(
          content: Text(result['message'] ?? 'تم إرسال طلب الحجز بنجاح'),
          backgroundColor: Colors.green,
        ));
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(
          content: Text(result['message'] ?? 'فشل إرسال طلب الحجز'),
          backgroundColor: Colors.red,
        ));
      }
    }
  }

  double get _totalExtraPrice {
    double total = 0;
    if (widget.housing.services != null) {
      for (var service in widget.housing.services!) {
        if (service.id != null && _selectedServiceIds.contains(service.id)) {
          total += service.extraPrice;
        }
      }
    }
    return total;
  }

  String _formatPrice(double price) {
    return intl_lib.NumberFormat.decimalPattern().format(price);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF8BA9A8), // Lighter teal background matching image
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.9,
            maxWidth: 400,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header Row with Close Button
                Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text(
                      'طلب حجز السكن',
                      style: TextStyle(
                        fontSize: 18,
                        fontFamily: 'Cairo',
                        color: Colors.white,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft, // Left because of RTL
                      child: IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: Colors.white70, size: 24),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Housing Title
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    widget.housing.title,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Cairo',
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                ),
                // Subtitle Instruction
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'يرجى اختيار الخدمات الإضافية التي ترغب بها',
                    style: TextStyle(
                      fontSize: 12,
                      fontFamily: 'Cairo',
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(color: Colors.white30, thickness: 1),
                const SizedBox(height: 16),
                
                // Services Section Title
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'الخدمات المطلوبة',
                    style: TextStyle(
                      fontSize: 16,
                      fontFamily: 'Cairo',
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Services List
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        if (widget.housing.services != null &&
                            widget.housing.services!.isNotEmpty)
                          ...widget.housing.services!.where((s) => s.status).map((service) {
                            final isSelected =
                                service.id != null &&
                                _selectedServiceIds.contains(service.id);
                            return GestureDetector(
                              onTap: () {
                                if (service.id == null) return;
                                setState(() {
                                  if (isSelected) {
                                    _selectedServiceIds.remove(service.id!);
                                  } else {
                                    _selectedServiceIds.add(service.id!);
                                  }
                                });
                              },
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(15),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    // Circular indicator
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isSelected ? const Color(0xFF3E7C78) : Colors.grey[400]!,
                                          width: 2,
                                        ),
                                        color: isSelected ? const Color(0xFF3E7C78).withOpacity(0.1) : Colors.transparent,
                                      ),
                                      child: isSelected 
                                          ? const Center(child: Icon(Icons.check, size: 16, color: Color(0xFF3E7C78)))
                                          : null,
                                    ),
                                    const Spacer(),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          service.name,
                                          style: const TextStyle(
                                            fontFamily: 'Cairo',
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF2D3142),
                                          ),
                                        ),
                                        Text(
                                          '+ ${_formatPrice(service.extraPrice)} ر.ي / سنة',
                                          style: TextStyle(
                                            fontFamily: 'Cairo',
                                            fontSize: 13,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList()
                        else
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Text(
                              'لا توجد خدمات إضافية متوفرة',
                              style: TextStyle(fontFamily: 'Cairo', color: Colors.white70),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // Total Price Card
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      Text(
                        '${_formatPrice(_totalExtraPrice)} ر.ي / سنة',
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2D3142),
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'الإجمالي الإضافي',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 16,
                          color: Color(0xFF2D3142),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Primary Action Button
                _isLoading
                    ? const Center(child: CircularProgressIndicator(color: Colors.white))
                    : SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF3E7C78), // Matching darker button from image
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            elevation: 5,
                            shadowColor: Colors.black.withOpacity(0.3),
                          ),
                          child: const Text(
                            'إرسال الطلب',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                
                // Secondary Cancel Button
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'إلغاء',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
