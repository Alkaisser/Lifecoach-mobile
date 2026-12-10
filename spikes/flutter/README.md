# Spike Flutter (LC-FE-T002), desechable

Valida ADR-010: núcleo de 4 nodos (Rive con data binding), orbe con la amplitud de `record`
y una gráfica con `fl_chart`.

```sh
flutter test
flutter run --release        # en el Android, con depuración USB
```

Objetivo: menos del 5 % de jank en release. El contador de la barra superior lo muestra;
tócalo para reiniciar, usa los sliders y el orbe un minuto y anota el valor.

Pendiente: `assets/core.riv` (ver `assets/README.md`), la medición en el Android y el primer build iOS en Codemagic.
