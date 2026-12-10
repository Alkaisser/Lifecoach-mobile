import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'api_client.dart';
import 'token_store.dart';

/// Set it with `--dart-define=API_BASE_URL=...`, or override the provider.
final apiBaseUrlProvider = Provider<Uri>(
  (ref) => Uri.parse(
    const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://127.0.0.1:8080/api/v1',
    ),
  ),
);

final tokenStoreProvider = Provider<TokenStore>((ref) => TokenStore());

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    baseUrl: ref.watch(apiBaseUrlProvider),
    tokens: ref.watch(tokenStoreProvider),
    http: ref.watch(httpClientProvider),
    deviceId: ref.watch(tokenStoreProvider).deviceId,
    languageCode: PlatformDispatcher.instance.locale.languageCode,
  );
});
