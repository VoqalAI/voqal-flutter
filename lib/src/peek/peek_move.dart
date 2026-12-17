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

  /// The opening of the app: an excited hello from [PeekPose.hidden].
  ///
  /// A big leap, a squashy landing, a look both ways, a second jump, a wiggle,
  /// a double blink and a last small hop. Heights and speeds differ throughout,
  /// so it reads as excitement and not as bouncing.
  factory PeekMove.entrance() => PeekMove._(PeekMoveKind.entrance, <_Step>[
    _entranceCrouch,
    ..._leapSteps,
    ..._perkedLookSteps,
    ..._secondJumpSteps,
    ..._wiggleSteps,
    ..._blinkSteps(_perked),
    const _Step(55, _perked),
    ..._blinkSteps(_perked),
    ..._dartSteps(_eagerLookUp),
    _Step(130, _eagerLookUp),
    ..._lastHopSteps,
  ]);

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

  /// How long the entrance crouches before the leap.
  static Duration get entranceCrouch =>
      Duration(milliseconds: _entranceCrouch.milliseconds);

  static const _Step _entranceCrouch = _Step(
    70,
    PeekPose(lift: -42, eyeWidening: 1, scale: 0.9),
  );

  /// How Peek holds itself between the entrance's jumps: up and wide awake.
  static const PeekPose _perked = PeekPose(lift: 4, eyeWidening: 0.6);

  /// A last look up at the page before the final hop.
  static final PeekPose _eagerLookUp = _lookingAt(
    const Offset(-4, -6),
  ).copyWith(lift: 7, eyeWidening: 0.9);

  static const List<_Step> _leapSteps = <_Step>[
    _Step(
      190,
      PeekPose(
        lift: 12.5,
        lean: 2,
        stretch: 0.05,
        eyeWidening: 1,
        scale: 1.14,
        jump: 14,
      ),
    ),
    // The hang: still drifting, so it floats instead of freezing.
    _Step(
      150,
      PeekPose(
        lift: 12,
        lean: 2.5,
        tilt: 0.1,
        eyeWidening: 1,
        scale: 1.12,
        jump: 15,
      ),
      Curves.easeOut,
    ),
    _Step(
      130,
      PeekPose(
        lift: -4,
        stretch: -0.1,
        eyeOpenness: 0.75,
        scale: 0.96,
        jump: -2,
      ),
      Curves.easeInCubic,
    ),
    _Step(
      115,
      PeekPose(lift: 5.5, stretch: 0.03, eyeWidening: 0.7, scale: 1.02),
    ),
  ];

  static final List<_Step> _perkedLookSteps = <_Step>[
    for (final (double gaze, int hold) in const <(double, int)>[
      (-8, 120),
      (8, 90),
    ]) ...<_Step>[
      _Step(
        70,
        _perked.copyWith(
          gaze: Offset(gaze * _dartOvershoot, 0),
          lean: gaze.sign * 1.5,
        ),
      ),
      _Step(60, _perked.copyWith(gaze: Offset(gaze, 0), lean: gaze.sign * 3)),
      _Step(hold, _perked.copyWith(gaze: Offset(gaze, 0), lean: gaze.sign * 3)),
    ],
  ];

  static const List<_Step> _secondJumpSteps = <_Step>[
    _Step(75, PeekPose(lift: -4, stretch: -0.08, scale: 0.97)),
    _Step(
      135,
      PeekPose(
        lift: 10,
        lean: -1,
        tilt: -0.22,
        stretch: 0.05,
        eyeWidening: 0.9,
        scale: 1.08,
        jump: 9,
      ),
    ),
    _Step(
      65,
      PeekPose(
        lift: 9.5,
        lean: -1,
        tilt: -0.28,
        eyeWidening: 0.9,
        scale: 1.07,
        jump: 9.5,
      ),
      Curves.easeOut,
    ),
    _Step(
      105,
      PeekPose(lift: -3, stretch: -0.08, eyeOpenness: 0.85, scale: 0.98),
      Curves.easeInCubic,
    ),
    _Step(90, PeekPose(lift: 5, stretch: 0.02, eyeWidening: 0.6)),
  ];

  static final List<_Step> _wiggleSteps = <_Step>[
    for (final (int length, double tilt) in const <(int, double)>[
      (115, 0.36),
      (145, -0.34),
      (125, 0.26),
      (105, -0.14),
      (80, 0),
    ])
      _Step(
        length,
        _perked.copyWith(tilt: tilt, lean: tilt * 9),
        Curves.easeInOut,
      ),
  ];

  static const List<_Step> _lastHopSteps = <_Step>[
    _Step(60, PeekPose(lift: -2, stretch: -0.05)),
    _Step(
      105,
      PeekPose(lift: 7, stretch: 0.04, eyeWidening: 0.5, scale: 1.03, jump: 5),
    ),
    _Step(90, PeekPose(lift: -1.5, stretch: -0.05), Curves.easeInCubic),
    _Step(110, PeekPose.rest),
  ];

  static PeekPose _lookingAt(Offset gaze) =>
      PeekPose(gaze: gaze, lean: gaze.dx.sign * _glanceLean);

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
