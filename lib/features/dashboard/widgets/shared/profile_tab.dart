import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../../../../core/models/user_model.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/services/api_service.dart';
import '../../screens/student/student_profile_screen.dart';
import '../../screens/shared/help_center_screen.dart';
import '../../screens/shared/privacy_policy_screen.dart';
import '../../screens/shared/notifications_screen.dart';

class ProfileTab extends StatefulWidget {
  final UserModel user;
  final String token;

  const ProfileTab({super.key, required this.user, required this.token});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  int _totalUsers = 0;
  int _totalHousings = 0;
  bool _isLoadingStats = true;
  
  late String _name;
  late String? _profileImageUrl;
  File? _selectedImage;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _name = widget.user.name;
    _profileImageUrl = widget.user.profileImage;
    
    if (widget.user.role?.name == 'Admin') {
      _loadAdminStats();
    } else {
      setState(() => _isLoadingStats = false);
    }
  }

  @override
  void didUpdateWidget(covariant ProfileTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.user != oldWidget.user) {
      setState(() {
        _name = widget.user.name;
        _profileImageUrl = widget.user.profileImage;
      });
    }
  }

  Future<void> _loadAdminStats() async {
    final result = await ApiService.getPlatformStats(widget.token);
    if (mounted) {
      setState(() {
        _isLoadingStats = false;
        if (result['success']) {
          final stats = result['stats'];
          _totalUsers = stats['users_count'] ?? 0;
          _totalHousings = stats['housings_count'] ?? 0;
        }
      });
    }
  }

  void _showEditProfileDialog() {
    if (widget.user.role?.name == 'Student') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => StudentProfileScreen(user: widget.user, token: widget.token),
        ),
      );
      return;
    }
    final TextEditingController nameController = TextEditingController(text: _name);
    _selectedImage = null; // Reset on open

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
                left: 24,
                right: 24,
                top: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'تعديل الملف الشخصي',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF377375),
                    ),
                  ),
                  const SizedBox(height: 24),
                  GestureDetector(
                    onTap: () async {
                      final picker = ImagePicker();
                      try {
                        final pickedFile = await picker.pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 85,
                          requestFullMetadata: false,
                        );
                        if (pickedFile != null) {
                          setModalState(() {
                            _selectedImage = File(pickedFile.path);
                          });
                        }
                      } catch (e) {
                        debugPrint('Error picking image: $e');
                      }
                    },
                    child: Stack(
                      children: [
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE5E7EB),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF377375), width: 2),
                            image: _selectedImage != null
                                ? DecorationImage(
                                    image: FileImage(_selectedImage!),
                                    fit: BoxFit.cover,
                                  )
                                : (_profileImageUrl != null
                                    ? DecorationImage(
                                        image: NetworkImage(ApiService.getImageUrl(_profileImageUrl)!),
                                        fit: BoxFit.cover,
                                      )
                                    : null),
                          ),
                          child: _selectedImage == null && _profileImageUrl == null
                              ? const Icon(Icons.person, size: 50, color: Color(0xFF6B7280))
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Color(0xFF377375),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: nameController,
                    textAlign: TextAlign.right,
                    decoration: InputDecoration(
                      labelText: 'الاسم',
                      labelStyle: const TextStyle(fontFamily: 'Cairo'),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isUpdating ? null : () async {
                        setModalState(() => _isUpdating = true);
                        
                        Map<String, dynamic> result;
                        if (widget.user.role?.name == 'Admin') {
                          result = await ApiService.updateAdminProfile(
                            widget.token,
                            nameController.text.trim(),
                            _selectedImage?.path,
                          );
                        } else {
                          result = await ApiService.updateOwnerProfile(
                            widget.token,
                            nameController.text.trim(),
                            _selectedImage?.path,
                          );
                        }
                        
                        if (mounted) {
                          setModalState(() => _isUpdating = false);
                          Navigator.pop(ctx);
                          if (result['success']) {
                            String? updatedImageUrl;
                            if (result['user'] != null && result['user']['profile_image'] != null) {
                                // Add a timestamp query param to bypass network caching
                                final timestamp = DateTime.now().millisecondsSinceEpoch;
                                updatedImageUrl = '${result['user']['profile_image']}?t=$timestamp';
                            }
                            
                            final authProvider = Provider.of<AuthProvider>(context, listen: false);
                            final updatedUser = widget.user.copyWith(
                              name: nameController.text.trim(),
                              profileImage: result['user'] != null ? result['user']['profile_image'] : _profileImageUrl,
                            );
                            authProvider.updateUser(updatedUser);

                            setState(() {
                              _name = nameController.text.trim();
                              if (updatedImageUrl != null) {
                                _profileImageUrl = updatedImageUrl;
                              }
                            });
                            
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(result['message'], style: const TextStyle(fontFamily: 'Cairo')),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(result['message'], style: const TextStyle(fontFamily: 'Cairo')),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF377375),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isUpdating
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text(
                              'حفظ التغييرات',
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey[50], // Light background for the whole tab
      child: Stack(
        children: [
          // 1. Gradient Header
          Container(
            height: 240,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF3E7C78), Color(0xFF639E9B)],
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(40),
                bottomRight: Radius.circular(40),
              ),
            ),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  // Title
                  const Text(
                    'حسابي',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 30),

                  // 2. Floating Profile Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Avatar
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF3E7C78), width: 3),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10),
                            ],
                          ),
                          child: CircleAvatar(
                            backgroundColor: const Color(0xFFE5E7EB),
                            backgroundImage: ApiService.getImageUrl(_profileImageUrl) != null
                                ? NetworkImage(ApiService.getImageUrl(_profileImageUrl)!)
                                : null,
                            child: ApiService.getImageUrl(_profileImageUrl) == null
                                ? const Icon(Icons.person, size: 50, color: Color(0xFF9CA3AF))
                                : null,
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Name
                        Text(
                          _name,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                        // Role Badge
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3E7C78).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            widget.user.role?.name == 'Admin'
                                ? 'مدير النظام'
                                : ((widget.user.role?.name.toLowerCase().contains('owner') ?? false)
                                    ? 'مالك سكن'
                                    : 'طالب / طالبة'),
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF3E7C78),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Divider(height: 1, color: Color(0xFFF3F4F6)),
                        const SizedBox(height: 20),
                        // Specific Role Info
                        _buildRoleSpecificInfo(),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // 3. Menu Items
                  _buildSectionTitle('إعدادات الحساب'),
                  _buildMenuTile(
                    label: 'تعديل الملف الشخصي',
                    icon: Icons.edit_note_rounded,
                    onTap: _showEditProfileDialog,
                  ),
                  _buildMenuTile(
                    label: 'البريد الإلكتروني',
                    icon: Icons.email_outlined,
                    subtitle: widget.user.email,
                    onTap: () {},
                  ),
                  _buildMenuTile(
                    label: 'تنبيهات النظام',
                    icon: Icons.notifications_none_rounded,
                    trailing: _buildNotificationToggle(),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const NotificationsScreen()),
                      );
                    },
                  ),

                  const SizedBox(height: 20),
                  _buildSectionTitle('المساعدة والدعم'),
                  _buildMenuTile(
                    label: 'مركز المساعدة',
                    icon: Icons.help_outline_rounded,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const HelpCenterScreen()),
                      );
                    },
                  ),
                  _buildMenuTile(
                    label: 'سياسة الخصوصية',
                    icon: Icons.privacy_tip_outlined,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const PrivacyPolicyScreen()),
                      );
                    },
                  ),

                  const SizedBox(height: 30),
                  // Logout
                  _buildLogoutButton(),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleSpecificInfo() {
    final roleName = widget.user.role?.name;
    if (roleName == 'Admin') {
      return _isLoadingStats
          ? const Center(child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)))
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStat('المستخدمين', _totalUsers.toString(), Icons.people_outline),
                Container(width: 1, height: 40, color: const Color(0xFFE5E7EB)),
                _buildStat('السكنات', _totalHousings.toString(), Icons.home_work_outlined),
              ],
            );
    } else if (roleName?.toLowerCase().contains('owner') ?? false) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.assignment_outlined, size: 20, color: Color(0xFF6B7280)),
          const SizedBox(width: 8),
          const Text('السجل التجاري: ', style: TextStyle(fontFamily: 'Cairo', color: Color(0xFF6B7280))),
          Flexible(
            child: Text(
              widget.user.housingOwner?.commercialRegister ?? 'غير متوفر',
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.bold,
                color: Color(0xFF3E7C78),
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      );
    } else {
      return const SizedBox();
    }
  }

  Widget _buildStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF3E7C78), size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontFamily: 'Cairo', fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: const TextStyle(fontFamily: 'Cairo', fontSize: 12, color: Color(0xFF6B7280)),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, right: 4),
      child: Align(
        alignment: Alignment.centerRight,
        child: Text(
          title,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF6B7280),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuTile({
    required String label,
    required IconData icon,
    String? subtitle,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1),
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF3E7C78).withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: const Color(0xFF3E7C78), size: 22),
        ),
        title: Text(
          label,
          style: const TextStyle(fontFamily: 'Cairo', fontSize: 15, fontWeight: FontWeight.w600),
        ),
        subtitle: subtitle != null
            ? Text(subtitle, style: const TextStyle(fontFamily: 'Cairo', fontSize: 13, color: Color(0xFF9CA3AF)))
            : null,
        trailing: trailing ?? const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Color(0xFFD1D5DB)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
    );
  }

  Widget _buildNotificationToggle() {
    return Switch.adaptive(
      value: true,
      onChanged: (val) {},
      activeColor: const Color(0xFF3E7C78),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () {
          Provider.of<AuthProvider>(context, listen: false).logout();
        },
        icon: const Icon(Icons.logout_rounded, color: Colors.red, size: 20),
        label: const Text(
          'تسجيل الخروج',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          side: const BorderSide(color: Color(0xFFFEE2E2), width: 2),
          backgroundColor: const Color(0xFFFEF2F2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}
