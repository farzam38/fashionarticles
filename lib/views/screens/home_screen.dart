import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../controllers/app_controller.dart';
import '../widgets/bottom_navigation_bar.dart';
import '../widgets/custom_button.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: const Text('Home'),
        backgroundColor: AppColors.darkBackground,
      ),
      bottomNavigationBar: const CustomBottomNavigationBar(),
      body: Center(
        child: SizedBox(
          width: 220,
          child: CustomButton(
            text: 'Open Virtual Try-On',
            onPressed: () => AppController.to.openVirtualTryOn(),
            icon: Icons.style,
          ),
        ),
      ),
    );
  }
}


