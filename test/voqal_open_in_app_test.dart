import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voqal_flutter/voqal_flutter.dart';
import 'package:voqal_flutter/voqal_flutter_method_channel.dart';
import 'package:voqal_flutter/voqal_flutter_platform_interface.dart';

const StandardMethodCodec _codec = StandardMethodCodec();

/// Simulates native invoking [method] on the plugin channel; returns Dart's reply.
Future<Object?> _callFromNative(String method, [Object? arguments]) async {
  ByteData? reply;
  await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .handlePlatformMessage(
        'voqal_flutter',
        _codec.encodeMethodCall(MethodCall(method, arguments)),
        (ByteData? data) => reply = data,
      );
  return _codec.decodeEnvelope(reply!);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Voqal voqal;

  setUp(() {
    final MethodChannelVoqalFlutter platform = MethodChannelVoqalFlutter();
    VoqalFlutterPlatform.instance = platform;
    platform.ensureHandlerRegistered();
    voqal = Voqal();
  });

  tearDown(() {
    voqal.onListingTapped = null;
    voqal.onOpenMatchTapped = null;
  });

  group('native onListingTapped', () {
    test('delivers the listing id', () async {
      final List<String> received = <String>[];
      voqal.onListingTapped = received.add;

      await _callFromNative('onListingTapped', <String, Object?>{'id': 'mk_1042'});

      expect(received, <String>['mk_1042']);
    });

    test('does not reach the open-match handler', () async {
      final List<String> matches = <String>[];
      voqal.onListingTapped = (String id) {};
      voqal.onOpenMatchTapped = matches.add;

      await _callFromNative('onListingTapped', <String, Object?>{'id': 'mk_1042'});

      expect(matches, isEmpty);
    });

    test('drops a blank id', () async {
      final List<String> received = <String>[];
      voqal.onListingTapped = received.add;

      await _callFromNative('onListingTapped', <String, Object?>{'id': '  '});

      expect(received, isEmpty);
    });

    test('with no handler is a safe no-op', () async {
      expect(await _callFromNative('onListingTapped', <String, Object?>{'id': 'x'}), isNull);
    });
  });

  group('native onOpenMatchTapped', () {
    test('delivers the match id', () async {
      final List<String> received = <String>[];
      voqal.onOpenMatchTapped = received.add;

      await _callFromNative('onOpenMatchTapped', <String, Object?>{'id': '8812'});

      expect(received, <String>['8812']);
    });

    test('ignores a missing id', () async {
      final List<String> received = <String>[];
      voqal.onOpenMatchTapped = received.add;

      await _callFromNative('onOpenMatchTapped');

      expect(received, isEmpty);
    });
  });

  group('VoqalConfig.dismissOnOpenInApp', () {
    test('defaults to true on the wire', () {
      expect(const VoqalConfig(apiKey: 'pk').toMap()['dismissOnOpenInApp'], isTrue);
    });

    test('false is sent as false', () {
      const VoqalConfig config = VoqalConfig(apiKey: 'pk', dismissOnOpenInApp: false);

      expect(config.toMap()['dismissOnOpenInApp'], isFalse);
    });
  });
}
