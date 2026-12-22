import 'package:flutter_test/flutter_test.dart';
import 'package:voqal_flutter/voqal_flutter.dart';

void main() {
  group('VoqalConfig.allowedLinkSchemes', () {
    test('is left out of the map by default, so only https links open', () {
      // Arrange
      const VoqalConfig config = VoqalConfig(apiKey: 'pk');

      // Act
      final Map<String, Object?> map = config.toMap();

      // Assert
      expect(map.containsKey('allowedLinkSchemes'), isFalse);
    });

    test('serializes the host schemes as a sorted list', () {
      // Arrange
      const VoqalConfig config = VoqalConfig(
        apiKey: 'pk',
        allowedLinkSchemes: <String>{'padelfinder', 'myapp'},
      );

      // Act
      final Map<String, Object?> map = config.toMap();

      // Assert
      expect(map['allowedLinkSchemes'], <String>['myapp', 'padelfinder']);
    });
  });
}
