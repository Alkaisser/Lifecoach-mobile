# Fuentes

Los ficheros de fuente no están en el repo. Mientras falten, la app usa las fuentes del sistema.

Copia aquí (ambas familias son de Google Fonts, licencia OFL; incluye su `OFL.txt`):

| Familia | Uso | Ficheros |
|---|---|---|
| Instrument Sans | Interfaz | `InstrumentSans-Regular.ttf`, `InstrumentSans-Medium.ttf`, `InstrumentSans-SemiBold.ttf`, `InstrumentSans-Bold.ttf` |
| Newsreader | Voz de Kairos | `Newsreader-Regular.ttf`, `Newsreader-Medium.ttf`, `Newsreader-Italic.ttf` |

Después regístralas en `pubspec.yaml`, dentro de la sección `flutter:`. Los nombres de familia deben coincidir con los de `lib/app/theme.dart`.

```yaml
  fonts:
    - family: Instrument Sans
      fonts:
        - asset: assets/fonts/InstrumentSans-Regular.ttf
        - asset: assets/fonts/InstrumentSans-Medium.ttf
          weight: 500
        - asset: assets/fonts/InstrumentSans-SemiBold.ttf
          weight: 600
        - asset: assets/fonts/InstrumentSans-Bold.ttf
          weight: 700
    - family: Newsreader
      fonts:
        - asset: assets/fonts/Newsreader-Regular.ttf
        - asset: assets/fonts/Newsreader-Medium.ttf
          weight: 500
        - asset: assets/fonts/Newsreader-Italic.ttf
          style: italic
```
