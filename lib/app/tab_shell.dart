import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Bottom bar with the four tabs and the central `+`, which is not a tab.
class TabShell extends StatelessWidget {
  const TabShell({required this.shell, super.key});

  static const _recordSlot = 2;

  final StatefulNavigationShell shell;

  void _select(BuildContext context, int slot) {
    if (slot == _recordSlot) {
      context.push('/record');
      return;
    }
    final branch = slot > _recordSlot ? slot - 1 : slot;
    shell.goBranch(branch, initialLocation: branch == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final branch = shell.currentIndex;
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: branch >= _recordSlot ? branch + 1 : branch,
        onDestinationSelected: (slot) => _select(context, slot),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: l10n.tabHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.grid_view_outlined),
            selectedIcon: const Icon(Icons.grid_view_rounded),
            label: l10n.tabAreas,
          ),
          NavigationDestination(icon: const _RaisedPlus(), label: l10n.record),
          NavigationDestination(
            icon: const Icon(Icons.chat_bubble_outline),
            selectedIcon: const Icon(Icons.chat_bubble),
            label: l10n.tabCoach,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: l10n.tabProfile,
          ),
        ],
      ),
    );
  }
}

/// The `+`: a filled circle that rises above the bar, at least 44 px wide.
class _RaisedPlus extends StatelessWidget {
  const _RaisedPlus();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Transform.translate(
      offset: const Offset(0, -6),
      child: Container(
        key: const ValueKey('record-plus'),
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.primary,
          boxShadow: [
            BoxShadow(
              color: colors.shadow.withValues(alpha: 0.2),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(Icons.add, size: 28, color: colors.onPrimary),
      ),
    );
  }
}
