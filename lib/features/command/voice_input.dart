import 'package:speech_to_text/speech_to_text.dart';

/// Envoltorio simple sobre speech_to_text para dictar comandos en español.
class VoiceInput {
  final SpeechToText _speech = SpeechToText();
  bool _initialized = false;
  String? _localeId;
  void Function()? _onStopped;
  void Function(String message)? _onError;

  bool get isListening => _speech.isListening;

  /// Empieza a escuchar. Devuelve false si no hay permiso de micrófono o el
  /// reconocimiento de voz no está disponible.
  Future<bool> start({
    required void Function(String text) onText,
    required void Function(String text) onFinal,
    void Function()? onStopped,
    void Function(String message)? onError,
  }) async {
    _onStopped = onStopped;
    _onError = onError;

    if (!_initialized) {
      _initialized = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            _onStopped?.call();
          }
        },
        onError: (e) => _onError?.call(e.errorMsg),
      );
      if (_initialized) _localeId = await _pickLocale();
    }
    if (!_initialized) return false;

    var delivered = false;
    await _speech.listen(
      onResult: (result) {
        onText(result.recognizedWords);
        if (result.finalResult && !delivered) {
          delivered = true;
          onFinal(result.recognizedWords);
        }
      },
      listenOptions: SpeechListenOptions(
        localeId: _localeId,
        listenFor: const Duration(seconds: 20),
        pauseFor: const Duration(seconds: 3),
      ),
    );
    return true;
  }

  Future<void> stop() => _speech.stop();

  /// Prefiere español de Argentina; si no está, cualquier español.
  Future<String?> _pickLocale() async {
    final locales = await _speech.locales();
    String norm(String s) => s.replaceAll('-', '_').toLowerCase();
    for (final l in locales) {
      if (norm(l.localeId) == 'es_ar') return l.localeId;
    }
    for (final l in locales) {
      if (norm(l.localeId).startsWith('es')) return l.localeId;
    }
    return null;
  }
}