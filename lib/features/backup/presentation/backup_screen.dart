import 'dart:convert';

import 'package:file_selector/file_selector.dart' show openFile;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/providers.dart';
import '../data/backup_repository.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;

  String _stamp(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}';
  }

  void _say(ScaffoldMessengerState messenger, String text) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _export() async {
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(backupRepositoryProvider);
    setState(() => _busy = true);
    try {
      final json = await repo.exportJson();
      final name = 'stockvoice-respaldo-${_stamp(DateTime.now())}.json';
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(utf8.encode(json), mimeType: 'application/json'),
          ],
          fileNameOverrides: [name],
          subject: 'Respaldo StockVoice',
        ),
      );
    } on Exception catch (e) {
      _say(messenger, 'No se pudo exportar: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import() async {
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(backupRepositoryProvider);

    final file = await openFile();
    if (file == null) return;

    final String content;
    try {
      content = await file.readAsString();
    } on FormatException {
      // No es texto (por ejemplo, una foto): no puede ser un respaldo.
      _say(messenger, 'El archivo no es un respaldo de StockVoice.');
      return;
    } on Exception catch (e) {
      _say(messenger, 'No se pudo leer el archivo: $e');
      return;
    }
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Reemplazar los datos actuales?'),
        content: const Text(
          'Se van a borrar los productos y el historial que hay ahora en la '
              'app y se van a cargar los del archivo. Esto no se puede deshacer. '
              'Si no estás seguro, exportá un respaldo antes.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reemplazar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    if (mounted) setState(() => _busy = true);
    try {
      final summary = await repo.importJson(content);
      _say(
        messenger,
        'Respaldo restaurado: ${summary.products} productos y '
            '${summary.movements} movimientos.',
      );
    } on BackupFormatException catch (e) {
      _say(messenger, e.message);
    } on Exception catch (e) {
      _say(messenger, 'No se pudo importar: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(title: const Text('Respaldo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Exportar respaldo', style: titleStyle),
                  const SizedBox(height: 8),
                  const Text(
                    'Genera un archivo con todo tu inventario y el historial. '
                        'Podés guardarlo en Google Drive, enviártelo por email o '
                        'dejarlo en tu teléfono.',
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _busy ? null : _export,
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Exportar'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Importar respaldo', style: titleStyle),
                  const SizedBox(height: 8),
                  const Text(
                    'Elegí un archivo de respaldo para restaurarlo. Reemplaza '
                        'todo lo que hay hoy en la app por el contenido del '
                        'archivo.',
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _import,
                    icon: const Icon(Icons.download),
                    label: const Text('Importar'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}