import 'dart:ui';

/// Where the ball and its eyes are at one instant, in the drawing's units
/// (the button is a 100 x 100 square). [rest] is the still icon.
class PeekPose {
  /// Creates a pose; every field defaults to the still icon.
  const PeekPose({
    this.lift = 0,
    this.lean = 0,
    this.tilt = 0,
    this.stretch = 0,
    this.gaze = Offset.zero,
    this.eyeOpenness = 1,
    this.eyeWidening = 0,
    this.scale = 1,
    this.jump = 0,
  });

  /// The still icon: low behind the racket, eyes just above its edge.
  static const PeekPose rest = PeekPose();

  /// Out of sight behind the racket, before the entrance.
  static const PeekPose hidden = PeekPose(lift: -42, eyeWidening: 1);

  /// Mid-blink.
  static const PeekPose eyesClosed = PeekPose(eyeOpenness: 0);

  /// Up over the racket for a better look.
  static const PeekPose risen = PeekPose(lift: 6.5, eyeWidening: 0.5);

  /// Head on one side, curious.
  static const PeekPose curious = PeekPose(
    lift: 2,
    lean: 2.8,
    tilt: 0.3,
    eyeWidening: 0.35,
  );

  /// Pressed down behind the racket.
  static const PeekPose ducked = PeekPose(
    lift: -7,
    stretch: -0.04,
    eyeOpenness: 0.8,
  );

  /// Popped up with eyes wide, as the assistant opens.
  static const PeekPose wide = PeekPose(lift: 9, eyeWidening: 1);

  /// How far the ball is above its resting height; negative is lower.
  final double lift;

  /// How far the ball is to the right of its resting place.
  final double lean;

  /// How far the face is turned clockwise, in radians.
  final double tilt;

  /// How much taller and narrower the ball is, for quick moves only: 0.05 is
  /// 5% taller, negative is squashed.
  final double stretch;

  /// How far the eyes have moved across the ball.
  final Offset gaze;

  /// 1 is open, 0 is closed.
  final double eyeOpenness;

  /// 0 is the resting eye size, 1 is wide open.
  final double eyeWidening;

  /// The size of the whole drawing; only the entrance changes it.
  final double scale;

  /// How far the whole drawing is off the ground, above its shadow.
  final double jump;

  /// This pose with some fields replaced.
  PeekPose copyWith({
    double? lift,
    double? lean,
    double? tilt,
    double? stretch,
    Offset? gaze,
    double? eyeOpenness,
    double? eyeWidening,
    double? scale,
    double? jump,
  }) => PeekPose(
    lift: lift ?? this.lift,
    lean: lean ?? this.lean,
    tilt: tilt ?? this.tilt,
    stretch: stretch ?? this.stretch,
    gaze: gaze ?? this.gaze,
    eyeOpenness: eyeOpenness ?? this.eyeOpenness,
    eyeWidening: eyeWidening ?? this.eyeWidening,
    scale: scale ?? this.scale,
    jump: jump ?? this.jump,
  );

  /// The pose [progress] (0 to 1) of the way from [from] to [to].
  static PeekPose lerp(PeekPose from, PeekPose to, double progress) {
    if (progress <= 0) return from;
    if (progress >= 1) return to;
    double blend(double a, double b) => a + (b - a) * progress;
    return PeekPose(
      lift: blend(from.lift, to.lift),
      lean: blend(from.lean, to.lean),
      tilt: blend(from.tilt, to.tilt),
      stretch: blend(from.stretch, to.stretch),
      gaze: Offset.lerp(from.gaze, to.gaze, progress)!,
      eyeOpenness: blend(from.eyeOpenness, to.eyeOpenness),
      eyeWidening: blend(from.eyeWidening, to.eyeWidening),
      scale: blend(from.scale, to.scale),
      jump: blend(from.jump, to.jump),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PeekPose &&
      other.lift == lift &&
      other.lean == lean &&
      other.tilt == tilt &&
      other.stretch == stretch &&
      other.gaze == gaze &&
      other.eyeOpenness == eyeOpenness &&
      other.eyeWidening == eyeWidening &&
      other.scale == scale &&
      other.jump == jump;

  @override
  int get hashCode => Object.hash(
    lift,
    lean,
    tilt,
    stretch,
    gaze,
    eyeOpenness,
    eyeWidening,
    scale,
    jump,
  );

  @override
  String toString() =>
      'PeekPose(lift: $lift, lean: $lean, tilt: $tilt, stretch: $stretch, '
      'gaze: $gaze, '
      'eyeOpenness: $eyeOpenness, eyeWidening: $eyeWidening, scale: $scale, jump: $jump)';
}
