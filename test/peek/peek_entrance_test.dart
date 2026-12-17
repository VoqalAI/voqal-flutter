import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voqal_flutter/src/peek/peek_move.dart';
import 'package:voqal_flutter/src/peek/peek_player.dart';
import 'package:voqal_flutter/src/peek/peek_pose.dart';

import 'package:voqal_flutter/voqal_flutter.dart';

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
    final PeekMove entrance = PeekMove.entrance();
    final List<PeekPose> poses = <PeekPose>[
      for (int ms = 0; ms <= entrance.duration.inMilliseconds; ms += 5)
        entrance.poseAt(PeekPose.hidden, Duration(milliseconds: ms)),
    ];

    test('takes 3 to 4 seconds', () {
      expect(entrance.duration.inMilliseconds, inInclusiveRange(3000, 4000));
    });

    test('leaps clear of the usual height within 300 ms', () {
      final PeekPose top = entrance.poseAt(
        PeekPose.hidden,
        const Duration(milliseconds: 300),
      );
      expect(top.lift > PeekPose.wide.lift && top.jump > 12, isTrue);
    });

    test('jumps three times, each lower than the one before', () {
      final List<double> peaks = <double>[
        for (int i = 1; i < poses.length - 1; i++)
          if (poses[i].jump > 2 &&
              poses[i].jump > poses[i - 1].jump &&
              poses[i].jump >= poses[i + 1].jump)
            poses[i].jump,
      ];
      expect(
        peaks.length == 3 && peaks[0] > peaks[1] && peaks[1] > peaks[2],
        isTrue,
        reason: '$peaks',
      );
    });

    test('is never still for more than 200 ms', () {
      int longestMs = 0;
      int stillMs = 0;
      for (int i = 1; i < poses.length; i++) {
        stillMs = poses[i] == poses[i - 1] ? stillMs + 5 : 0;
        longestMs = max(longestMs, stillMs);
      }
      expect(longestMs, lessThanOrEqualTo(200));
    });

    test('never pushes the ball into the rim, where it would be cut off', () {
      const Offset centre = Offset(50, 50);
      double reach(PeekPose pose) =>
          (Offset(45 + pose.lean, 48 - pose.lift) - centre).distance +
          30 * (1 + pose.stretch.abs());
      final Iterable<PeekPose> inView = poses.where(
        (PeekPose pose) => pose.lift > 0,
      );
      expect(inView.map(reach).reduce(max), lessThan(48.5));
    });

    test('ends at rest', () {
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

  group('after a splash the app draws itself', () {
    const Duration splashTime = Duration(seconds: 3);
    final Widget button = VoqalPeekButton(onPressed: () {});

    /// How wide the button is on screen, as a share of its full size.
    double drawnScale(WidgetTester tester) {
      final RenderBox box = tester.renderObject(find.byType(VoqalPeekButton));
      final Offset left = box.localToGlobal(Offset.zero);
      final Offset right = box.localToGlobal(box.size.topRight(Offset.zero));
      return (right - left).distance / box.size.width;
    }

    /// Runs frames until the ball is above its usual height.
    Future<Duration> waitForLeap(WidgetTester tester) async {
      Duration waited = Duration.zero;
      while (poseOf(tester).jump < 12 && waited < const Duration(seconds: 2)) {
        await tester.pump(oneFrame);
        waited += oneFrame;
      }
      return waited;
    }

    testWidgets('the opening starts with the home page that replaces it', (
      WidgetTester tester,
    ) async {
      final GlobalKey<NavigatorState> navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(navigatorKey: navigator, home: const Text('Splash')),
      );
      await pumpFrames(tester, splashTime);
      navigator.currentState!.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(floatingActionButton: button),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(poseOf(tester).jump, 0);
      await tester.pump(oneFrame);
      expect(poseOf(tester), isNot(PeekPose.hidden));
      expect(
        await waitForLeap(tester),
        lessThan(const Duration(milliseconds: 700)),
      );
    });

    Future<void> showButtonLate(WidgetTester tester) async {
      Widget home({required bool isReady}) => MaterialApp(
        home: Scaffold(floatingActionButton: isReady ? button : null),
      );
      await tester.pumpWidget(home(isReady: false));
      await pumpFrames(tester, splashTime);
      await tester.pumpWidget(home(isReady: true));
    }

    testWidgets('the opening starts with a button that is added late', (
      WidgetTester tester,
    ) async {
      await showButtonLate(tester);
      expect(poseOf(tester), PeekPose.hidden);
      await tester.pump(oneFrame);
      expect(poseOf(tester), isNot(PeekPose.hidden));
    });

    testWidgets('Scaffold grows a late button from nothing', (
      WidgetTester tester,
    ) async {
      await showButtonLate(tester);
      await tester.pump(oneFrame * 3);
      expect(drawnScale(tester), lessThan(0.5));
      await pumpFrames(tester, const Duration(milliseconds: 400));
    });

    testWidgets('a late button reaches full size before the ball shows', (
      WidgetTester tester,
    ) async {
      await showButtonLate(tester);
      while (poseOf(tester).lift <= PeekPose.hidden.lift) {
        await tester.pump(oneFrame);
      }
      expect(drawnScale(tester), moreOrLessEquals(1));
    });

    testWidgets('a late button leaps within half a second', (
      WidgetTester tester,
    ) async {
      await showButtonLate(tester);
      expect(
        await waitForLeap(tester),
        lessThan(const Duration(milliseconds: 500)),
      );
    });

    testWidgets('a button that never stops growing still leaps', (
      WidgetTester tester,
    ) async {
      double scale = 0.5;
      late StateSetter grow;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: StatefulBuilder(
            builder: (_, StateSetter setState) {
              grow = setState;
              return Center(
                child: Transform.scale(scale: scale, child: button),
              );
            },
          ),
        ),
      );
      for (int i = 0; i < 60 && poseOf(tester).jump < 12; i++) {
        grow(() => scale += 0.01);
        await tester.pump(oneFrame);
      }
      expect(poseOf(tester).jump, greaterThan(12));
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
