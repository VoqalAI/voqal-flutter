import 'dart:math';

/// Replays [values] in order, then keeps returning zero, so a test decides
/// exactly which moment the button plays and when.
class ScriptedRandom implements Random {
  ScriptedRandom(List<int> values) : _values = List<int>.of(values);

  final List<int> _values;

  @override
  int nextInt(int max) =>
      _values.isEmpty ? 0 : _values.removeAt(0).clamp(0, max - 1);

  @override
  bool nextBool() => nextInt(2) == 1;

  @override
  double nextDouble() => 0;
}
