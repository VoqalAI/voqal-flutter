import 'package:flutter/animation.dart';

import 'peek_pose.dart';

/// What a [PeekMove] does.
enum PeekMoveKind { blink, glance, rise, duck, open, settle }

/// One step of a move: reach [pose] in [milliseconds], easing with [curve].
class _Step {
  const _Step(this.milliseconds, this.pose, [this.curve = Curves.easeInOut]);

  final int milliseconds;
  final PeekPose pose;
  final Curve curve;
}

/// A short, finite movement, sampled by elapsed time with [poseAt].
///
/// The eyes lead and the ball follows, which is what makes a glance read as
/// looking instead of sliding.
class PeekMove {
  PeekMove._(this.kind, this._steps)
    : duration = Duration(
        milliseconds: _steps.fold(
          0,
          (int total, _Step step) => total + step.milliseconds,
        ),
      );

  /// Closes the eyes quickly and opens them a little slower.
  factory PeekMove.blink({bool isDouble = false}) =>
      PeekMove._(PeekMoveKind.blink, <_Step>[
        ..._blinkSteps(PeekPose.rest),
        if (isDouble) ...<_Step>[
          const _Step(90, PeekPose.rest),
          ..._blinkSteps(PeekPose.rest),
        ],
      ]);

  /// Looks towards [gaze], holds it for [holdMilliseconds], then looks back.
  factory PeekMove.glance(Offset gaze, {required int holdMilliseconds}) {
    final double lean = gaze.dx.sign * _glanceLean;
    final PeekPose looking = PeekPose(gaze: gaze, lean: lean);
    return PeekMove._(PeekMoveKind.glance, <_Step>[
      _Step(140, looking.copyWith(lean: lean * 0.3), Curves.easeOutCubic),
      _Step(260, looking, Curves.easeOutCubic),
      _Step(holdMilliseconds, looking),
      _Step(180, PeekPose(lean: lean * 0.6), Curves.easeInOutCubic),
      const _Step(300, PeekPose.rest, Curves.easeOutCubic),
    ]);
  }

  /// Rises over the racket, looks towards [gaze], blinks and sinks back.
  factory PeekMove.rise(Offset gaze, {required int holdMilliseconds}) {
    final PeekPose looking = PeekPose.risen.copyWith(
      gaze: gaze,
      lean: gaze.dx.sign * _glanceLean,
    );
    return PeekMove._(PeekMoveKind.rise, <_Step>[
      const _Step(150, PeekPose(lift: -1.2)),
      const _Step(480, PeekPose.risen, Curves.easeOutCubic),
      const _Step(260, PeekPose.risen),
      _Step(150, looking, Curves.easeOutCubic),
      _Step(holdMilliseconds, looking),
      const _Step(170, PeekPose.risen, Curves.easeInOutCubic),
      ..._blinkSteps(PeekPose.risen),
      const _Step(600, PeekPose.rest, Curves.easeInOutCubic),
    ]);
  }

  /// Ducks behind the racket while the button is held down.
  factory PeekMove.duck() => PeekMove._(PeekMoveKind.duck, <_Step>[_duckStep]);

  /// Pops up with eyes wide as the assistant opens, then settles.
  ///
  /// [isAlreadyDucked] skips the duck after a long press, which has shown it.
  factory PeekMove.opening({bool isAlreadyDucked = false}) =>
      PeekMove._(PeekMoveKind.open, <_Step>[
        if (!isAlreadyDucked) _duckStep,
        _Step(230, PeekPose.wide.copyWith(lift: 10.2), Curves.easeOutCubic),
        const _Step(180, PeekPose.wide),
        const _Step(800, PeekPose.wide),
        ..._blinkSteps(PeekPose.wide),
        const _Step(560, PeekPose.rest, Curves.easeInOutCubic),
      ]);

  /// Returns to rest from wherever the ball is, after a cancelled press.
  factory PeekMove.settle() => PeekMove._(PeekMoveKind.settle, const <_Step>[
    _Step(260, PeekPose.rest, Curves.easeOutCubic),
  ]);

  static const double _glanceLean = 1.8;

  static const _Step _duckStep = _Step(
    120,
    PeekPose.ducked,
    Curves.easeOutCubic,
  );

  static List<_Step> _blinkSteps(PeekPose pose) => <_Step>[
    _Step(70, pose.copyWith(eyeOpenness: 0), Curves.easeIn),
    _Step(30, pose.copyWith(eyeOpenness: 0)),
    _Step(130, pose, Curves.easeOut),
  ];

  /// What this move does.
  final PeekMoveKind kind;

  /// How long the whole move takes.
  final Duration duration;

  final List<_Step> _steps;

  /// The pose [elapsed] into the move, when it started from [start].
  PeekPose poseAt(PeekPose start, Duration elapsed) {
    double remaining =
        elapsed.inMicroseconds / Duration.microsecondsPerMillisecond;
    PeekPose from = start;
    for (final _Step step in _steps) {
      if (remaining < step.milliseconds) {
        final double progress = step.curve.transform(
          remaining / step.milliseconds,
        );
        return PeekPose.lerp(from, step.pose, progress);
      }
      remaining -= step.milliseconds;
      from = step.pose;
    }
    return from;
  }
}
