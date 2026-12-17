import 'dart:math';
import 'dart:ui';

import 'peek_move.dart';

/// Decides what the button does next while idle, and when.
///
/// All chance comes from the given [Random], so a seed replays a sequence.
class PeekSchedule {
  /// Creates a schedule driven by [random].
  PeekSchedule(this._random);

  /// The shortest stillness between two moments.
  static const Duration shortestPause = Duration(milliseconds: 2200);

  /// The longest stillness between two moments (exclusive).
  static const Duration longestPause = Duration(milliseconds: 5800);

  static const List<Offset> _glanceTargets = <Offset>[
    Offset(-7, 0),
    Offset(6, 0),
    Offset(-7, -5),
    Offset(6, -7),
  ];
  static const List<Offset> _riseTargets = <Offset>[
    Offset(-6, 0),
    Offset(5, 0),
  ];

  final Random _random;
  PeekMoveKind? _previousKind;

  /// How long to stay still before the next move.
  Duration nextDelay() {
    final int range = (longestPause - shortestPause).inMilliseconds;
    return shortestPause + Duration(milliseconds: _random.nextInt(range));
  }

  /// The next idle move. A larger move is always followed by a blink, so the
  /// button never looks restless.
  PeekMove nextMove() {
    final bool wasLargeMove =
        _previousKind != null && _previousKind != PeekMoveKind.blink;
    final PeekMove move = wasLargeMove ? PeekMove.blink() : _pickMove();
    _previousKind = move.kind;
    return move;
  }

  PeekMove _pickMove() {
    final int roll = _random.nextInt(100);
    if (roll < 35) return PeekMove.blink();
    if (roll < 45) return PeekMove.blink(isDouble: true);
    if (roll < 80) {
      return PeekMove.glance(
        _pick(_glanceTargets),
        holdMilliseconds: _pickHold(),
      );
    }
    return PeekMove.rise(_pick(_riseTargets), holdMilliseconds: _pickHold());
  }

  Offset _pick(List<Offset> targets) =>
      targets[_random.nextInt(targets.length)];

  int _pickHold() => 600 + _random.nextInt(600);
}
