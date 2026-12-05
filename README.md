# StockVoice

Inventario personal por voz y texto, pensado para uso doméstico.
Registrar un movimiento en menos de 5 segundos: "Agregar 2 paquetes de fideos", "Sacar una botella de aceite".

**Estado:** MVP en desarrollo. Por ahora solo Android, con el código listo para iOS.

## Qué hace hoy

- Interpreta comandos de texto en español: agregar o sacar stock.
- Crea el producto automáticamente si no existe.
- No permite stock negativo.
- Guarda cada movimiento en un historial (con la frase original).
- Funciona 100% offline (SQLite local).

## Ejemplos

| Frase | Resultado |
|---|---|
| Agregar 2 paquetes de fideos | Fideos +2 |
| Agregar un monitor Samsung | Monitor Samsung +1 |
| Sacar dos pilas AA | Pilas AA -2 |

## Stack

Flutter · Dart · SQLite (Drift) · Riverpod · go_router · speech_to_text (Fase 3)

## Estructura

```
lib/
  app/                  providers y configuración general
  core/
    database/           tablas y base SQLite (Drift)
    utils/              normalización de nombres
  features/
    command/            intérprete de frases y servicio de comandos
    movements/          repositorio de inventario y movimientos
    products/
test/                   pruebas del normalizador, intérprete y repositorio
```

## Cómo ejecutarlo

```
flutter pub get
dart run build_runner build
flutter run
flutter test
```

## Roadmap

- [x] Fase 1 (parcial): productos en SQLite, alta automática, lista de inventario
- [ ] Fase 1: editar y eliminar productos
- [x] Fase 2 (parcial): movimientos guardados en historial
- [ ] Fase 2: pantalla de historial y deshacer
- [x] Fase 3 (parcial): intérprete de comandos
- [ ] Fase 3: reconocimiento de voz
- [ ] Fase 4: búsqueda, alertas de stock bajo, mejoras de UX
- [ ] Fase 5: dashboard, estadísticas, categorías

## Fuera del MVP

Multiusuario, nube, compartir inventarios, IA avanzada, fotos, códigos de barras.