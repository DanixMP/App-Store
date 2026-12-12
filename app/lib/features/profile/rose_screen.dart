import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../core/localization.dart';

class RoseScreen extends StatefulWidget {
  const RoseScreen({super.key});

  @override
  State<RoseScreen> createState() => _RoseScreenState();
}

class _RoseScreenState extends State<RoseScreen>
    with SingleTickerProviderStateMixin {
  late final _drawing = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2450),
  );
  late final _ink = _drawing.drive(
    CurveTween(curve: const Interval(0.1, 1, curve: Curves.easeInOutSine)),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _drawing.value = 1;
    } else if (_drawing.isDismissed) {
      _drawing.forward();
    }
  }

  @override
  void dispose() {
    _drawing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(
      backgroundColor: Colors.white,
      foregroundColor: const Color(0xFF212529),
      leading: const BackButton(),
    ),
    body: SafeArea(
      top: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Semantics(
            image: true,
            label: context.l10n.redRose,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: RepaintBoundary(
                child: CustomPaint(
                  size: _RosePainter.artboard * 1.3,
                  painter: _RosePainter(_ink),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _RosePainter extends CustomPainter {
  _RosePainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  static const artboard = Size(220, 304);
  static final _strokes = [
    ..._measure(_bloom(), const Color(0xFFA71539), 2.5),
    ..._measure(_stemAndLeaves(), const Color(0xFF8B1834), 2),
    ..._measure(_details(), const Color(0xFFC3435C), 1.3),
  ];
  static final _length = _strokes.fold(
    0.0,
    (sum, line) => sum + line.path.length,
  );

  static Iterable<({PathMetric path, Color color, double width})> _measure(
    Path drawing,
    Color color,
    double width,
  ) => drawing.computeMetrics().map(
    (path) => (path: path, color: color, width: width),
  );

  static Path _bloom() => Path()
    // Outer cup and the petals rising behind it.
    ..moveTo(111, 135)
    ..cubicTo(84, 135, 59, 115, 52, 91)
    ..cubicTo(48, 80, 50, 71, 46, 63)
    ..cubicTo(57, 59, 71, 65, 77, 73)
    ..cubicTo(85, 85, 97, 87, 109, 82)
    ..cubicTo(132, 73, 157, 57, 175, 65)
    ..cubicTo(168, 72, 173, 85, 168, 96)
    ..cubicTo(159, 118, 138, 136, 111, 135)
    ..moveTo(57, 62)
    ..cubicTo(52, 56, 50, 47, 54, 40)
    ..cubicTo(61, 43, 65, 40, 71, 36)
    ..cubicTo(78, 30, 89, 28, 96, 34)
    ..cubicTo(100, 27, 112, 23, 123, 27)
    ..cubicTo(136, 31, 139, 36, 142, 40)
    ..cubicTo(154, 35, 168, 41, 171, 50)
    ..cubicTo(174, 55, 171, 60, 168, 63)
    // The overlapping folds and curled center.
    ..moveTo(62, 63)
    ..cubicTo(65, 51, 77, 47, 88, 50)
    ..cubicTo(100, 53, 98, 64, 106, 71)
    ..cubicTo(112, 77, 126, 76, 135, 69)
    ..cubicTo(147, 59, 147, 46, 141, 39)
    ..moveTo(84, 49)
    ..cubicTo(89, 37, 105, 35, 119, 40)
    ..cubicTo(133, 45, 136, 56, 128, 64)
    ..cubicTo(122, 70, 112, 69, 107, 63)
    ..cubicTo(103, 58, 106, 51, 113, 51)
    ..cubicTo(118, 50, 122, 54, 120, 58)
    ..cubicTo(118, 63, 112, 61, 113, 57)
    ..moveTo(170, 70)
    ..cubicTo(158, 70, 158, 88, 149, 99)
    ..cubicTo(139, 115, 123, 124, 113, 135)
    ..moveTo(50, 77)
    ..cubicTo(67, 77, 70, 87, 80, 100)
    ..cubicTo(90, 115, 104, 112, 111, 135)
    ..moveTo(83, 104)
    ..cubicTo(100, 108, 108, 104, 119, 97)
    ..cubicTo(127, 91, 137, 89, 153, 87);

  static Path _stemAndLeaves() => Path()
    ..moveTo(112, 136)
    ..cubicTo(122, 163, 124, 185, 117, 210)
    ..cubicTo(111, 232, 100, 252, 105, 279)
    ..moveTo(114, 141)
    ..cubicTo(101, 146, 95, 139, 92, 132)
    ..moveTo(116, 146)
    ..quadraticBezierTo(132, 144, 137, 131)
    ..moveTo(121, 174)
    ..quadraticBezierTo(128, 170, 131, 163)
    ..quadraticBezierTo(125, 164, 120, 164)
    // Leaves and their curved midribs.
    ..moveTo(119, 201)
    ..cubicTo(105, 189, 91, 182, 73, 179)
    ..moveTo(105, 191)
    ..cubicTo(97, 164, 73, 167, 54, 155)
    ..cubicTo(51, 179, 75, 201, 105, 191)
    ..moveTo(114, 219)
    ..cubicTo(127, 198, 143, 190, 159, 187)
    ..moveTo(129, 203)
    ..cubicTo(129, 182, 154, 175, 176, 170)
    ..cubicTo(172, 196, 155, 212, 129, 203);

  static Path _details() => Path()
    ..moveTo(67, 48)
    ..quadraticBezierTo(74, 40, 85, 40)
    ..moveTo(150, 55)
    ..quadraticBezierTo(158, 49, 165, 55)
    ..moveTo(64, 97)
    ..quadraticBezierTo(69, 109, 79, 114)
    ..moveTo(130, 111)
    ..quadraticBezierTo(140, 105, 144, 99)
    ..moveTo(81, 181)
    ..quadraticBezierTo(80, 176, 74, 171)
    ..moveTo(92, 185)
    ..quadraticBezierTo(84, 188, 77, 186)
    ..moveTo(144, 193)
    ..quadraticBezierTo(145, 186, 151, 181)
    ..moveTo(150, 190)
    ..quadraticBezierTo(158, 192, 164, 188);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    var remaining = _length * progress.value;
    canvas.save();
    canvas.scale(size.width / artboard.width, size.height / artboard.height);
    for (final stroke in _strokes) {
      if (remaining <= 0) break;
      final end = math.min(remaining, stroke.path.length);
      canvas.drawPath(
        stroke.path.extractPath(0, end),
        paint
          ..color = stroke.color
          ..strokeWidth = stroke.width,
      );
      remaining -= stroke.path.length;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RosePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
