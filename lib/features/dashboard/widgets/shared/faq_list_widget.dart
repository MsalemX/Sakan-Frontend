import 'package:flutter/material.dart';

class FaqListWidget extends StatelessWidget {
  const FaqListWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'الأسئلة الشائعة',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1F2937),
          ),
        ),
        const SizedBox(height: 15),
        _buildFAQItem(
          'كيف يمكنني حجز سكن؟',
          'يمكنك حجز سكن من خلال تصفح السكنات المتاحة، اختيار السكن المناسب، ثم الضغط على زر "حجز" واتباع التعليمات.',
        ),
        _buildFAQItem(
          'ماذا أفعل إذا واجهت مشكلة في الدفع؟',
          'يرجى التأكد من بيانات بطاقتك أو الرصيد المتاح. إذا استمرت المشكلة، يمكنك التواصل مع الدعم الفني مباشرة.',
        ),
        _buildFAQItem(
          'كيف يمكنني إلغاء الحجز؟',
          'يمكنك إلغاء الحجز من صفحة "حجوزاتي" قبل الموعد المحدد وفقاً لسياسة الإلغاء الخاصة بالسكن.',
        ),
        _buildFAQItem(
          'كيف يتم توثيق حسابي؟',
          'للملاك، يتم التوثيق بعد مراجعة السجل التجاري والوثائق المطلوبة من قبل الإدارة.',
        ),
      ],
    );
  }

  Widget _buildFAQItem(String question, String answer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: ExpansionTile(
        title: Text(
          question,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFF374151),
          ),
        ),
        collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
            child: Text(
              answer,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 14,
                color: Color(0xFF6B7280),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
