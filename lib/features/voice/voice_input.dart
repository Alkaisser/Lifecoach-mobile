import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../auth/error_messages.dart';
import 'capture.dart';
import 'device_stt.dart';
import 'mic_recorder.dart';

typedef _Heard = ({String text, String sttEngine});

enum _Step { idle, listening, transcribing }

/// The microphone: listens, transcribes and hands the text over. A failed
/// transcription can be retried without speaking again.
class VoiceInput extends ConsumerStatefulWidget {
  const VoiceInput({
    required this.onTranscript,
    this.orb,
    this.showDeviceToggle = true,
    super.key,
  });

  final void Function(String text, String sttEngine) onTranscript;

  /// What shows how loud the user is, instead of the small circle.
  final Widget Function(double level)? orb;

  /// Screens that keep the choice in a menu hide the switch.
  final bool showDeviceToggle;

  @override
  ConsumerState<VoiceInput> createState() => _VoiceInputState();
}

class _VoiceInputState extends ConsumerState<VoiceInput> {
  /// A bit under the 60 s that the API accepts.
  static const _limit = Duration(seconds: 59);

  _Step _step = _Step.idle;
  Capture<Object>? _capture;
  StreamSubscription<double>? _levels;
  Timer? _timer;
  double _level = 0;
  String? _error;
  Future<_Heard> Function()? _transcribe;

  @override
  void dispose() {
    _stopListening();
    unawaited(_capture?.dispose());
    super.dispose();
  }

  void _stopListening() {
    _timer?.cancel();
    unawaited(_levels?.cancel());
    _level = 0;
  }

  /// Listening shows only once the microphone is on, so it cannot be stopped
  /// before it starts.
  Future<void> _start() async {
    if (_capture != null) return; // already starting
    setState(() {
      _error = null;
      _transcribe = null;
    });
    final onDevice = ref.read(useDeviceSttProvider).value ?? false;
    final Capture<Object> capture = onDevice
        ? ref.read(deviceSttProvider)()
        : ref.read(micRecorderProvider)();
    _capture = capture;
    final started = await capture.start();
    if (!mounted) return;
    if (!started) {
      final message = AppLocalizations.of(context).micUnavailable;
      await _release();
      if (mounted) _fail(message);
      return;
    }
    setState(() => _step = _Step.listening);
    _levels = capture.levels.listen(
      (level) => setState(() => _level = level),
      onDone: _finish,
    );
    _timer = Timer(_limit, _finish);
  }

  Future<void> _finish() async {
    final capture = _capture;
    if (capture == null) return;
    _stopListening();
    setState(() => _step = _Step.transcribing);
    final heard = await capture.stop();
    await _release();
    if (!mounted) return;
    if (heard == null) {
      _fail(AppLocalizations.of(context).nothingHeard);
      return;
    }
    final api = ref.read(apiClientProvider);
    _transcribe = switch (heard) {
      Uint8List() => () async {
        final transcript = await api.transcribe(heard);
        return (text: transcript.text, sttEngine: transcript.sttEngine);
      },
      _ => () async => (text: heard as String, sttEngine: 'device'),
    };
    await _send();
  }

  Future<void> _release() async {
    final capture = _capture;
    _capture = null;
    await capture?.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _error = null;
      _step = _Step.transcribing;
    });
    try {
      final heard = await _transcribe!();
      if (!mounted) return;
      final text = heard.text.trim();
      if (text.isEmpty) {
        _transcribe = null;
        _fail(AppLocalizations.of(context).nothingHeard);
        return;
      }
      setState(() => _step = _Step.idle);
      widget.onTranscript(text, heard.sttEngine);
    } on ApiException catch (error) {
      if (mounted) _fail(errorMessage(AppLocalizations.of(context), error));
    }
  }

  void _fail(String message) => setState(() {
    _step = _Step.idle;
    _error = message;
  });

  Widget _circle(ColorScheme colors) => SizedBox(
    height: 96,
    child: Center(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        width: 48 + 48 * _level,
        height: 48 + 48 * _level,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.primary.withValues(alpha: 0.4),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final error = _error;
    return Column(
      children: [
        if (_step == _Step.listening) ...[
          Semantics(liveRegion: true, child: Text(l10n.listening)),
          widget.orb?.call(_level) ?? _circle(colors),
          FilledButton.icon(
            onPressed: _finish,
            icon: const Icon(Icons.stop),
            label: Text(l10n.stopListening),
          ),
        ] else if (_step == _Step.transcribing) ...[
          Text(l10n.transcribing),
          const LinearProgressIndicator(),
        ] else ...[
          if (error != null)
            Semantics(
              liveRegion: true,
              child: Text(error, style: TextStyle(color: colors.error)),
            ),
          if (error != null && _transcribe != null)
            TextButton(onPressed: _send, child: Text(l10n.tryAgain)),
          OutlinedButton.icon(
            onPressed: _start,
            icon: const Icon(Icons.mic),
            label: Text(l10n.speak),
          ),
          if (widget.showDeviceToggle)
            SwitchListTile(
              title: Text(l10n.useDeviceStt),
              value: ref.watch(useDeviceSttProvider).value ?? false,
              onChanged: ref.read(useDeviceSttProvider.notifier).set,
            ),
        ],
      ],
    );
  }
}
