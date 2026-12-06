import 'package:material_ui/material_ui.dart';

/// Diálogo para escribir un nombre (de un lugar o de un producto).
/// Devuelve el texto escrito, o null si se cancela.
class PlaceNameDialog extends StatefulWidget {
  const PlaceNameDialog({
    super.key,
    required this.title,
    required this.confirmLabel,
    this.initialName = '',
    this.hintText = 'Ej: Despensa',
  });

  final String title;
  final String confirmLabel;
  final String initialName;
  final String hintText;

  @override
  State<PlaceNameDialog> createState() => _PlaceNameDialogState();
}

class _PlaceNameDialogState extends State<PlaceNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _accept() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _accept(),
        decoration: InputDecoration(hintText: widget.hintText),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _accept, child: Text(widget.confirmLabel)),
      ],
    );
  }
}