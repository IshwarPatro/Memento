import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  TtsService._();
  static final TtsService instance = TtsService._();

  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  bool _isSpeaking = false;
  String? _activeEntryId;

  bool get isSpeaking => _isSpeaking;
  String? get activeEntryId => _activeEntryId;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.5);
      await _tts.setPitch(1.0);
      _tts.setCompletionHandler(() {
        _isSpeaking = false;
        _activeEntryId = null;
      });
      _tts.setCancelHandler(() {
        _isSpeaking = false;
        _activeEntryId = null;
      });
      _initialized = true;
    } catch (e) {
      debugPrint('[Memento TTS] init skipped: $e');
    }
  }

  Future<void> toggleSpeak({
    required String entryId,
    required String text,
  }) async {
    await _ensureInit();
    if (_isSpeaking && _activeEntryId == entryId) {
      await stop();
      return;
    }
    await stop();
    if (text.trim().isEmpty) return;
    _isSpeaking = true;
    _activeEntryId = entryId;
    await _tts.speak(text);
  }

  Future<void> stop() async {
    if (!_isSpeaking) return;
    try {
      await _tts.stop();
    } catch (_) {}
    _isSpeaking = false;
    _activeEntryId = null;
  }
}
