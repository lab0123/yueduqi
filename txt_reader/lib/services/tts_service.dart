import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/voice_package.dart';

enum TtsState { playing, paused, stopped, error }

/// TTS语音合成服务（离线，使用设备系统TTS引擎）
/// - Android: Google TTS / 三星TTS（支持离线）
/// - iOS: AVSpeechSynthesizer（系统原生，完全离线）
class TtsService {
  final FlutterTts _tts = FlutterTts();

  TtsState _state = TtsState.stopped;
  TtsState get state => _state;

  VoicePackage? _currentPackage;
  VoicePackage? get currentPackage => _currentPackage;

  // 回调
  void Function(TtsState)? onStateChanged;
  void Function(int start, int end)? onWordBoundary;
  void Function(double progress)? onProgress; // 0.0~1.0，播完整段
  void Function()? onComplete;

  // 当前朗读段落信息
  String _currentText = '';
  int _currentCharOffset = 0; // 在全文中的偏移

  Future<void> initialize() async {
    await _tts.setSharedInstance(true);

    _tts.setStartHandler(() {
      _state = TtsState.playing;
      onStateChanged?.call(_state);
    });

    _tts.setPauseHandler(() {
      _state = TtsState.paused;
      onStateChanged?.call(_state);
    });

    _tts.setContinueHandler(() {
      _state = TtsState.playing;
      onStateChanged?.call(_state);
    });

    _tts.setCompletionHandler(() {
      _state = TtsState.stopped;
      onStateChanged?.call(_state);
      onComplete?.call();
    });

    _tts.setErrorHandler((msg) {
      _state = TtsState.error;
      onStateChanged?.call(_state);
    });

    // 进度回调（Android 有效，iOS 只有 word boundary）
    _tts.setProgressHandler((text, start, end, word) {
      if (_currentText.isNotEmpty) {
        final progress = end / _currentText.length;
        onProgress?.call(progress.clamp(0.0, 1.0));
      }
      onWordBoundary?.call(_currentCharOffset + start, _currentCharOffset + end);
    });

    // 默认中文
    await _tts.setLanguage('zh-CN');
    await _tts.setSpeechRate(0.9);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);
  }

  // ──────────────────────────────────────────
  // 语音包管理
  // ──────────────────────────────────────────

  /// 获取系统TTS引擎中可用的所有voices
  Future<List<Map<String, String>>> getAvailableVoices() async {
    try {
      final voices = await _tts.getVoices as List?;
      if (voices == null) return [];
      return voices
          .map<Map<String, String>>((v) => {
                'name': (v['name'] ?? '').toString(),
                'locale': (v['locale'] ?? '').toString(),
              })
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// 获取系统支持的所有语言
  Future<List<String>> getAvailableLanguages() async {
    try {
      final langs = await _tts.getLanguages as List?;
      return langs?.map((l) => l.toString()).toList() ?? [];
    } catch (_) {
      return [];
    }
  }

  /// 应用语音包配置
  Future<void> applyVoicePackage(VoicePackage pkg) async {
    _currentPackage = pkg;
    await _tts.setLanguage(pkg.language);
    await _tts.setSpeechRate(pkg.speed);
    await _tts.setPitch(pkg.pitch);
    await _tts.setVolume(pkg.volume);

    // 尝试设置指定系统voice（Android / iOS）
    if (pkg.systemVoiceName != null && pkg.systemVoiceName!.isNotEmpty) {
      try {
        await _tts.setVoice({
          'name': pkg.systemVoiceName!,
          'locale': pkg.language,
        });
      } catch (_) {
        // 设备上没有该voice，使用默认voice
      }
    }
  }

  // ──────────────────────────────────────────
  // 播放控制
  // ──────────────────────────────────────────

  /// 朗读指定文本（一次最多传入一段，避免超时）
  Future<void> speak(String text, {int charOffset = 0}) async {
    if (text.trim().isEmpty) return;
    _currentText = text;
    _currentCharOffset = charOffset;
    await _tts.speak(text);
  }

  /// 暂停
  Future<void> pause() async {
    await _tts.pause();
  }

  /// 继续（部分平台不支持，等效于从头重新speak）
  Future<void> resume() async {
    final result = await _tts.continueHandler;
    if (result == null || result == 0) {
      // 部分平台不支持resume，重新speak
      if (_currentText.isNotEmpty) {
        await speak(_currentText, charOffset: _currentCharOffset);
      }
    }
  }

  /// 停止
  Future<void> stop() async {
    await _tts.stop();
    _state = TtsState.stopped;
    _currentText = '';
  }

  // ──────────────────────────────────────────
  // 参数快捷调整
  // ──────────────────────────────────────────

  Future<void> setSpeed(double speed) async {
    await _tts.setSpeechRate(speed.clamp(0.1, 2.0));
  }

  Future<void> setPitch(double pitch) async {
    await _tts.setPitch(pitch.clamp(0.1, 2.0));
  }

  Future<void> setVolume(double volume) async {
    await _tts.setVolume(volume.clamp(0.0, 1.0));
  }

  void dispose() {
    _tts.stop();
  }
}
