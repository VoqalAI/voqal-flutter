import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import 'peek_pose.dart';

/// Draws the ball looking over the racket, repainting whenever [pose] changes.
///
/// Geometry is in a 100 x 100 space, scaled to the widget.
class PeekPainter extends CustomPainter {
  /// Creates a painter that follows [pose].
  PeekPainter(this.pose) : super(repaint: pose);

  /// The pose to draw.
  final ValueListenable<PeekPose> pose;

  static const double _drawingSize = 100;
  static const Offset _centre = Offset(50, 50);
  static const double _rimWidth = 3;
  static const double _rimRadius = 48.5;

  static const Offset _ballCentre = Offset(45, 48);
  static const double _ballRadius = 30;

  static const List<Offset> _eyeCentres = <Offset>[
    Offset(39, 44),
    Offset(55, 44),
  ];
  static const Size _restingEye = Size(9.2, 12.4);
  static const Size _wideEye = Size(10, 14.8);
  static const double _closedEyeHeight = 2.6;

  static const Offset _racketCentre = Offset(60, 117);
  static const double _racketTilt = -0.20943951023931953; // -12 degrees
  static const double _racketRadius = 59;
  static const double _racketGap = 3.5;
  static const double _holeRadius = 4.3;
  static const List<Offset> _holes = <Offset>[
    Offset(-15, -47),
    Offset(0, -47),
    Offset(15, -47),
    Offset(-7.5, -34),
    Offset(7.5, -34),
    Offset(22.5, -34),
  ];

  static final Paint _blue = Paint()..color = const Color(0xFF4169E1);
  static final Paint _lime = Paint()..color = const Color(0xFFDDF247);
  static final Paint _navy = Paint()..color = const Color(0xFF0F1B3D);
  static final Paint _white = Paint()..color = const Color(0xFFFFFFFF);
  static final Paint _rim = Paint()
    ..color = _blue.color
    ..style = PaintingStyle.stroke
    ..strokeWidth = _rimWidth;

  /// Clipping under the rim's middle keeps the white racket from showing
  /// through the circle's antialiased edge.
  static final Path _insideRim = Path()
    ..addOval(Rect.fromCircle(center: _centre, radius: _rimRadius));

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / _drawingSize, size.height / _drawingSize)
      ..translate(_centre.dx, _centre.dy - pose.value.jump)
      ..scale(pose.value.scale)
      ..translate(-_centre.dx, -_centre.dy)
      ..drawCircle(_centre, _drawingSize / 2, _blue)
      ..save()
      ..clipPath(_insideRim);
    _paintBall(canvas, pose.value);
    _paintRacket(canvas);
    canvas
      ..restore()
      ..drawCircle(_centre, _rimRadius, _rim)
      ..restore();
  }

  void _paintBall(Canvas canvas, PeekPose pose) {
    final double height = 1 + pose.stretch;
    canvas
      ..save()
      ..translate(_ballCentre.dx + pose.lean, _ballCentre.dy - pose.lift)
      ..rotate(pose.tilt)
      ..scale(1 / height, height)
      ..drawCircle(Offset.zero, _ballRadius, _lime);
    _paintEyes(canvas, pose);
    canvas.restore();
  }

  void _paintEyes(Canvas canvas, PeekPose pose) {
    final Size open = Size.lerp(_restingEye, _wideEye, pose.eyeWidening)!;
    final double height =
        _closedEyeHeight + (open.height - _closedEyeHeight) * pose.eyeOpenness;
    for (final Offset eye in _eyeCentres) {
      canvas.drawOval(
        Rect.fromCenter(
          center: eye - _ballCentre + pose.gaze,
          width: open.width,
          height: height,
        ),
        _navy,
      );
    }
  }

  void _paintRacket(Canvas canvas) {
    canvas
      ..save()
      ..translate(_racketCentre.dx, _racketCentre.dy)
      ..rotate(_racketTilt)
      ..drawCircle(Offset.zero, _racketRadius + _racketGap, _blue)
      ..drawCircle(Offset.zero, _racketRadius, _white);
    for (final Offset hole in _holes) {
      canvas.drawCircle(hole, _holeRadius, _blue);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PeekPainter oldDelegate) => oldDelegate.pose != pose;
}
