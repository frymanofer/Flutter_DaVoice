import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_davoice_car_agent/flow/fragments.dart';

void main() {
  // "Set the temperature to 23 degrees" was heard as "Said the temperature to 23 degrees" and ignored as reported speech.
  test('a sentence that starts with "said" is the command "set" (en only); reported speech stays as heard', () {
    expect(fixMisheardCommand('Said the temperature to 23 degrees.', 'en'), 'Set the temperature to 23 degrees.');
    expect(fixMisheardCommand('said the fan to 3', 'en'), 'Set the fan to 3');
    expect(fixMisheardCommand('Okay. Said it to 21.', 'en'), 'Okay. Set it to 21.');
    expect(fixMisheardCommand('He said the temperature was 23.', 'en'), 'He said the temperature was 23.');
    expect(fixMisheardCommand('She said it was cold yesterday.', 'en'), 'She said it was cold yesterday.');
    expect(fixMisheardCommand('Said hello to him.', 'en'), 'Said hello to him.');
    expect(fixMisheardCommand('Said the temperature to 23 degrees.', 'pt-BR'), 'Said the temperature to 23 degrees.');
  });
}
