import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';

import 'peek/peek_move.dart';
import 'peek/peek_painter.dart';
import 'peek/peek_pose.dart';
import 'peek/peek_schedule.dart';

/// A round button with a padel ball that peeks over a racket: it says hello,
/// blinks, looks around, tilts its head and pops up now and then. Pressing it makes
/// the ball duck, then pop up with its eyes wide.
///
/// Optional. It opens nothing by itself, so call `Voqal.present` from
/// [onPressed]:
///
/// ```dart
/// floatingActionButton: VoqalPeekButton(onPressed: voqal.present),
/// ```
///
/// The button is a still icon when the user has asked for reduced motion, and
/// nothing runs while the app is in the background or the button is in a
/// subtree whose [TickerMode] is off, such as a covered route.
class VoqalPeekButton extends StatefulWidget {
  /// Creates the button.
  const VoqalPeekButton({
    super.key,
    required this.onPressed,
    this.size = defaultSize,
    this.semanticLabel,
  }) : _random = null,
       assert(size > 0, 'size must be positive');

  /// Creates the button with its timing driven by [random].
  @visibleForTesting
  const VoqalPeekButton.withRandom({
    super.key,
    required this.onPressed,
    this.size = defaultSize,
    this.semanticLabel,
    required Random random,
  }) : _random = random,
       assert(size > 0, 'size must be positive');

  /// The default diameter, the size of a standard floating action button.
  static const double defaultSize = 56;

  /// Called once for each tap, straight away.
  final VoidCallback onPressed;

  /// The circle's diameter. Below 48 the circle shrinks but the tap area
  /// stays 48 x 48.
  final double size;

  /// What a screen reader calls the button, in the user's language. Defaults
  /// to "Assistant".
  final String? semanticLabel;

  final Random? _random;

  @override
  State<VoqalPeekButton> createState() => _VoqalPeekButtonState();
}

class _VoqalPeekButtonState extends State<VoqalPeekButton>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const double _minTapExtent = 48;
  static const String _defaultLabel = 'Assistant';

  final ValueNotifier<PeekPose> _pose = ValueNotifier<PeekPose>(PeekPose.rest);
  late final PeekPainter _painter = PeekPainter(_pose);
  late final AnimationController _controller = AnimationController(vsync: this);
  late final PeekSchedule _schedule = PeekSchedule(widget._random ?? Random());

  /// Waits between moments, so no ticker runs while the button is still.
  Timer? _pause;
  PeekMove _move = PeekMove.settle();
  PeekPose _moveStart = PeekPose.rest;
  bool _isHeld = false;
  bool _isAnimating = false;

  @override
  void initState() {
    super.initState();
    _controller
      ..addListener(_updatePose)
      ..addStatusListener(_onMoveStatusChanged);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimating();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _syncAnimating();

  /// iOS reports Reduce Motion here and not through [MediaQuery].
  @override
  void didChangeAccessibilityFeatures() => _syncAnimating();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pause?.cancel();
    _controller.dispose();
    _pose.dispose();
    super.dispose();
  }

  void _syncAnimating() {
    final bool shouldAnimate =
        // `valuesOf` replaces `of` but is missing on the oldest supported Flutter.
        // ignore: deprecated_member_use
        TickerMode.of(context) && _isAppVisible && !_isMotionReduced;
    if (shouldAnimate == _isAnimating) return;
    _isAnimating = shouldAnimate;
    shouldAnimate ? _waitToGreet() : _freeze();
  }

  /// An inactive app is still on screen, for example while the assistant opens
  /// over it, so only a hidden one counts as out of sight.
  bool get _isAppVisible => switch (WidgetsBinding.instance.lifecycleState) {
    null || AppLifecycleState.resumed || AppLifecycleState.inactive => true,
    _ => false,
  };

  bool get _isMotionReduced =>
      (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
      WidgetsBinding
          .instance
          .platformDispatcher
          .accessibilityFeatures
          .reduceMotion;

  void _freeze() {
    _pause?.cancel();
    _controller.stop();
    _pose.value = PeekPose.rest;
  }

  void _waitToGreet() {
    _pause?.cancel();
    _pause = Timer(PeekSchedule.greetingDelay, () => _play(PeekMove.greet()));
  }

  void _waitForNextMove() {
    _pause?.cancel();
    _pause = Timer(_schedule.nextDelay(), () => _play(_schedule.nextMove()));
  }

  void _play(PeekMove move) {
    if (!_isAnimating) return;
    _pause?.cancel();
    _move = move;
    _moveStart = _pose.value;
    _controller
      ..duration = move.duration
      ..forward(from: 0);
  }

  void _updatePose() => _pose.value = _move.poseAt(
    _moveStart,
    _move.duration * _controller.value,
  );

  void _onMoveStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_isHeld) _waitForNextMove();
  }

  void _press() {
    _isHeld = true;
    _play(PeekMove.duck());
  }

  /// The finger lifted or moved away. A tap is reported straight after, and
  /// then opens from the same pose, so this settling is never seen.
  void _release() {
    if (!_isHeld) return;
    _isHeld = false;
    _play(PeekMove.settle());
  }

  void _onTap() {
    _play(PeekMove.opening(isAlreadyDucked: _pose.value == PeekPose.ducked));
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: widget.semanticLabel ?? _defaultLabel,
    // A gesture detector can hold back a tap down for 100 ms, so the duck
    // listens to the pointer itself.
    child: Listener(
      onPointerDown: (_) => _press(),
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapCancel: _release,
        onTap: _onTap,
        child: SizedBox.square(
          dimension: max(widget.size, _minTapExtent),
          child: Center(child: _buildIcon()),
        ),
      ),
    ),
  );

  Widget _buildIcon() => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: const Color(0x33000000),
          blurRadius: widget.size * 0.2,
          offset: Offset(0, widget.size * 0.07),
        ),
      ],
    ),
    child: RepaintBoundary(
      child: CustomPaint(size: Size.square(widget.size), painter: _painter),
    ),
  );
}
