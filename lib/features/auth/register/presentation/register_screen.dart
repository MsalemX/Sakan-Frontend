import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../widgets/account_type_card.dart';
import '../widgets/step_indicator.dart';
import '../../../../core/services/api_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  int _currentStep = 0;
  bool _isOwner = true; // Default to Property Owner
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _idNumberController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _studentNameController = TextEditingController();
  final TextEditingController _studentIdController = TextEditingController();
  final TextEditingController _nationalityController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _universityController = TextEditingController();
  final TextEditingController _majorController = TextEditingController();
  final TextEditingController _studyLevelController = TextEditingController();
  final TextEditingController _academicIdController = TextEditingController();
  final TextEditingController _cardNumberController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  File? _profileImage;
  File? _idImage;
  File? _fatherIdImage;
  File? _universityCardImage;
  File? _enrollmentImage;
  File? _commercialRegistryImage;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1200,
      maxHeight: 1200,
    );

    if (pickedFile != null) {
      setState(() {
        _profileImage = File(pickedFile.path);
      });
    }
  }

  Future<void> _pickDocument(String type) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1200,
      maxHeight: 1200,
    );

    if (pickedFile != null) {
      setState(() {
        if (type == 'id') _idImage = File(pickedFile.path);
        if (type == 'father_id') _fatherIdImage = File(pickedFile.path);
        if (type == 'university_card') _universityCardImage = File(pickedFile.path);
        if (type == 'enrollment') _enrollmentImage = File(pickedFile.path);
        if (type == 'commercial_registry') _commercialRegistryImage = File(pickedFile.path);
      });
    }
  }

  void _register() async {
    setState(() => _isLoading = true);

    Map<String, dynamic> userData = {
      'email': _emailController.text.trim(),
      'password': _passwordController.text,
      'role_name': _isOwner ? 'Housing Owner' : 'Student',
    };

    Map<String, File> images = {};
    if (_profileImage != null) {
      // Use 'image' as the general key for profile pictures
      images['image'] = _profileImage!;
    }
    if (_idImage != null) images['personal_id_image'] = _idImage!;
    if (_fatherIdImage != null) images['father_id_image'] = _fatherIdImage!;
    if (_universityCardImage != null) images['university_card_image'] = _universityCardImage!;
    if (_enrollmentImage != null) images['proof_of_enrollment'] = _enrollmentImage!;
    if (_commercialRegistryImage != null) images['commercial_register'] = _commercialRegistryImage!;

    if (_isOwner) {
      userData['name'] = _fullNameController.text;
      userData['full_name'] = _fullNameController.text;
      userData['phone_number'] = _mobileController.text;
      userData['id_number'] = _idNumberController.text;
    } else {
      userData['name'] = _studentNameController.text;
      userData['full_name'] = _studentNameController.text;
      userData['personal_id'] = _studentIdController.text;
      userData['university_name'] = _universityController.text;
      userData['major'] = _majorController.text;
      userData['academic_level'] = _studyLevelController.text;
      userData['phone_number'] = _mobileController.text;
      userData['address'] = _addressController.text;
      userData['nationality'] = _nationalityController.text;
      userData['card_number'] = _cardNumberController.text;
      userData['university_id'] = _academicIdController.text;
      
      userData['university_id'] = _academicIdController.text;
    }

    final result = await ApiService.register(userData, images: images);

    setState(() => _isLoading = false);

    if (result['success']) {
      final token = result['token'] as String;
      final user = result['user'] as UserModel;

      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isOwner
              ? 'تم إنشاء الحساب بنجاح، بانتظار مراجعة الإدارة لتفعيل حسابك.'
              : 'تم إنشاء الحساب بنجاح'),
          backgroundColor: const Color(0xFF3E7C78),
        ),
      );

      if (_isOwner) {
        // Owners must wait for approval, so redirect to Login
        // ignore: use_build_context_synchronously
        Navigator.of(context).pop(); // Back to Login or first screen
      } else {
        // Students are logged in immediately
        // ignore: use_build_context_synchronously
        Provider.of<AuthProvider>(context, listen: false).login(token, user);
      }

      // ignore: use_build_context_synchronously
      Navigator.popUntil(context, (route) => route.isFirst);
    } else {
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result['message'])));
    }
  }

  int get _totalSteps => _isOwner ? 2 : 3;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Stack(
          children: [
            // Dark Teal Header with Flower Background
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 250,
              child: Container(
                color: const Color(0xFF3E7C78),
                child: Stack(
                  children: [
                    Positioned(
                      top: 40,
                      left: 0,
                      right: 0,
                      child: Image.asset(
                        'assets/images/flower.png',
                        height: 220,
                        fit: BoxFit.contain,
                      ),
                    ),
                    // Back Button
                    Positioned(
                      top: 50,
                      right: 20,
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_forward_ios,
                            size: 18,
                            color: Color(0xFF3E7C78),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Main Content Area
            Positioned(
              top: 180,
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 30,
                ),
                decoration: const BoxDecoration(
                  color: Color(0xFFE9EBEA), // Light grey background from image
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(50),
                    topRight: Radius.circular(50),
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      'نوع الحساب',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF535D5C),
                        fontFamily: 'Cairo',
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Dynamic Step Indicator
                    SizedBox(
                      width: 200,
                      child: StepIndicator(
                        totalSteps: _totalSteps,
                        currentStep: _currentStep,
                      ),
                    ),
                    const SizedBox(height: 40),

                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            const Text(
                              'اختر نوع الحساب',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF3E7C78),
                                fontFamily: 'Cairo',
                              ),
                            ),
                            const SizedBox(height: 30),

                            // Account Type Selection Cards
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AccountTypeCard(
                                  title: 'أنا مالك سكن',
                                  icon: Icons.home_work_outlined,
                                  isSelected: _isOwner,
                                  onTap: () {
                                    setState(() {
                                      _isOwner = true;
                                      _currentStep =
                                          0; // Reset step if type changes
                                    });
                                  },
                                ),
                                const SizedBox(width: 30),
                                AccountTypeCard(
                                  title: 'طالب',
                                  icon: Icons.school_outlined,
                                  isSelected: !_isOwner,
                                  onTap: () {
                                    setState(() {
                                      _isOwner = false;
                                      _currentStep =
                                          0; // Reset step if type changes
                                    });
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 40),

                            // Forms (Show if step 0)
                            if (_currentStep == 0) ...[
                              _buildLabel('البريد الإلكتروني'),
                              const SizedBox(height: 8),
                              CustomTextField(
                                controller: _emailController,
                                hint: 'example@mail.com',
                                suffixIcon: Icons.email_outlined,
                              ),
                              const SizedBox(height: 20),
                              _buildLabel('كلمة المرور'),
                              const SizedBox(height: 8),
                              CustomTextField(
                                controller: _passwordController,
                                hint: '********',
                                suffixIcon: Icons.lock_outline,
                                obscureText: _obscurePassword,
                                prefixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                    color: Colors.grey,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                ),
                              ),
                              const Align(
                                alignment: Alignment.centerRight,
                                child: Padding(
                                  padding: EdgeInsets.only(top: 4, right: 8),
                                  child: Text(
                                    'يجب أن تحتوي على 8 خانات على الأقل',
                                    style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ],

                            // Step 2 content
                            if (_currentStep == 1) ...[
                              if (_isOwner)
                                _buildOwnerStep2()
                              else
                                _buildStudentStep2(),
                            ],

                            // Step 3 (only for Student)
                            if (_currentStep == 2) ...[_buildStudentStep3()],

                            const SizedBox(height: 40),

                            // Continue Button
                            _isLoading
                                ? const CircularProgressIndicator(
                                    color: Color(0xFF3E7C78),
                                  )
                                : CustomButton(
                                    text: (_currentStep == _totalSteps - 1)
                                        ? (_isOwner
                                              ? 'إنشاء حساب'
                                              : 'حفظ البيانات وإرسال')
                                        : 'المتابعة',
                                    onPressed: () {
                                      if (_currentStep < _totalSteps - 1) {
                                        setState(() {
                                          _currentStep++;
                                        });
                                      } else {
                                        _register();
                                      }
                                    },
                                  ),
                            if (_currentStep == _totalSteps - 1) ...[
                              const SizedBox(height: 20),
                              const Text(
                                'جميع البيانات المرفوعة يتم التعامل معها بسرية تامة',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                  fontFamily: 'Cairo',
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                            const SizedBox(height: 40),
                          ],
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
    );
  }

  Widget _buildLabel(String text) {
    return Align(
      alignment: Alignment.centerRight,
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF7D8C8B),
          fontSize: 14,
          fontWeight: FontWeight.w500,
          fontFamily: 'Cairo',
        ),
      ),
    );
  }

  Widget _buildStudentStep2() {
    return Column(
      children: [
        const Text(
          'بيانات تسجيل الطالب التفصيلية',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFF3E7C78),
            fontFamily: 'Cairo',
          ),
        ),
        const Text(
          'يرجى إكمال الحقول التالية لإتمام عملية التسجيل.',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey,
            fontFamily: 'Cairo',
          ),
        ),
        const SizedBox(height: 30),

        // Profile Photo Picker 
        GestureDetector(
          onTap: _pickImage,
          child: Stack(
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF3E7C78),
                    width: 2,
                    style: BorderStyle.solid,
                  ),
                  image: _profileImage != null
                      ? DecorationImage(
                          image: FileImage(_profileImage!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: _profileImage == null
                    ? const Center(
                        child: Icon(
                          Icons.person_outline,
                          size: 60,
                          color: Color(0xFF3E7C78),
                        ),
                      )
                    : null,
              ),
              Positioned(
                bottom: 0,
                left: 5,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Color(0xFF3E7C78),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.camera_enhance,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'الصورة الشخصية',
          style: TextStyle(color: Colors.grey, fontFamily: 'Cairo'),
        ),
        const SizedBox(height: 30),

        _buildLabel('اسم الطالب'),
        const SizedBox(height: 8),
        CustomTextField(
          controller: _studentNameController,
          hint: 'أدخل اسم الطالب الكامل',
          suffixIcon: Icons.person_outline,
        ),
        const SizedBox(height: 20),

        _buildLabel('الهوية الوطنية'),
        const SizedBox(height: 8),
        CustomTextField(
          controller: _studentIdController,
          hint: 'أدخل رقم الهوية الوطنية',
          suffixIcon: Icons.fingerprint,
        ),
        const SizedBox(height: 15),

        // Personal ID Image Picker
        _buildLabel('صورة البطاقة الشخصية'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _pickDocument('id'),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: _idImage != null ? Border.all(color: const Color(0xFF3E7C78)) : null,
            ),
            child: Row(
              children: [
                if (_idImage != null)
                  const Icon(Icons.check_circle, color: Color(0xFF3E7C78))
                else
                  const Icon(Icons.image_outlined, color: Colors.grey),
                const Spacer(),
                Text(
                  _idImage != null ? 'تم رفع الصورة' : 'ارفع صورة البطاقة الشخصية',
                  style: TextStyle(
                    color: _idImage != null ? const Color(0xFF3E7C78) : Colors.grey,
                    fontFamily: 'Cairo',
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(Icons.add_a_photo_outlined, color: Color(0xFF3E7C78)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  _buildLabel('الجنسية'),
                  const SizedBox(height: 8),
                  CustomTextField(
                    controller: _nationalityController,
                    hint: 'الجنسية',
                    suffixIcon: Icons.public,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                children: [
                  _buildLabel('رقم الجوال'),
                  const SizedBox(height: 8),
                  CustomTextField(
                    controller: _mobileController,
                    hint: '+966',
                    suffixIcon: Icons.phone_android_outlined,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        _buildLabel('العنوان'),
        const SizedBox(height: 8),
        CustomTextField(
          controller: _addressController,
          hint: 'المدينة، الحي، الشارع',
          suffixIcon: Icons.location_on_outlined,
        ),
      ],
    );
  }

  Widget _buildStudentStep3() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const Text(
              'المعلومات الأكاديمية',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF535D5C),
                fontFamily: 'Cairo',
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.school_outlined, color: Color(0xFF3E7C78)),
          ],
        ),
        const SizedBox(height: 20),

        _buildLabel('اسم الجامعة'),
        const SizedBox(height: 8),
        CustomTextField(
          controller: _universityController,
          hint: 'أدخل اسم الجامعة',
          suffixIcon: Icons.account_balance_outlined,
        ),
        const SizedBox(height: 20),

        Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  _buildLabel('المستوى الدراسي'),
                  const SizedBox(height: 8),
                  CustomTextField(
                    controller: _studyLevelController,
                    hint: 'اختر المستوى',
                    suffixIcon: Icons.keyboard_arrow_down,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                children: [
                  _buildLabel('التخصص'),
                  const SizedBox(height: 8),
                  CustomTextField(
                    controller: _majorController,
                    hint: 'التخصص',
                    suffixIcon: Icons.gesture,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  _buildLabel('رقم البطاقة'),
                  const SizedBox(height: 8),
                  CustomTextField(
                    controller: _cardNumberController,
                    hint: 'رقم البطاقة',
                    suffixIcon: Icons.credit_card_outlined,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                children: [
                  _buildLabel('الرقم الجامعي'),
                  const SizedBox(height: 8),
                  CustomTextField(
                    controller: _academicIdController,
                    hint: '12345678',
                    suffixIcon: Icons.badge_outlined,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 40),

        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const Text(
              'المرفقات والوثائق',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF535D5C),
                fontFamily: 'Cairo',
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.description_outlined, color: Color(0xFF3E7C78)),
          ],
        ),
        const SizedBox(height: 20),

        _buildLabel('صورة بطاقة الطالب الشخصية'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _pickDocument('id'),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: _idImage != null ? Border.all(color: const Color(0xFF3E7C78)) : null,
            ),
            child: Row(
              children: [
                if (_idImage != null)
                  const Icon(Icons.check_circle, color: Color(0xFF3E7C78))
                else
                  const Icon(Icons.image_outlined, color: Colors.grey),
                const Spacer(),
                Text(
                  _idImage != null ? 'تم رفع الصورة' : 'ارفع صورة بطاقة الطالب الشخصية',
                  style: TextStyle(
                    color: _idImage != null ? const Color(0xFF3E7C78) : Colors.grey,
                    fontFamily: 'Cairo',
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(Icons.add_a_photo_outlined, color: Color(0xFF3E7C78)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        _buildLabel('إثبات القيد'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _pickDocument('enrollment'),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: _enrollmentImage != null ? Border.all(color: const Color(0xFF3E7C78)) : null,
            ),
            child: Row(
              children: [
                if (_enrollmentImage != null)
                  const Icon(Icons.check_circle, color: Color(0xFF3E7C78))
                else
                  const Icon(Icons.attach_file, color: Colors.grey),
                const Spacer(),
                Text(
                  _enrollmentImage != null ? 'تم رفع إثبات القيد' : 'ارفع ملف إثبات القيد (PDF/JPG)',
                  style: TextStyle(
                    color: _enrollmentImage != null ? const Color(0xFF3E7C78) : Colors.grey,
                    fontFamily: 'Cairo',
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(Icons.upload_file_outlined, color: Color(0xFF3E7C78)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        _buildLabel('صورة البطاقة الجامعية'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _pickDocument('university_card'),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: _universityCardImage != null ? Border.all(color: const Color(0xFF3E7C78)) : null,
            ),
            child: Row(
              children: [
                if (_universityCardImage != null)
                  const Icon(Icons.check_circle, color: Color(0xFF3E7C78))
                else
                  const Icon(Icons.image_outlined, color: Colors.grey),
                const Spacer(),
                Text(
                  _universityCardImage != null ? 'تم رفع صورة البطاقة' : 'ارفع صورة البطاقة الجامعية',
                  style: TextStyle(
                    color: _universityCardImage != null ? const Color(0xFF3E7C78) : Colors.grey,
                    fontFamily: 'Cairo',
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(Icons.add_a_photo_outlined, color: Color(0xFF3E7C78)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        _buildLabel('صورة بطاقة الأب (اختياري)'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _pickDocument('father_id'),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: _fatherIdImage != null ? Border.all(color: const Color(0xFF3E7C78)) : null,
            ),
            child: Row(
              children: [
                if (_fatherIdImage != null)
                  const Icon(Icons.check_circle, color: Color(0xFF3E7C78))
                else
                  const Icon(Icons.badge_outlined, color: Colors.grey),
                const Spacer(),
                Text(
                  _fatherIdImage != null ? 'تم رفع صورة بطاقة الأب' : 'ارفع صورة بطاقة الأب',
                  style: TextStyle(
                    color: _fatherIdImage != null ? const Color(0xFF3E7C78) : Colors.grey,
                    fontFamily: 'Cairo',
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(Icons.add_a_photo_outlined, color: Color(0xFF3E7C78)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOwnerStep2() {
    return Column(
      children: [
        // Profile Photo Picker 
        GestureDetector(
          onTap: _pickImage,
          child: Stack(
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF3E7C78),
                    width: 2,
                    style: BorderStyle.solid,
                  ),
                  image: _profileImage != null
                      ? DecorationImage(
                          image: FileImage(_profileImage!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: _profileImage == null
                    ? const Center(
                        child: Icon(
                          Icons.person_outline,
                          size: 60,
                          color: Color(0xFF3E7C78),
                        ),
                      )
                    : null,
              ),
              Positioned(
                bottom: 0,
                left: 5,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Color(0xFF3E7C78),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.camera_enhance,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'الصورة الشخصية',
          style: TextStyle(color: Colors.grey, fontFamily: 'Cairo'),
        ),
        const SizedBox(height: 20),
        const Text(
          'أهلاً بك كصاحب سكن',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Color(0xFF535D5C),
            fontFamily: 'Cairo',
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'انضم إلينا لإدارة وحداتك السكنية والوصول لآلاف الطلاب بسهولة',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey,
            fontFamily: 'Cairo',
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 30),
        _buildLabel('الاسم الكامل'),
        const SizedBox(height: 8),
        CustomTextField(
          controller: _fullNameController,
          hint: 'أدخل اسمك الثلاثي',
          suffixIcon: Icons.person_outline,
        ),
        const SizedBox(height: 20),
        _buildLabel('رقم الهوية'),
        const SizedBox(height: 8),
        CustomTextField(
          controller: _idNumberController,
          hint: '1XXXXXXXXX',
          suffixIcon: Icons.badge_outlined,
        ),
        const SizedBox(height: 20),

        // Commercial Registry Image Picker
        _buildLabel('صورة السجل التجاري'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _pickDocument('commercial_registry'),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15),
              border: _commercialRegistryImage != null ? Border.all(color: const Color(0xFF3E7C78)) : null,
            ),
            child: Row(
              children: [
                if (_commercialRegistryImage != null)
                  const Icon(Icons.check_circle, color: Color(0xFF3E7C78))
                else
                  const Icon(Icons.image_outlined, color: Colors.grey),
                const Spacer(),
                Text(
                  _commercialRegistryImage != null ? 'تم رفع السجل التجاري' : 'ارفع صورة السجل التجاري',
                  style: TextStyle(
                    color: _commercialRegistryImage != null ? const Color(0xFF3E7C78) : Colors.grey,
                    fontFamily: 'Cairo',
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(Icons.add_a_photo_outlined, color: Color(0xFF3E7C78)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        _buildLabel('رقم الجوال'),
        const SizedBox(height: 8),
        CustomTextField(
          controller: _mobileController,
          hint: '05XXXXXXXX',
          suffixIcon: Icons.phone_android_outlined,
        ),
      ],
    );
  }
}
