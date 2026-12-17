import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import 'peek_move.dart';
import 'peek_pose.dart';
import 'peek_schedule.dart';

/// What the user can see of the button, which decides how it behaves.
enum PeekStage {
  /// Reduced motion is on: show the still icon.
  still,

  /// Out of sight: in the background or on a covered page.
  away,

  /// Perhaps visible, but not in use yet, such as while the app is launching.
  /// Nothing new starts; a button that is already alive carries on.
  waiting,

  /// In full view.
  onScreen,
}

/// Plays the button's moves over time and keeps [pose] up to date.
///
/// A ticker runs only during a move; between moves a timer waits.
class PeekPlayer {
  /// Creates a player that is [PeekStage.away].
  PeekPlayer({
    required TickerProvider vsync,
    required Random random,
    required DateTime Function() now,
    required double Function() measureScale,
  }) : _schedule = PeekSchedule(random),
       _now = now,
       _measureScale = measureScale {
    _ticker = vsync.createTicker(_onTick);
  }

  /// How long the app must have been in the background for the button to make
  /// its full entrance again when the app returns.
  static const Duration longAbsence = Duration(minutes: 1);

  /// The app leaving this soon after a press means the press opened the
  /// assistant (on Android it is a screen of its own), not that the user left.
  static const Duration _pressOpensWithin = Duration(seconds: 3);

  /// The most one frame can move the entrance on, so a slow frame while the
  /// app launches delays it but never skips it.
  static const Duration _longestEntranceStep = Duration(milliseconds: 34);

  /// The longest the leap waits for the button to reach its full size.
  static const Duration _longestGrowth = Duration(milliseconds: 400);

  /// A size change smaller than this in one frame counts as none.
  static const double _steadyScale = 0.001;

  /// What to draw.
  final ValueNotifier<PeekPose> pose = ValueNotifier<PeekPose>(PeekPose.hidden);

  final PeekSchedule _schedule;
  final DateTime Function() _now;
  final double Function() _measureScale;
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  Timer? _pause;

  PeekMove _move = PeekMove.settle();
  PeekPose _moveStart = PeekPose.hidden;
  Duration _moveElapsed = Duration.zero;

  PeekStage _stage = PeekStage.away;
  bool _needsEntrance = true;
  bool _isAlive = false;
  bool _isHeld = false;
  Duration _growthWaited = Duration.zero;
  double? _lastScale;
  DateTime? _pressedAt;
  DateTime? _leftAt;

  PeekPose get _startPose => _needsEntrance ? PeekPose.hidden : PeekPose.rest;

  /// Tells the player what the user can see now.
  void setStage(PeekStage stage) {
    if (stage == _stage) return;
    _stage = stage;
    switch (stage) {
      case PeekStage.still:
        _freeze(PeekPose.rest);
      case PeekStage.away:
        _freeze(_startPose);
      case PeekStage.waiting:
        if (!_isAlive) pose.value = _startPose;
      case PeekStage.onScreen:
        if (!_isAlive) _appear();
    }
  }

  /// The app went to the background.
  void leaveApp() => _leftAt ??= _now();

  /// The app came back from the background.
  void returnToApp() {
    final DateTime? leftAt = _leftAt;
    if (leftAt == null) return;
    _leftAt = null;
    final DateTime? pressedAt = _pressedAt;
    final bool isFromAssistant =
        pressedAt != null && leftAt.difference(pressedAt) < _pressOpensWithin;
    if (!isFromAssistant && _now().difference(leftAt) >= longAbsence) {
      _needsEntrance = true;
    }
  }

  /// The finger went down: duck, and stay down while it is held.
  void press() {
    _isHeld = true;
    _play(PeekMove.duck());
  }

  /// The finger lifted or moved away. A tap is reported straight after, and
  /// then opens from the same pose, so this settling is never seen.
  void release() {
    if (!_isHeld) return;
    _isHeld = false;
    _play(PeekMove.settle());
  }

  /// The press counted: pop up with eyes wide.
  void open() {
    _pressedAt = _now();
    _play(PeekMove.opening(isAlreadyDucked: pose.value == PeekPose.ducked));
  }

  /// Stops everything for good.
  void dispose() {
    _pause?.cancel();
    _ticker.dispose();
    pose.dispose();
  }

  void _appear() {
    _isAlive = true;
    pose.value = _startPose;
    _growthWaited = Duration.zero;
    _lastScale = null;
    _play(_needsEntrance ? PeekMove.entrance() : PeekMove.greet());
  }

  void _freeze(PeekPose still) {
    _isAlive = false;
    _pause?.cancel();
    _ticker.stop();
    pose.value = still;
  }

  void _play(PeekMove move) {
    if (!_isAlive) return;
    // A press makes the entrance pointless; the user has already noticed.
    if (_isPress(move.kind)) _needsEntrance = false;
    _pause?.cancel();
    _move = move;
    _moveStart = pose.value;
    _moveElapsed = Duration.zero;
    if (_ticker.isActive) return;
    _lastTick = Duration.zero;
    _ticker.start();
  }

  static bool _isPress(PeekMoveKind kind) =>
      kind == PeekMoveKind.duck || kind == PeekMoveKind.open;

  void _onTick(Duration elapsed) {
    Duration step = elapsed - _lastTick;
    _lastTick = elapsed;
    if (_move.kind == PeekMoveKind.entrance) {
      // Frames are drawn but not shown while a splash screen holds them back.
      if (!RendererBinding.instance.sendFramesToEngine) return;
      if (step > _longestEntranceStep) step = _longestEntranceStep;
      _advanceEntrance(step);
    } else {
      _moveElapsed += step;
    }
    pose.value = _move.poseAt(_moveStart, _moveElapsed);
    if (_moveElapsed >= _move.duration) _finishMove();
  }

  /// Stays crouched while the app is still growing the button, as a Scaffold
  /// does with a floating action button added late: a leap nobody can see yet
  /// would be wasted.
  void _advanceEntrance(Duration step) {
    _moveElapsed += step;
    if (_moveElapsed - step > PeekMove.entranceCrouch) return;
    final double scale = _measureScale();
    final double? lastScale = _lastScale;
    final bool isGrowing =
        lastScale != null && (scale - lastScale).abs() > _steadyScale;
    _lastScale = scale;
    if (_moveElapsed <= PeekMove.entranceCrouch) return;
    if (!isGrowing || _growthWaited >= _longestGrowth) return;
    _growthWaited += step;
    _moveElapsed = PeekMove.entranceCrouch;
  }

  void _finishMove() {
    _ticker.stop();
    if (_move.kind == PeekMoveKind.entrance) _needsEntrance = false;
    if (!_isHeld) {
      _pause = Timer(_schedule.nextDelay(), () => _play(_schedule.nextMove()));
    }
  }
}
