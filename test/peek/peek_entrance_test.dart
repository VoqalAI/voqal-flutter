import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voqal_flutter/src/peek/peek_move.dart';
import 'package:voqal_flutter/src/peek/peek_player.dart';
import 'package:voqal_flutter/src/peek/peek_pose.dart';

import 'peek_test_app.dart';

const List<AppLifecycleState> _toBackground = <AppLifecycleState>[
  AppLifecycleState.inactive,
  AppLifecycleState.hidden,
  AppLifecycleState.paused,
];
const List<AppLifecycleState> _toForeground = <AppLifecycleState>[
  AppLifecycleState.hidden,
  AppLifecycleState.inactive,
  AppLifecycleState.resumed,
];

/// Higher than any other move: only the entrance and a press get here.
final Matcher _isShootingUp = greaterThan(PeekPose.risen.lift + 3);

void main() {
  DateTime clock = DateTime(2026);
  DateTime now() => clock;

  setUp(() => clock = DateTime(2026));

  Future<void> finishEntrance(WidgetTester tester) =>
      pumpFrames(tester, PeekMove.entrance().duration + oneFrame * 3);

  /// Sends the app to the background for [time] and brings it back.
  Future<void> leaveApp(WidgetTester tester, Duration time) async {
    setLifecycle(tester, _toBackground);
    clock = clock.add(time);
    setLifecycle(tester, _toForeground);
  }

  group('the entrance', () {
    test('takes between 1.2 and 1.8 seconds', () {
      expect(
        PeekMove.entrance().duration.inMilliseconds,
        inInclusiveRange(1200, 1800),
      );
    });

    test('is well above the racket within a third of a second', () {
      expect(
        PeekMove.entrance()
            .poseAt(PeekPose.hidden, const Duration(milliseconds: 300))
            .lift,
        _isShootingUp,
      );
    });

    test('ends at rest', () {
      final PeekMove entrance = PeekMove.entrance();
      expect(
        entrance.poseAt(PeekPose.hidden, entrance.duration),
        PeekPose.rest,
      );
    });

    testWidgets('paints the ball out of sight on the very first frame', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(peekApp());
      expect(poseOf(tester), PeekPose.hidden);
    });

    testWidgets('already moves on the first frame after mounting', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(peekApp());
      await tester.pump(oneFrame);
      expect(poseOf(tester), isNot(PeekPose.hidden));
    });

    testWidgets('is not skipped by a slow frame at launch', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(peekApp());
      await tester.pump(const Duration(seconds: 2));
      await pumpFrames(tester, const Duration(milliseconds: 260));
      expect(poseOf(tester).lift, _isShootingUp);
    });

    testWidgets('is followed by the normal rhythm', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(peekApp());
      await finishEntrance(tester);
      expect(
        (poseOf(tester), tester.binding.transientCallbackCount),
        (PeekPose.rest, 0),
      );
      await pumpPastNextMove(tester);
      expect(poseOf(tester), isNot(PeekPose.rest));
    });

    testWidgets('does not change the layout', (WidgetTester tester) async {
      await tester.pumpWidget(peekApp());
      final Rect atStart = tester.getRect(find.byType(CustomPaint).last);
      await pumpFrames(tester, const Duration(milliseconds: 260));
      expect(tester.getRect(find.byType(CustomPaint).last), atStart);
    });
  });

  group('the entrance waits until it can be seen', () {
    testWidgets('behind a splash screen', (WidgetTester tester) async {
      RendererBinding.instance.deferFirstFrame();
      await tester.pumpWidget(peekApp());
      await pumpFrames(tester, const Duration(seconds: 3));
      expect(poseOf(tester), PeekPose.hidden);
      RendererBinding.instance.allowFirstFrame();
      await pumpFrames(tester, const Duration(milliseconds: 300));
      expect(poseOf(tester).lift, _isShootingUp);
    });

    testWidgets('while the app is inactive', (WidgetTester tester) async {
      setLifecycle(tester, <AppLifecycleState>[AppLifecycleState.inactive]);
      await tester.pumpWidget(peekApp());
      await pumpFrames(tester, const Duration(seconds: 3));
      expect(poseOf(tester), PeekPose.hidden);
      setLifecycle(tester, <AppLifecycleState>[AppLifecycleState.resumed]);
      await pumpFrames(tester, const Duration(milliseconds: 300));
      expect(poseOf(tester).lift, _isShootingUp);
    });

    testWidgets('under TickerMode false', (WidgetTester tester) async {
      await tester.pumpWidget(peekApp(isTicking: false));
      await pumpFrames(tester, const Duration(seconds: 3));
      expect(poseOf(tester), PeekPose.hidden);
      await tester.pumpWidget(peekApp());
      await pumpFrames(tester, const Duration(milliseconds: 300));
      expect(poseOf(tester).lift, _isShootingUp);
    });

    testWidgets('and starts over when it was cut short', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(peekApp());
      await pumpFrames(tester, const Duration(milliseconds: 100));
      await tester.pumpWidget(peekApp(isTicking: false));
      expect(poseOf(tester), PeekPose.hidden);
      await tester.pumpWidget(peekApp());
      await pumpFrames(tester, const Duration(milliseconds: 300));
      expect(poseOf(tester).lift, _isShootingUp);
    });

    testWidgets('but carries on when the app turns inactive halfway', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(peekApp());
      await pumpFrames(tester, const Duration(milliseconds: 100));
      setLifecycle(tester, <AppLifecycleState>[AppLifecycleState.inactive]);
      addTearDown(
        () => setLifecycle(tester, <AppLifecycleState>[
          AppLifecycleState.resumed,
        ]),
      );
      await pumpFrames(tester, const Duration(milliseconds: 200));
      expect(poseOf(tester).lift, _isShootingUp);
    });
  });

  group('a tap', () {
    testWidgets('works on the first frame', (WidgetTester tester) async {
      int pressCount = 0;
      await tester.pumpWidget(peekApp(onPressed: () => pressCount++));
      await tester.tap(find.byType(CustomPaint).last);
      expect(pressCount, 1);
    });

    testWidgets('works while the entrance is held back', (
      WidgetTester tester,
    ) async {
      int pressCount = 0;
      await tester.pumpWidget(
        peekApp(isTicking: false, onPressed: () => pressCount++),
      );
      await tester.tap(find.byType(CustomPaint).last);
      expect(pressCount, 1);
    });

    testWidgets('in the middle of the entrance calls onPressed and pops up', (
      WidgetTester tester,
    ) async {
      int pressCount = 0;
      await tester.pumpWidget(peekApp(onPressed: () => pressCount++));
      await pumpFrames(tester, const Duration(milliseconds: 500));
      await tester.tap(find.byType(CustomPaint).last);
      await pumpFrames(tester, const Duration(milliseconds: 320));
      expect((pressCount, poseOf(tester)), (1, PeekPose.wide));
    });

    testWidgets('in the middle of the entrance ends it for good', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(peekApp());
      await pumpFrames(tester, const Duration(milliseconds: 500));
      await tester.tap(find.byType(CustomPaint).last);
      await tester.pumpWidget(peekApp(isTicking: false));
      expect(poseOf(tester), PeekPose.rest);
    });
  });

  group('coming back', () {
    testWidgets('after a while in the background plays the entrance', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(peekApp(now: now));
      await finishEntrance(tester);
      await leaveApp(tester, PeekPlayer.longAbsence);
      await pumpFrames(tester, const Duration(milliseconds: 300));
      expect(poseOf(tester).lift, _isShootingUp);
    });

    testWidgets('after a moment in the background plays the small greeting', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(peekApp(now: now));
      await finishEntrance(tester);
      await leaveApp(tester, PeekPlayer.longAbsence - oneFrame);
      await pumpFrames(tester, const Duration(milliseconds: 300));
      expect(
        poseOf(tester).lift,
        inInclusiveRange(PeekPose.risen.lift - 1, PeekPose.risen.lift + 1),
      );
    });

    testWidgets('from the assistant plays the small greeting, however long', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(peekApp(now: now));
      await finishEntrance(tester);
      await tester.tap(find.byType(CustomPaint).last);
      clock = clock.add(const Duration(milliseconds: 600));
      await leaveApp(tester, PeekPlayer.longAbsence * 10);
      await pumpFrames(tester, const Duration(milliseconds: 300));
      expect(poseOf(tester).lift, lessThan(PeekPose.risen.lift + 1));
    });

    testWidgets('from another page plays the small greeting', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(peekApp(now: now));
      await finishEntrance(tester);
      await tester.pumpWidget(peekApp(now: now, isTicking: false));
      clock = clock.add(PeekPlayer.longAbsence * 10);
      await tester.pumpWidget(peekApp(now: now));
      await pumpFrames(tester, const Duration(milliseconds: 300));
      expect(
        poseOf(tester).lift,
        inInclusiveRange(PeekPose.risen.lift - 1, PeekPose.risen.lift + 1),
      );
    });
  });

  group('reduced motion', () {
    testWidgets('shows the still icon from the first frame', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(peekApp(disableAnimations: true));
      expect(poseOf(tester), PeekPose.rest);
    });

    testWidgets('keeps it still after a long absence', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(peekApp(disableAnimations: true, now: now));
      await leaveApp(tester, PeekPlayer.longAbsence);
      await pumpFrames(tester, const Duration(seconds: 2));
      expect(poseOf(tester), PeekPose.rest);
    });
  });
}
