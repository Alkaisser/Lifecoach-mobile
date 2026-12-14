import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifecoach/core/api/dev_tls_io.dart';

/// Live check against the local HTTPS proxy (task start). Run it with:
///   flutter test test/core/api/dev_tls_test.dart \
///       --dart-define=DEV_TLS_URL=https://api.lifecoach-dev.test/health \
///       --dart-define=DEV_TLS_IP=127.0.0.1
/// The CA is read from assets/dev/caddy-root.crt (task start copies it).
const _url = String.fromEnvironment('DEV_TLS_URL');
const _ip = String.fromEnvironment('DEV_TLS_IP');

void main() {
  test('only the dev alias over https gets the dev TLS client', () {
    final plain = createApiHttpClient(Uri.parse('https://api.example.com/api/v1'));
    final http1 = createApiHttpClient(Uri.parse('http://127.0.0.1:8080/api/v1'));
    final alias = createApiHttpClient(Uri.parse('https://api.lifecoach-dev.test/api/v1'));
    expect(plain.runtimeType.toString(), isNot('_LazyDevClient'));
    expect(http1.runtimeType.toString(), isNot('_LazyDevClient'));
    expect(alias.runtimeType.toString(), '_LazyDevClient');
  });

  test('the alias is reached at the host IP with the Caddy CA trusted', () async {
    HttpOverrides.global = null; // flutter_test answers every request with 400 unless the override is removed
    final ca = File('assets/dev/caddy-root.crt').readAsBytesSync();
    final client = buildDevTlsClient(host: Uri.parse(_url).host, hostIp: _ip, ca: ca);
    final response = await client.get(Uri.parse(_url));
    expect(response.statusCode, 200, reason: response.body + response.headers.toString());
    expect(response.body, contains('"status":"ok"'));
    // Without the CA the same request must fail the certificate check: nothing is trusted by accident.
    final untrusting = buildDevTlsClient(host: Uri.parse(_url).host, hostIp: _ip);
    await expectLater(untrusting.get(Uri.parse(_url)), throwsA(isA<Exception>()));
  }, skip: _url.isEmpty ? 'DEV_TLS_URL is not set' : false);
}
