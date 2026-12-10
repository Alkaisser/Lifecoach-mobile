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

- `lib/app/`: tema, rutas y pantallas provisionales.
- `lib/l10n/`: textos es/en (`.arb`). El código generado no se versiona.
- Fuentes: ver [`assets/fonts/README.md`](assets/fonts/README.md).
