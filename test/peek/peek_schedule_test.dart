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

  List<PeekMoveKind> pickKinds(int seed) {
    final PeekSchedule schedule = PeekSchedule(Random(seed));
    return <PeekMoveKind>[
      for (int i = 0; i < sampleCount; i++) schedule.nextMove().kind,
    ];
  }

  test('nextMove never plays the same move twice in a row', () {
    final List<PeekMoveKind> kinds = pickKinds(7);
    expect(
      <int>[
        for (int i = 1; i < sampleCount; i++) i,
      ].any((int i) => kinds[i] == kinds[i - 1]),
      isFalse,
    );
  });

  test('nextMove keeps jumps apart, so it never looks like bouncing', () {
    final List<PeekMoveKind> kinds = pickKinds(7);
    final List<int> jumps = <int>[
      for (int i = 0; i < sampleCount; i++)
        if (kinds[i] == PeekMoveKind.hop || kinds[i] == PeekMoveKind.rise) i,
    ];
    final Iterable<int> gaps = <int>[
      for (int i = 1; i < jumps.length; i++) jumps[i] - jumps[i - 1],
    ];
    expect(gaps.reduce(min), greaterThan(PeekSchedule.movesBetweenJumps));
  });

  test('nextMove eventually plays every idle kind', () {
    expect(pickKinds(7).toSet(), <PeekMoveKind>{
      PeekMoveKind.blink,
      PeekMoveKind.doubleBlink,
      PeekMoveKind.glance,
      PeekMoveKind.lookAround,
      PeekMoveKind.lookUp,
      PeekMoveKind.tilt,
      PeekMoveKind.hop,
      PeekMoveKind.rise,
    });
  });

  test('a blink takes 120 to 160 ms', () {
    expect(
      PeekMove.blink().duration.inMilliseconds,
      inInclusiveRange(120, 160),
    );
  });

  test('every idle move is over in under two seconds', () {
    final PeekSchedule schedule = PeekSchedule(Random(5));
    expect(
      <Duration>[
        for (int i = 0; i < sampleCount; i++) schedule.nextMove().duration,
      ].every((Duration length) => length < const Duration(seconds: 2)),
      isTrue,
    );
  });

  test('greeting ends back at rest', () {
    final PeekMove greeting = PeekMove.greet();
    expect(greeting.poseAt(PeekPose.rest, greeting.duration), PeekPose.rest);
  });

  test('opening is fully up with wide eyes within 300 ms of a quick tap', () {
    expect(
      PeekMove.opening().poseAt(
        PeekPose.rest,
        const Duration(milliseconds: 300),
      ),
      PeekPose.wide,
    );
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
