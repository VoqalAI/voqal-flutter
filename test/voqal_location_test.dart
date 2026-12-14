import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voqal_flutter/voqal_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const VoqalLocation cairo = VoqalLocation(
    latitude: 30.03012,
    longitude: 31.47021,
    label: 'New Cairo, Cairo',
  );

  group('VoqalLocation.isValid', () {
    test('coordinates only are valid', () {
      expect(cairo.isValid, isTrue);
    });

    test('exact coordinate bounds are valid', () {
      expect(
        const VoqalLocation(latitude: -90, longitude: 180).isValid,
        isTrue,
      );
    });

    final Map<String, (VoqalLocation, String)> invalid =
        <String, (VoqalLocation, String)>{
          'NaN latitude': (
            const VoqalLocation(latitude: double.nan, longitude: 31),
            'latitude',
          ),
          'latitude 90.0001': (
            const VoqalLocation(latitude: 90.0001, longitude: 31),
            'latitude',
          ),
          'infinite longitude': (
            const VoqalLocation(latitude: 30, longitude: double.infinity),
            'longitude',
          ),
          '(0, 0) unset default': (
            const VoqalLocation(latitude: 0, longitude: 0),
            'longitude',
          ),
          'negative accuracy': (
            const VoqalLocation(
              latitude: 30,
              longitude: 31,
              accuracyMeters: -1,
            ),
            'accuracyMeters',
          ),
          '121-char label': (
            VoqalLocation(latitude: 30, longitude: 31, label: 'a' * 121),
            'label',
          ),
          '301-char address': (
            VoqalLocation(latitude: 30, longitude: 31, address: 'a' * 301),
            'address',
          ),
          'uppercase reference key': (
            const VoqalLocation(
              latitude: 30,
              longitude: 31,
              references: <String, String>{'Google': 'x'},
            ),
            'references',
          ),
          'nine references': (
            VoqalLocation(
              latitude: 30,
              longitude: 31,
              references: <String, String>{
                for (int i = 1; i <= 9; i++) 'key_$i': 'v',
              },
            ),
            'references',
          ),
        };
    invalid.forEach((String name, (VoqalLocation, String) entry) {
      test('$name is invalid and names ${entry.$2}', () {
        expect(entry.$1.invalidField, entry.$2);
      });
    });

    test('a blank reference value is dropped, not rejected', () {
      expect(
        const VoqalLocation(
          latitude: 30,
          longitude: 31,
          references: <String, String>{'osm_id': ' '},
        ).isValid,
        isTrue,
      );
    });

    test('the 8-entry cap counts references after dropping blanks', () {
      expect(
        VoqalLocation(
          latitude: 30,
          longitude: 31,
          references: <String, String>{
            for (int i = 1; i <= 8; i++) 'key_$i': 'v',
            'key_9': ' ',
          },
        ).isValid,
        isTrue,
      );
    });

    test('label length counts code points, so 120 emoji are valid', () {
      expect(
        VoqalLocation(latitude: 30, longitude: 31, label: '🎾' * 120).isValid,
        isTrue,
      );
    });

    test('121 emoji in a label are invalid', () {
      expect(
        VoqalLocation(
          latitude: 30,
          longitude: 31,
          label: '🎾' * 121,
        ).invalidField,
        'label',
      );
    });

    test('a pair that rounds to (0, 0) at 5 dp is invalid', () {
      expect(
        const VoqalLocation(
          latitude: 0.000004,
          longitude: -0.000004,
        ).invalidField,
        'longitude',
      );
    });

    test('a bad reference key fails even with a blank value', () {
      expect(
        const VoqalLocation(
          latitude: 30,
          longitude: 31,
          references: <String, String>{'Bad Key': '  '},
        ).invalidField,
        'references',
      );
    });

    test('reference values are trimmed before the length check', () {
      expect(
        VoqalLocation(
          latitude: 30,
          longitude: 31,
          references: <String, String>{'osm_id': '  ${'1' * 200}  '},
        ).isValid,
        isTrue,
      );
    });

    test('a blank label counts as absent', () {
      expect(
        const VoqalLocation(latitude: 30, longitude: 31, label: '  ').isValid,
        isTrue,
      );
    });

    test('a 120-char label padded by spaces is valid', () {
      expect(
        VoqalLocation(
          latitude: 30,
          longitude: 31,
          label: '  ${'a' * 120} ',
        ).isValid,
        isTrue,
      );
    });
  });

  group('VoqalLocation.toMap', () {
    test('coordinates only omits every optional key', () {
      expect(cairo.toMap(), <String, Object?>{
        'latitude': 30.03012,
        'longitude': 31.47021,
        'label': 'New Cairo, Cairo',
      });
    });

    test(
      'a full location carries every field and capturedAt as UTC epoch ms',
      () {
        final VoqalLocation full = VoqalLocation(
          latitude: 30.03012,
          longitude: 31.47021,
          accuracyMeters: 35,
          label: 'New Cairo, Cairo',
          address: '90th St, New Cairo 1',
          references: const <String, String>{
            'what3words': '///filled.count.soap',
          },
          capturedAt: DateTime.utc(2026, 12, 14, 10, 22, 5),
        );

        expect(full.toMap(), <String, Object?>{
          'latitude': 30.03012,
          'longitude': 31.47021,
          'accuracyMeters': 35.0,
          'label': 'New Cairo, Cairo',
          'address': '90th St, New Cairo 1',
          'references': <String, String>{'what3words': '///filled.count.soap'},
          'capturedAtMillis': DateTime.utc(
            2026,
            12,
            14,
            10,
            22,
            5,
          ).millisecondsSinceEpoch,
        });
      },
    );

    test('equal locations are ==', () {
      expect(
        const VoqalLocation(
          latitude: 1,
          longitude: 2,
          references: <String, String>{'a': 'b'},
        ),
        const VoqalLocation(
          latitude: 1,
          longitude: 2,
          references: <String, String>{'a': 'b'},
        ),
      );
    });
  });

  group('VoqalConfig.userLocation', () {
    test('is omitted from the map when null', () {
      expect(
        const VoqalConfig(apiKey: 'pk').toMap().containsKey('userLocation'),
        isFalse,
      );
    });

    test('is serialized as the location map when set', () {
      expect(
        const VoqalConfig(
          apiKey: 'pk',
          userLocation: cairo,
        ).toMap()['userLocation'],
        cairo.toMap(),
      );
    });
  });

  group('Voqal.setUserLocation over the method channel', () {
    const MethodChannel channel = MethodChannel('voqal_flutter');
    final List<MethodCall> log = <MethodCall>[];

    setUp(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            log.add(call);
            return null;
          });
    });

    tearDown(() {
      log.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('set sends the location map', () async {
      await Voqal().setUserLocation(cairo);

      expect(
        log.single,
        isMethodCall('setUserLocation', arguments: cairo.toMap()),
      );
    });

    test('set with null sends null so native clears it', () async {
      await Voqal().setUserLocation(null);

      expect(log.single, isMethodCall('setUserLocation', arguments: null));
    });

    test('clear sends null so native clears it', () async {
      await Voqal().clearUserLocation();

      expect(log.single, isMethodCall('setUserLocation', arguments: null));
    });

    test('an invalid location is still forwarded and never throws', () async {
      const VoqalLocation unset = VoqalLocation(latitude: 0, longitude: 0);

      await Voqal().setUserLocation(unset);

      expect(
        log.single,
        isMethodCall('setUserLocation', arguments: unset.toMap()),
      );
    });

    test('setup carries the configured location to native', () async {
      await Voqal().setup(const VoqalConfig(apiKey: 'pk', userLocation: cairo));

      final Map<Object?, Object?> args =
          log.firstWhere((MethodCall c) => c.method == 'setup').arguments
              as Map<Object?, Object?>;
      expect(args['userLocation'], cairo.toMap());
    });
  });
}
