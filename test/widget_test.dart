// This is a basic Flutter widget test for Ai Wardrobe App.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fashionarticles/main.dart';

void main() {
  testWidgets('Ai Wardrobe App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const FashionArticlesApp());

    // Verify that the app loads and shows the splash screen
    expect(find.text('Ai Wardrobe'), findsOneWidget);
    expect(find.text('Loading...'), findsOneWidget);

    // Verify that loading indicator is present
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    
    // Wait for splash screen to finish and navigate to login
    await tester.pumpAndSettle(const Duration(seconds: 4));
    
    // Verify navigation to admin login screen
    expect(find.text('Admin Login'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
  });

  testWidgets('Login form validation test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const FashionArticlesApp());

    // Wait for splash screen to finish
    await tester.pumpAndSettle(const Duration(seconds: 4));

    // Try to submit empty form
    await tester.tap(find.text('Sign In'));
    await tester.pump();

    // Check for validation messages
    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
  });

  testWidgets('Valid login navigation test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const FashionArticlesApp());

    // Wait for splash screen to finish
    await tester.pumpAndSettle(const Duration(seconds: 4));

    // Find email and password fields
    final emailField = find.byType(TextFormField).first;
    final passwordField = find.byType(TextFormField).last;

    // Enter valid credentials
    await tester.enterText(emailField, 'admin@fashionarticles.com');
    await tester.enterText(passwordField, 'admin123');

    // Tap sign in button
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    // Verify navigation to dashboard
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Total Users'), findsOneWidget);
    expect(find.text('Content Posts'), findsOneWidget);
  });
}
