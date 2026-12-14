// HTTPS contra el proxy local de desarrollo (task start, alias https://api.lifecoach-dev.test).
// Solo en debug: confía en la CA de Caddy (asset assets/dev/caddy-root.crt) y, si se define
// --dart-define=API_HOST_IP, conecta el nombre del alias a esa IP (10.0.2.2 en el emulador, la IP del PC
// en un móvil físico). En release devuelve el cliente normal y no hace nada de esto.
export 'dev_tls_stub.dart' if (dart.library.io) 'dev_tls_io.dart';
