import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:voqal_flutter/src/peek/peek_move.dart';
import 'package:voqal_flutter/src/peek/peek_pose.dart';
import 'package:voqal_flutter/src/peek/peek_schedule.dart';

void main() {
  const int sampleCount = 500;

  test('nextDelay stays between the shortest and longest pause', () {
    final PeekSchedule schedule = PeekSchedule(Random(1));
    final Iterable<Duration> delays = Iterable<Duration>.generate(
      sampleCount,
      (_) => schedule.nextDelay(),
    );
    expect(
      delays.every(
        (Duration delay) =>
            delay >= PeekSchedule.shortestPause &&
            delay < PeekSchedule.longestPause,
      ),
      isTrue,
    );
  });

  test('nextDelay is irregular', () {
    final PeekSchedule schedule = PeekSchedule(Random(1));
    final Set<Duration> delays = <Duration>{
      for (int i = 0; i < sampleCount; i++) schedule.nextDelay(),
    };
    expect(delays.length, greaterThan(sampleCount ~/ 2));
  });

  test('nextMove never plays two larger moves in a row', () {
    final PeekSchedule schedule = PeekSchedule(Random(7));
    final List<bool> isBlink = <bool>[
      for (int i = 0; i < sampleCount; i++)
        schedule.nextMove().kind == PeekMoveKind.blink,
    ];
    final bool hasBusyPair = <int>[
      for (int i = 1; i < sampleCount; i++) i,
    ].any((int i) => !isBlink[i] && !isBlink[i - 1]);
    expect(hasBusyPair, isFalse);
  });

  test('nextMove eventually plays every idle kind', () {
    final PeekSchedule schedule = PeekSchedule(Random(7));
    final Set<PeekMoveKind> kinds = <PeekMoveKind>{
      for (int i = 0; i < sampleCount; i++) schedule.nextMove().kind,
    };
    expect(kinds, <PeekMoveKind>{
      PeekMoveKind.blink,
      PeekMoveKind.glance,
      PeekMoveKind.rise,
    });
  });

  test('the same seed gives the same sequence', () {
    List<Duration> sequence() {
      final PeekSchedule schedule = PeekSchedule(Random(42));
      return <Duration>[
        for (int i = 0; i < 20; i++) ...<Duration>[
          schedule.nextDelay(),
          schedule.nextMove().duration,
        ],
      ];
    }

    expect(sequence(), sequence());
  });

  test('every idle move ends back at rest', () {
    final PeekSchedule schedule = PeekSchedule(Random(3));
    for (int i = 0; i < sampleCount; i++) {
      final PeekMove move = schedule.nextMove();
      expect(move.poseAt(PeekPose.rest, move.duration), PeekPose.rest);
    }
  });

  test(
    'poseAt starts from the given pose, so an interrupted move never jumps',
    () {
      const PeekPose start = PeekPose(lift: 4, gaze: Offset(3, 0));
      expect(PeekMove.opening().poseAt(start, Duration.zero), start);
    },
  );

  test('a blink closes the eyes', () {
    final PeekMove blink = PeekMove.blink();
    final Iterable<double> openness = <double>[
      for (int ms = 0; ms <= blink.duration.inMilliseconds; ms += 5)
        blink.poseAt(PeekPose.rest, Duration(milliseconds: ms)).eyeOpenness,
    ];
    expect(openness.reduce(min), lessThan(0.1));
  });

  test('opening ducks first, then rises with wide eyes', () {
    final PeekMove opening = PeekMove.opening();
    final List<PeekPose> poses = <PeekPose>[
      for (int ms = 0; ms <= opening.duration.inMilliseconds; ms += 5)
        opening.poseAt(PeekPose.rest, Duration(milliseconds: ms)),
    ];
    final int duck = poses.indexWhere((PeekPose pose) => pose.lift < -4);
    final int wide = poses.indexWhere(
      (PeekPose pose) => pose.lift > 8 && pose.eyeWidening > 0.9,
    );
    expect(duck >= 0 && duck < wide, isTrue);
  });
}
