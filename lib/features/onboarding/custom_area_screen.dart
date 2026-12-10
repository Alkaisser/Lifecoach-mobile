import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../areas/areas.dart';
import '../auth/api_action.dart';

/// Name, icon and optionally an aspiration of an own area (AC-9).
class CustomAreaScreen extends ConsumerStatefulWidget {
  const CustomAreaScreen({super.key});

  @override
  ConsumerState<CustomAreaScreen> createState() => _CustomAreaScreenState();
}

class _CustomAreaScreenState extends ConsumerState<CustomAreaScreen>
    with ApiAction {
  final _name = TextEditingController();
  final _aspiration = TextEditingController();
  String _icon = 'personal';

  @override
  void dispose() {
    _name.dispose();
    _aspiration.dispose();
    super.dispose();
  }

  Future<void> _create() => run(() async {
    final aspiration = _aspiration.text.trim();
    final area = await ref
        .read(apiClientProvider)
        .createArea(
          name: _name.text.trim(),
          icon: _icon,
          aspiration: aspiration.isEmpty ? null : aspiration,
        );
    if (!mounted) return;
    ref.invalidate(areasProvider);
    // The new area comes with proposed metrics, to be switched on there.
    context.pushReplacement('/metrics/${area.id}');
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final icons = {
      'personal': l10n.iconPersonal,
      'heart': l10n.iconHeart,
      'work': l10n.iconWork,
      'money': l10n.iconMoney,
      'music': l10n.iconMusic,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l10n.customAreaTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            controller: _name,
            maxLength: 60,
            decoration: InputDecoration(labelText: l10n.areaName),
            onChanged: (_) => setState(() {}),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final MapEntry(key: icon, value: label) in icons.entries)
                ChoiceChip(
                  avatar: Icon(areaIcon(icon)),
                  showCheckmark: false,
                  label: Text(label),
                  selected: _icon == icon,
                  onSelected: (_) => setState(() => _icon = icon),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _aspiration,
            maxLength: 500,
            maxLines: null,
            decoration: InputDecoration(labelText: l10n.areaAspiration),
          ),
          const SizedBox(height: 16),
          errorText(),
          FilledButton(
            onPressed: busy || _name.text.trim().isEmpty ? null : _create,
            child: Text(l10n.createArea),
          ),
        ],
      ),
    );
  }
}
