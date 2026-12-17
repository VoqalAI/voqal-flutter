import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voqal_flutter/src/peek/peek_painter.dart';
import 'package:voqal_flutter/src/peek/peek_pose.dart';
import 'package:voqal_flutter/src/peek/peek_schedule.dart';
import 'package:voqal_flutter/voqal_flutter.dart';

import 'scripted_random.dart';

/// One frame at 60 Hz.
const Duration oneFrame = Duration(milliseconds: 16);

/// The button with the shortest pauses, in an app-like frame.
Widget peekApp({
  VoidCallback? onPressed,
  double size = VoqalPeekButton.defaultSize,
  String? semanticLabel,
  bool isTicking = true,
  bool disableAnimations = false,
  DateTime Function() now = DateTime.now,
}) => MediaQuery(
  data: MediaQueryData(disableAnimations: disableAnimations),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: TickerMode(
      enabled: isTicking,
      child: Center(
        child: VoqalPeekButton.withRandom(
          onPressed: onPressed ?? () {},
          size: size,
          semanticLabel: semanticLabel,
          random: ScriptedRandom(<int>[]),
          now: now,
        ),
      ),
    ),
  ),
);

/// The pose on screen now.
PeekPose poseOf(WidgetTester tester) {
  final Finder paint = find.descendant(
    of: find.byType(VoqalPeekButton),
    matching: find.byType(CustomPaint),
  );
  return (tester.widget<CustomPaint>(paint).painter! as PeekPainter).pose.value;
}

/// Runs [time] as a phone would, frame by frame.
Future<void> pumpFrames(WidgetTester tester, Duration time) async {
  for (Duration shown = Duration.zero; shown < time; shown += oneFrame) {
    await tester.pump(oneFrame);
  }
}

/// Long enough for the next idle move to have started, were one allowed.
Future<void> pumpPastNextMove(WidgetTester tester) async {
  await tester.pump(PeekSchedule.longestPause);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 40));
}

/// Moves the app through [states].
void setLifecycle(WidgetTester tester, List<AppLifecycleState> states) =>
    states.forEach(tester.binding.handleAppLifecycleStateChanged);
