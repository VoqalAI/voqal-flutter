import 'package:flutter/animation.dart';

import 'peek_pose.dart';

/// What a [PeekMove] does.
enum PeekMoveKind {
  blink,
  doubleBlink,
  glance,
  lookAround,
  lookUp,
  tilt,
  hop,
  rise,
  greet,
  entrance,
  duck,
  open,
  settle,
}

/// One step of a move: reach [pose] in [milliseconds], easing with [curve].
class _Step {
  const _Step(this.milliseconds, this.pose, [this.curve = Curves.easeOutCubic]);

  final int milliseconds;
  final PeekPose pose;
  final Curve curve;
}

/// A short, finite movement, sampled by elapsed time with [poseAt].
///
/// Moves start fast, pass their target a little and settle once. The eyes lead
/// and the ball follows, so a glance reads as looking instead of sliding.
class PeekMove {
  PeekMove._(this.kind, this._steps)
    : duration = Duration(
        milliseconds: _steps.fold(
          0,
          (int total, _Step step) => total + step.milliseconds,
        ),
      );

  /// Blinks once.
  factory PeekMove.blink() =>
      PeekMove._(PeekMoveKind.blink, _blinkSteps(PeekPose.rest));

  /// Blinks twice, quickly.
  factory PeekMove.doubleBlink() =>
      PeekMove._(PeekMoveKind.doubleBlink, <_Step>[
        ..._blinkSteps(PeekPose.rest),
        const _Step(60, PeekPose.rest),
        ..._blinkSteps(PeekPose.rest),
      ]);

  /// Darts the eyes towards [gaze], holds them there, then darts back.
  factory PeekMove.glance(Offset gaze, {required int holdMilliseconds}) {
    final PeekPose looking = _lookingAt(gaze);
    return PeekMove._(PeekMoveKind.glance, <_Step>[
      ..._dartSteps(looking),
      _Step(holdMilliseconds, looking),
      ..._returnSteps(looking),
    ]);
  }

  /// A quick look to both sides, starting towards [gaze].
  factory PeekMove.lookAround(Offset gaze) {
    final PeekPose first = _lookingAt(gaze);
    final PeekPose second = _lookingAt(-gaze);
    return PeekMove._(PeekMoveKind.lookAround, <_Step>[
      ..._dartSteps(first),
      _Step(170, first),
      ..._dartSteps(second),
      _Step(230, second),
      ..._returnSteps(second),
    ]);
  }

  /// Looks up towards [gaze], at what is on the screen, stretching a little.
  factory PeekMove.lookUp(Offset gaze, {required int holdMilliseconds}) {
    final PeekPose looking = _lookingAt(
      gaze,
    ).copyWith(lift: 3.5, eyeWidening: 0.4);
    return PeekMove._(PeekMoveKind.lookUp, <_Step>[
      ..._dartSteps(looking),
      _Step(holdMilliseconds, looking),
      ..._returnSteps(looking),
    ]);
  }

  /// Puts its head on one side, curious: 1 is to the right, -1 to the left.
  factory PeekMove.tilt(int side, {required int holdMilliseconds}) {
    final PeekPose curious = PeekPose.curious.copyWith(
      lean: PeekPose.curious.lean * side,
      tilt: PeekPose.curious.tilt * side,
    );
    return PeekMove._(PeekMoveKind.tilt, <_Step>[
      _Step(130, curious.copyWith(tilt: curious.tilt * 1.25)),
      _Step(100, curious, Curves.easeInOut),
      _Step(holdMilliseconds, curious),
      _Step(120, PeekPose(tilt: -0.04 * side)),
      const _Step(90, PeekPose.rest, Curves.easeInOut),
    ]);
  }

  /// One small hop.
  factory PeekMove.hop() => PeekMove._(PeekMoveKind.hop, const <_Step>[
    _crouchStep,
    _Step(110, PeekPose(lift: 5.5, stretch: 0.04, eyeWidening: 0.3)),
    _Step(95, PeekPose(lift: -1.5, stretch: -0.04), Curves.easeInCubic),
    _Step(100, PeekPose.rest),
  ]);

  /// Pops up over the racket, looks towards [gaze], blinks and drops back.
  factory PeekMove.rise(Offset gaze, {required int holdMilliseconds}) {
    final PeekPose looking = PeekPose.risen.copyWith(
      gaze: gaze,
      lean: gaze.dx.sign * _glanceLean,
    );
    return PeekMove._(PeekMoveKind.rise, <_Step>[
      ..._popSteps,
      const _Step(120, PeekPose.risen),
      _Step(80, looking),
      _Step(holdMilliseconds, looking),
      const _Step(80, PeekPose.risen),
      ..._blinkSteps(PeekPose.risen),
      ..._dropSteps,
    ]);
  }

  /// Makes an entrance from [PeekPose.hidden], to be noticed from the corner of
  /// the eye: shoots up with eyes wide, looks both ways, blinks twice and drops
  /// to rest. The whole button gives a small pop at the start.
  factory PeekMove.entrance() {
    final PeekPose left = _wideLookingAt(const Offset(-8, 0));
    final PeekPose right = _wideLookingAt(const Offset(8, 0));
    return PeekMove._(PeekMoveKind.entrance, <_Step>[
      _Step(70, PeekPose.hidden.copyWith(scale: 0.93)),
      _Step(
        170,
        PeekPose.wide.copyWith(lift: 12, lean: 2, stretch: 0.05, scale: 1.12),
      ),
      const _Step(120, PeekPose.wide, Curves.easeInOut),
      const _Step(80, PeekPose.wide),
      ..._dartSteps(left),
      _Step(120, left),
      ..._dartSteps(right),
      _Step(140, right),
      const _Step(80, PeekPose.wide),
      ..._blinkSteps(PeekPose.wide),
      const _Step(60, PeekPose.wide),
      ..._blinkSteps(PeekPose.wide),
      ..._dropSteps,
    ]);
  }

  /// A small hello when the user comes back: pops up, blinks twice, drops back.
  factory PeekMove.greet() => PeekMove._(PeekMoveKind.greet, <_Step>[
    ..._popSteps,
    const _Step(160, PeekPose.risen),
    ..._blinkSteps(PeekPose.risen),
    const _Step(60, PeekPose.risen),
    ..._blinkSteps(PeekPose.risen),
    const _Step(140, PeekPose.risen),
    ..._dropSteps,
  ]);

  /// Ducks behind the racket while the button is held down.
  factory PeekMove.duck() =>
      PeekMove._(PeekMoveKind.duck, const <_Step>[_duckStep]);

  /// Pops up with eyes wide, quickly enough to be seen before the assistant
  /// covers it, then settles.
  ///
  /// [isAlreadyDucked] skips the duck after a long press, which has shown it.
  factory PeekMove.opening({bool isAlreadyDucked = false}) =>
      PeekMove._(PeekMoveKind.open, <_Step>[
        if (!isAlreadyDucked) _duckStep,
        _Step(120, PeekPose.wide.copyWith(lift: 11.5, stretch: 0.05)),
        const _Step(90, PeekPose.wide, Curves.easeInOut),
        const _Step(420, PeekPose.wide),
        ..._blinkSteps(PeekPose.wide),
        ..._dropSteps,
      ]);

  /// Returns to rest from wherever the ball is, after a cancelled press.
  factory PeekMove.settle() =>
      PeekMove._(PeekMoveKind.settle, const <_Step>[_Step(150, PeekPose.rest)]);

  static const double _glanceLean = 2.6;

  /// How far a dart passes its target before settling on it.
  static const double _dartOvershoot = 1.14;

  static const _Step _crouchStep = _Step(
    65,
    PeekPose(lift: -2.2, stretch: -0.05),
  );
  static const _Step _duckStep = _Step(60, PeekPose.ducked);
  static const List<_Step> _popSteps = <_Step>[
    _crouchStep,
    _Step(125, PeekPose(lift: 8.5, stretch: 0.05, eyeWidening: 0.7)),
    _Step(95, PeekPose.risen, Curves.easeInOut),
  ];
  static const List<_Step> _dropSteps = <_Step>[
    _Step(150, PeekPose(lift: -1.5, stretch: -0.04), Curves.easeInCubic),
    _Step(100, PeekPose.rest),
  ];

  static PeekPose _lookingAt(Offset gaze) =>
      PeekPose(gaze: gaze, lean: gaze.dx.sign * _glanceLean);

  static PeekPose _wideLookingAt(Offset gaze) =>
      _lookingAt(gaze).copyWith(lift: PeekPose.wide.lift, eyeWidening: 1);

  static List<_Step> _dartSteps(PeekPose looking) => <_Step>[
    _Step(
      75,
      looking.copyWith(
        gaze: looking.gaze * _dartOvershoot,
        lean: looking.lean * 0.5,
      ),
    ),
    _Step(95, looking),
  ];

  static List<_Step> _returnSteps(PeekPose looking) => <_Step>[
    _Step(75, PeekPose(gaze: looking.gaze * -0.1, lean: looking.lean * 0.4)),
    const _Step(95, PeekPose.rest),
  ];

  static List<_Step> _blinkSteps(PeekPose pose) => <_Step>[
    _Step(45, pose.copyWith(eyeOpenness: 0), Curves.easeIn),
    _Step(20, pose.copyWith(eyeOpenness: 0)),
    _Step(80, pose, Curves.easeOut),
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
