import 'package:material_ui/material_ui.dart';

/// Resultado del diálogo: [value] null significa "quitar el mínimo".
class MinStockResult {
  const MinStockResult(this.value);

  final double? value;
}

/// Diálogo para definir el stock mínimo de un producto.
/// Devuelve null si se cancela.
class MinStockDialog extends StatefulWidget {
  const MinStockDialog({
    super.key,
    required this.productName,
    this.initial,
  });

  final String productName;
  final double? initial;

  @override
  State<MinStockDialog> createState() => _MinStockDialogState();
}

class _MinStockDialogState extends State<MinStockDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _controller = TextEditingController(
      text: initial == null
          ? ''
          : (initial == initial.roundToDouble()
          ? initial.toInt().toString()
          : initial.toString()),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final raw = _controller.text.trim().replaceAll(',', '.');
    final value = double.tryParse(raw);
    if (value == null || value < 0) {
      setState(() => _error = 'Escribí un número, por ejemplo 2');
      return;
    }
    Navigator.pop(context, MinStockResult(value));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Stock mínimo'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Se marca "Por reponer" cuando ${widget.productName} '
                'llegue a esta cantidad o menos.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              hintText: 'Ej: 2',
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        if (widget.initial != null)
          TextButton(
            onPressed: () => Navigator.pop(context, const MinStockResult(null)),
            child: const Text('Quitar'),
          ),
        FilledButton(onPressed: _save, child: const Text('Guardar')),
      ],
    );
  }
}