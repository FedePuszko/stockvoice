# StockVoice

Inventario personal por voz y texto, pensado para uso doméstico. Registrar un movimiento en menos de 5 segundos: "Agregar 2 paquetes de fideos", "Sacar una botella de aceite".

**Estado:** MVP terminado y en uso diario. Por ahora solo Android, con el código listo para iOS.

## Pantallas

<p align="center">
  <img src="docs/screenshots/stockvoice-pantallas.png" alt="Pantallas de StockVoice: principal, resumen, lugares e historial" width="100%">
</p>

| Principal | Resumen | Lugares | Historial |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/01-principal.png" width="200"> | <img src="docs/screenshots/02-resumen.png" width="200"> | <img src="docs/screenshots/03-lugares.png" width="200"> | <img src="docs/screenshots/04-historial.png" width="200"> |
| Lista con filtros, búsqueda, botones + y − y barra de texto o voz | Estado del inventario y stock por lugar | Administración de lugares | Movimientos agrupados por día |

*Imágenes ilustrativas en modo oscuro, con datos de ejemplo.*

## Qué hace hoy

- Interpreta comandos en español, escritos o dictados por voz: agregar o sacar stock.
- Crea el producto automáticamente si no existe, y reconoce singular y plural ("fideo" y "fideos" son el mismo producto).
- No permite stock negativo.
- **Cantidades con decimales:** acepta `2,5`, `1.5`, "medio kilo", "dos y medio kilos" o "un kilo y medio". Se muestran con coma y el stock se redondea a 3 decimales, para que 0,1 + 0,2 dé exactamente 0,3.
- **Lugares** (despensa, cocina, baño…): se crean y administran en su propia pantalla (crear, renombrar, borrar). Cada producto puede estar en un lugar.
  - La pantalla principal tiene chips para filtrar por lugar (Todos, cada lugar, Sin lugar) y muestra el lugar de cada producto.
  - Los comandos entienden el lugar al final de la frase: "agregar 2 fideos a la despensa", "agregar hielo al freezer", "agregar un jabón en el baño de arriba". Solo se reconoce si el lugar ya existe; si no, la frase queda como nombre del producto.
  - Al agregar, el producto queda en ese lugar (o se mueve a él). Al sacar, el lugar no cambia.
  - Borrar un lugar no borra sus productos: quedan "sin lugar".
- **Stock mínimo y alertas:** cada producto puede tener un mínimo. Cuando el stock llega a ese valor o baja de él, el producto se marca en rojo con "Por reponer", y un chip "Por reponer (n)" filtra solo esos productos.
- **Gestión de productos:** al tocar un producto se puede cambiar su lugar, definir su stock mínimo, renombrarlo o borrarlo. Borrar conserva el historial, y agregar el mismo nombre después lo reactiva desde cero.
- **Búsqueda de productos:** la lupa de la barra superior abre un buscador que filtra la lista mientras escribís. Ignora mayúsculas, tildes y plural simple ("cafe" encuentra "Café", "fideos" encuentra "Fideo"), acepta partes de la palabra ("ace" encuentra "Aceite") y, con varias palabras, pide todas en cualquier orden. Funciona junto con los chips de lugar y muestra "Sin resultados" cuando no hay coincidencias.
- **Resumen (dashboard):** pantalla con el estado del inventario: total de productos, cuántos están por reponer y cuántos sin stock, y los movimientos del período (con entradas y salidas), que se elige con un selector de 7, 30 o 90 días. Abajo muestra el stock por lugar, con una barra proporcional y el aviso de productos por reponer. Los datos del inventario son siempre los actuales; solo los movimientos dependen del período, y los anteriores no se borran.
- **Botones + y −** en cada producto para sumar o restar de a uno sin escribir ni hablar.
- Botón **Deshacer** tras cada movimiento: agrega un movimiento de corrección, sin borrar nada del historial.
- Pantalla de **historial** con fecha, tipo, cantidad con signo y la frase original.
- **Respaldo:** exporta todo (productos, movimientos y lugares) a un archivo JSON, que se guarda donde elijas (por ejemplo Google Drive), e importa para restaurar. Los respaldos de versiones anteriores, sin lugares, se siguen pudiendo importar.
- Funciona sin conexión (SQLite local, sin backend ni nube).

## Diseño

- **Tema claro y oscuro** (Material 3, color base verde azulado), que sigue la configuración del teléfono. El modo claro tiene barra superior de color, fondo con tinte y tarjetas con relieve; el oscuro usa los colores del esquema.
- **Pantalla principal rediseñada:** cada producto es una tarjeta con etiquetas de lugar y de "Por reponer · mín. X", el stock en grande entre los botones − y +, y el conteo de productos sobre la lista. Los estados vacíos tienen ícono y mensaje ("Inventario vacío", "Todo en orden", "Sin productos").
- **Pantallas de Lugares, Historial y Respaldo** con el mismo estilo: tarjetas con íconos, historial agrupado por día ("Hoy", "Ayer") con color según entrada o salida, y respaldo con avisos claros y barra de progreso.
- **Barra de entrada:** campo de texto redondeado, y el micrófono se pone rojo mientras escucha. El aviso de "Deshacer" aparece sobre la barra.
- **Nombre e ícono:** la app se llama **StockVoice** en el cajón de apps, con un ícono propio: una despensa con estantes y un micrófono con ondas de sonido. El ícono se genera con `flutter_launcher_icons` a partir de las imágenes de `assets/icon/`.

## Ejemplos

| Frase | Resultado |
| --- | --- |
| Agregar 2 paquetes de fideos | Fideos +2 |
| Agregar un monitor Samsung | Monitor Samsung +1 |
| Sacar dos pilas AA | Pilas AA -2 |
| Agregar 1,5 de arroz | Arroz +1,5 |
| Agregar un kilo y medio de harina | Harina +1,5 |
| Agregar 2 paquetes de fideos a la despensa | Fideos +2, en el lugar Despensa |
| Agregar leche en la cocina | Leche +1, en el lugar Cocina |
| Sacar aceite de la cocina | Aceite -1 (el lugar no cambia) |

## Stack

Flutter · Dart · SQLite (Drift) · Riverpod · go_router · speech_to_text · share_plus · file_selector · flutter_launcher_icons

## Estructura

```
lib/
  app/                  providers, rutas y tema
  core/
    database/           tablas y base SQLite (Drift), con migraciones
    utils/              normalización de nombres y formato de cantidades
  features/
    command/            intérprete de frases, servicio de comandos y voz
    movements/          inventario, deshacer e historial
    products/           pantalla principal (lista, filtros, búsqueda, + y −), regla de stock bajo y regla de búsqueda
    dashboard/          pantalla de resumen y cálculo de estadísticas
    categories/         lugares: repositorio y pantalla de administración
    backup/             exportar e importar respaldo
assets/icon/            imágenes del ícono de la app (ícono, primer plano y fondo)
docs/screenshots/       imágenes de las pantallas para este README
test/                   pruebas del normalizador, formato, intérprete, comandos,
                        inventario, productos, búsqueda, resumen, lugares, historial y respaldo
```

## Cómo ejecutarlo

```
flutter pub get
dart run build_runner build
flutter run
flutter test
```

Si cambiás las imágenes de `assets/icon/`, regenerá el ícono de Android con:

```
dart run flutter_launcher_icons
```

Para usar la voz en Android, la app pide permiso de micrófono la primera vez.

## Versión release firmada (Android)

La versión de uso diario se firma con una clave propia, que **no está en el repositorio**.

1. Crear la clave una sola vez, fuera del proyecto (por ejemplo en `C:\dev\stockvoice-keys`):
   ```
   keytool -genkey -v -keystore C:\dev\stockvoice-keys\upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias stockvoice
   ```
2. Crear `android/key.properties` (ignorado por Git) con `storePassword`, `keyPassword`, `keyAlias=stockvoice` y `storeFile` apuntando al `.jks`.
3. Compilar e instalar:
   ```
   flutter build apk --release
   flutter install --release -d <id-del-dispositivo>
   ```

Guardar una copia del `.jks` y de su contraseña en un lugar seguro: sin ella no se puede actualizar la app instalada sin desinstalarla. Al pasar de la versión de prueba a la release hay que desinstalar la app (las firmas son distintas), así que conviene **exportar un respaldo antes** y restaurarlo después.

## Roadmap

- [x] Fase 1: productos en SQLite, alta automática, lista de inventario
- [x] Fase 1: renombrar y borrar productos, botones + y −
- [x] Fase 2: movimientos, historial y deshacer
- [x] Fase 3: intérprete de comandos y reconocimiento de voz
- [x] Respaldo: exportar e importar
- [x] Lugares o categorías (despensa, cocina, baño…)
- [x] Fase 4: stock mínimo y alertas de stock bajo
- [x] Decimales: formato con coma, redondeo y "y medio"
- [x] Mejora visual: tema claro y oscuro, pantalla principal, ícono y nombre
- [x] Mejora visual: pantallas de Lugares, Historial y Respaldo
- [x] Versión release firmada para uso diario
- [x] Fase 4: búsqueda de productos
- [x] Fase 5: dashboard con resumen general y stock por lugar
- [ ] iOS

## Fuera del MVP

Multiusuario, nube, compartir inventarios, IA avanzada, fotos, códigos de barras.

## Licencia

[MIT](LICENSE) © 2026 Fede Puszko
