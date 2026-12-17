import 'dart:math';

import 'package:flutter/widgets.dart';

import 'peek/peek_painter.dart';
import 'peek/peek_player.dart';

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
/// It makes its entrance the first time it can be seen, and again when the app
/// returns after a minute or more in the background; returning from another
/// page or from the assistant gets a smaller hello.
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
       _now = DateTime.now,
       assert(size > 0, 'size must be positive');

  /// Creates the button with its timing driven by [random] and [now].
  @visibleForTesting
  const VoqalPeekButton.withRandom({
    super.key,
    required this.onPressed,
    this.size = defaultSize,
    this.semanticLabel,
    required Random random,
    DateTime Function() now = DateTime.now,
  }) : _random = random,
       _now = now,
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
  final DateTime Function() _now;

  @override
  State<VoqalPeekButton> createState() => _VoqalPeekButtonState();
}

class _VoqalPeekButtonState extends State<VoqalPeekButton>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const double _minTapExtent = 48;
  static const String _defaultLabel = 'Assistant';

  late final PeekPlayer _player;
  late final PeekPainter _painter;

  @override
  void initState() {
    super.initState();
    _player = PeekPlayer(
      vsync: this,
      random: widget._random ?? Random(),
      now: widget._now,
      measureScale: _measureScale,
    );
    _painter = PeekPainter(_player.pose);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _player.setStage(_findStage());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isInBackground(state) ? _player.leaveApp() : _player.returnToApp();
    _player.setStage(_findStage());
  }

  /// iOS reports Reduce Motion here and not through [MediaQuery].
  @override
  void didChangeAccessibilityFeatures() => _player.setStage(_findStage());

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _player.dispose();
    super.dispose();
  }

  /// How large the button is drawn, whatever its ancestors are doing to it.
  double _measureScale() {
    final RenderObject? button = context.findRenderObject();
    if (button is! RenderBox || !button.attached || !button.hasSize) return 1;
    final Offset start = button.localToGlobal(Offset.zero);
    final Offset end = button.localToGlobal(button.size.topRight(Offset.zero));
    return (end - start).distance / button.size.width;
  }

  PeekStage _findStage() {
    if (_isMotionReduced) return PeekStage.still;
    final AppLifecycleState? state = WidgetsBinding.instance.lifecycleState;
    // `valuesOf` replaces `of` but is missing on the oldest supported Flutter.
    // ignore: deprecated_member_use
    if (!TickerMode.of(context) || _isInBackground(state)) {
      return PeekStage.away;
    }
    return state == AppLifecycleState.inactive
        ? PeekStage.waiting
        : PeekStage.onScreen;
  }

  static bool _isInBackground(AppLifecycleState? state) => switch (state) {
    null || AppLifecycleState.resumed || AppLifecycleState.inactive => false,
    _ => true,
  };

  bool get _isMotionReduced =>
      (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
      WidgetsBinding
          .instance
          .platformDispatcher
          .accessibilityFeatures
          .reduceMotion;

  void _onTap() {
    _player.open();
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
      onPointerDown: (_) => _player.press(),
      onPointerUp: (_) => _player.release(),
      onPointerCancel: (_) => _player.release(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapCancel: _player.release,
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
