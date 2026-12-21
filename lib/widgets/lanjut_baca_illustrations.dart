import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Page 7 Notification Permission onboarding illustration.
class NotificationBookIllustration extends StatelessWidget {
  const NotificationBookIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      height: 170,
      child: CustomPaint(painter: _NotificationBookPainter()),
    );
  }
}

class _NotificationBookPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 + 4;

    // Ground shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, size.height - 10), width: 108, height: 8),
        const Radius.circular(99),
      ),
      Paint()..color = const Color(0xFFE6E3F0),
    );

    // Left tilted soft lilac page
    canvas.save();
    canvas.translate(cx - 46, cy);
    canvas.rotate(-0.18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 64, height: 96),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFDFDAF0),
    );
    canvas.restore();

    // Right tilted soft lilac page
    canvas.save();
    canvas.translate(cx + 46, cy);
    canvas.rotate(0.18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 64, height: 96),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFDFDAF0),
    );
    canvas.restore();

    // Main center book
    final bookRect = Rect.fromCenter(center: Offset(cx, cy), width: 88, height: 120);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bookRect, const Radius.circular(6)),
      Paint()..color = const Color(0xFF2B2748),
    );

    // Lilac left spine
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bookRect.left, bookRect.top, 8, bookRect.height),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF8C7DFF),
    );

    // Book title bars
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bookRect.left + 20, bookRect.top + 24, 44, 5),
        const Radius.circular(4),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.26),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bookRect.left + 20, bookRect.top + 35, 32, 4),
        const Radius.circular(4),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.18),
    );

    // Yellow sticky tab sticking right
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bookRect.right - 14, bookRect.top + 16, 38, 16),
        const Radius.circular(4),
      ),
      Paint()..color = AppColors.tabYellow,
    );

    // Pink notification circle "1"
    final badgeCenter = Offset(bookRect.right - 2, bookRect.top + 10);
    canvas.drawCircle(badgeCenter, 21, Paint()..color = Colors.white);
    canvas.drawCircle(badgeCenter, 18, Paint()..color = AppColors.tabPink);

    final tp = TextPainter(
      text: const TextSpan(
        text: '1',
        style: TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(badgeCenter.dx - tp.width / 2, badgeCenter.dy - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Page 10 Empty Search Result dashed bookshelf illustration.
class EmptyShelfIllustration extends StatelessWidget {
  const EmptyShelfIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      width: 220,
      height: 120,
      child: CustomPaint(
        painter: _EmptyShelfPainter(
          strokeColor: p.hairline,
          shelfColor: p.isDark ? p.hairline : const Color(0xFFDFDCEB),
        ),
      ),
    );
  }
}

class _EmptyShelfPainter extends CustomPainter {
  const _EmptyShelfPainter({
    required this.strokeColor,
    required this.shelfColor,
  });

  final Color strokeColor;
  final Color shelfColor;

  @override
  void paint(Canvas canvas, Size size) {
    final shelfY = size.height - 10;
    canvas.drawLine(
      Offset(8, shelfY),
      Offset(size.width - 8, shelfY),
      Paint()
        ..color = shelfColor
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );

    final dashPaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final boxes = [
      Rect.fromLTWH(24, shelfY - 82, 50, 74),
      Rect.fromLTWH(84, shelfY - 102, 52, 94),
      Rect.fromLTWH(146, shelfY - 70, 50, 62),
    ];

    for (final rect in boxes) {
      _drawDashedRRect(
        canvas,
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        dashPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EmptyShelfPainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor;
}

/// Dashed border box for Page 2 "Rak kosong" empty shelf card.
class DashedBorderBox extends StatelessWidget {
  const DashedBorderBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.radius = 16,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return CustomPaint(
      painter: _DashedBoxPainter(
        color: p.isDark ? p.hairline : const Color(0xFFD5D0E6),
        radius: radius,
      ),
      child: Container(
        width: double.infinity,
        padding: padding,
        child: child,
      ),
    );
  }
}

class _DashedBoxPainter extends CustomPainter {
  const _DashedBoxPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    _drawDashedRRect(
      canvas,
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0.7, 0.7, size.width - 1.4, size.height - 1.4),
        Radius.circular(radius),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _DashedBoxPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

void _drawDashedRRect(Canvas canvas, RRect rrect, Paint paint) {
  final path = Path()..addRRect(rrect);
  const dashLength = 5.0;
  const gapLength = 4.0;
  for (final metric in path.computeMetrics()) {
    double distance = 0;
    while (distance < metric.length) {
      final end = math.min(distance + dashLength, metric.length);
      canvas.drawPath(metric.extractPath(distance, end), paint);
      distance += dashLength + gapLength;
    }
  }
}
