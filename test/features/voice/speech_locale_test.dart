import 'package:flutter_test/flutter_test.dart';
import 'package:lifecoach/features/voice/device_stt.dart';

void main() {
  test('the phone listens in the language of the app', () {
    // The variant of the phone wins when it is the same language.
    expect(speechLocale('es', ['es_ES'], 'es_PE'), 'es_PE');
    expect(speechLocale('es', ['en_US', 'es-US'], 'en_US'), 'es-US');
    // Nothing listed: the recognizer still gets the language.
    expect(speechLocale('es', [], 'en_US'), 'es');
    expect(speechLocale('en', ['es_ES', 'en_GB'], null), 'en_GB');
  });
}
