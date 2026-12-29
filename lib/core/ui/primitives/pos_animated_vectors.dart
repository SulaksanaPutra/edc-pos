import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:not_static_icons/not_static_icons.dart';

void _drawTracedPath(Canvas canvas, Paint paint, Path path, double progress) {
  final clamped = progress.clamp(0.0, 1.0);
  if (clamped <= 0) {
    return;
  }
  if (clamped >= 1) {
    canvas.drawPath(path, paint);
    return;
  }
  for (final metric in path.computeMetrics()) {
    final extracted = metric.extractPath(0, metric.length * clamped);
    canvas.drawPath(extracted, paint);
  }
}

double _segmentProgress(double value, double start, double end) {
  if (value <= 0) {
    return 1;
  }
  if (value <= start) {
    return 0;
  }
  if (value >= end) {
    return 1;
  }
  return (value - start) / (end - start);
}

double _shakeOffsetX(double value, double start, double end) {
  if (value <= start || value >= end) {
    return 0;
  }
  final t = (value - start) / (end - start);
  final decay = 1 - t;
  return math.sin(t * math.pi * 6) * 1.8 * decay;
}

double _popScale(double value, double start, double end) {
  if (value <= start || value >= end) {
    return 1;
  }
  final t = (value - start) / (end - start);
  return 1 + math.sin(t * math.pi) * 0.14;
}

Paint _lucidePaint(Color color, double strokeWidth, double scale) {
  return Paint()
    ..color = color
    ..strokeWidth = strokeWidth / scale
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;
}

class CircleCheckDrawIcon extends AnimatedSVGIcon {
  const CircleCheckDrawIcon({
    super.key,
    super.size = 24,
    super.color,
    super.hoverColor,
    super.animationDuration = const Duration(milliseconds: 1050),
    super.strokeWidth = 2,
    super.reverseOnExit = false,
    super.enableTouchInteraction = false,
    super.infiniteLoop = false,
    super.onTap,
    super.interactive = false,
    super.controller,
  });

  @override
  String get animationDescription => 'Circle and checkmark draw in with completion pop';

  @override
  CustomPainter createPainter({
    required Color color,
    required double animationValue,
    required double strokeWidth,
  }) {
    return _CircleCheckDrawPainter(
      color: color,
      animationValue: animationValue,
      strokeWidth: strokeWidth,
    );
  }
}

class _CircleCheckDrawPainter extends CustomPainter {
  const _CircleCheckDrawPainter({
    required this.color,
    required this.animationValue,
    required this.strokeWidth,
  });

  final Color color;
  final double animationValue;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    final paint = _lucidePaint(color, strokeWidth, scale);
    final pop = _popScale(animationValue, 0.72, 1);

    canvas
      ..save()
      ..scale(scale)
      ..translate(12, 12)
      ..scale(pop)
      ..translate(-12, -12);

    final circlePath = Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 10));
    final checkPath = Path()
      ..moveTo(8.5, 12.2)
      ..lineTo(11, 14.7)
      ..lineTo(15.8, 9.5);

    _drawTracedPath(canvas, paint, circlePath, _segmentProgress(animationValue, 0, 0.48));
    _drawTracedPath(canvas, paint, checkPath, _segmentProgress(animationValue, 0.42, 0.8));

    canvas.restore();
  }

  @override
  bool shouldRepaint(_CircleCheckDrawPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class NfcVectorIcon extends AnimatedSVGIcon {
  const NfcVectorIcon({
    super.key,
    super.size = 24,
    super.color,
    super.hoverColor,
    super.animationDuration = const Duration(milliseconds: 1400),
    super.strokeWidth = 2,
    super.reverseOnExit = false,
    super.enableTouchInteraction = false,
    super.infiniteLoop = false,
    super.onTap,
    super.interactive = false,
    super.controller,
  });

  @override
  String get animationDescription => 'NFC waves radiate outward continuously';

  @override
  CustomPainter createPainter({
    required Color color,
    required double animationValue,
    required double strokeWidth,
  }) {
    return _NfcVectorPainter(
      color: color,
      animationValue: animationValue,
      strokeWidth: strokeWidth,
    );
  }
}

class _NfcVectorPainter extends CustomPainter {
  const _NfcVectorPainter({
    required this.color,
    required this.animationValue,
    required this.strokeWidth,
  });

  final Color color;
  final double animationValue;
  final double strokeWidth;

  double _waveAlpha(int index) {
    if (animationValue <= 0 || animationValue >= 1) {
      return 1;
    }
    final phase = (animationValue - index * 0.16) % 1.0;
    final pulse = 0.5 - 0.5 * math.cos(phase * math.pi * 2);
    return 0.25 + 0.75 * pulse;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;

    canvas
      ..save()
      ..scale(scale);

    final waves = <Path>[
      Path()
        ..moveTo(6, 8.32)
        ..arcToPoint(const Offset(6, 15.68), radius: const Radius.circular(7.48)),
      Path()
        ..moveTo(9.49, 6.21)
        ..arcToPoint(const Offset(9.49, 17.79), radius: const Radius.circular(11.02)),
      Path()
        ..moveTo(12.91, 4.1)
        ..arcToPoint(const Offset(12.91, 19.9), radius: const Radius.circular(14.55)),
      Path()
        ..moveTo(16.37, 2)
        ..arcToPoint(const Offset(16.37, 22), radius: const Radius.circular(18.09)),
    ];

    for (var i = 0; i < waves.length; i++) {
      final wavePaint = _lucidePaint(color.withValues(alpha: _waveAlpha(i)), strokeWidth, scale);
      canvas.drawPath(waves[i], wavePaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_NfcVectorPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class TriangleAlertVectorIcon extends AnimatedSVGIcon {
  const TriangleAlertVectorIcon({
    super.key,
    super.size = 24,
    super.color,
    super.hoverColor,
    super.animationDuration = const Duration(milliseconds: 1050),
    super.strokeWidth = 2,
    super.reverseOnExit = false,
    super.enableTouchInteraction = false,
    super.infiniteLoop = false,
    super.onTap,
    super.interactive = false,
    super.controller,
  });

  @override
  String get animationDescription => 'Alert triangle draws in and shakes for attention';

  @override
  CustomPainter createPainter({
    required Color color,
    required double animationValue,
    required double strokeWidth,
  }) {
    return _TriangleAlertVectorPainter(
      color: color,
      animationValue: animationValue,
      strokeWidth: strokeWidth,
    );
  }
}

class _TriangleAlertVectorPainter extends CustomPainter {
  const _TriangleAlertVectorPainter({
    required this.color,
    required this.animationValue,
    required this.strokeWidth,
  });

  final Color color;
  final double animationValue;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    final paint = _lucidePaint(color, strokeWidth, scale);
    final shakeX = _shakeOffsetX(animationValue, 0.68, 1);

    canvas
      ..save()
      ..scale(scale)
      ..translate(shakeX, 0);

    final triangle = Path()
      ..moveTo(10.29, 3.86)
      ..lineTo(1.82, 18)
      ..arcToPoint(const Offset(3.53, 21), radius: const Radius.circular(2), clockwise: false)
      ..lineTo(20.47, 21)
      ..arcToPoint(const Offset(22.18, 18), radius: const Radius.circular(2), clockwise: false)
      ..lineTo(13.71, 3.86)
      ..arcToPoint(const Offset(10.29, 3.86), radius: const Radius.circular(2), clockwise: false)
      ..close();

    final stem = Path()
      ..moveTo(12, 9)
      ..lineTo(12, 13);

    final dot = Path()
      ..moveTo(12, 17)
      ..lineTo(12.01, 17);

    _drawTracedPath(canvas, paint, triangle, _segmentProgress(animationValue, 0, 0.48));
    _drawTracedPath(canvas, paint, stem, _segmentProgress(animationValue, 0.42, 0.64));
    _drawTracedPath(canvas, paint, dot, _segmentProgress(animationValue, 0.6, 0.72));

    canvas.restore();
  }

  @override
  bool shouldRepaint(_TriangleAlertVectorPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class ShieldAlertVectorIcon extends AnimatedSVGIcon {
  const ShieldAlertVectorIcon({
    super.key,
    super.size = 24,
    super.color,
    super.hoverColor,
    super.animationDuration = const Duration(milliseconds: 1100),
    super.strokeWidth = 2,
    super.reverseOnExit = false,
    super.enableTouchInteraction = false,
    super.infiniteLoop = false,
    super.onTap,
    super.interactive = false,
    super.controller,
  });

  @override
  String get animationDescription => 'Shield draws in and shakes for security alert';

  @override
  CustomPainter createPainter({
    required Color color,
    required double animationValue,
    required double strokeWidth,
  }) {
    return _ShieldAlertVectorPainter(
      color: color,
      animationValue: animationValue,
      strokeWidth: strokeWidth,
    );
  }
}

class _ShieldAlertVectorPainter extends CustomPainter {
  const _ShieldAlertVectorPainter({
    required this.color,
    required this.animationValue,
    required this.strokeWidth,
  });

  final Color color;
  final double animationValue;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    final paint = _lucidePaint(color, strokeWidth, scale);
    final shakeX = _shakeOffsetX(animationValue, 0.68, 1);

    canvas
      ..save()
      ..scale(scale)
      ..translate(shakeX, 0);

    final shield = Path()
      ..moveTo(12, 2)
      ..lineTo(4, 5)
      ..lineTo(4, 11)
      ..cubicTo(4, 16.5, 7.8, 20.7, 12, 22)
      ..cubicTo(16.2, 20.7, 20, 16.5, 20, 11)
      ..lineTo(20, 5)
      ..close();

    final stem = Path()
      ..moveTo(12, 8)
      ..lineTo(12, 12);

    final dot = Path()
      ..moveTo(12, 16)
      ..lineTo(12.01, 16);

    _drawTracedPath(canvas, paint, shield, _segmentProgress(animationValue, 0, 0.48));
    _drawTracedPath(canvas, paint, stem, _segmentProgress(animationValue, 0.42, 0.64));
    _drawTracedPath(canvas, paint, dot, _segmentProgress(animationValue, 0.6, 0.72));

    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShieldAlertVectorPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class ScanQrCodeVectorIcon extends AnimatedSVGIcon {
  const ScanQrCodeVectorIcon({
    super.key,
    super.size = 24,
    super.color,
    super.hoverColor,
    super.animationDuration = const Duration(milliseconds: 1600),
    super.strokeWidth = 2,
    super.reverseOnExit = false,
    super.enableTouchInteraction = false,
    super.infiniteLoop = false,
    super.onTap,
    super.interactive = false,
    super.controller,
  });

  @override
  String get animationDescription => 'Scanner beam sweeps continuously across QR frame';

  @override
  CustomPainter createPainter({
    required Color color,
    required double animationValue,
    required double strokeWidth,
  }) {
    return _ScanQrCodeVectorPainter(
      color: color,
      animationValue: animationValue,
      strokeWidth: strokeWidth,
    );
  }
}

class _ScanQrCodeVectorPainter extends CustomPainter {
  const _ScanQrCodeVectorPainter({
    required this.color,
    required this.animationValue,
    required this.strokeWidth,
  });

  final Color color;
  final double animationValue;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    final paint = _lucidePaint(color, strokeWidth, scale);

    canvas
      ..save()
      ..scale(scale);

    final corners = <Path>[
      Path()
        ..moveTo(3, 7)
        ..lineTo(3, 5)
        ..arcToPoint(const Offset(5, 3), radius: const Radius.circular(2))
        ..lineTo(7, 3),
      Path()
        ..moveTo(17, 3)
        ..lineTo(19, 3)
        ..arcToPoint(const Offset(21, 5), radius: const Radius.circular(2))
        ..lineTo(21, 7),
      Path()
        ..moveTo(21, 17)
        ..lineTo(21, 19)
        ..arcToPoint(const Offset(19, 21), radius: const Radius.circular(2))
        ..lineTo(17, 21),
      Path()
        ..moveTo(7, 21)
        ..lineTo(5, 21)
        ..arcToPoint(const Offset(3, 19), radius: const Radius.circular(2))
        ..lineTo(3, 17),
    ];

    for (final corner in corners) {
      canvas.drawPath(corner, paint);
    }

    final qrBlocks = <Path>[
      Path()..addRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(7, 7, 3, 3), const Radius.circular(0.5)),
      ),
      Path()..addRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(14, 7, 3, 3), const Radius.circular(0.5)),
      ),
      Path()..addRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(7, 14, 3, 3), const Radius.circular(0.5)),
      ),
      Path()
        ..moveTo(14, 14)
        ..lineTo(17, 14)
        ..lineTo(17, 17),
    ];

    for (final block in qrBlocks) {
      canvas.drawPath(block, paint);
    }

    if (animationValue > 0 && animationValue < 1) {
      final sweep = 0.5 - 0.5 * math.cos(animationValue * math.pi * 2);
      final beamY = 5.5 + sweep * 13;
      final beamPaint = _lucidePaint(color, strokeWidth * 1.1, scale);
      canvas.drawLine(Offset(4, beamY), Offset(20, beamY), beamPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScanQrCodeVectorPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class ShoppingCartVectorIcon extends AnimatedSVGIcon {
  const ShoppingCartVectorIcon({
    super.key,
    super.size = 24,
    super.color,
    super.hoverColor,
    super.animationDuration = const Duration(milliseconds: 950),
    super.strokeWidth = 2,
    super.reverseOnExit = false,
    super.enableTouchInteraction = false,
    super.infiniteLoop = false,
    super.onTap,
    super.interactive = false,
    super.controller,
  });

  @override
  String get animationDescription => 'Shopping cart frame and wheels draw in cleanly';

  @override
  CustomPainter createPainter({
    required Color color,
    required double animationValue,
    required double strokeWidth,
  }) {
    return _ShoppingCartVectorPainter(
      color: color,
      animationValue: animationValue,
      strokeWidth: strokeWidth,
    );
  }
}

class _ShoppingCartVectorPainter extends CustomPainter {
  const _ShoppingCartVectorPainter({
    required this.color,
    required this.animationValue,
    required this.strokeWidth,
  });

  final Color color;
  final double animationValue;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    final paint = _lucidePaint(color, strokeWidth, scale);

    canvas
      ..save()
      ..scale(scale);

    final frame = Path()
      ..moveTo(2, 3)
      ..lineTo(4.05, 3)
      ..lineTo(6.65, 14.5)
      ..arcToPoint(const Offset(8.6, 16), radius: const Radius.circular(2), clockwise: false)
      ..lineTo(18.2, 16)
      ..arcToPoint(const Offset(20.1, 14.5), radius: const Radius.circular(2), clockwise: false)
      ..lineTo(21.7, 7)
      ..lineTo(5.1, 7);

    final leftWheel = Path()..addOval(Rect.fromCircle(center: const Offset(8, 20), radius: 1));
    final rightWheel = Path()..addOval(Rect.fromCircle(center: const Offset(19, 20), radius: 1));

    _drawTracedPath(canvas, paint, frame, _segmentProgress(animationValue, 0, 0.72));
    _drawTracedPath(canvas, paint, leftWheel, _segmentProgress(animationValue, 0.65, 0.9));
    _drawTracedPath(canvas, paint, rightWheel, _segmentProgress(animationValue, 0.75, 1));

    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShoppingCartVectorPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class SearchXVectorIcon extends AnimatedSVGIcon {
  const SearchXVectorIcon({
    super.key,
    super.size = 24,
    super.color,
    super.hoverColor,
    super.animationDuration = const Duration(milliseconds: 950),
    super.strokeWidth = 2,
    super.reverseOnExit = false,
    super.enableTouchInteraction = false,
    super.infiniteLoop = false,
    super.onTap,
    super.interactive = false,
    super.controller,
  });

  @override
  String get animationDescription => 'Magnifier and X mark draw in cleanly';

  @override
  CustomPainter createPainter({
    required Color color,
    required double animationValue,
    required double strokeWidth,
  }) {
    return _SearchXVectorPainter(
      color: color,
      animationValue: animationValue,
      strokeWidth: strokeWidth,
    );
  }
}

class _SearchXVectorPainter extends CustomPainter {
  const _SearchXVectorPainter({
    required this.color,
    required this.animationValue,
    required this.strokeWidth,
  });

  final Color color;
  final double animationValue;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    final paint = _lucidePaint(color, strokeWidth, scale);

    canvas
      ..save()
      ..scale(scale);

    final lens = Path()..addOval(Rect.fromCircle(center: const Offset(11, 11), radius: 8));
    final handle = Path()
      ..moveTo(16.7, 16.7)
      ..lineTo(21, 21);
    final x1 = Path()
      ..moveTo(13.5, 8.5)
      ..lineTo(8.5, 13.5);
    final x2 = Path()
      ..moveTo(8.5, 8.5)
      ..lineTo(13.5, 13.5);

    _drawTracedPath(canvas, paint, lens, _segmentProgress(animationValue, 0, 0.5));
    _drawTracedPath(canvas, paint, handle, _segmentProgress(animationValue, 0.4, 0.65));
    _drawTracedPath(canvas, paint, x1, _segmentProgress(animationValue, 0.6, 0.85));
    _drawTracedPath(canvas, paint, x2, _segmentProgress(animationValue, 0.75, 1));

    canvas.restore();
  }

  @override
  bool shouldRepaint(_SearchXVectorPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class ShoppingBagVectorIcon extends AnimatedSVGIcon {
  const ShoppingBagVectorIcon({
    super.key,
    super.size = 24,
    super.color,
    super.hoverColor,
    super.animationDuration = const Duration(milliseconds: 950),
    super.strokeWidth = 2,
    super.reverseOnExit = false,
    super.enableTouchInteraction = false,
    super.infiniteLoop = false,
    super.onTap,
    super.interactive = false,
    super.controller,
  });

  @override
  String get animationDescription => 'Shopping bag outline and handle draw in cleanly';

  @override
  CustomPainter createPainter({
    required Color color,
    required double animationValue,
    required double strokeWidth,
  }) {
    return _ShoppingBagVectorPainter(
      color: color,
      animationValue: animationValue,
      strokeWidth: strokeWidth,
    );
  }
}

class _ShoppingBagVectorPainter extends CustomPainter {
  const _ShoppingBagVectorPainter({
    required this.color,
    required this.animationValue,
    required this.strokeWidth,
  });

  final Color color;
  final double animationValue;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    final paint = _lucidePaint(color, strokeWidth, scale);

    canvas
      ..save()
      ..scale(scale);

    final bag = Path()
      ..moveTo(6, 2)
      ..lineTo(3, 6)
      ..lineTo(3, 20)
      ..arcToPoint(const Offset(5, 22), radius: const Radius.circular(2), clockwise: false)
      ..lineTo(19, 22)
      ..arcToPoint(const Offset(21, 20), radius: const Radius.circular(2), clockwise: false)
      ..lineTo(21, 6)
      ..lineTo(18, 2)
      ..close();

    final seam = Path()
      ..moveTo(3, 6)
      ..lineTo(21, 6);

    final handle = Path()
      ..moveTo(16, 10)
      ..arcToPoint(const Offset(8, 10), radius: const Radius.circular(4));

    _drawTracedPath(canvas, paint, bag, _segmentProgress(animationValue, 0, 0.55));
    _drawTracedPath(canvas, paint, seam, _segmentProgress(animationValue, 0.45, 0.75));
    _drawTracedPath(canvas, paint, handle, _segmentProgress(animationValue, 0.65, 1));

    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShoppingBagVectorPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class TimerOffVectorIcon extends AnimatedSVGIcon {
  const TimerOffVectorIcon({
    super.key,
    super.size = 24,
    super.color,
    super.hoverColor,
    super.animationDuration = const Duration(milliseconds: 1050),
    super.strokeWidth = 2,
    super.reverseOnExit = false,
    super.enableTouchInteraction = false,
    super.infiniteLoop = false,
    super.onTap,
    super.interactive = false,
    super.controller,
  });

  @override
  String get animationDescription => 'Timer draws and slash strikes through decisively';

  @override
  CustomPainter createPainter({
    required Color color,
    required double animationValue,
    required double strokeWidth,
  }) {
    return _TimerOffVectorPainter(
      color: color,
      animationValue: animationValue,
      strokeWidth: strokeWidth,
    );
  }
}

class _TimerOffVectorPainter extends CustomPainter {
  const _TimerOffVectorPainter({
    required this.color,
    required this.animationValue,
    required this.strokeWidth,
  });

  final Color color;
  final double animationValue;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    final paint = _lucidePaint(color, strokeWidth, scale);
    final shakeX = _shakeOffsetX(animationValue, 0.75, 1);

    canvas
      ..save()
      ..scale(scale)
      ..translate(shakeX, 0);

    final topBar = Path()
      ..moveTo(10, 2)
      ..lineTo(14, 2);

    final dial = Path()..addOval(Rect.fromCircle(center: const Offset(12, 14), radius: 8));

    final hand = Path()
      ..moveTo(12, 14)
      ..lineTo(15, 11);

    final slash = Path()
      ..moveTo(2, 2)
      ..lineTo(22, 22);

    _drawTracedPath(canvas, paint, topBar, _segmentProgress(animationValue, 0, 0.25));
    _drawTracedPath(canvas, paint, dial, _segmentProgress(animationValue, 0.08, 0.52));
    _drawTracedPath(canvas, paint, hand, _segmentProgress(animationValue, 0.4, 0.6));
    _drawTracedPath(canvas, paint, slash, _segmentProgress(animationValue, 0.55, 0.8));

    canvas.restore();
  }

  @override
  bool shouldRepaint(_TimerOffVectorPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class VideoOffVectorIcon extends AnimatedSVGIcon {
  const VideoOffVectorIcon({
    super.key,
    super.size = 24,
    super.color,
    super.hoverColor,
    super.animationDuration = const Duration(milliseconds: 1000),
    super.strokeWidth = 2,
    super.reverseOnExit = false,
    super.enableTouchInteraction = false,
    super.infiniteLoop = false,
    super.onTap,
    super.interactive = false,
    super.controller,
  });

  @override
  String get animationDescription => 'Video camera draws and slash strikes through';

  @override
  CustomPainter createPainter({
    required Color color,
    required double animationValue,
    required double strokeWidth,
  }) {
    return _VideoOffVectorPainter(
      color: color,
      animationValue: animationValue,
      strokeWidth: strokeWidth,
    );
  }
}

class _VideoOffVectorPainter extends CustomPainter {
  const _VideoOffVectorPainter({
    required this.color,
    required this.animationValue,
    required this.strokeWidth,
  });

  final Color color;
  final double animationValue;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    final paint = _lucidePaint(color, strokeWidth, scale);

    canvas
      ..save()
      ..scale(scale);

    final body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(2, 6, 14, 12), const Radius.circular(2)),
      );

    final lens = Path()
      ..moveTo(16, 13)
      ..lineTo(22, 8)
      ..lineTo(22, 16)
      ..lineTo(16, 11);

    final slash = Path()
      ..moveTo(2, 2)
      ..lineTo(22, 22);

    _drawTracedPath(canvas, paint, body, _segmentProgress(animationValue, 0, 0.48));
    _drawTracedPath(canvas, paint, lens, _segmentProgress(animationValue, 0.35, 0.68));
    _drawTracedPath(canvas, paint, slash, _segmentProgress(animationValue, 0.6, 1));

    canvas.restore();
  }

  @override
  bool shouldRepaint(_VideoOffVectorPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
