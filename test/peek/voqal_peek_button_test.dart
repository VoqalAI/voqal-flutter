import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voqal_flutter/src/peek/peek_painter.dart';
import 'package:voqal_flutter/src/peek/peek_pose.dart';
import 'package:voqal_flutter/src/peek/peek_schedule.dart';
import 'package:voqal_flutter/voqal_flutter.dart';

import 'scripted_random.dart';

/// Far enough into the greeting for the ball to be well above the racket.
const Duration _midGreeting = Duration(milliseconds: 200);

/// The button with the shortest pauses, in an app-like frame.
Widget _host({
  VoidCallback? onPressed,
  double size = VoqalPeekButton.defaultSize,
  String? semanticLabel,
  bool isTicking = true,
  bool disableAnimations = false,
  TextDirection textDirection = TextDirection.ltr,
}) => MediaQuery(
  data: MediaQueryData(disableAnimations: disableAnimations),
  child: Directionality(
    textDirection: textDirection,
    child: TickerMode(
      enabled: isTicking,
      child: Center(
        child: VoqalPeekButton.withRandom(
          onPressed: onPressed ?? () {},
          size: size,
          semanticLabel: semanticLabel,
          random: ScriptedRandom(<int>[]),
        ),
      ),
    ),
  ),
);

PeekPose _pose(WidgetTester tester) {
  final Finder paint = find.descendant(
    of: find.byType(VoqalPeekButton),
    matching: find.byType(CustomPaint),
  );
  return (tester.widget<CustomPaint>(paint).painter! as PeekPainter).pose.value;
}

Future<void> _pumpIntoGreeting(WidgetTester tester) async {
  await tester.pump(PeekSchedule.greetingDelay);
  await tester.pump();
  await tester.pump(_midGreeting);
}

/// Long enough for the next idle move to have started, were one allowed.
Future<void> _pumpPastNextMove(WidgetTester tester) async {
  await tester.pump(PeekSchedule.longestPause);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 40));
}

void _setLifecycle(WidgetTester tester, List<AppLifecycleState> states) =>
    states.forEach(tester.binding.handleAppLifecycleStateChanged);

class _CallbackPainter extends CustomPainter {
  _CallbackPainter(this.onPaint);

  final VoidCallback onPaint;

  @override
  void paint(Canvas canvas, Size size) => onPaint();

  @override
  bool shouldRepaint(_CallbackPainter oldDelegate) => false;
}

void main() {
  group('tap', () {
    testWidgets('calls onPressed once', (WidgetTester tester) async {
      int pressCount = 0;
      await tester.pumpWidget(_host(onPressed: () => pressCount++));
      await tester.tap(find.byType(VoqalPeekButton));
      await tester.pumpAndSettle();
      expect(pressCount, 1);
    });

    testWidgets('calls onPressed at once, without waiting for the animation', (
      WidgetTester tester,
    ) async {
      int pressCount = 0;
      await tester.pumpWidget(_host(onPressed: () => pressCount++));
      await tester.tap(find.byType(VoqalPeekButton));
      expect(pressCount, 1);
    });

    testWidgets('ducks and stays down while held', (WidgetTester tester) async {
      await tester.pumpWidget(_host());
      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(find.byType(VoqalPeekButton)),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
      await _pumpPastNextMove(tester);
      expect(_pose(tester), PeekPose.ducked);
      await gesture.up();
    });

    testWidgets('ducks at once inside a scrolling page', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ListView(
            children: <Widget>[_host(), const SizedBox(height: 2000)],
          ),
        ),
      );
      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(find.byType(VoqalPeekButton)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(_pose(tester), PeekPose.ducked);
      await gesture.up();
    });

    testWidgets('dragging away cancels the press and settles back', (
      WidgetTester tester,
    ) async {
      int pressCount = 0;
      await tester.pumpWidget(_host(onPressed: () => pressCount++));
      final TestGesture gesture = await tester.startGesture(
        tester.getCenter(find.byType(VoqalPeekButton)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.moveBy(const Offset(0, 200));
      await gesture.up();
      await tester.pumpAndSettle();
      expect((pressCount, _pose(tester)), (0, PeekPose.rest));
    });

    testWidgets('small sizes keep a 48 tap area', (WidgetTester tester) async {
      int pressCount = 0;
      await tester.pumpWidget(_host(size: 24, onPressed: () => pressCount++));
      final Offset centre = tester.getCenter(find.byType(VoqalPeekButton));
      await tester.tapAt(centre + const Offset(22, 22));
      expect(
        (tester.getSize(find.byType(VoqalPeekButton)), pressCount),
        (const Size(48, 48), 1),
      );
    });
  });

  group('idle', () {
    testWidgets('greets within half a second of appearing', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_host());
      await tester.pump(PeekSchedule.greetingDelay);
      await tester.pump();
      await tester.pump(
        const Duration(milliseconds: 490) - PeekSchedule.greetingDelay,
      );
      expect(_pose(tester), isNot(PeekPose.rest));
    });

    testWidgets('runs no ticker between moments', (WidgetTester tester) async {
      await tester.pumpWidget(_host());
      await tester.pump(PeekSchedule.greetingDelay);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        (_pose(tester), tester.binding.transientCallbackCount),
        (PeekPose.rest, 0),
      );
    });

    testWidgets('keeps going after the greeting', (WidgetTester tester) async {
      await tester.pumpWidget(_host());
      await tester.pump(PeekSchedule.greetingDelay);
      await tester.pumpAndSettle();
      await _pumpPastNextMove(tester);
      expect(_pose(tester), isNot(PeekPose.rest));
    });

    testWidgets('does not repaint its neighbours', (WidgetTester tester) async {
      int neighbourPaintCount = 0;
      await tester.pumpWidget(
        CustomPaint(
          painter: _CallbackPainter(() => neighbourPaintCount++),
          child: _host(),
        ),
      );
      await _pumpIntoGreeting(tester);
      await tester.pumpAndSettle();
      expect(neighbourPaintCount, 1);
    });
  });

  group('stays still', () {
    testWidgets('when MediaQuery disables animations', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_host(disableAnimations: true));
      await _pumpIntoGreeting(tester);
      expect(
        (_pose(tester), tester.binding.transientCallbackCount),
        (PeekPose.rest, 0),
      );
    });

    testWidgets('when iOS Reduce Motion is on', (WidgetTester tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(_host());
      await _pumpIntoGreeting(tester);
      expect(_pose(tester), PeekPose.rest);
    });

    testWidgets('when Reduce Motion is switched on mid-move', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_host());
      await _pumpIntoGreeting(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pump();
      expect(_pose(tester), PeekPose.rest);
    });

    testWidgets('but still calls onPressed, with reduced motion', (
      WidgetTester tester,
    ) async {
      int pressCount = 0;
      await tester.pumpWidget(
        _host(disableAnimations: true, onPressed: () => pressCount++),
      );
      await tester.tap(find.byType(VoqalPeekButton));
      await tester.pump(const Duration(milliseconds: 100));
      expect((pressCount, _pose(tester)), (1, PeekPose.rest));
    });

    testWidgets('when TickerMode is off', (WidgetTester tester) async {
      await tester.pumpWidget(_host(isTicking: false));
      await _pumpIntoGreeting(tester);
      expect(
        (_pose(tester), tester.binding.transientCallbackCount),
        (PeekPose.rest, 0),
      );
    });

    testWidgets('when TickerMode turns off mid-move', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_host());
      await _pumpIntoGreeting(tester);
      await tester.pumpWidget(_host(isTicking: false));
      expect(
        (_pose(tester), tester.binding.transientCallbackCount),
        (PeekPose.rest, 0),
      );
    });

    testWidgets('until TickerMode turns back on', (WidgetTester tester) async {
      await tester.pumpWidget(_host(isTicking: false));
      await tester.pumpWidget(_host());
      await _pumpIntoGreeting(tester);
      expect(_pose(tester).lift, greaterThan(4));
    });

    testWidgets('while the app is in the background', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_host());
      await _pumpIntoGreeting(tester);
      _setLifecycle(tester, <AppLifecycleState>[
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
      ]);
      addTearDown(
        () => _setLifecycle(tester, <AppLifecycleState>[
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]),
      );
      expect(
        (_pose(tester), tester.binding.transientCallbackCount),
        (PeekPose.rest, 0),
      );
    });

    testWidgets('until the app returns to the foreground', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_host());
      _setLifecycle(tester, <AppLifecycleState>[
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await _pumpIntoGreeting(tester);
      expect(_pose(tester).lift, greaterThan(4));
    });
  });

  testWidgets('removing it mid-move leaves no ticker behind', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_host());
    await _pumpIntoGreeting(tester);
    await tester.pumpWidget(const SizedBox());
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('removing the button from onPressed is safe', (
    WidgetTester tester,
  ) async {
    final ValueNotifier<bool> isShown = ValueNotifier<bool>(true);
    addTearDown(isShown.dispose);
    await tester.pumpWidget(
      ValueListenableBuilder<bool>(
        valueListenable: isShown,
        builder: (_, bool shown, _) => shown
            ? _host(onPressed: () => isShown.value = false)
            : const SizedBox(),
      ),
    );
    await tester.tap(find.byType(VoqalPeekButton));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  group('semantics', () {
    testWidgets('is a labelled, tappable button', (WidgetTester tester) async {
      await tester.pumpWidget(_host(semanticLabel: 'Ask for a court'));
      expect(
        tester.getSemantics(find.byType(VoqalPeekButton)),
        matchesSemantics(
          label: 'Ask for a court',
          isButton: true,
          hasTapAction: true,
        ),
      );
    });

    testWidgets('has a default label', (WidgetTester tester) async {
      await tester.pumpWidget(_host());
      expect(find.bySemanticsLabel('Assistant'), findsOneWidget);
    });

    testWidgets('a screen reader can press it', (WidgetTester tester) async {
      int pressCount = 0;
      await tester.pumpWidget(_host(onPressed: () => pressCount++));
      tester.semantics.tap(find.semantics.byLabel('Assistant'));
      await tester.pumpAndSettle();
      expect(pressCount, 1);
    });
  });

  testWidgets('works as a floating action button in a plain app', (
    WidgetTester tester,
  ) async {
    int pressCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          floatingActionButton: VoqalPeekButton(onPressed: () => pressCount++),
        ),
      ),
    );
    await tester.tap(find.byType(VoqalPeekButton));
    await tester.pumpAndSettle();
    expect(pressCount, 1);
  });
}
