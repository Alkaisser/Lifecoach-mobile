import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:record/record.dart';

import 'amplitude.dart';

/// Orbe que reacciona a la amplitud del micrófono. El audio no se guarda.
class VoiceOrb extends StatefulWidget {
  const VoiceOrb({super.key});

  @override
  State<VoiceOrb> createState() => _VoiceOrbState();
}

class _VoiceOrbState extends State<VoiceOrb> {
  AudioRecorder? _recorder;
  StreamSubscription<Object?>? _audio;
  StreamSubscription<Amplitude>? _amplitude;
  double _level = 0;
  String? _error;

  bool get _listening => _amplitude != null;

  Future<void> _start() async {
    final recorder = _recorder ??= AudioRecorder();
    try {
      if (!await recorder.hasPermission()) {
        setState(() => _error = 'Sin permiso de micrófono');
        return;
      }
      final stream = await recorder.startStream(const RecordConfig(encoder: AudioEncoder.pcm16bits));
      _audio = stream.listen((_) {}); // se descarta
      _amplitude = recorder
          .onAmplitudeChanged(const Duration(milliseconds: 80))
          .listen((a) => setState(() => _level = levelFromDbfs(a.current)));
      setState(() => _error = null);
    } catch (e) {
      setState(() => _error = 'No se pudo usar el micrófono: $e');
    }
  }

  Future<void> _stop() async {
    await _amplitude?.cancel();
    await _audio?.cancel();
    await _recorder?.stop();
    if (!mounted) return;
    setState(() {
      _amplitude = null;
      _audio = null;
      _level = 0;
    });
  }

  @override
  void dispose() {
    _amplitude?.cancel();
    _audio?.cancel();
    _recorder?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Column(
      children: [
        SizedBox(
          height: 160,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 80),
              width: 80 + 80 * _level,
              height: 80 + 80 * _level,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [color, color.withValues(alpha: 0.2)]),
              ),
            ),
          ),
        ),
        FilledButton(onPressed: _listening ? _stop : _start, child: Text(_listening ? 'Parar' : 'Hablar')),
        if (_error != null) Text(_error!),
      ],
    );
  }
}
