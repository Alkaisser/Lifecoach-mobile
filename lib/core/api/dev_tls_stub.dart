import 'package:http/http.dart' as http;

/// Sin dart:io (web): el navegador ya gestiona sus certificados.
http.Client createApiHttpClient(Uri baseUrl) => http.Client();
