import 'package:flutter/material.dart';
import '../../widgets/shared/faq_list_widget.dart';
import '../../widgets/shared/contact_us_widget.dart';

class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
              // 1. Stack for Header Gradient and AppBar
              Stack(
                children: [
                  // Gradient Base
                  Container(
                    height: 150,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF3E7C78), Color(0xFF2E635F)],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(40),
                        bottomRight: Radius.circular(40),
                      ),
                    ),
                  ),

                  // Custom App Bar (inside scroll view)
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.arrow_back_ios_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const Text(
                            'مركز المساعدة',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 40),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // 2. Content Section
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                child: Column(
                  children: [
                    // Floating Search Bar (using negative margin to overlap)
                    Transform.translate(
                      offset: const Offset(0, -30),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const TextField(
                          textAlign: TextAlign.right,
                          decoration: InputDecoration(
                            hintText: 'كيف يمكننا مساعدتك؟',
                            hintStyle: TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 14,
                              color: Color(0xFF9CA3AF),
                            ),
                            prefixIcon: Icon(
                              Icons.search,
                              color: Color(0xFF3E7C78),
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              vertical: 20,
                              horizontal: 15,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    const FaqListWidget(),
                    const SizedBox(height: 35),

                    const ContactUsWidget(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
