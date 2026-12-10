import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api/api.dart';
import '../features/auth/error_messages.dart';
import '../l10n/app_localizations.dart';

/// Data loaded from the API: a spinner, the error with a retry, or [builder].
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    required this.value,
    required this.onRetry,
    required this.builder,
    this.describe = errorMessage,
    super.key,
  });

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  /// The words for a failed call.
  final String Function(AppLocalizations l10n, ApiException error) describe;

  @override
  Widget build(BuildContext context) {
    return value.when(
      skipLoadingOnRefresh: !value.hasError,
      data: builder,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) {
        final l10n = AppLocalizations.of(context);
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                error is ApiException
                    ? describe(l10n, error)
                    : l10n.errorUnknown,
              ),
              TextButton(onPressed: onRetry, child: Text(l10n.tryAgain)),
            ],
          ),
        );
      },
    );
  }
}

/// Riverpod retries failed providers by itself; here the user retries.
Duration? noRetry(int retryCount, Object error) => null;
