import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      await _tts.setLanguage('es-ES');
      await _tts.setSpeechRate(0.45); // Velocidad intermedia y pausada para adultos mayores
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _isInitialized = true;
    } catch (_) {
      // Fallback or ignore if TTS not available on platform/emulator
    }
  }

  Future<void> speak(String text, {required bool voiceEnabled}) async {
    try {
      if (!voiceEnabled) return; // Si la lectura en voz alta está desactivada en ajustes, no habla
      
      await init();
      await _tts.stop();
      if (text.isNotEmpty) {
        await _tts.speak(text);
      }
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}

final ttsServiceProvider = Provider<TtsService>((ref) {
  final service = TtsService();
  service.init();
  return service;
});
