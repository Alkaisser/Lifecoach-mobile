import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../areas/areas.dart';
import 'pet.dart';

/// The pet on Home. If the pet cannot be loaded the card simply is not there: Home must
/// work without it.
class PetCard extends ConsumerWidget {
  const PetCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pet = ref.watch(petProvider).asData?.value;
    if (pet == null) return const SizedBox.shrink();
    return Card(
      child: InkWell(
        onTap: () => showPetWhy(context, pet),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Semantics(
                label: moodLabel(l10n, pet.mood),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: CustomPaint(
                    painter: PetPainter(
                      pet,
                      Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      moodLabel(l10n, pet.mood),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(energyLabel(l10n, pet.energy)),
                    Text(
                      l10n.petWhyLink,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String moodLabel(AppLocalizations l10n, String mood) => switch (mood) {
  'happy' => l10n.petMoodHappy,
  'content' => l10n.petMoodContent,
  'sleepy' => l10n.petMoodSleepy,
  _ => l10n.petMoodCalm,
};

String energyLabel(AppLocalizations l10n, String energy) => switch (energy) {
  'high' => l10n.petEnergyHigh,
  'good' => l10n.petEnergyGood,
  'low' => l10n.petEnergyLow,
  _ => l10n.petEnergyCalm,
};

String effectLabel(AppLocalizations l10n, String effect) => switch (effect) {
  'glow' => l10n.petEffectGlow,
  'steady' => l10n.petEffectSteady,
  'rest' => l10n.petEffectRest,
  _ => l10n.petEffectWaiting,
};

/// AC-37: every effect with its area and the signal that caused it.
Future<void> showPetWhy(BuildContext context, Pet pet) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<void>(
    context: context,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            l10n.petWhyTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(l10n.petWhyIntro),
          for (final e in pet.effects)
            ListTile(
              title: Text(e.areaName),
              subtitle: Text(
                '${trendLabel(l10n, e.signal)} · ${effectLabel(l10n, e.effect)}',
              ),
            ),
          if (pet.effects.isEmpty) Text(l10n.petWhyEmpty),
        ],
      ),
    ),
  );
}

/// A soft creature: its size follows the energy and its eyes and mouth follow the mood. It
/// never shows a cross, a grave or a lost level.
class PetPainter extends CustomPainter {
  PetPainter(this.pet, this.color);

  final Pet pet;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = switch (pet.energy) {
      'high' => 1.0,
      'good' => 0.94,
      'calm' => 0.88,
      _ => 0.8,
    };
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 * scale;
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = color.withValues(alpha: 0.85),
    );
    final ink = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final eyeY = center.dy - radius * 0.15;
    final dx = radius * 0.35;
    if (pet.mood == 'sleepy') {
      for (final x in [-dx, dx]) {
        canvas.drawLine(
          Offset(center.dx + x - 5, eyeY),
          Offset(center.dx + x + 5, eyeY),
          ink,
        );
      }
    } else {
      for (final x in [-dx, dx]) {
        canvas.drawCircle(
          Offset(center.dx + x, eyeY),
          3,
          ink..style = PaintingStyle.fill,
        );
      }
      ink.style = PaintingStyle.stroke;
    }
    final mouth = Rect.fromCenter(
      center: Offset(center.dx, center.dy + radius * 0.2),
      width: radius * 0.7,
      height: radius * 0.4,
    );
    switch (pet.mood) {
      case 'happy' || 'content':
        canvas.drawArc(mouth, 0.2, 2.7, false, ink);
      default:
        canvas.drawLine(
          Offset(mouth.left + 6, mouth.center.dy),
          Offset(mouth.right - 6, mouth.center.dy),
          ink,
        );
    }
  }

  @override
  bool shouldRepaint(PetPainter old) =>
      old.pet.mood != pet.mood ||
      old.pet.energy != pet.energy ||
      old.color != color;
}
