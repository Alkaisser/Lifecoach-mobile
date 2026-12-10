/// A failed call. For errors of the API, [code] and [messageKey] are the ones of
/// its problem+json body; the UI translates [messageKey].
class ApiException implements Exception {
  const ApiException({
    required this.status,
    required this.code,
    String? messageKey,
    this.retryAfter,
  }) : messageKey = messageKey ?? 'errors.$code';

  /// HTTP status, or 0 when there was no response.
  final int status;
  final String code;
  final String messageKey;
  final Duration? retryAfter;

  @override
  String toString() => 'ApiException($status, $code)';
}
