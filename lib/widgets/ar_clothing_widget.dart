import 'package:flutter/material.dart';
import '../models/clothing_item.dart';
import 'dress_3d_widget.dart';

class ARClothingWidget extends StatelessWidget {
  final ClothingItem item;
  final double width;
  final double height;
  final Color? customColor;

  const ARClothingWidget({
    super.key,
    required this.item,
    this.width = 200,
    this.height = 250,
    this.customColor,
  });

  @override
  Widget build(BuildContext context) {
    // Use 3D widget for dresses
    if (item.category == 'dresses') {
      return Dress3DWidget(
        item: item,
        width: width,
        height: height,
        customColor: customColor,
      );
    }
    
    // Use regular painter for other clothing types
    return CustomPaint(
      size: Size(width, height),
      painter: ClothingPainter(item, customColor: customColor),
    );
  }
}

class ClothingPainter extends CustomPainter {
  final ClothingItem item;
  final Color? customColor;

  ClothingPainter(this.item, {this.customColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _getClothingColor()
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = _getClothingColor().withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    switch (item.category) {
      case 'tops':
        _drawTShirt(canvas, size, paint, strokePaint);
        break;
      case 'outerwear':
        _drawJacket(canvas, size, paint, strokePaint);
        break;
      case 'dresses':
        _drawDress(canvas, size, paint, strokePaint);
        break;
      default:
        _drawTShirt(canvas, size, paint, strokePaint);
    }
  }

  Color _getClothingColor() {
    // Use custom color if provided (for custom clothing items)
    if (customColor != null) {
      return customColor!.withValues(alpha: 0.8);
    }
    
    switch (item.id) {
      case 'tshirt-blue':
        return Colors.blue.withValues(alpha: 0.8);
      case 'tshirt-red':
        return Colors.red.withValues(alpha: 0.8);
      case 'hoodie-gray':
        return Colors.grey.withValues(alpha: 0.8);
      case 'dress-black':
        return Colors.black.withValues(alpha: 0.8);
      case 'jacket-denim':
        return Colors.indigo.withValues(alpha: 0.8);
      case 'shirt-formal':
        return Colors.white.withValues(alpha: 0.9);
      default:
        return Colors.blue.withValues(alpha: 0.8);
    }
  }

  void _drawTShirt(Canvas canvas, Size size, Paint paint, Paint strokePaint) {
    final path = Path();
    final w = size.width;
    final h = size.height;

    // T-shirt body
    path.moveTo(w * 0.25, h * 0.25);
    path.lineTo(w * 0.75, h * 0.25);
    path.lineTo(w * 0.75, h * 0.85);
    path.lineTo(w * 0.25, h * 0.85);
    path.close();

    // Left sleeve
    final leftSleeve = Path();
    leftSleeve.moveTo(w * 0.08, h * 0.25);
    leftSleeve.lineTo(w * 0.25, h * 0.25);
    leftSleeve.lineTo(w * 0.25, h * 0.5);
    leftSleeve.lineTo(w * 0.08, h * 0.5);
    leftSleeve.close();

    // Right sleeve
    final rightSleeve = Path();
    rightSleeve.moveTo(w * 0.75, h * 0.25);
    rightSleeve.lineTo(w * 0.92, h * 0.25);
    rightSleeve.lineTo(w * 0.92, h * 0.5);
    rightSleeve.lineTo(w * 0.75, h * 0.5);
    rightSleeve.close();

    canvas.drawPath(path, paint);
    canvas.drawPath(leftSleeve, paint);
    canvas.drawPath(rightSleeve, paint);

    canvas.drawPath(path, strokePaint);
    canvas.drawPath(leftSleeve, strokePaint);
    canvas.drawPath(rightSleeve, strokePaint);

    // Neck opening
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.25),
        width: w * 0.15,
        height: h * 0.08,
      ),
      Paint()
        ..color = Colors.transparent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  void _drawJacket(Canvas canvas, Size size, Paint paint, Paint strokePaint) {
    _drawTShirt(canvas, size, paint, strokePaint);

    // Add jacket details
    final w = size.width;
    final h = size.height;

    // Collar
    final collar = Path();
    collar.moveTo(w * 0.25, h * 0.25);
    collar.lineTo(w * 0.4, h * 0.2);
    collar.lineTo(w * 0.6, h * 0.2);
    collar.lineTo(w * 0.75, h * 0.25);
    collar.lineTo(w * 0.6, h * 0.3);
    collar.lineTo(w * 0.4, h * 0.3);
    collar.close();

    canvas.drawPath(collar, paint);
    canvas.drawPath(collar, strokePaint);

    // Buttons
    final buttonPaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.fill;

    for (double y = 0.35; y <= 0.65; y += 0.1) {
      canvas.drawCircle(
        Offset(w * 0.5, h * y),
        3.0,
        buttonPaint,
      );
    }
  }

  void _drawDress(Canvas canvas, Size size, Paint paint, Paint strokePaint) {
    _draw3DDress(canvas, size, paint, strokePaint);
  }

  void _draw3DDress(Canvas canvas, Size size, Paint basePaint, Paint strokePaint) {
    final w = size.width;
    final h = size.height;
    final baseColor = basePaint.color;

    // Create 3D effect colors
    final lightColor = Color.lerp(baseColor, Colors.white, 0.3)!;
    final shadowColor = Color.lerp(baseColor, Colors.black, 0.3)!;
    final darkShadowColor = Color.lerp(baseColor, Colors.black, 0.5)!;

    // Draw back shadow layer first (for depth)
    _drawDressBackShadow(canvas, size, darkShadowColor);

    // Draw main dress body with 3D shading
    _drawDressBody3D(canvas, size, baseColor, lightColor, shadowColor);

    // Draw sleeves with 3D effect
    _drawDressSleeves3D(canvas, size, baseColor, lightColor, shadowColor);

    // Add fabric texture and details
    _addDressFabricTexture(canvas, size, baseColor);

    // Add 3D seams and stitching
    _addDressSeams(canvas, size, shadowColor);

    // Add highlights and reflections
    _addDressHighlights(canvas, size, lightColor);

    // Draw neckline with depth
    _drawDressNeckline3D(canvas, size, shadowColor);
  }

  void _drawDressBackShadow(Canvas canvas, Size size, Color shadowColor) {
    final w = size.width;
    final h = size.height;
    
    final shadowPaint = Paint()
      ..color = shadowColor.withValues(alpha: 0.4)
      ..style = PaintingStyle.fill;

    // Back shadow offset for 3D depth
    final shadowPath = Path();
    shadowPath.moveTo(w * 0.33, h * 0.22);
    shadowPath.lineTo(w * 0.69, h * 0.22);
    shadowPath.lineTo(w * 0.87, h * 0.92);
    shadowPath.lineTo(w * 0.17, h * 0.92);
    shadowPath.close();

    canvas.drawPath(shadowPath, shadowPaint);
  }

  void _drawDressBody3D(Canvas canvas, Size size, Color baseColor, Color lightColor, Color shadowColor) {
    final w = size.width;
    final h = size.height;

    // Create gradient for 3D effect
    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        lightColor,
        baseColor,
        shadowColor,
      ],
      stops: const [0.0, 0.5, 1.0],
    );

    final gradientPaint = Paint()
      ..shader = gradient.createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    // Main dress body with curved A-line shape
    final bodyPath = Path();
    bodyPath.moveTo(w * 0.32, h * 0.2);
    
    // Curved top
    bodyPath.quadraticBezierTo(w * 0.5, h * 0.18, w * 0.68, h * 0.2);
    
    // Right side with subtle curve
    bodyPath.quadraticBezierTo(w * 0.75, h * 0.4, w * 0.82, h * 0.6);
    bodyPath.quadraticBezierTo(w * 0.85, h * 0.75, w * 0.85, h * 0.9);
    
    // Bottom with slight curve
    bodyPath.quadraticBezierTo(w * 0.5, h * 0.92, w * 0.15, h * 0.9);
    
    // Left side with curve
    bodyPath.quadraticBezierTo(w * 0.15, h * 0.75, w * 0.18, h * 0.6);
    bodyPath.quadraticBezierTo(w * 0.25, h * 0.4, w * 0.32, h * 0.2);
    
    bodyPath.close();

    canvas.drawPath(bodyPath, gradientPaint);

    // Add side panels for 3D depth
    _drawDressSidePanels(canvas, size, shadowColor);
  }

  void _drawDressSidePanels(Canvas canvas, Size size, Color shadowColor) {
    final w = size.width;
    final h = size.height;

    final sidePanelPaint = Paint()
      ..color = shadowColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;

    // Left side panel
    final leftPanel = Path();
    leftPanel.moveTo(w * 0.15, h * 0.3);
    leftPanel.lineTo(w * 0.18, h * 0.3);
    leftPanel.lineTo(w * 0.22, h * 0.9);
    leftPanel.lineTo(w * 0.15, h * 0.9);
    leftPanel.close();

    // Right side panel
    final rightPanel = Path();
    rightPanel.moveTo(w * 0.82, h * 0.3);
    rightPanel.lineTo(w * 0.85, h * 0.3);
    rightPanel.lineTo(w * 0.85, h * 0.9);
    rightPanel.lineTo(w * 0.78, h * 0.9);
    rightPanel.close();

    canvas.drawPath(leftPanel, sidePanelPaint);
    canvas.drawPath(rightPanel, sidePanelPaint);
  }

  void _drawDressSleeves3D(Canvas canvas, Size size, Color baseColor, Color lightColor, Color shadowColor) {
    final w = size.width;
    final h = size.height;

    // Left sleeve with 3D gradient
    final leftSleeveGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [lightColor, baseColor, shadowColor],
    );

    final leftSleevePaint = Paint()
      ..shader = leftSleeveGradient.createShader(Rect.fromLTWH(w * 0.1, h * 0.2, w * 0.25, h * 0.2))
      ..style = PaintingStyle.fill;

    final leftSleeve = Path();
    leftSleeve.moveTo(w * 0.12, h * 0.2);
    leftSleeve.quadraticBezierTo(w * 0.2, h * 0.18, w * 0.32, h * 0.2);
    leftSleeve.lineTo(w * 0.32, h * 0.38);
    leftSleeve.quadraticBezierTo(w * 0.2, h * 0.42, w * 0.12, h * 0.4);
    leftSleeve.close();

    // Right sleeve with 3D gradient
    final rightSleeveGradient = LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: [lightColor, baseColor, shadowColor],
    );

    final rightSleevePaint = Paint()
      ..shader = rightSleeveGradient.createShader(Rect.fromLTWH(w * 0.65, h * 0.2, w * 0.25, h * 0.2))
      ..style = PaintingStyle.fill;

    final rightSleeve = Path();
    rightSleeve.moveTo(w * 0.68, h * 0.2);
    rightSleeve.quadraticBezierTo(w * 0.8, h * 0.18, w * 0.88, h * 0.2);
    rightSleeve.lineTo(w * 0.88, h * 0.4);
    rightSleeve.quadraticBezierTo(w * 0.8, h * 0.42, w * 0.68, h * 0.38);
    rightSleeve.close();

    canvas.drawPath(leftSleeve, leftSleevePaint);
    canvas.drawPath(rightSleeve, rightSleevePaint);

    // Add sleeve cuffs
    _drawSleeveCuffs(canvas, size, shadowColor);
  }

  void _drawSleeveCuffs(Canvas canvas, Size size, Color shadowColor) {
    final w = size.width;
    final h = size.height;

    final cuffPaint = Paint()
      ..color = shadowColor.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // Left cuff
    canvas.drawLine(
      Offset(w * 0.12, h * 0.4),
      Offset(w * 0.32, h * 0.38),
      cuffPaint,
    );

    // Right cuff
    canvas.drawLine(
      Offset(w * 0.68, h * 0.38),
      Offset(w * 0.88, h * 0.4),
      cuffPaint,
    );
  }

  void _addDressFabricTexture(Canvas canvas, Size size, Color baseColor) {
    final w = size.width;
    final h = size.height;

    final texturePaint = Paint()
      ..color = baseColor.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;

    // Add subtle fabric lines for texture
    for (double y = h * 0.25; y < h * 0.85; y += h * 0.05) {
      final startX = w * 0.2 + (y - h * 0.25) * 0.3;
      final endX = w * 0.8 - (y - h * 0.25) * 0.3;
      
      canvas.drawLine(
        Offset(startX, y),
        Offset(endX, y),
        texturePaint,
      );
    }
  }

  void _addDressSeams(Canvas canvas, Size size, Color shadowColor) {
    final w = size.width;
    final h = size.height;

    final seamPaint = Paint()
      ..color = shadowColor.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Center seam
    canvas.drawLine(
      Offset(w * 0.5, h * 0.2),
      Offset(w * 0.5, h * 0.9),
      seamPaint,
    );

    // Side seams
    final leftSeam = Path();
    leftSeam.moveTo(w * 0.32, h * 0.2);
    leftSeam.quadraticBezierTo(w * 0.25, h * 0.5, w * 0.15, h * 0.9);

    final rightSeam = Path();
    rightSeam.moveTo(w * 0.68, h * 0.2);
    rightSeam.quadraticBezierTo(w * 0.75, h * 0.5, w * 0.85, h * 0.9);

    canvas.drawPath(leftSeam, seamPaint);
    canvas.drawPath(rightSeam, seamPaint);
  }

  void _addDressHighlights(Canvas canvas, Size size, Color lightColor) {
    final w = size.width;
    final h = size.height;

    final highlightPaint = Paint()
      ..color = lightColor.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // Top highlight
    final topHighlight = Path();
    topHighlight.moveTo(w * 0.35, h * 0.22);
    topHighlight.quadraticBezierTo(w * 0.5, h * 0.2, w * 0.65, h * 0.22);

    canvas.drawPath(topHighlight, highlightPaint);

    // Side highlights
    canvas.drawLine(
      Offset(w * 0.2, h * 0.3),
      Offset(w * 0.22, h * 0.6),
      highlightPaint,
    );

    canvas.drawLine(
      Offset(w * 0.8, h * 0.3),
      Offset(w * 0.78, h * 0.6),
      highlightPaint,
    );
  }

  void _drawDressNeckline3D(Canvas canvas, Size size, Color shadowColor) {
    final w = size.width;
    final h = size.height;

    final necklinePaint = Paint()
      ..color = shadowColor.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    // 3D neckline with depth
    final neckline = Path();
    neckline.moveTo(w * 0.32, h * 0.2);
    neckline.quadraticBezierTo(w * 0.4, h * 0.15, w * 0.5, h * 0.18);
    neckline.quadraticBezierTo(w * 0.6, h * 0.15, w * 0.68, h * 0.2);

    canvas.drawPath(neckline, necklinePaint);

    // Add neckline shadow for depth
    final necklineShadow = Paint()
      ..color = shadowColor.withValues(alpha: 0.4)
      ..style = PaintingStyle.fill;

    final shadowEllipse = Path();
    shadowEllipse.addOval(Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.19),
      width: w * 0.25,
      height: h * 0.06,
    ));

    canvas.drawPath(shadowEllipse, necklineShadow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}