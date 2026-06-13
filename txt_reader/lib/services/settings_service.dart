import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/book.dart';
import '../models/reading_settings.dart';
import '../models/voice_package.dart';

class SettingsService {
  static const _keyReadingSettings = 'reading_settings';
  static const _keyVoicePackages = 'voice_packages';
  static const _keyActiveVoiceId = 'active_voice_id';
  static const _keyRecentBooks = 'recent_books';
  static const _keyBookProgress = 'book_progress_';

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ──────────────────────────────────────────
  // 阅读设置
  // ──────────────────────────────────────────

  Future<ReadingSettings> loadReadingSettings() async {
    final json = _prefs.getString(_keyReadingSettings);
    if (json == null) return const ReadingSettings();
    try {
      return ReadingSettings.fromJson(jsonDecode(json));
    } catch (_) {
      return const ReadingSettings();
    }
  }

  Future<void> saveReadingSettings(ReadingSettings settings) async {
    await _prefs.setString(
        _keyReadingSettings, jsonEncode(settings.toJson()));
  }

  // ──────────────────────────────────────────
  // 语音包
  // ──────────────────────────────────────────

  Future<List<VoicePackage>> loadVoicePackages() async {
    final json = _prefs.getString(_keyVoicePackages);
    if (json == null) return kDefaultVoicePackages.toList();
    try {
      final list = jsonDecode(json) as List;
      final saved = list.map((e) => VoicePackage.fromJson(e)).toList();
      // 合并：内置包用代码定义，用户自定义包从存储读取
      final custom = saved.where((v) => !v.isBuiltIn).toList();
      return [...kDefaultVoicePackages, ...custom];
    } catch (_) {
      return kDefaultVoicePackages.toList();
    }
  }

  Future<void> saveVoicePackages(List<VoicePackage> packages) async {
    // 只持久化用户自定义包
    final custom = packages.where((v) => !v.isBuiltIn).toList();
    await _prefs.setString(
        _keyVoicePackages, jsonEncode(custom.map((v) => v.toJson()).toList()));
  }

  Future<String> loadActiveVoiceId() async {
    return _prefs.getString(_keyActiveVoiceId) ??
        kDefaultVoicePackages.first.id;
  }

  Future<void> saveActiveVoiceId(String id) async {
    await _prefs.setString(_keyActiveVoiceId, id);
  }

  // ──────────────────────────────────────────
  // 最近阅读
  // ──────────────────────────────────────────

  Future<List<Book>> loadRecentBooks() async {
    final json = _prefs.getString(_keyRecentBooks);
    if (json == null) return [];
    try {
      final list = jsonDecode(json) as List;
      return list.map((e) => Book.fromJson(e)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveRecentBooks(List<Book> books) async {
    // 最多保存50本
    final toSave = books.take(50).toList();
    await _prefs.setString(
        _keyRecentBooks, jsonEncode(toSave.map((b) => b.toJson()).toList()));
  }

  // ──────────────────────────────────────────
  // 阅读进度（按书籍ID独立存储）
  // ──────────────────────────────────────────

  Future<void> saveBookProgress(Book book) async {
    await _prefs.setString(
      '$_keyBookProgress${book.id}',
      jsonEncode({
        'currentPosition': book.currentPosition,
        'currentPage': book.currentPage,
        'totalChars': book.totalChars,
        'lastOpenedAt': book.lastOpenedAt.millisecondsSinceEpoch,
      }),
    );
  }

  Future<Map<String, dynamic>?> loadBookProgress(String bookId) async {
    final json = _prefs.getString('$_keyBookProgress$bookId');
    if (json == null) return null;
    try {
      return jsonDecode(json) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}
