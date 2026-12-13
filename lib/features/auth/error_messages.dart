import '../../core/api/api.dart';
import '../../l10n/app_localizations.dart';

/// Translation of the `errors.*` message key of a failed call.
String errorMessage(AppLocalizations l10n, ApiException error) =>
    switch (error.messageKey) {
      'errors.invalid_email' => l10n.errorInvalidEmail,
      'errors.consents_required' => l10n.errorConsentsRequired,
      'errors.invalid_code' => l10n.errorInvalidCode,
      'errors.too_many_attempts' => l10n.errorTooManyAttempts,
      'errors.invalid_token' => l10n.errorInvalidToken,
      'errors.guest_expired' => l10n.errorGuestExpired,
      'errors.not_guest' => l10n.errorNotGuest,
      'errors.email_in_use' => l10n.errorEmailInUse,
      'errors.rate_limited' => l10n.errorRateLimited,
      'errors.resend_too_soon' => l10n.errorResendTooSoon,
      'errors.email_unavailable' => l10n.errorEmailUnavailable,
      'errors.invalid_audio' => l10n.errorInvalidAudio,
      'errors.audio_too_long' => l10n.errorAudioTooLong,
      'errors.reauth_required' => l10n.errorReauthRequired,
      'errors.network' => l10n.errorNetwork,
      'errors.provider_unavailable' => l10n.errorProviderUnavailable,
      _ => l10n.errorUnknown,
    };
