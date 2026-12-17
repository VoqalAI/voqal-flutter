import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voqal_flutter/src/peek/peek_move.dart';
import 'package:voqal_flutter/src/peek/peek_painter.dart';
import 'package:voqal_flutter/src/peek/peek_pose.dart';
import 'package:voqal_flutter/voqal_flutter.dart';

import 'peek_test_app.dart';
import 'scripted_random.dart';

const Key _frame = Key('frame');

void main() {
  const Map<String, PeekPose> keyPoses = <String, PeekPose>{
    'rest': PeekPose.rest,
    'eyes_closed': PeekPose.eyesClosed,
    'glance': PeekPose(gaze: Offset(6, -7)),
    'risen': PeekPose.risen,
    'curious': PeekPose.curious,
    'stretched': PeekPose(lift: 8.5, stretch: 0.05, eyeWidening: 0.7),
    'hidden': PeekPose.hidden,
    'leaping': PeekPose(
      lift: 12.5,
      lean: 2,
      stretch: 0.05,
      eyeWidening: 1,
      scale: 1.14,
      jump: 14,
    ),
    'landing': PeekPose(lift: -4, stretch: -0.1, scale: 0.96, jump: -2),
    'ducked': PeekPose.ducked,
    'wide': PeekPose.wide,
  };

  for (final MapEntry<String, PeekPose> entry in keyPoses.entries) {
    testWidgets('draws ${entry.key}', (WidgetTester tester) async {
      final ValueNotifier<PeekPose> pose = ValueNotifier<PeekPose>(entry.value);
      addTearDown(pose.dispose);
      await tester.pumpWidget(
        Center(
          child: RepaintBoundary(
            key: _frame,
            child: CustomPaint(
              size: const Size.square(200),
              painter: PeekPainter(pose),
            ),
          ),
        ),
      );
      await expectLater(
        find.byKey(_frame),
        matchesGoldenFile('goldens/${entry.key}.png'),
      );
    });
  }

  for (final TextDirection direction in TextDirection.values) {
    testWidgets('looks the same in ${direction.name}', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: direction,
          child: Center(
            child: RepaintBoundary(
              key: _frame,
              child: ColoredBox(
                color: const Color(0xFFFFFFFF),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: VoqalPeekButton.withRandom(
                    onPressed: () {},
                    random: ScriptedRandom(<int>[]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await pumpFrames(tester, PeekMove.entrance().duration + oneFrame * 3);
      await expectLater(
        find.byKey(_frame),
        matchesGoldenFile('goldens/button.png'),
      );
    });
  }
}
