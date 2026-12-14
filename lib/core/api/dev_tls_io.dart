import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

const _hostIp = String.fromEnvironment('API_HOST_IP');
const _devSuffix = String.fromEnvironment('DEV_TLS_SUFFIX', defaultValue: '.test');
const _caAsset = 'assets/dev/caddy-root.crt';

/// The client for the API. In release (and for any host that is not the local alias) it is the plain one.
http.Client createApiHttpClient(Uri baseUrl) {
  final isDevAlias = kDebugMode && baseUrl.scheme == 'https' && baseUrl.host.endsWith(_devSuffix);
  if (!isDevAlias) return http.Client();
  return _LazyDevClient(baseUrl.host);
}

/// Loads the CA asset on the first request, then delegates to [buildDevTlsClient].
class _LazyDevClient extends http.BaseClient {
  _LazyDevClient(this._host);

  final String _host;
  Future<http.Client>? _inner;

  Future<http.Client> _client() => _inner ??= _build();

  Future<http.Client> _build() async {
    Uint8List? ca;
    try {
      final data = await rootBundle.load(_caAsset);
      ca = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } on Object {
      // No asset (task start / task emulate copy it): only the system CAs are trusted.
    }
    return buildDevTlsClient(host: _host, hostIp: _hostIp, ca: ca);
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async => (await _client()).send(request);

  @override
  void close() => _inner?.then((client) => client.close());
}

/// A client that trusts [ca] on top of the system roots and, when [hostIp] is set, reaches [host] at that IP
/// (the TLS handshake still uses [host] for SNI and certificate checks). Other hosts are untouched.
@visibleForTesting
http.Client buildDevTlsClient({required String host, required String hostIp, Uint8List? ca}) {
  final context = SecurityContext(withTrustedRoots: true);
  if (ca != null) context.setTrustedCertificatesBytes(ca);
  final client = HttpClient(context: context);
  if (hostIp.isNotEmpty) {
    // A factory's socket is used as is, so for https it must already be secured: connect to the IP, then run
    // the handshake with the real name (SNI and certificate check).
    client.connectionFactory = (uri, proxyHost, proxyPort) async {
      final task = await Socket.startConnect(uri.host == host ? hostIp : uri.host, uri.port);
      final Future<Socket> socket = uri.scheme == 'https'
          ? task.socket.then((plain) => SecureSocket.secure(plain, host: uri.host, context: context))
          : task.socket;
      return ConnectionTask.fromSocket(socket, task.cancel);
    };
  }
  return IOClient(client);
}
