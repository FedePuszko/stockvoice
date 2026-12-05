import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/utils/format.dart';
import '../../command/voice_input.dart';

/// Mensaje de la última acción, que se muestra sobre la barra de texto.
class _Feedback {
  const _Feedback(this.text, {this.undoMovementId, this.isError = false});

  final String text;
  final String? undoMovementId;
  final bool isError;
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _controller = TextEditingController();
  final _voice = VoiceInput();
  _Feedback? _feedback;
  Timer? _timer;
  bool _listening = false;

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_voice.stop());
    _controller.dispose();
    super.dispose();
  }

  void _setFeedback(_Feedback? feedback) {
    _timer?.cancel();
    if (!mounted) return;
    setState(() => _feedback = feedback);
    if (feedback != null) {
      _timer = Timer(const Duration(seconds: 6), () {
        if (mounted) setState(() => _feedback = null);
      });
    }
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    try {
      final r = await ref.read(commandServiceProvider).run(
        text,
        source: _listening ? 'voice' : 'text',
      );
      _controller.clear();
      _setFeedback(_Feedback(
        r.productCreated
            ? 'Creado: ${r.productName} (${formatQuantity(r.stockAfter)})'
            : '${r.productName}: ${formatQuantity(r.stockAfter)}',
        undoMovementId: r.movementId,
      ));
    } on Exception catch (e) {
      _setFeedback(_Feedback(e.toString(), isError: true));
    }
  }

  Future<void> _undo(String movementId) async {
    final repo = ref.read(inventoryRepositoryProvider);
    try {
      final r = await repo.undoMovement(movementId);
      _setFeedback(_Feedback(
        'Deshecho. ${r.productName}: ${formatQuantity(r.stockAfter)}',
      ));
    } on Exception catch (e) {
      _setFeedback(_Feedback(e.toString(), isError: true));
    }
  }

  String _voiceError(String msg) {
    if (msg.contains('no_match') || msg.contains('speech_timeout')) {
      return 'No te escuché. Probá de nuevo.';
    }
    return 'Error de voz: $msg';
  }

  Future<void> _toggleVoice() async {
    if (_listening) {
      await _voice.stop();
      return;
    }
    FocusScope.of(context).unfocus();
    final ok = await _voice.start(
      onText: (text) {
        if (mounted) setState(() => _controller.text = text);
      },
      onFinal: (text) {
        if (!mounted || text.trim().isEmpty) return;
        _controller.text = text;
        _submit();
      },
      onStopped: () {
        if (mounted) setState(() => _listening = false);
      },
      onError: (msg) {
        if (!mounted) return;
        setState(() => _listening = false);
        _setFeedback(_Feedback(_voiceError(msg), isError: true));
      },
    );
    if (!mounted) return;
    if (ok) {
      setState(() => _listening = true);
    } else {
      _setFeedback(const _Feedback(
        'No se pudo activar el micrófono. Revisá el permiso de la app.',
        isError: true,
      ));
    }
  }

  Widget _buildFeedback(BuildContext context, _Feedback f) {
    final scheme = Theme.of(context).colorScheme;
    final textColor =
    f.isError ? scheme.onErrorContainer : scheme.onSecondaryContainer;
    return Container(
      width: double.infinity,
      color: f.isError ? scheme.errorContainer : scheme.secondaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(f.text, style: TextStyle(color: textColor))),
          if (f.undoMovementId != null)
            TextButton(
              onPressed: () => _undo(f.undoMovementId!),
              child: const Text('Deshacer'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);
    final feedback = _feedback;
    return Scaffold(
      appBar: AppBar(
        title: const Text('StockVoice'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Historial',
            onPressed: () => context.push('/history'),
          ),
          IconButton(
            icon: const Icon(Icons.backup_outlined),
            tooltip: 'Respaldo',
            onPressed: () => context.push('/backup'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: products.when(
              data: (items) => items.isEmpty
                  ? const Center(
                child: Text(
                  'Inventario vacío.\nProbá: "Agregar 2 paquetes de fideos"',
                  textAlign: TextAlign.center,
                ),
              )
                  : ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final p = items[i];
                  return ListTile(
                    title: Text(p.name),
                    trailing: Text(
                      formatQuantity(p.stock),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  );
                },
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
          if (feedback != null) _buildFeedback(context, feedback),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: _listening
                            ? 'Escuchando…'
                            : 'Ej: agregar 2 paquetes de fideos',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: _toggleVoice,
                    tooltip: _listening ? 'Detener' : 'Hablar',
                    icon: Icon(_listening ? Icons.stop : Icons.mic),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filled(
                    onPressed: _submit,
                    icon: const Icon(Icons.send),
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