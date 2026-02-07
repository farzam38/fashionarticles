import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
// import removed
import '../../controllers/navigation_controller.dart';
import '../screens/home_screen.dart';
import '../screens/virtual_try_on_screen.dart';

class CustomBottomNavigationBar extends StatelessWidget {
  const CustomBottomNavigationBar({super.key});

  @override
  Widget build(BuildContext context) {
    final NavigationController controller = Get.find<NavigationController>();

    return Obx(() => CurvedNavigationBar(
      backgroundColor: const Color(0xFF1A1A1A), // Dark background
      color: const Color(0xFF2A2A2A), // Slightly lighter color for the curved part
      buttonBackgroundColor: const Color(0xFFE91E63), // Light pink/magenta for selected button
      height: 65,
      animationDuration: const Duration(milliseconds: 300),
      index: controller.currentIndex,
      onTap: (index) async {
        await controller.changeIndex(index);
        _navigateToScreen(index);
      },
      items: const [
        Icon(Icons.home, size: 20, color: Colors.white),
        Icon(Icons.style, size: 20, color: Colors.white),
      ],
    ));
  }

  void _navigateToScreen(int index) {
    switch (index) {
      case 0:
        Get.offAll(() => const HomeScreen());
        break;
      case 1:
        Get.offAll(() => const VirtualTryOnScreen());
        break;
    }
  }
} 