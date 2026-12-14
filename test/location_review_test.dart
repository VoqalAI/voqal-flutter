// Review findings for the user-location feature. Each test FAILS on f088c38.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:voqal_flutter/voqal_flutter.dart';

void main() {
  test('every vendored iOS slice exposes the location API the plugin calls', () {
    const String framework = 'ios/Frameworks/VoqalSDK.xcframework';
    final List<File> interfaces = Directory(framework)
        .listSync(recursive: true)
        .whereType<File>()
        .where((File f) =>
            f.path.endsWith('.swiftinterface') && !f.path.contains('private'))
        .toList();
    expect(interfaces, isNotEmpty);
    for (final File file in interfaces) {
      final String text = file.readAsStringSync();
      expect(text, contains('public struct VoqalLocation'), reason: file.path);
      expect(text, contains('public func setUserLocation('), reason: file.path);
    }
  });

  test('coordinates that round to (0, 0) at 5 dp are invalid', () {
    const VoqalLocation nearNull =
        VoqalLocation(latitude: 0.000001, longitude: -0.000004);

    expect(nearNull.isValid, isFalse);
  });
}
