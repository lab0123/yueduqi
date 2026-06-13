import 'package:flutter/foundation.dart';

import '../models/voice_package.dart';
import '../services/settings_service.dart';
import '../services/tts_service.dart';

/// TTS状态管理
class TtsProvider extends ChangeNotifier {
  final TtsService _ttsService = TtsService();
  final SettingsService _settingsService = SettingsService();

  List<VoicePackage> _voicePackages = kDefaultVoicePackages.toList();
  VoicePackage _activePackage = kDefaultVoicePackages.first;
  TtsState _state = TtsState.stopped;

  List<Map<String, String>> _systemVoices = [];

  // 当前朗读的全文，以段落切分
  List<String> _paragraphs = [];
  int _currentParagraphIndex = 0;
  bool _autoPlay = false; // 是否自动顺序播放

  // ──────────────────────────────────────────
  // Getters
  // ──────────────────────────────────────────

  List<VoicePackage> get voicePackages => _voicePackages;
  VoicePackage get activePackage => _activePackage;
  TtsState get state => _state;
  bool get isPlaying => _state == TtsState.playing;
  bool get isPaused => _state == TtsState.paused;
  bool get isStopped => _state == TtsState.stopped;
  List<Map<String, String>> get systemVoices => _systemVoices;
  int get currentParagraphIndex => _currentParagraphIndex;
  int get totalParagraphs => _paragraphs.length;

  // ──────────────────────────────────────────
  // 初始化
  // ──────────────────────────────────────────

  Future<void> initialize() async {
    await _settingsService.init();
    await _ttsService.initialize();

    _voicePackages = await _settingsService.loadVoicePackages();
    final activeId = await _settingsService.loadActiveVoiceId();
    _activePackage = _voicePackages.firstWhere(
      (v) => v.id == activeId,
      orElse: () => _voicePackages.first,
    );

    await _ttsService.applyVoicePackage(_activePackage);

    _ttsService.onStateChanged = (state) {
      _state = state;
      notifyListeners();
    };

    _ttsService.onComplete = () {
      _state = TtsState.stopped;
      if (_autoPlay) {
        _playNextParagraph();
      }
      notifyListeners();
    };

    _ttsService.onWordBoundary = (start, end) {
      // 外部可订阅
    };

    // 获取系统voices列表
    _systemVoices = await _ttsService.getAvailableVoices();
    notifyListeners();
  }

  // ──────────────────────────────────────────
  // 播放控制
  // ──────────────────────────────────────────

  /// 设置全文并从指定位置开始朗读
  Future<void> startReading(String fullText, {int startCharOffset = 0}) async {
    // 按段落分割
    _paragraphs = _splitIntoParagraphs(fullText);
    _autoPlay = true;

    // 找到startCharOffset对应的段落
    int charCount = 0;
    _currentParagraphIndex = 0;
    for (int i = 0; i < _paragraphs.length; i++) {
      if (charCount + _paragraphs[i].length >= startCharOffset) {
        _currentParagraphIndex = i;
        break;
      }
      charCount += _paragraphs[i].length;
    }

    await _speakCurrentParagraph(charCount);
    notifyListeners();
  }

  Future<void> _speakCurrentParagraph(int charOffset) async {
    if (_currentParagraphIndex >= _paragraphs.length) {
      _autoPlay = false;
      _state = TtsState.stopped;
      notifyListeners();
      return;
    }
    final para = _paragraphs[_currentParagraphIndex];
    if (para.trim().isEmpty) {
      _currentParagraphIndex++;
      await _speakCurrentParagraph(charOffset + para.length);
      return;
    }
    await _ttsService.speak(para, charOffset: charOffset);
  }

  Future<void> _playNextParagraph() async {
    if (!_autoPlay) return;
    _currentParagraphIndex++;
    int charOffset = 0;
    for (int i = 0; i < _currentParagraphIndex; i++) {
      if (i < _paragraphs.length) charOffset += _paragraphs[i].length;
    }
    await _speakCurrentParagraph(charOffset);
    notifyListeners();
  }

  Future<void> pause() async {
    _autoPlay = false;
    await _ttsService.pause();
  }

  Future<void> resume() async {
    _autoPlay = true;
    if (_state == TtsState.paused) {
      await _ttsService.resume();
    } else if (_state == TtsState.stopped && _paragraphs.isNotEmpty) {
      int charOffset = 0;
      for (int i = 0; i < _currentParagraphIndex; i++) {
        if (i < _paragraphs.length) charOffset += _paragraphs[i].length;
      }
      await _speakCurrentParagraph(charOffset);
    }
  }

  Future<void> stop() async {
    _autoPlay = false;
    await _ttsService.stop();
    notifyListeners();
  }

  Future<void> playPrevParagraph() async {
    if (_currentParagraphIndex > 0) {
      _currentParagraphIndex--;
    }
    _autoPlay = true;
    int charOffset = 0;
    for (int i = 0; i < _currentParagraphIndex; i++) {
      if (i < _paragraphs.length) charOffset += _paragraphs[i].length;
    }
    await _ttsService.stop();
    await _speakCurrentParagraph(charOffset);
    notifyListeners();
  }

  Future<void> playNextParagraph() async {
    _autoPlay = true;
    await _ttsService.stop();
    await _playNextParagraph();
  }

  // ──────────────────────────────────────────
  // 语音包管理
  // ──────────────────────────────────────────

  Future<void> switchVoicePackage(VoicePackage pkg) async {
    _activePackage = pkg;
    await _ttsService.applyVoicePackage(pkg);
    await _settingsService.saveActiveVoiceId(pkg.id);
    notifyListeners();
  }

  Future<void> addVoicePackage(VoicePackage pkg) async {
    _voicePackages.add(pkg);
    await _settingsService.saveVoicePackages(_voicePackages);
    notifyListeners();
  }

  Future<void> removeVoicePackage(String id) async {
    _voicePackages.removeWhere((v) => v.id == id && !v.isBuiltIn);
    if (_activePackage.id == id) {
      _activePackage = _voicePackages.first;
      await _ttsService.applyVoicePackage(_activePackage);
    }
    await _settingsService.saveVoicePackages(_voicePackages);
    notifyListeners();
  }

  Future<void> updateVoicePackage(VoicePackage pkg) async {
    final idx = _voicePackages.indexWhere((v) => v.id == pkg.id);
    if (idx >= 0) _voicePackages[idx] = pkg;
    if (_activePackage.id == pkg.id) {
      _activePackage = pkg;
      await _ttsService.applyVoicePackage(pkg);
    }
    await _settingsService.saveVoicePackages(_voicePackages);
    notifyListeners();
  }

  // ──────────────────────────────────────────
  // 工具
  // ──────────────────────────────────────────

  List<String> _splitIntoParagraphs(String text) {
    // 按空行或换行符分割段落，过滤空段
    return text
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  @override
  void dispose() {
    _ttsService.dispose();
    super.dispose();
  }
}
