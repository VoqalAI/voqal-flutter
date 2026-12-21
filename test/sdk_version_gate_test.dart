import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:voqal_flutter/src/voqal_flutter_version.dart';

import 'support/engine_version_gate.dart';

/// The Android SDK version pinned in `android/build.gradle.kts`.
String androidPin() {
  final String gradle = File('android/build.gradle.kts').readAsStringSync();
  final String? pin = RegExp(
    r'^val voqalAndroidSdkVersion = "([^"]+)"',
    multiLine: true,
  ).firstMatch(gradle)?.group(1);
  if (pin == null) {
    throw StateError(
      'android/build.gradle.kts has no `val voqalAndroidSdkVersion = "…"` line',
    );
  }
  return pin;
}

/// The iOS VoqalSDK version `tool/native_ios_pin.env` records as vendored.
String iosPin() {
  final String pinFile = File('tool/native_ios_pin.env').readAsStringSync();
  final String? pin = RegExp(
    r'^IOS_NATIVE_VERSION=(\S+)$',
    multiLine: true,
  ).firstMatch(pinFile)?.group(1);
  if (pin == null) {
    throw StateError('tool/native_ios_pin.env has no IOS_NATIVE_VERSION= line');
  }
  return pin;
}

void main() {
  test('the wrapper version clears the 2.3.6 feature floor', () {
    expect(clearsFloor(voqalFlutterVersion, features236Floor), isTrue);
  });

  test('the iOS header clears the floor once native iOS is 2.3.6', () {
    final String header = wrapperHeader(voqalFlutterVersion, 'ios', '2.3.6');

    expect(clearsFloor(header, features236Floor), isTrue);
  });

  test('the Android header clears the floor once native Android is 2.3.6', () {
    final String header = wrapperHeader(
      voqalFlutterVersion,
      'android',
      '2.3.6',
    );

    expect(clearsFloor(header, features236Floor), isTrue);
  });

  test(
    'a 2.3.5 native layer keeps the features off whatever the wrapper says',
    () {
      final String header = wrapperHeader(voqalFlutterVersion, 'ios', '2.3.5');

      expect(clearsFloor(header, features236Floor), isFalse);
    },
  );

  test('a 2.3.6 pre-release wrapper stays below the floor', () {
    final String header = wrapperHeader('2.3.6-beta.1', 'ios', '2.3.6');

    expect(clearsFloor(header, features236Floor), isFalse);
  });

  test(
    'the pinned Android SDK makes the Android header clear the floor',
    () {
      final String header = wrapperHeader(
        voqalFlutterVersion,
        'android',
        androidPin(),
      );

      expect(clearsFloor(header, features236Floor), isTrue);
    },
    skip:
        'TODO(2.3.6): unskip once voqalAndroidSdkVersion points at the published 2.3.6',
  );

  test(
    'the vendored iOS SDK makes the iOS header clear the floor',
    () {
      final String header = wrapperHeader(voqalFlutterVersion, 'ios', iosPin());

      expect(clearsFloor(header, features236Floor), isTrue);
    },
    skip:
        'TODO(2.3.6): unskip once tool/native_ios_pin.env records the published iOS 2.3.6',
  );
}
