import 'package:material_ui/material_ui.dart';

/// Grows and glows with how loud the user is, from 0 to 1.
class Orb extends StatelessWidget {
  const Orb(this.level, {super.key = const ValueKey('orb')});

  final double level;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: level),
        duration: const Duration(milliseconds: 120),
        builder: (context, value, _) => CustomPaint(
          size: const Size.square(200),
          painter: _Glow(value, color),
        ),
      ),
    );
  }
}

class _Glow extends CustomPainter {
  const _Glow(this.level, this.color);

  final double level;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final core = size.shortestSide / 4 * (1 + level / 2);
    final halo = size.shortestSide / 2;
    canvas.drawCircle(
      center,
      halo,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.2 + level * 0.5),
            color.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: halo)),
    );
    canvas.drawCircle(center, core, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Glow old) => old.level != level || old.color != color;
}
