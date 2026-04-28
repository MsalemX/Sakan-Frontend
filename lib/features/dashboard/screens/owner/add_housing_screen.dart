import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dotted_border/dotted_border.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/models/housing_model.dart';
import '../../../../core/widgets/location_picker_screen.dart';

class AddHousingScreen extends StatefulWidget {
  final String token;
  final HousingModel? housing;

  const AddHousingScreen({super.key, required this.token, this.housing});

  @override
  State<AddHousingScreen> createState() => _AddHousingScreenState();
}

class _AddHousingScreenState extends State<AddHousingScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _addressController;
  late final TextEditingController _cityController;
  late final TextEditingController _capacityController;
  late final TextEditingController _remainingCapacityController;
  late final TextEditingController _latitudeController;
  late final TextEditingController _longitudeController;

  final TextEditingController _featureInputController = TextEditingController();
  final TextEditingController _serviceNameController = TextEditingController();
  final TextEditingController _servicePriceController = TextEditingController();
  final TextEditingController _conditionInputController = TextEditingController();

  List<String> _features = [];
  List<String> _conditions = [];
  List<HousingServiceModel> _services = [];
  List<File> _selectedImages = [];
  int _mainImageIndex = 0;
  bool _isLoading = false;

  final ImagePicker _picker = ImagePicker();

  // Design Colors
  static const Color primaryGreen = Color(0xFF3E7C78);
  static const Color labelGrey = Color(0xFF9EAEAD);
  static const Color inputBg = Colors.white;
  static const Color shadowColor = Color(0x0A000000);

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.housing?.title);
    _descriptionController = TextEditingController(
      text: widget.housing?.description,
    );
    _priceController = TextEditingController(
      text: widget.housing?.price.toString(),
    );
    _addressController = TextEditingController(text: widget.housing?.address);
    _cityController = TextEditingController(text: widget.housing?.city);
    _capacityController = TextEditingController(
      text: widget.housing?.capacity?.toString() ?? '1',
    );
    _remainingCapacityController = TextEditingController(
      text: widget.housing?.remainingCapacity?.toString() ?? '1',
    );
    _latitudeController = TextEditingController(
      text: widget.housing?.latitude?.toString(),
    );
    _longitudeController = TextEditingController(
      text: widget.housing?.longitude?.toString(),
    );

    _features = List.from(widget.housing?.features ?? []);
    _conditions = List.from(widget.housing?.conditions ?? []);
    _services = List.from(widget.housing?.services ?? []);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _capacityController.dispose();
    _remainingCapacityController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _featureInputController.dispose();
    _serviceNameController.dispose();
    _servicePriceController.dispose();
    _conditionInputController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final List<XFile> images = await _picker.pickMultiImage();
    if (images.isNotEmpty) {
      setState(() {
        _selectedImages.addAll(images.map((x) => File(x.path)));
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final data = {
      'name': _titleController.text,
      'description': _descriptionController.text,
      'base_price': double.tryParse(_priceController.text) ?? 1000,
      'address': _addressController.text,
      'city': _cityController.text,
      'capacity': int.tryParse(_capacityController.text) ?? 1,
      'remaining_capacity':
          int.tryParse(_remainingCapacityController.text) ?? 1,
      'latitude': double.tryParse(_latitudeController.text),
      'longitude': double.tryParse(_longitudeController.text),
      'features': _features,
      'conditions': _conditions.join(', '),
      'services': _services.map((s) => s.toJson()).toList(),
    };

    final result = widget.housing == null
        ? await ApiService.createHousing(
            data,
            widget.token,
            images: _selectedImages,
          )
        : await ApiService.updateHousing(
            widget.housing!.id,
            data,
            widget.token,
          );

    if (mounted) {
      setState(() => _isLoading = false);
      if (result['success']) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(result['message'])));
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(result['message'])));
      }
    }
  }

  void _incrementCapacity(TextEditingController controller) {
    int val = int.tryParse(controller.text) ?? 0;
    setState(() => controller.text = (val + 1).toString());
  }

  void _decrementCapacity(TextEditingController controller) {
    int val = int.tryParse(controller.text) ?? 0;
    if (val > 0) {
      setState(() => controller.text = (val - 1).toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryGreen, // Set background to dark teal
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'إضافة سكن جديد',
          style: TextStyle(
            color: primaryGreen,
            fontFamily: 'Cairo',
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF3F7FA),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade100),
              ),
              child: IconButton(
                icon: const Icon(Icons.arrow_forward, color: primaryGreen),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ],
        automaticallyImplyLeading: false,
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionCard(
                  child: Column(
                    children: [
                      _buildInputLabel('اسم السكن'),
                      _buildRedesignedTextField(
                        controller: _titleController,
                        hint: 'مثلاً: جناح النخبة الفاخر',
                        icon: Icons.apartment_rounded,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _buildImageUploadSection(),
                const SizedBox(height: 16),
                _buildSectionCard(
                  child: Column(
                    children: [
                      _buildInputLabel('وصف السكن والمرافق'),
                      _buildRedesignedTextField(
                        controller: _descriptionController,
                        hint: 'أدخل تفاصيل السكن والمرافق المتاحة بالتفصيل...',
                        icon: Icons.description_rounded,
                        maxLines: 4,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildSectionCard(
                        child: Column(
                          children: [
                            _buildInputLabel('السعر السنوي'),
                            _buildRedesignedTextField(
                              controller: _priceController,
                              hint: '1500',
                              icon: Icons.payments_outlined,
                              keyboardType: TextInputType.number,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSectionCard(
                        child: Column(
                          children: [
                            _buildInputLabel('المدينة'),
                            _buildRedesignedTextField(
                              controller: _cityController,
                              hint: 'الرياض',
                              icon: Icons.location_on_outlined,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildSectionCard(
                  child: Column(
                    children: [
                      _buildInputLabel('العنوان بالتفصيل'),
                      _buildRedesignedTextField(
                        controller: _addressController,
                        hint: 'اسم الحي والشارع...',
                        icon: Icons.map_outlined,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildCapacityCard(
                        'السعة المتبقية',
                        _remainingCapacityController,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildCapacityCard(
                        'السعة الإجمالية',
                        _capacityController,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildMapPickerButton(),
                const SizedBox(height: 24),
                _buildFeaturesHeader(),
                const SizedBox(height: 12),
                _buildFeatureChips(),
                const SizedBox(height: 24),
                _buildConditionsHeader(),
                const SizedBox(height: 12),
                _buildConditionChips(),
                const SizedBox(height: 24),
                _buildServicesHeader(),
                const SizedBox(height: 12),
                _buildServicesList(),
                const SizedBox(height: 32),
                _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : _buildSubmitButton(),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({required Widget child, EdgeInsets? padding}) {
    return Container(
      padding:
          padding ?? const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        color: inputBg,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(color: shadowColor, blurRadius: 15, offset: Offset(0, 5)),
        ],
      ),
      child: child,
    );
  }

  Widget _buildInputLabel(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(
        title,
        style: const TextStyle(
          color: labelGrey,
          fontSize: 13,
          fontFamily: 'Cairo',
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildRedesignedTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Row(
      children: [
        Icon(icon, color: labelGrey.withOpacity(0.5), size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: Color(0xFF4A4A4A),
              fontFamily: 'Cairo',
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              hintStyle: TextStyle(
                color: labelGrey.withOpacity(0.7),
                fontSize: 14,
                fontWeight: FontWeight.normal,
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCapacityCard(String label, TextEditingController controller) {
    return _buildSectionCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          _buildInputLabel(label),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => _incrementCapacity(controller),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade100),
                  ),
                  child: const Icon(Icons.add, size: 20, color: labelGrey),
                ),
              ),
              Text(
                controller.text,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF4A4A4A),
                ),
              ),
              GestureDetector(
                onTap: () => _decrementCapacity(controller),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade100),
                  ),
                  child: const Icon(Icons.remove, size: 20, color: labelGrey),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImageUploadSection() {
    return SizedBox(
      height: 110,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _selectedImages.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            // First Box: Add Camera Icon
            return Padding(
              padding: const EdgeInsets.only(left: 12),
              child: GestureDetector(
                onTap: _pickImages,
                child: DottedBorder(
                  color: labelGrey.withOpacity(0.3),
                  strokeWidth: 1.5,
                  dashPattern: const [6, 4],
                  borderType: BorderType.RRect,
                  radius: const Radius.circular(20),
                  child: Container(
                    width: 100,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.camera_alt_outlined,
                          color: labelGrey.withOpacity(0.7),
                          size: 30,
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'إضافة',
                          style: TextStyle(
                            color: labelGrey,
                            fontFamily: 'Cairo',
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          final imageIndex = index - 1;
          final isMain = imageIndex == _mainImageIndex;

          return Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Stack(
              children: [
                GestureDetector(
                  onTap: () => setState(() => _mainImageIndex = imageIndex),
                  child: Container(
                    width: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: Colors.white,
                      image: DecorationImage(
                        image: FileImage(_selectedImages[imageIndex]),
                        fit: BoxFit.cover,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: isMain
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                width: double.infinity,
                                color: const Color(0xFF9EAEAD).withOpacity(0.8),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 4,
                                ),
                                child: const Text(
                                  'رئيسية',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontFamily: 'Cairo',
                                  ),
                                ),
                              ),
                            ],
                          )
                        : null,
                  ),
                ),
                Positioned(
                  top: 5,
                  right: 5,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedImages.removeAt(imageIndex);
                        if (_mainImageIndex >= _selectedImages.length) {
                          _mainImageIndex = 0;
                        }
                      });
                    },
                    child: const CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.red,
                      child: Icon(Icons.close, color: Colors.white, size: 16),
                    ),
                  ),
                ),
                if (isMain)
                  const Positioned(
                    top: 5,
                    left: 5,
                    child: CircleAvatar(
                      radius: 10,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.star, color: Colors.orange, size: 14),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMapPickerButton() {
    return GestureDetector(
      onTap: _openMapPicker,
      child: _buildSectionCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F7FA),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.location_on_rounded,
                color: primaryGreen,
                size: 24,
              ),
            ),
            const SizedBox(width: 15),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'الموقع الجغرافي',
                  style: TextStyle(
                    color: Color(0xFF1D2939),
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  'تحديد الموقع عبر خرائط جوجل',
                  style: TextStyle(
                    color: labelGrey.withOpacity(0.8),
                    fontFamily: 'Cairo',
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const Spacer(),
            const Icon(Icons.chevron_left, color: labelGrey),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturesHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(
          onTap: _showAddFeatureDialog,
          child: DottedBorder(
            color: Colors.white.withOpacity(0.5),
            borderType: BorderType.RRect,
            radius: const Radius.circular(10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: const Row(
              children: [
                Icon(Icons.add, color: Colors.white, size: 16),
                SizedBox(width: 4),
                Text(
                  'إضافة ميزة',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Text(
          '(Features) المزايا',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Cairo',
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 10,
      children: _features.map((f) => _buildFeatureChip(f)).toList(),
    );
  }

  Widget _buildFeatureChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F2F1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: () => setState(() => _features.remove(label)),
            child: const Icon(Icons.close, color: primaryGreen, size: 16),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: primaryGreen,
              fontSize: 14,
              fontFamily: 'Cairo',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConditionsHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(
          onTap: _showAddConditionDialog,
          child: DottedBorder(
            color: Colors.white.withOpacity(0.5),
            borderType: BorderType.RRect,
            radius: const Radius.circular(10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: const Row(
              children: [
                Icon(Icons.add, color: Colors.white, size: 16),
                SizedBox(width: 4),
                Text(
                  'إضافة شرط',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Cairo',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Text(
          'الشروط (Conditions)',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Cairo',
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ],
    );
  }

  Widget _buildConditionChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 10,
      children: _conditions.map((c) => _buildConditionChip(c)).toList(),
    );
  }

  Widget _buildConditionChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFDE8E8), // Light red for conditions
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: () => setState(() => _conditions.remove(label)),
            child: const Icon(Icons.close, color: Colors.red, size: 16),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.red,
              fontSize: 14,
              fontFamily: 'Cairo',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServicesHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(
          onTap: _showAddServiceDialog,
          child: const Row(
            children: [
              Icon(Icons.add_circle, color: Colors.white, size: 24),
              SizedBox(width: 4),
              Text(
                'إضافة صف',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Cairo',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        const Text(
          'الخدمات الإضافية',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Cairo',
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ],
    );
  }

  Widget _buildServicesList() {
    if (_services.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: labelGrey.withOpacity(0.1)),
        ),
        child: const Text(
          'لا توجد خدمات مضافة بعد',
          textAlign: TextAlign.center,
          style: TextStyle(color: labelGrey, fontFamily: 'Cairo'),
        ),
      );
    }

    return Column(children: _services.map((s) => _buildServiceRow(s)).toList());
  }

  Widget _buildServiceRow(HousingServiceModel service) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _buildSectionCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => setState(() => _services.remove(service)),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: Colors.redAccent,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'اسم الخدمة',
                    style: TextStyle(
                      color: labelGrey,
                      fontSize: 11,
                      fontFamily: 'Cairo',
                    ),
                  ),
                  Text(
                    service.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      fontFamily: 'Cairo',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'السعر',
                    style: TextStyle(
                      color: labelGrey,
                      fontSize: 11,
                      fontFamily: 'Cairo',
                    ),
                  ),
                  Text(
                    '${service.extraPrice}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      fontFamily: 'Cairo',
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

  Widget _buildSubmitButton() {
    return GestureDetector(
      onTap: _submit,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF9EAEAD).withOpacity(0.9),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'إضافة السكن',
              style: TextStyle(
                color: Colors.white,
                fontFamily: 'Cairo',
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(width: 12),
            Icon(Icons.check_circle_outline, color: Colors.white, size: 24),
          ],
        ),
      ),
    );
  }

  void _showAddFeatureDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(
                      Icons.close,
                      color: primaryGreen,
                      size: 28,
                    ),
                  ),
                  const Text(
                    'إضافة ميزة',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF424242),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'اسم الميزة',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  color: primaryGreen,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F7FA),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: const Color(0xFFE0E0E0)),
                ),
                child: TextField(
                  controller: _featureInputController,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'مثلاً: واي فاي',
                    hintStyle: TextStyle(
                      color: Color(0xFF9EAEAD),
                      fontWeight: FontWeight.normal,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        if (_featureInputController.text.isNotEmpty) {
                          setState(() {
                            _features.add(_featureInputController.text);
                            _featureInputController.clear();
                          });
                          Navigator.pop(context);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: primaryGreen,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Text(
                          'إضافة',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontFamily: 'Cairo',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F7FA),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Text(
                          'إلغاء',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: primaryGreen,
                            fontFamily: 'Cairo',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddConditionDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(
                      Icons.close,
                      color: primaryGreen,
                      size: 28,
                    ),
                  ),
                  const Text(
                    'إضافة شرط',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF424242),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'الشرط',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  color: primaryGreen,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F7FA),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: const Color(0xFFE0E0E0)),
                ),
                child: TextField(
                  controller: _conditionInputController,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'مثلاً: سكن طالبات فقط',
                    hintStyle: TextStyle(
                      color: Color(0xFF9EAEAD),
                      fontWeight: FontWeight.normal,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        if (_conditionInputController.text.isNotEmpty) {
                          setState(() {
                            _conditions.add(_conditionInputController.text);
                            _conditionInputController.clear();
                          });
                          Navigator.pop(context);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: primaryGreen,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Text(
                          'إضافة',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontFamily: 'Cairo',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F7FA),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Text(
                          'إلغاء',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: primaryGreen,
                            fontFamily: 'Cairo',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddServiceDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Text(
                    'إضافة خدمة',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF424242),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.add_circle_outline,
                    color: Colors.orange,
                    size: 28,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                'اسم الخدمة',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  color: primaryGreen,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: const Color(0xFFFBE9E7),
                  ), // Light orange/red border as per image
                ),
                child: TextField(
                  controller: _serviceNameController,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.restaurant_menu, color: labelGrey),
                    hintText: 'مثلاً: تنظيف يومي',
                    hintStyle: TextStyle(
                      color: Color(0xFF9EAEAD),
                      fontWeight: FontWeight.normal,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 15,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'السعر',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  color: primaryGreen,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: const Color(0xFFFBE9E7)),
                ),
                child: TextField(
                  controller: _servicePriceController,
                  textAlign: TextAlign.right,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.payments_outlined, color: labelGrey),
                    hintText: '0.00',
                    hintStyle: TextStyle(
                      color: Color(0xFF9EAEAD),
                      fontWeight: FontWeight.normal,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 15,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        if (_serviceNameController.text.isNotEmpty &&
                            _servicePriceController.text.isNotEmpty) {
                          setState(() {
                            _services.add(
                              HousingServiceModel(
                                name: _serviceNameController.text,
                                extraPrice:
                                    double.tryParse(
                                      _servicePriceController.text,
                                    ) ??
                                    0,
                              ),
                            );
                            _serviceNameController.clear();
                            _servicePriceController.clear();
                          });
                          Navigator.pop(context);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: primaryGreen,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Text(
                          'إضافة',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontFamily: 'Cairo',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: const Color(0xFFF3F7FA)),
                        ),
                        child: const Text(
                          'إلغاء',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: primaryGreen,
                            fontFamily: 'Cairo',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openMapPicker() async {
    final lat = double.tryParse(_latitudeController.text);
    final lng = double.tryParse(_longitudeController.text);
    LatLng? initial;
    if (lat != null && lng != null) {
      initial = LatLng(lat, lng);
    }

    final LatLng? result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LocationPickerScreen(initialLocation: initial),
      ),
    );

    if (result != null) {
      setState(() {
        _latitudeController.text = result.latitude.toString();
        _longitudeController.text = result.longitude.toString();
      });
    }
  }
}
