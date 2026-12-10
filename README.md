# lifecoach-mobile

App de LifeCoach en Flutter. Forma parte del workspace de [`alkaisser/LifeOs`](https://github.com/alkaisser/LifeOs) (ADR-005).

## Desarrollo

Requiere Flutter 3.50.2 y [go-task](https://taskfile.dev). La app está en la raíz; `spikes/` son pruebas desechables.

```sh
task deps        # dependencias y localizaciones
flutter run      # arranca la app
task lint        # formato
task typecheck   # flutter analyze
task test
task build       # web
```

- `lib/core/api/`: cliente de la API. Ver abajo.
- `lib/app/`: tema, rutas y pantallas provisionales.
- `lib/l10n/`: textos es/en (`.arb`). El código generado no se versiona.
- Fuentes: ver [`assets/fonts/README.md`](assets/fonts/README.md).

## API

El cliente de `lib/core/api/` está escrito a mano a partir de `contracts/openapi.json` del repo principal (no hay `oneOf` todavía ni generador instalado; ADR-008). Si cambia el contrato, actualízalo en el mismo cambio: dentro del workspace, `task test` falla si falta alguna operación (no comprueba los campos).

```dart
final api = ref.read(apiClientProvider);
final guest = await api.startGuest();            // lanza ApiException (code, messageKey)
await ref.read(tokenStoreProvider).write(guest.token);
await api.logout();                              // envía el token guardado
```

La URL base es `http://127.0.0.1:8080/api/v1` salvo que se pase `--dart-define=API_BASE_URL=...` (en el emulador de Android, `http://10.0.2.2:8080/api/v1`).
