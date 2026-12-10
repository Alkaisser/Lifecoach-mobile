import 'package:material_ui/material_ui.dart';
import 'package:rive/rive.dart' show RiveNative;

import 'activity_chart.dart';
import 'core_view.dart';
import 'frame_stats.dart';
import 'voice_orb.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RiveNative.init();
  runApp(const SpikeApp());
}

class SpikeApp extends StatelessWidget {
  const SpikeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LifeCoach spike',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF3B5BDB)),
      home: const SpikeScreen(),
    );
  }
}

class SpikeScreen extends StatefulWidget {
  const SpikeScreen({super.key});

  @override
  State<SpikeScreen> createState() => _SpikeScreenState();
}

class _SpikeScreenState extends State<SpikeScreen> {
  final _nodes = [0.8, 0.55, 0.35, 0.65];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('LC-FE-T002'), actions: const [FrameStats()]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(height: 260, child: CoreView(values: List.of(_nodes))),
          for (var i = 0; i < _nodes.length; i++)
            Slider(value: _nodes[i], label: 'Nodo ${i + 1}', onChanged: (v) => setState(() => _nodes[i] = v)),
          const VoiceOrb(),
          const SizedBox(height: 24),
          const SizedBox(height: 200, child: ActivityChart()),
        ],
      ),
    );
  }
}
