import 'package:speech_to_text/speech_to_text.dart';

class VoiceInputService {
  VoiceInputService();

  final SpeechToText _speech = SpeechToText();
  bool _initialized = false;

  bool get isListening => _speech.isListening;

  Future<bool> ensureInitialized({
    void Function(String status)? onStatus,
    void Function(String error)? onError,
  }) async {
    if (_initialized) return true;
    _initialized = await _speech.initialize(
      onStatus: onStatus,
      onError: (err) => onError?.call(err.errorMsg),
    );
    return _initialized;
  }

  Future<void> startListening({
    required void Function(String transcript, bool isFinal) onResult,
    void Function(double level)? onSoundLevel,
    void Function(String status)? onStatus,
    void Function(String error)? onError,
  }) async {
    final ok = await ensureInitialized(onStatus: onStatus, onError: onError);
    if (!ok) {
      onError?.call('Layanan pengenalan suara tidak tersedia di perangkat ini.');
      return;
    }

    String localeId = 'id_ID';
    try {
      final locales = await _speech.locales();
      final hasId = locales.any(
        (l) => l.localeId.toLowerCase().startsWith('id'),
      );
      if (!hasId && locales.isNotEmpty) {
        localeId = locales.first.localeId;
      }
    } catch (_) {}

    await _speech.listen(
      listenOptions: SpeechListenOptions(
        localeId: localeId,
        partialResults: true,
        cancelOnError: false,
        listenMode: ListenMode.dictation,
      ),
      onSoundLevelChange: onSoundLevel,
      onResult: (result) {
        onResult(result.recognizedWords, result.finalResult);
      },
    );
  }

  Future<void> stopListening() async {
    if (_speech.isListening) {
      await _speech.stop();
    }
  }

  Future<void> dispose() async {
    if (_speech.isListening) {
      await _speech.cancel();
    }
  }
}
