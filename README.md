# StockVoice

Inventario personal por voz y texto, pensado para uso doméstico. Registrar un movimiento en menos de 5 segundos: "Agregar 2 paquetes de fideos", "Sacar una botella de aceite".

**Estado:** MVP en desarrollo. Por ahora solo Android, con el código listo para iOS.

## Qué hace hoy

- Interpreta comandos en español, escritos o dictados por voz: agregar o sacar stock.
- Crea el producto automáticamente si no existe, y reconoce singular y plural ("fideo" y "fideos" son el mismo producto).
- No permite stock negativo.
- **Lugares** (despensa, cocina, baño…): se crean y administran en su propia pantalla (crear, renombrar, borrar). Cada producto puede estar en un lugar.
    - La pantalla principal tiene chips para filtrar por lugar (Todos, cada lugar, Sin lugar) y muestra el lugar de cada producto.
    - Los comandos entienden el lugar al final de la frase: "agregar 2 fideos a la despensa", "agregar hielo al freezer", "agregar un jabón en el baño de arriba". Solo se reconoce si el lugar ya existe; si no, la frase queda como nombre del producto.
    - Al agregar, el producto queda en ese lugar (o se mueve a él). Al sacar, el lugar no cambia.
    - Borrar un lugar no borra sus productos: quedan "sin lugar".
- **Gestión de productos:** al tocar un producto se puede cambiar su lugar, renombrarlo o borrarlo. Borrar conserva el historial, y agregar el mismo nombre después lo reactiva desde cero.
- **Botones + y −** en cada producto para sumar o restar de a uno sin escribir ni hablar.
- Botón **Deshacer** tras cada movimiento: agrega un movimiento de corrección, sin borrar nada del historial.
- Pantalla de **historial** con fecha, tipo, cantidad con signo y la frase original.
- **Respaldo:** exporta todo (productos, movimientos y lugares) a un archivo JSON, que se guarda donde elijas (por ejemplo Google Drive), e importa para restaurar. Los respaldos de versiones anteriores, sin lugares, se siguen pudiendo importar.
- Funciona sin conexión (SQLite local, sin backend ni nube).

## Ejemplos

| Frase | Resultado |
| --- | --- |
| Agregar 2 paquetes de fideos | Fideos +2 |
| Agregar un monitor Samsung | Monitor Samsung +1 |
| Sacar dos pilas AA | Pilas AA -2 |
| Agregar 2 paquetes de fideos a la despensa | Fideos +2, en el lugar Despensa |
| Agregar leche en la cocina | Leche +1, en el lugar Cocina |
| Sacar aceite de la cocina | Aceite -1 (el lugar no cambia) |

## Stack

Flutter · Dart · SQLite (Drift) · Riverpod · go_router · speech_to_text · share_plus · file_selector

## Estructura

```
lib/
  app/                  providers y rutas
  core/
    database/           tablas y base SQLite (Drift), con migraciones
    utils/              normalización de nombres y formato
  features/
    command/            intérprete de frases, servicio de comandos y voz
    movements/          inventario, deshacer e historial
    products/           pantalla principal (lista, filtros, + y −)
    categories/         lugares: repositorio y pantalla de administración
    backup/             exportar e importar respaldo
test/                   pruebas del normalizador, intérprete, comandos,
                        inventario, productos, lugares, historial y respaldo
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

- [x] Fase 1: productos en SQLite, alta automática, lista de inventario
- [x] Fase 1: renombrar y borrar productos, botones + y −
- [x] Fase 2: movimientos, historial y deshacer
- [x] Fase 3: intérprete de comandos y reconocimiento de voz
- [x] Respaldo: exportar e importar
- [x] Lugares o categorías (despensa, cocina, baño…)
- [ ] Fase 4: stock mínimo y alertas de stock bajo
- [ ] Fase 4: búsqueda y mejoras de UX
- [ ] Fase 5: dashboard y estadísticas
- [ ] Versión release firmada para uso diario
- [ ] iOS

## Fuera del MVP

Multiusuario, nube, compartir inventarios, IA avanzada, fotos, códigos de barras.