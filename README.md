# StockVoice

Inventario personal por voz y texto, pensado para uso doméstico.
Registrar un movimiento en menos de 5 segundos: "Agregar 2 paquetes de fideos", "Sacar una botella de aceite".

**Estado:** MVP en desarrollo. Por ahora solo Android, con el código listo para iOS.

## Qué hace hoy

- Interpreta comandos en español, escritos o dictados por voz: agregar o sacar stock.
- Crea el producto automáticamente si no existe, y reconoce singular y plural ("fideo" y "fideos" son el mismo producto).
- No permite stock negativo.
- Botón **Deshacer** tras cada movimiento: agrega un movimiento de corrección, sin borrar nada del historial.
- Pantalla de **historial** con fecha, tipo, cantidad con signo y la frase original.
- **Respaldo**: exporta todo a un archivo JSON (se guarda donde elijas, por ejemplo Google Drive) e importa para restaurar.
- Funciona sin conexión (SQLite local, sin backend ni nube).

## Ejemplos

| Frase | Resultado |
|---|---|
| Agregar 2 paquetes de fideos | Fideos +2 |
| Agregar un monitor Samsung | Monitor Samsung +1 |
| Sacar dos pilas AA | Pilas AA -2 |

## Stack

Flutter · Dart · SQLite (Drift) · Riverpod · go_router · speech_to_text · share_plus · file_selector

## Estructura

```
lib/
  app/                  providers y rutas
  core/
    database/           tablas y base SQLite (Drift)
    utils/              normalización de nombres y formato
  features/
    command/            intérprete de frases, servicio de comandos y voz
    movements/          inventario, deshacer e historial
    products/           pantalla principal
    backup/             exportar e importar respaldo
test/                   pruebas del normalizador, intérprete, inventario,
                        historial y respaldo
```

## Cómo ejecutarlo

```
flutter pub get
dart run build_runner build
flutter run
flutter test
```

Para usar la voz en Android, la app pide permiso de micrófono la primera vez.

## Roadmap

- [x] Fase 1 (parcial): productos en SQLite, alta automática, lista de inventario
- [ ] Fase 1: editar y eliminar productos
- [x] Fase 2: movimientos, historial y deshacer
- [x] Fase 3: intérprete de comandos y reconocimiento de voz
- [x] Respaldo: exportar e importar
- [ ] Lugares o categorías (despensa, cocina, baño…)
- [ ] Fase 4: búsqueda, alertas de stock bajo, mejoras de UX
- [ ] Fase 5: dashboard y estadísticas
- [ ] Versión release firmada para uso diario
- [ ] iOS

## Fuera del MVP

Multiusuario, nube, compartir inventarios, IA avanzada, fotos, códigos de barras.