import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/unit_label.dart';

/// A saved record in a list; tapping it opens its correction.
class RecordRow extends StatelessWidget {
  const RecordRow(this.record, {required this.onCorrected, super.key});

  final Record record;

  /// Called when the correction is closed, to read the data again.
  final VoidCallback onCorrected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final number = NumberFormat.decimalPattern(l10n.localeName);
    return InkWell(
      onTap: () async {
        await context.push('/records/${record.id}');
        if (context.mounted) onCorrected();
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(record.localDate ?? l10n.unknownValue),
            Text(
              record.value == null
                  ? l10n.unknownValue
                  : '${number.format(record.value)} ${unitLabel(l10n, record.unit, record.value)}'
                        .trim(),
            ),
          ],
        ),
      ),
    );
  }
}
