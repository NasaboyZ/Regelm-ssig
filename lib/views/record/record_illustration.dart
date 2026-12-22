import 'package:material_ui/material_ui.dart';

enum RecordIllustration { mascot, wavingMascot, tests, pencil }

class RecordArt extends StatelessWidget {
  const RecordArt(this.illustration, {super.key, required this.width});

  final RecordIllustration illustration;
  final double width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(width, width * .75),
      painter: _RecordArtPainter(illustration),
    ),
  );
}

class _RecordArtPainter extends CustomPainter {
  const _RecordArtPainter(this.illustration);

  final RecordIllustration illustration;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 160, size.height / 120);
    switch (illustration) {
      case RecordIllustration.mascot:
      case RecordIllustration.wavingMascot:
        _mascot(
          canvas,
          waving: illustration == RecordIllustration.wavingMascot,
        );
      case RecordIllustration.tests:
        _tests(canvas);
      case RecordIllustration.pencil:
        _pencil(canvas);
    }
  }

  void _mascot(Canvas canvas, {required bool waving}) {
    final paint = Paint()..color = const Color(0xFFEDE6E2);
    canvas.drawOval(const Rect.fromLTWH(41, 107, 84, 8), paint);
    final rightHand = waving ? const Offset(149, 34) : const Offset(149, 77);
    final limbs = Path()
      ..moveTo(34, 56)
      ..quadraticBezierTo(19, 60, 15, 80)
      ..moveTo(130, 56)
      ..quadraticBezierTo(143, 58, rightHand.dx, rightHand.dy)
      ..moveTo(58, 89)
      ..lineTo(58, 105)
      ..moveTo(107, 90)
      ..lineTo(107, 104);
    final dark = const Color(0xFF30253A);
    canvas.drawPath(
      limbs,
      Paint()
        ..color = dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    paint.color = dark;
    canvas.drawOval(const Rect.fromLTWH(10, 76, 8, 10), paint);
    canvas.drawOval(
      Rect.fromCenter(center: rightHand, width: 8, height: 10),
      paint,
    );
    paint.color = const Color(0xFFB6552A);
    for (final x in [46.0, 100.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, 101, 19, 10),
          const Radius.circular(5),
        ),
        paint,
      );
    }
    final body = Path()
      ..moveTo(35, 34)
      ..cubicTo(46, 10, 79, 3, 103, 8)
      ..cubicTo(129, 12, 138, 40, 135, 65)
      ..cubicTo(133, 90, 116, 100, 83, 100)
      ..cubicTo(50, 100, 24, 85, 25, 63)
      ..cubicTo(24, 52, 29, 42, 35, 34)
      ..close();
    canvas.drawPath(body, paint..color = const Color(0xFFBDB1D4));
    paint.color = const Color(0xFFA693BE);
    canvas.drawCircle(const Offset(57, 27), 3.5, paint);
    canvas.drawCircle(const Offset(65, 21), 2.5, paint);
    canvas.drawCircle(const Offset(67, 31), 2, paint);
    paint.color = dark;
    canvas.drawOval(const Rect.fromLTWH(65, 49, 5, 8), paint);
    canvas.drawOval(const Rect.fromLTWH(96, 49, 5, 8), paint);
    canvas.drawPath(
      Path()
        ..moveTo(77, 62)
        ..quadraticBezierTo(84, 68, 90, 61),
      Paint()
        ..color = dark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  void _tests(Canvas canvas) {
    final paint = Paint()..color = const Color(0xFFECE4D9);
    canvas.drawOval(const Rect.fromLTWH(28, 97, 105, 7), paint);
    _testStick(
      canvas,
      const Offset(64, 44),
      .32,
      const Color(0xFFF1C3A7),
      const Color(0xFFB87954),
    );
    _testStick(
      canvas,
      const Offset(94, 67),
      -.37,
      const Color(0xFFDDD2EA),
      const Color(0xFFAA97C2),
    );
  }

  void _testStick(
    Canvas canvas,
    Offset origin,
    double angle,
    Color body,
    Color cap,
  ) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(angle);
    final paint = Paint()..color = body;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-56, -13, 112, 26),
        const Radius.circular(13),
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-56, -13, 33, 26),
        const Radius.circular(10),
      ),
      paint..color = cap,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-14, -4, 25, 8),
        const Radius.circular(4),
      ),
      paint..color = const Color(0xFFFAF8F3),
    );
    canvas.drawCircle(const Offset(41, 0), 3.5, paint..color = cap);
    canvas.restore();
  }

  void _pencil(Canvas canvas) {
    canvas.translate(80, 57);
    canvas.rotate(-.43);
    final paint = Paint()..color = const Color(0xFFAA96C6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-43, -8, 99, 16),
        const Radius.circular(5),
      ),
      paint,
    );
    canvas.drawRect(
      const Rect.fromLTWH(-43, 2, 88, 6),
      paint..color = const Color(0xFF8D76A8),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(44, -8, 12, 16),
        const Radius.circular(4),
      ),
      paint..color = const Color(0xFFCE845F),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-43, -8)
        ..lineTo(-66, 0)
        ..lineTo(-43, 8)
        ..close(),
      paint..color = const Color(0xFFF0CC9E),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-66, 0)
        ..lineTo(-59, -3)
        ..lineTo(-59, 3)
        ..close(),
      paint..color = const Color(0xFF30253A),
    );
  }

  @override
  bool shouldRepaint(covariant _RecordArtPainter oldDelegate) =>
      illustration != oldDelegate.illustration;
}
