import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'capture.dart';

final micRecorderProvider = Provider<Capture<Uint8List> Function()>(
  (ref) => MicRecorder.new,
);

/// Records an m4a. The file lives only while recording.
class MicRecorder implements Capture<Uint8List> {
  final _recorder = AudioRecorder();

  @override
  Future<bool> start() async {
    try {
      if (!await _recorder.hasPermission()) return false;
      final directory = await getTemporaryDirectory();
      final name = 'voice-${DateTime.now().microsecondsSinceEpoch}.m4a';
      // Mono at this rate keeps 60 s well under the 1 MB of the API.
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 64000,
          sampleRate: 44100,
          numChannels: 1,
        ),
        path: '${directory.path}/$name',
      );
      return true;
    } on Exception {
      return false;
    }
  }

  @override
  Stream<double> get levels => _recorder
      .onAmplitudeChanged(const Duration(milliseconds: 80))
      .map((amplitude) => levelFromDbfs(amplitude.current));

  @override
  Future<Uint8List?> stop() async {
    final path = await _recorder.stop();
    if (path == null) return null;
    final file = File(path);
    try {
      return await file.readAsBytes();
    } finally {
      await file.delete();
    }
  }

  @override
  Future<void> dispose() async {
    await _recorder.cancel(); // also deletes the file of a recording
    await _recorder.dispose();
  }
}

/// Turns the dBFS of the microphone into 0 to 1; below [floor] is silence.
double levelFromDbfs(double dbfs, {double floor = -45}) {
  if (!dbfs.isFinite) return 0;
  return ((dbfs - floor) / -floor).clamp(0.0, 1.0);
}
