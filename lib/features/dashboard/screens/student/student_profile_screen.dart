import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/providers/auth_provider.dart';
import 'package:provider/provider.dart';

class StudentProfileScreen extends StatefulWidget {
  final UserModel user;
  final String token;

  const StudentProfileScreen({
    super.key,
    required this.user,
    required this.token,
  });

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = true;
  bool _isSaving = false;
  StudentModel? _student;

  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _universityController = TextEditingController();
  final TextEditingController _majorController = TextEditingController();
  final TextEditingController _levelController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _nationalityController = TextEditingController();

  // Images
  File? _profileImage;
  File? _personalIdImage;
  File? _fatherIdImage;
  File? _uniCardImage;
  File? _enrollmentImage;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.user.name;
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    final result = await ApiService.getStudentProfile(widget.token);
    if (mounted) {
      setState(() {
        _isLoading = false;
        if (result['success']) {
          _student = result['student'];
          _fullNameController.text = _student?.fullName ?? '';
          _universityController.text = _student?.universityName ?? '';
          _majorController.text = _student?.major ?? '';
          _levelController.text = _student?.academicLevel ?? '';
          _phoneController.text = _student?.phoneNumber ?? '';
          _addressController.text = _student?.address ?? '';
          _nationalityController.text = _student?.nationality ?? '';
        }
      });
    }
  }

  Future<void> _pickImage(String type) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        switch (type) {
          case 'profile':
            _profileImage = File(pickedFile.path);
            break;
          case 'personal_id':
            _personalIdImage = File(pickedFile.path);
            break;
          case 'father_id':
            _fatherIdImage = File(pickedFile.path);
            break;
          case 'uni_card':
            _uniCardImage = File(pickedFile.path);
            break;
          case 'enrollment':
            _enrollmentImage = File(pickedFile.path);
            break;
        }
      });
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final fields = {
      'name': _nameController.text.trim(),
      'full_name': _fullNameController.text.trim(),
      'university_name': _universityController.text.trim(),
      'major': _majorController.text.trim(),
      'academic_level': _levelController.text.trim(),
      'phone_number': _phoneController.text.trim(),
      'address': _addressController.text.trim(),
      'nationality': _nationalityController.text.trim(),
    };

    final images = <String, File>{};
    if (_profileImage != null) images['image'] = _profileImage!;
    if (_personalIdImage != null) images['personal_id_image'] = _personalIdImage!;
    if (_fatherIdImage != null) images['father_id_image'] = _fatherIdImage!;
    if (_uniCardImage != null) images['university_card_image'] = _uniCardImage!;
    if (_enrollmentImage != null) images['proof_of_enrollment'] = _enrollmentImage!;

    final result = await ApiService.updateStudentProfile(
      token: widget.token,
      fields: fields,
      images: images,
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (result['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message']), backgroundColor: Colors.green),
        );
        
        // Update local user in AuthProvider if name or profile image changed
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final updatedStudent = result['student'] as StudentModel?;
        final updatedUser = widget.user.copyWith(
          name: _nameController.text.trim(),
          student: updatedStudent,
          profileImage: updatedStudent?.profileImage,
        );
        authProvider.updateUser(updatedUser);
        
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message']), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('الملف الشخصي', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: const Color(0xFF3E7C78),
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF3E7C78)))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _buildProfileImagePicker(),
                      const SizedBox(height: 30),
                      _buildSectionTitle('المعلومات الشخصية'),
                      const SizedBox(height: 15),
                      _buildTextField(_nameController, 'اسم المستخدم', Icons.person_outline),
                      _buildTextField(_fullNameController, 'الاسم الكامل', Icons.badge_outlined),
                      _buildTextField(_nationalityController, 'الجنسية', Icons.public_outlined),
                      _buildTextField(_phoneController, 'رقم الهاتف', Icons.phone_android_outlined, keyboardType: TextInputType.phone),
                      _buildTextField(_addressController, 'العنوان', Icons.location_on_outlined),
                      const SizedBox(height: 25),
                      _buildSectionTitle('المعلومات الأكاديمية'),
                      const SizedBox(height: 15),
                      _buildTextField(_universityController, 'اسم الجامعة', Icons.school_outlined),
                      _buildTextField(_majorController, 'التخصص', Icons.category_outlined),
                      _buildTextField(_levelController, 'المستوى الأكاديمي', Icons.trending_up_outlined),
                      const SizedBox(height: 25),
                      _buildSectionTitle('الوثائق والمرفقات'),
                      const SizedBox(height: 15),
                      _buildDocumentPicker('الهوية الشخصية', 'personal_id', _personalIdImage, _student?.personalIdImage),
                      _buildDocumentPicker('هوية ولي الأمر', 'father_id', _fatherIdImage, _student?.fatherIdImage),
                      _buildDocumentPicker('البطاقة الجامعية', 'uni_card', _uniCardImage, _student?.universityCardImage),
                      _buildDocumentPicker('إثبات القيد', 'enrollment', _enrollmentImage, _student?.proofOfEnrollment),
                      const SizedBox(height: 40),
                      _buildSaveButton(),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildProfileImagePicker() {
    return Center(
      child: Stack(
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, spreadRadius: 2),
              ],
              border: Border.all(color: const Color(0xFF3E7C78), width: 3),
            ),
            child: ClipOval(
              child: _profileImage != null
                  ? Image.file(_profileImage!, fit: BoxFit.cover)
                  : (_student?.profileImage != null
                      ? Image.network(
                          ApiService.getImageUrl(_student!.profileImage)!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => const Icon(Icons.person, size: 60, color: Colors.grey),
                        )
                      : const Icon(Icons.person, size: 60, color: Colors.grey)),
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: GestureDetector(
              onTap: () => _pickImage('profile'),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: Color(0xFF3E7C78), shape: BoxShape.circle),
                child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Align(
      alignment: Alignment.centerRight,
      child: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Cairo',
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF3E7C78),
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        style: const TextStyle(fontFamily: 'Cairo'),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontFamily: 'Cairo', color: Colors.grey),
          prefixIcon: Icon(icon, color: const Color(0xFF3E7C78)),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFF3E7C78))),
        ),
        validator: (value) => value == null || value.isEmpty ? 'هذا الحقل مطلوب' : null,
      ),
    );
  }

  Widget _buildDocumentPicker(String title, String type, File? localFile, String? remoteUrl) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontFamily: 'Cairo', fontSize: 14, color: Colors.grey)),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => _pickImage(type),
            child: Container(
              height: 120,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: localFile != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Image.file(localFile, fit: BoxFit.cover),
                    )
                  : (remoteUrl != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: Image.network(
                            ApiService.getImageUrl(remoteUrl)!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
                          ),
                        )
                      : _buildPlaceholder()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_photo_alternate_outlined, color: Colors.grey, size: 30),
          SizedBox(height: 4),
          Text('اضغط لإضافة صورة', style: TextStyle(fontFamily: 'Cairo', fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _saveProfile,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF3E7C78),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          elevation: 2,
        ),
        child: _isSaving
            ? const CircularProgressIndicator(color: Colors.white)
            : const Text(
                'حفظ التغييرات',
                style: TextStyle(fontFamily: 'Cairo', fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              ),
      ),
    );
  }
}
