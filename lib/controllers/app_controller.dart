import 'package:flutter/material.dart';
import 'base_controller.dart';
import 'package:get/get.dart';
import '../views/screens/virtual_try_on_screen.dart';

class AppController extends BaseController {
  static AppController get to => Get.find();

  // Navigation state
  final RxInt _currentIndex = 0.obs;
  final RxString _currentRoute = '/'.obs;
  final RxBool _isNavigating = false.obs;
  
  // User session state
  final RxBool _isLoggedIn = false.obs;
  final RxString _userEmail = ''.obs;
  final RxString _userRole = 'admin'.obs;

  // Getters
  int get currentIndex => _currentIndex.value;
  String get currentRoute => _currentRoute.value;
  bool get isNavigating => _isNavigating.value;
  bool get isLoggedIn => _isLoggedIn.value;
  String get userEmail => _userEmail.value;
  String get userRole => _userRole.value;

  @override
  void onInit() {
    super.onInit();
    _initializeApp();
  }

  void _initializeApp() {
    setIdle();
    debugPrint('AppController initialized');
  }

  // Navigation methods with smooth transitions
  Future<void> navigateToScreen(Widget screen, {
    bool clearStack = false,
    Transition? transition,
    Duration? duration,
  }) async {
    if (_isNavigating.value) return;
    
    _isNavigating.value = true;
    
    try {
      if (clearStack) {
        await Get.offAll(
          () => screen,
          transition: transition ?? Transition.fadeIn,
          duration: duration ?? const Duration(milliseconds: 300),
        );
      } else {
        await Get.to(
          () => screen,
          transition: transition ?? Transition.rightToLeft,
          duration: duration ?? const Duration(milliseconds: 300),
        );
      }
    } finally {
      _isNavigating.value = false;
    }
  }

  // Quick entry to Virtual Try-On screen for user side
  Future<void> openVirtualTryOn() async {
    await navigateToScreen(
      const VirtualTryOnScreen(),
      transition: Transition.rightToLeft,
      duration: const Duration(milliseconds: 300),
    );
  }

  // Bottom navigation
  void changeTabIndex(int index) {
    if (_currentIndex.value != index) {
      _currentIndex.value = index;
    }
  }

  // Authentication methods
  Future<bool> login(String email, String password) async {
    return await safeAsyncCall(() async {
      // Simulate API call
      await Future.delayed(const Duration(milliseconds: 1500));
      
      debugPrint('AppController: Attempting login with email: $email');
      
      // Simple validation - accept any non-empty email and password
      if (email.isNotEmpty && password.isNotEmpty) {
        debugPrint('AppController: Login successful');
        _isLoggedIn.value = true;
        _userEmail.value = email;
        return true;
      }
      
      debugPrint('AppController: Login failed - empty credentials');
      throw Exception('Invalid credentials');
    }) ?? false;
  }

  Future<void> logout() async {
    await safeAsyncCall(() async {
      _isLoggedIn.value = false;
      _userEmail.value = '';
      _currentIndex.value = 0;
      
      // Clear navigation stack and go to login
      await Future.delayed(const Duration(milliseconds: 500));
    });
  }

  // Memory management
  void clearCache() {
    setIdle();
    _currentIndex.value = 0;
  }

  @override
  void onClose() {
    debugPrint('AppController disposed');
    super.onClose();
  }
}