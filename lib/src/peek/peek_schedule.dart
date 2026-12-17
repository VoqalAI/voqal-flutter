import 'dart:math';
import 'dart:ui';

import 'peek_move.dart';

/// Decides what the button does next while idle, and when.
///
/// All chance comes from the given [Random], so a seed replays a sequence.
class PeekSchedule {
  /// Creates a schedule driven by [random].
  PeekSchedule(this._random);

  /// How soon the button greets the user after it appears.
  static const Duration greetingDelay = Duration(milliseconds: 350);

  /// The shortest stillness between two moments.
  static const Duration shortestPause = Duration(milliseconds: 600);

  /// The longest stillness between two moments (exclusive).
  static const Duration longestPause = Duration(milliseconds: 1700);

  /// How many moves must pass after the ball jumps before it jumps again, so
  /// it never looks like bouncing.
  static const int movesBetweenJumps = 3;

  /// How often each idle move is picked, relative to the others.
  static const Map<PeekMoveKind, int> _weights = <PeekMoveKind, int>{
    PeekMoveKind.blink: 26,
    PeekMoveKind.doubleBlink: 11,
    PeekMoveKind.glance: 22,
    PeekMoveKind.lookUp: 13,
    PeekMoveKind.lookAround: 8,
    PeekMoveKind.tilt: 10,
    PeekMoveKind.hop: 6,
    PeekMoveKind.rise: 9,
  };
  static const Set<PeekMoveKind> _jumps = <PeekMoveKind>{
    PeekMoveKind.hop,
    PeekMoveKind.rise,
  };
  static const List<Offset> _glanceTargets = <Offset>[
    Offset(-8, 0),
    Offset(7, 0),
    Offset(-8, -3),
    Offset(7, -3),
  ];
  static const List<Offset> _upwardTargets = <Offset>[
    Offset(-5, -7),
    Offset(5, -7),
    Offset(-1, -8),
  ];

  final Random _random;
  PeekMoveKind? _previousKind;
  int _movesSinceJump = movesBetweenJumps;

  /// How long to stay still before the next move.
  Duration nextDelay() {
    final int range = (longestPause - shortestPause).inMilliseconds;
    return shortestPause + Duration(milliseconds: _random.nextInt(range));
  }

  /// The next idle move: never the same kind twice in a row.
  PeekMove nextMove() {
    final PeekMoveKind kind = _pickKind();
    _previousKind = kind;
    _movesSinceJump = _jumps.contains(kind) ? 0 : _movesSinceJump + 1;
    return _buildMove(kind);
  }

  PeekMoveKind _pickKind() {
    final Map<PeekMoveKind, int> candidates = <PeekMoveKind, int>{
      for (final MapEntry<PeekMoveKind, int> entry in _weights.entries)
        if (_isAllowed(entry.key)) entry.key: entry.value,
    };
    int roll = _random.nextInt(
      candidates.values.reduce((int a, int b) => a + b),
    );
    return candidates.keys.firstWhere(
      (PeekMoveKind kind) => (roll -= candidates[kind]!) < 0,
    );
  }

  bool _isAllowed(PeekMoveKind kind) =>
      kind != _previousKind &&
      (!_jumps.contains(kind) || _movesSinceJump >= movesBetweenJumps);

  PeekMove _buildMove(PeekMoveKind kind) => switch (kind) {
    PeekMoveKind.doubleBlink => PeekMove.doubleBlink(),
    PeekMoveKind.glance => PeekMove.glance(
      _pick(_glanceTargets),
      holdMilliseconds: _pickHold(),
    ),
    PeekMoveKind.lookUp => PeekMove.lookUp(
      _pick(_upwardTargets),
      holdMilliseconds: _pickHold(),
    ),
    PeekMoveKind.lookAround => PeekMove.lookAround(_pickSide()),
    PeekMoveKind.tilt => PeekMove.tilt(
      _random.nextInt(2) * 2 - 1,
      holdMilliseconds: _pickHold(),
    ),
    PeekMoveKind.hop => PeekMove.hop(),
    PeekMoveKind.rise => PeekMove.rise(
      _pickSide(),
      holdMilliseconds: _pickHold(),
    ),
    _ => PeekMove.blink(),
  };

  T _pick<T>(List<T> choices) => choices[_random.nextInt(choices.length)];

  Offset _pickSide() => _pick(const <Offset>[Offset(-7, 0), Offset(7, 0)]);

  int _pickHold() => 280 + _random.nextInt(420);
}
