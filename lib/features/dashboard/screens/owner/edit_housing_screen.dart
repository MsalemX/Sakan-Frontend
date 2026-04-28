import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dotted_border/dotted_border.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/models/housing_model.dart';
import '../../../../core/widgets/location_picker_screen.dart';

class EditHousingScreen extends StatefulWidget {
  final String token;
  final HousingModel housing;

  const EditHousingScreen({
    super.key,
    required this.token,
    required this.housing,
  });

  @override
  State<EditHousingScreen> createState() => _EditHousingScreenState();
}

class _EditHousingScreenState extends State<EditHousingScreen> {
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
  List<File> _selectedNewImages = [];
  List<HousingImageModel> _existingImages = []; // To show current images
  List<int> _deletedImageIds = [];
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
    _titleController = TextEditingController(text: widget.housing.title);
    _descriptionController = TextEditingController(
      text: widget.housing.description,
    );
    _priceController = TextEditingController(
      text: widget.housing.price.toString(),
    );
    _addressController = TextEditingController(text: widget.housing.address);
    _cityController = TextEditingController(text: widget.housing.city);
    _capacityController = TextEditingController(
      text: widget.housing.capacity?.toString() ?? '1',
    );
    _remainingCapacityController = TextEditingController(
      text: widget.housing.remainingCapacity?.toString() ?? '1',
    );
    _latitudeController = TextEditingController(
      text: widget.housing.latitude?.toString(),
    );
    _longitudeController = TextEditingController(
      text: widget.housing.longitude?.toString(),
    );

    _features = List.from(widget.housing.features ?? []);
    _conditions = List.from(widget.housing.conditions ?? []);
    _services = List.from(widget.housing.services ?? []);
    _existingImages = List.from(widget.housing.images ?? []);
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
        _selectedNewImages.addAll(images.map((x) => File(x.path)));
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
      'delete_images': _deletedImageIds,
    };

    final result = await ApiService.updateHousing(
      widget.housing.id,
      data,
      widget.token,
      images: _selectedNewImages,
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

  Future<void> _openMapPicker() async {
    double? initialLat = double.tryParse(_latitudeController.text);
    double? initialLng = double.tryParse(_longitudeController.text);

    final LatLng? pickedLocation = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LocationPickerScreen(
          initialLocation: (initialLat != null && initialLng != null)
              ? LatLng(initialLat, initialLng)
              : null,
        ),
      ),
    );

    if (pickedLocation != null) {
      setState(() {
        _latitudeController.text = pickedLocation.latitude.toString();
        _longitudeController.text = pickedLocation.longitude.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryGreen,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'تعديل بيانات السكن',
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
                if (_existingImages.isNotEmpty) ...[const SizedBox(height: 8)],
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
        itemCount: _selectedNewImages.length + _existingImages.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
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
                          'رفع صور جديدة',
                          style: TextStyle(
                            color: labelGrey,
                            fontFamily: 'Cairo',
                            fontSize: 10,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          int itemIndex = index - 1;

          // Show existing images first
          if (itemIndex < _existingImages.length) {
            return Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Stack(
                children: [
                  Container(
                    width: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      color: Colors.white,
                      image: DecorationImage(
                        image: NetworkImage(_existingImages[itemIndex].url),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 5,
                    right: 5,
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          final removed = _existingImages.removeAt(itemIndex);
                          if (removed.id != 0) {
                            _deletedImageIds.add(removed.id);
                          }
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 5,
                    left: 5,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.black26,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.cloud_done,
                        color: Colors.white,
                        size: 12,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          // Show new selected images
          int newImageIndex = itemIndex - _existingImages.length;
          return Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Stack(
              children: [
                Container(
                  width: 100,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: Colors.white,
                    image: DecorationImage(
                      image: FileImage(_selectedNewImages[newImageIndex]),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                Positioned(
                  top: 5,
                  right: 5,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedNewImages.removeAt(newImageIndex);
                      });
                    },
                    child: const CircleAvatar(
                      radius: 12,
                      backgroundColor: Colors.red,
                      child: Icon(Icons.close, color: Colors.white, size: 16),
                    ),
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
                  'تعديل الموقع الحالي',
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
          'المزايا المتاحة',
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
                'إضافة خدمة',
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
                    '${service.extraPrice} ر.ي',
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
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: primaryGreen,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          elevation: 5,
        ),
        child: const Text(
          'حفظ التعديلات',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            fontFamily: 'Cairo',
          ),
        ),
      ),
    );
  }

  void _showAddFeatureDialog() {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text(
            'إضافة ميزة جديدة',
            style: TextStyle(fontFamily: 'Cairo'),
          ),
          content: TextField(
            controller: _featureInputController,
            decoration: const InputDecoration(
              hintText: 'مثلاً: مسبح، واي فاي...',
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء', style: TextStyle(fontFamily: 'Cairo')),
            ),
            ElevatedButton(
              onPressed: () {
                if (_featureInputController.text.isNotEmpty) {
                  setState(() => _features.add(_featureInputController.text));
                  _featureInputController.clear();
                  Navigator.pop(context);
                }
              },
              child: const Text('إضافة', style: TextStyle(fontFamily: 'Cairo')),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddConditionDialog() {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text(
            'إضافة شرط جديد',
            style: TextStyle(fontFamily: 'Cairo'),
          ),
          content: TextField(
            controller: _conditionInputController,
            decoration: const InputDecoration(
              hintText: 'مثلاً: سكن طالبات فقط...',
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء', style: TextStyle(fontFamily: 'Cairo')),
            ),
            ElevatedButton(
              onPressed: () {
                if (_conditionInputController.text.isNotEmpty) {
                  setState(() => _conditions.add(_conditionInputController.text));
                  _conditionInputController.clear();
                  Navigator.pop(context);
                }
              },
              child: const Text('إضافة', style: TextStyle(fontFamily: 'Cairo')),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddServiceDialog() {
    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text(
            'إضافة خدمة إضافية',
            style: TextStyle(fontFamily: 'Cairo'),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _serviceNameController,
                decoration: const InputDecoration(
                  hintText: 'اسم الخدمة (مثلاً: تنظيف)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _servicePriceController,
                decoration: const InputDecoration(hintText: 'السعر الإضافي'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                if (_serviceNameController.text.isNotEmpty) {
                  setState(() {
                    _services.add(
                      HousingServiceModel(
                        name: _serviceNameController.text,
                        extraPrice:
                            double.tryParse(_servicePriceController.text) ?? 0,
                      ),
                    );
                  });
                  _serviceNameController.clear();
                  _servicePriceController.clear();
                  Navigator.pop(context);
                }
              },
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );
  }
}
