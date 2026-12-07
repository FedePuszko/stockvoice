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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Respaldo'),
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          12,
          12,
          12,
          12 + MediaQuery.of(context).viewPadding.bottom,
        ),
        children: [
          _BackupCard(
            icon: Icons.upload_file,
            title: 'Exportar respaldo',
            text: 'Genera un archivo con todo tu inventario, los lugares y '
                'el historial. Podés guardarlo en Google Drive, enviártelo '
                'por email o dejarlo en tu teléfono.',
            action: FilledButton.icon(
              onPressed: _busy ? null : _export,
              icon: const Icon(Icons.upload_file),
              label: const Text('Exportar'),
            ),
          ),
          const SizedBox(height: 8),
          _BackupCard(
            icon: Icons.download,
            title: 'Importar respaldo',
            text: 'Elegí un archivo de respaldo para restaurarlo.',
            note: 'Reemplaza todo lo que hay hoy en la app por el contenido '
                'del archivo.',
            action: OutlinedButton.icon(
              onPressed: _busy ? null : _import,
              icon: const Icon(Icons.download),
              label: const Text('Importar'),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'Antes de cambiar de teléfono o de instalar una versión nueva, '
              'exportá un respaldo.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de una acción de respaldo: ícono, título, texto, aviso y botón.
class _BackupCard extends StatelessWidget {
  const _BackupCard({
    required this.icon,
    required this.title,
    required this.text,
    required this.action,
    this.note,
  });

  final IconData icon;
  final String title;
  final String text;
  final String? note;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: scheme.secondaryContainer,
                  foregroundColor: scheme.onSecondaryContainer,
                  child: Icon(icon),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              ],
            ),
            const SizedBox(height: 12),
            Text(text, style: theme.textTheme.bodyMedium),
            if (note != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        size: 20, color: scheme.onErrorContainer),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        note!,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: scheme.onErrorContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, child: action),
          ],
        ),
      ),
    );
  }
}
