import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/api/api.dart';
import 'capture.dart';

final deviceSttProvider = Provider<Capture<String> Function()>(
  (ref) => DeviceStt.new,
);

/// Whether the phone transcribes instead of the API.
final useDeviceSttProvider = AsyncNotifierProvider<UseDeviceStt, bool>(
  UseDeviceStt.new,
);

class UseDeviceStt extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.watch(tokenStoreProvider).readDeviceStt();

  Future<void> set(bool enabled) async {
    state = AsyncData(enabled);
    await ref.read(tokenStoreProvider).writeDeviceStt(enabled);
  }
}

/// The speech recognition of the phone. [levels] closes when it stops by itself.
class DeviceStt implements Capture<String> {
  final _speech = SpeechToText();
  final _levels = StreamController<double>.broadcast();
  final _done = Completer<void>();
  String _words = '';

  @override
  Future<bool> start() async {
    try {
      if (!await _speech.initialize()) return false;
      // The plugin is a singleton that only takes listeners once.
      _speech.statusListener = (status) {
        if (status == SpeechToText.doneStatus) _finished();
      };
      _speech.errorListener = (_) => _finished();
      await _speech.listen(
        onResult: (result) {
          _words = result.recognizedWords;
          if (result.finalResult) _finished();
        },
        // Roughly -2 to 10 dB.
        onSoundLevelChange: (level) {
          if (!_levels.isClosed) {
            _levels.add(((level + 2) / 12).clamp(0.0, 1.0));
          }
        },
        listenOptions: SpeechListenOptions(
          listenFor: const Duration(seconds: 59),
        ),
      );
      return true;
    } on Exception {
      return false;
    }
  }

  void _finished() {
    if (_done.isCompleted) return;
    _done.complete();
    unawaited(_levels.close());
  }

  @override
  Stream<double> get levels => _levels.stream;

  @override
  Future<String?> stop() async {
    await _speech.stop();
    // The final words arrive after stopping.
    await _done.future.timeout(const Duration(seconds: 3), onTimeout: () {});
    return _words.isEmpty ? null : _words;
  }

  @override
  Future<void> dispose() => _speech.cancel();
}
