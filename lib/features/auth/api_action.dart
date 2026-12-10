import 'package:material_ui/material_ui.dart';

import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';
import 'error_messages.dart';

/// One API call at a time for a widget, with the error of the last one.
mixin ApiAction<T extends StatefulWidget> on State<T> {
  bool busy = false;
  ApiException? failure;

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      failure = null;
    });
    try {
      await action();
    } on ApiException catch (error) {
      if (mounted) setState(() => failure = error);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget errorText() {
    final error = failure;
    if (error == null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Text(
        errorMessage(AppLocalizations.of(context), error),
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}
