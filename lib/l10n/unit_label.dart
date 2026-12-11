import 'app_localizations.dart';

/// The API sends unit codes; only `times` is a word to translate.
String unitLabel(AppLocalizations l10n, String? unit, [num? count]) =>
    unit == 'times' ? l10n.unitTimes(count ?? 2) : unit ?? '';
