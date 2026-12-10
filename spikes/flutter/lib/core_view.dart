import 'dart:math' as math;

import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:rive/rive.dart' as rive;

/// Asset con el núcleo: view model por defecto con los números `node1`..`node4` (0–100).
const coreAsset = 'assets/core.riv';

/// Núcleo con 4 nodos. Usa Rive si existe [coreAsset]; si no, un dibujo provisional.
class CoreView extends StatefulWidget {
  const CoreView({super.key, required this.values});

  /// Un valor de 0 a 1 por nodo.
  final List<double> values;

  @override
  State<CoreView> createState() => _CoreViewState();
}

class _CoreViewState extends State<CoreView> {
  rive.File? _file;
  rive.RiveWidgetController? _controller;
  List<rive.ViewModelInstanceNumber?> _inputs = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    if (!manifest.listAssets().contains(coreAsset)) return;
    final file = await rive.File.asset(coreAsset, riveFactory: rive.Factory.rive);
    if (file == null) return;
    if (!mounted) return file.dispose();
    final controller = rive.RiveWidgetController(file);
    final viewModel = controller.dataBind(rive.DataBind.auto());
    setState(() {
      _file = file;
      _controller = controller;
      _inputs = [for (var i = 1; i <= 4; i++) viewModel.number('node$i')];
      _push();
    });
  }

  void _push() {
    for (var i = 0; i < _inputs.length; i++) {
      _inputs[i]?.value = widget.values[i] * 100;
    }
  }

  @override
  void didUpdateWidget(CoreView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _push();
  }

  @override
  void dispose() {
    _controller?.dispose();
    _file?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final percents = widget.values.map((v) => (v * 100).round()).join(', ');
    return Semantics(
      label: 'Núcleo con 4 nodos: $percents por ciento',
      child: controller != null
          ? rive.RiveWidget(controller: controller)
          : CustomPaint(
              painter: _CorePainter(widget.values, Theme.of(context).colorScheme.primary),
              child: const SizedBox.expand(),
            ),
    );
  }
}

class _CorePainter extends CustomPainter {
  _CorePainter(this.values, this.color);

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * 0.35;
    for (var i = 0; i < values.length; i++) {
      final angle = i * math.pi / 2 - math.pi / 2;
      final node = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      canvas.drawLine(
        center,
        node,
        Paint()
          ..color = color.withValues(alpha: 0.3)
          ..strokeWidth = 2,
      );
      canvas.drawCircle(
        node,
        10 + 22 * values[i],
        Paint()..color = color.withValues(alpha: 0.3 + 0.7 * values[i]),
      );
    }
    canvas.drawCircle(center, 28, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_CorePainter oldDelegate) => true;
}
