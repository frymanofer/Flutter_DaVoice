// The already-sent sentence at the front of the recognizer's next results (lib/conversation/carry_over.dart). Same cases as the RN
// car app's __tests__/carryOver.test.ts (test/fixtures/carry_over.json, kept identical).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_davoice_car_agent/conversation/carry_over.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the RN car app and this app share the same cases', () {
    final rn = File('../../ReactNative_DaVoice/example_car_agent/__tests__/fixtures/carry_over.json');
    if (rn.existsSync()) expect(File('test/fixtures/carry_over.json').readAsStringSync(), rn.readAsStringSync());
  });

  test('every case of the shared fixture', () {
    final cases = (jsonDecode(File('test/fixtures/carry_over.json').readAsStringSync()) as List).cast<Map>();
    final diffs = [
      for (final c in cases)
        if (cutCarriedOver(c['text'] as String, c['sent'] as String) != c['expect'])
          '"${c['text']}" after "${c['sent']}": got ${cutCarriedOver(c['text'] as String, c['sent'] as String)}, want ${c['expect']}',
    ];
    expect(diffs, isEmpty);
  });

  test('a new session clears what was sent: its later text is all new', () {
    noteSentSpeech('Open the driver window');
    expect(withoutCarriedOver('Open the driver window'), '');
    expect(withoutCarriedOver('Close the sunroof'), 'Close the sunroof');
    expect(withoutCarriedOver('Open the driver window'), 'Open the driver window');
  });
}
