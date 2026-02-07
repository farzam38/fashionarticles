import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../models/clothing_item.dart';

class Dress3DWidget extends StatefulWidget {
  final ClothingItem item;
  final double width;
  final double height;
  final Color? customColor;
  final double rotationY;
  final double lightAngle;

  const Dress3DWidget({
    super.key,
    required this.item,
    this.width = 200,
    this.height = 250,
    this.customColor,
    this.rotationY = 0.0,
    this.lightAngle = 0.0,
  });

  @override
  State<Dress3DWidget> createState() => _Dress3DWidgetState();
}

class _Dress3DWidgetState extends State<Dress3DWidget>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late AnimationController _lightController;
  late Animation<double> _rotationAnimation;
  late Animation<double> _lightAnimation;

  @override
  void initState() {
    super.initState();
    
    // Rotation animation for 3D effect
    _animationController = AnimationController(
      duration: const Duration(seconds: 8),
      vsync: this,
    );
    
    _rotationAnimation = Tween<double>(
      begin: -0.2,
      end: 0.2,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    // Light animation for dynamic lighting
    _lightController = AnimationController(
      duration: const Duration(seconds: 6),
      vsync: this,
    );
    
    _lightAnimation = Tween<double>(
      begin: 0.0,
      end: 2 * math.pi,
    ).animate(CurvedAnimation(
      parent: _lightController,
      curve: Curves.linear,
    ));

    // Start animations
    _animationController.repeat(reverse: true);
    _lightController.repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _lightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_rotationAnimation, _lightAnimation]),
      builder: (context, child) {
        return CustomPaint(
          size: Size(widget.width, widget.height),
          painter: Advanced3DDressPainter(
            widget.item,
            customColor: widget.customColor,
            rotationY: _rotationAnimation.value,
            lightAngle: _lightAnimation.value,
          ),
        );
      },
    );
  }
}

class Advanced3DDressPainter extends CustomPainter {
  final ClothingItem item;
  final Color? customColor;
  final double rotationY;
  final double lightAngle;

  Advanced3DDressPainter(
    this.item, {
    this.customColor,
    this.rotationY = 0.0,
    this.lightAngle = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    
    // Save canvas state
    canvas.save();
    
    // Apply 3D transformation
    final transform = Matrix4.identity();
    transform.setEntry(3, 2, 0.001); // Perspective
    transform.rotateY(rotationY);
    
    // Get base color
    final baseColor = _getBaseColor();
    
    // Calculate lighting
    final lightDirection = Offset(math.cos(lightAngle), math.sin(lightAngle));
    
    // Draw 3D dress with advanced effects
    _drawAdvanced3DDress(canvas, size, baseColor, lightDirection);
    
    // Restore canvas state
    canvas.restore();
  }

  Color _getBaseColor() {
    if (customColor != null) {
      return customColor!;
    }
    
    switch (item.id) {
      case 'dress-black':
        return Colors.black;
      default:
        return Colors.blue;
    }
  }

  void _drawAdvanced3DDress(Canvas canvas, Size size, Color baseColor, Offset lightDirection) {
    final w = size.width;
    final h = size.height;

    // Create multiple layers for 3D depth
    _drawDressLayer(canvas, size, baseColor, 0, 1.0); // Back layer
    _drawDressLayer(canvas, size, baseColor, 2, 0.9); // Middle layer
    _drawDressLayer(canvas, size, baseColor, 4, 0.8); // Front layer

    // Add fabric folds and wrinkles
    _drawFabricFolds(canvas, size, baseColor);
    
    // Add dynamic lighting effects
    _drawLightingEffects(canvas, size, baseColor, lightDirection);
    
    // Add fabric texture
    _drawFabricTexture(canvas, size, baseColor);
    
    // Add dress details (buttons, zippers, etc.)
    _drawDressDetails(canvas, size, baseColor);
  }

  void _drawDressLayer(Canvas canvas, Size size, Color baseColor, double offset, double opacity) {
    final w = size.width;
    final h = size.height;
    
    final layerColor = baseColor.withValues(alpha: opacity * 0.8);
    final paint = Paint()
      ..color = layerColor
      ..style = PaintingStyle.fill;

    // Create dress silhouette with offset for 3D effect
    final path = Path();
    
    // Adjust coordinates based on layer offset
    final leftOffset = offset;
    final rightOffset = -offset;
    
    // Bodice
    path.moveTo(w * 0.32 + leftOffset, h * 0.2);
    path.quadraticBezierTo(w * 0.5, h * 0.18, w * 0.68 + rightOffset, h * 0.2);
    
    // Waist
    path.quadraticBezierTo(w * 0.75 + rightOffset, h * 0.35, w * 0.7 + rightOffset, h * 0.45);
    
    // Skirt flare
    path.quadraticBezierTo(w * 0.85 + rightOffset, h * 0.7, w * 0.85 + rightOffset, h * 0.9);
    
    // Bottom hem
    path.quadraticBezierTo(w * 0.5, h * 0.92, w * 0.15 + leftOffset, h * 0.9);
    
    // Left side
    path.quadraticBezierTo(w * 0.15 + leftOffset, h * 0.7, w * 0.3 + leftOffset, h * 0.45);
    path.quadraticBezierTo(w * 0.25 + leftOffset, h * 0.35, w * 0.32 + leftOffset, h * 0.2);
    
    path.close();

    canvas.drawPath(path, paint);
  }

  void _drawFabricFolds(Canvas canvas, Size size, Color baseColor) {
    final w = size.width;
    final h = size.height;
    
    final foldPaint = Paint()
      ..color = baseColor.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Vertical folds
    for (int i = 0; i < 5; i++) {
      final x = w * (0.2 + i * 0.15);
      final foldPath = Path();
      
      foldPath.moveTo(x, h * 0.45);
      foldPath.quadraticBezierTo(
        x + math.sin(i * 0.5) * 5,
        h * 0.65,
        x + math.sin(i * 0.8) * 8,
        h * 0.85,
      );
      
      canvas.drawPath(foldPath, foldPaint);
    }

    // Horizontal folds at waist
    for (int i = 0; i < 3; i++) {
      final y = h * (0.4 + i * 0.05);
      canvas.drawLine(
        Offset(w * 0.3, y),
        Offset(w * 0.7, y),
        foldPaint,
      );
    }
  }

  void _drawLightingEffects(Canvas canvas, Size size, Color baseColor, Offset lightDirection) {
    final w = size.width;
    final h = size.height;

    // Calculate highlight and shadow colors
    final highlightColor = Color.lerp(baseColor, Colors.white, 0.4)!;
    final shadowColor = Color.lerp(baseColor, Colors.black, 0.4)!;

    // Create radial gradient for lighting
    final lightGradient = RadialGradient(
      center: Alignment(lightDirection.dx * 0.5, lightDirection.dy * 0.5),
      radius: 1.0,
      colors: [
        highlightColor.withValues(alpha: 0.6),
        baseColor.withValues(alpha: 0.3),
        shadowColor.withValues(alpha: 0.2),
      ],
      stops: const [0.0, 0.5, 1.0],
    );

    final lightPaint = Paint()
      ..shader = lightGradient.createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    // Apply lighting to dress area
    final lightPath = Path();
    lightPath.addOval(Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.55),
      width: w * 0.8,
      height: h * 0.7,
    ));

    canvas.drawPath(lightPath, lightPaint);
  }

  void _drawFabricTexture(Canvas canvas, Size size, Color baseColor) {
    final w = size.width;
    final h = size.height;
    
    final texturePaint = Paint()
      ..color = baseColor.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;

    // Create subtle texture pattern
    for (double y = h * 0.2; y < h * 0.9; y += 3) {
      for (double x = w * 0.2; x < w * 0.8; x += 4) {
        if ((x + y) % 8 == 0) {
          canvas.drawCircle(Offset(x, y), 0.5, texturePaint);
        }
      }
    }
  }

  void _drawDressDetails(Canvas canvas, Size size, Color baseColor) {
    final w = size.width;
    final h = size.height;
    
    final detailPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..style = PaintingStyle.fill;

    // Add decorative buttons
    for (int i = 0; i < 4; i++) {
      final y = h * (0.25 + i * 0.08);
      canvas.drawCircle(Offset(w * 0.5, y), 2.0, detailPaint);
    }

    // Add belt or waistband
    final beltPaint = Paint()
      ..color = baseColor.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;

    canvas.drawLine(
      Offset(w * 0.25, h * 0.42),
      Offset(w * 0.75, h * 0.42),
      beltPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}