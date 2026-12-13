import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/async_view.dart';
import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../auth/api_action.dart';

final deletionProvider = FutureProvider.autoDispose<Deletion>(
  (ref) => ref.watch(apiClientProvider).deletion(),
  retry: noRetry,
);

/// AC-40 and AC-41: a copy of the data in JSON, and the deletion of the account in two steps:
/// it is asked now, erased after 30 days, and can be cancelled until then.
class PrivacyScreen extends ConsumerStatefulWidget {
  const PrivacyScreen({super.key});

  @override
  ConsumerState<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends ConsumerState<PrivacyScreen> with ApiAction {
  bool _exported = false;

  Future<void> _export() => run(() async {
    final data = await ref.read(apiClientProvider).exportData();
    await Clipboard.setData(
      ClipboardData(text: const JsonEncoder.withIndent('  ').convert(data)),
    );
    if (mounted) setState(() => _exported = true);
  });

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.privacyDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.privacyKeep),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.privacyConfirm),
          ),
        ],
      ),
    );
    if (sure != true) return;
    await run(() async {
      await ref.read(apiClientProvider).requestDeletion();
      ref.invalidate(deletionProvider);
    });
  }

  Future<void> _cancel() => run(() async {
    await ref.read(apiClientProvider).cancelDeletion();
    ref.invalidate(deletionProvider);
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyTitle)),
      body: AsyncView(
        value: ref.watch(deletionProvider),
        onRetry: () => ref.invalidate(deletionProvider),
        builder: (deletion) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              l10n.privacyExportTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(l10n.privacyExportBody),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const ValueKey('privacy-export'),
              onPressed: busy ? null : _export,
              child: Text(l10n.privacyExportButton),
            ),
            if (_exported) Text(l10n.privacyExported),
            const Divider(height: 32),
            Text(
              l10n.privacyDeleteTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            if (deletion.pending) ...[
              Text(
                l10n.privacyDeletePending(
                  DateFormat.yMMMd().format(deletion.executeAfter!.toLocal()),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: busy ? null : _cancel,
                child: Text(l10n.privacyCancelButton),
              ),
            ] else ...[
              Text(l10n.privacyDeleteBody),
              const SizedBox(height: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                ),
                key: const ValueKey('privacy-delete'),
                onPressed: busy ? null : _delete,
                child: Text(l10n.privacyDeleteButton),
              ),
            ],
            errorText(),
          ],
        ),
      ),
    );
  }
}
