// Which way the driver wants the volume (lib/car/volume_words.dart). Same cases as the RN car app's __tests__/volumeWords.test.ts
// (test/fixtures/volume_direction.json, kept identical).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_davoice_car_agent/car/volume_words.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the RN car app and this app share the same cases', () {
    final rn = File('../../ReactNative_DaVoice/example_car_agent/__tests__/fixtures/volume_direction.json');
    if (rn.existsSync()) expect(File('test/fixtures/volume_direction.json').readAsStringSync(), rn.readAsStringSync());
  });

  test('every case of the shared fixture', () {
    final cases = (jsonDecode(File('test/fixtures/volume_direction.json').readAsStringSync()) as List).cast<Map>();
    final diffs = [
      for (final c in cases)
        if (volumeDirection(c['user'] as String) != c['expect']) '"${c['user']}": got ${volumeDirection(c['user'] as String)}, want ${c['expect']}',
    ];
    expect(diffs, isEmpty);
  });
}
