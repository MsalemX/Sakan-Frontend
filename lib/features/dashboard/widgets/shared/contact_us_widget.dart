import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactUsWidget extends StatelessWidget {
  const ContactUsWidget({super.key});

  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'تواصل معنا',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1F2937),
          ),
        ),
        const SizedBox(height: 15),
        _buildContactCard(
          title: 'الواتساب',
          subtitle: 'تحدث معنا مباشرة',
          icon: Icons.chat_bubble_outline_rounded,
          color: Colors.green,
          onTap: () => _launchUrl('https://wa.me/966500000000'),
        ),
        const SizedBox(height: 12),
        _buildContactCard(
          title: 'انستغرام',
          subtitle: '@housing_app',
          icon: Icons.camera_alt_outlined,
          color: Colors.purple,
          onTap: () => _launchUrl('https://instagram.com/housing_app'),
        ),
        const SizedBox(height: 12),
        _buildContactCard(
          title: 'فيسبوك',
          subtitle: 'صفحتنا الرسمية',
          icon: Icons.facebook_outlined,
          color: Colors.blue,
          onTap: () => _launchUrl('https://facebook.com/housing_app'),
        ),
        const SizedBox(height: 12),
        _buildContactCard(
          title: 'الدعم الفني عبر الهاتف',
          subtitle: '+966 50 000 0000',
          icon: Icons.phone_in_talk_rounded,
          color: const Color(0xFF3E7C78),
          onTap: () => _launchUrl('tel:+966500000000'),
        ),
        const SizedBox(height: 12),
        _buildContactCard(
          title: 'البريد الإلكتروني',
          subtitle: 'support@housing.com',
          icon: Icons.email_outlined,
          color: Colors.orange,
          onTap: () => _launchUrl('mailto:support@housing.com'),
        ),
      ],
    );
  }

  Widget _buildContactCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1F2937),
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 14,
            color: Color(0xFF6B7280),
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, color: Color(0xFFD1D5DB), size: 16),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }
}
