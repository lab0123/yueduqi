import 'dart:io';
import 'package:flutter/foundation.dart';

import '../models/book.dart';
import '../models/reading_settings.dart';
import '../services/file_service.dart';
import '../services/settings_service.dart';

/// 阅读器状态管理
class ReaderProvider extends ChangeNotifier {
  final FileService _fileService = FileService();
  final SettingsService _settingsService = SettingsService();

  // 状态
  List<Book> _recentBooks = [];
  List<Book> _scannedBooks = [];
  Book? _currentBook;
  String _currentText = '';
  List<String> _pages = []; // 翻页模式的分页结果
  ReadingSettings _settings = const ReadingSettings();

  bool _isLoading = false;
  bool _isScanning = false;
  String _scanStatus = '';
  String? _errorMessage;

  // 文字高亮（TTS同步）
  int _highlightStart = -1;
  int _highlightEnd = -1;

  // ──────────────────────────────────────────
  // Getters
  // ──────────────────────────────────────────

  List<Book> get recentBooks => _recentBooks;
  List<Book> get scannedBooks => _scannedBooks;
  Book? get currentBook => _currentBook;
  String get currentText => _currentText;
  List<String> get pages => _pages;
  ReadingSettings get settings => _settings;
  bool get isLoading => _isLoading;
  bool get isScanning => _isScanning;
  String get scanStatus => _scanStatus;
  String? get errorMessage => _errorMessage;
  int get highlightStart => _highlightStart;
  int get highlightEnd => _highlightEnd;

  // ──────────────────────────────────────────
  // 初始化
  // ──────────────────────────────────────────

  Future<void> initialize() async {
    await _settingsService.init();
    _settings = await _settingsService.loadReadingSettings();
    _recentBooks = await _settingsService.loadRecentBooks();
    // 过滤掉已删除的文件
    _recentBooks =
        _recentBooks.where((b) => File(b.filePath).existsSync()).toList();
    notifyListeners();
  }

  // ──────────────────────────────────────────
  // 文件扫描
  // ──────────────────────────────────────────

  Future<void> scanForFiles() async {
    _isScanning = true;
    _scanStatus = '正在请求权限...';
    _errorMessage = null;
    notifyListeners();

    final hasPermission = await _fileService.requestPermission();
    if (!hasPermission) {
      _isScanning = false;
      _errorMessage = '需要存储权限才能扫描文件，请在设置中授权';
      notifyListeners();
      return;
    }

    _scanStatus = '正在扫描...';
    notifyListeners();

    final books = await _fileService.scanForTxtFiles(
      onProgress: (dir, count) {
        _scanStatus = '已找到 $count 个文件...';
        notifyListeners();
      },
    );

    _scannedBooks = books;
    _isScanning = false;
    _scanStatus = '扫描完成，共找到 ${books.length} 个TXT文件';
    notifyListeners();
  }

  Future<void> pickFiles() async {
    final books = await _fileService.pickTxtFiles();
    if (books.isEmpty) return;
    for (final b in books) {
      _addToRecent(b);
    }
    await _settingsService.saveRecentBooks(_recentBooks);
    notifyListeners();
  }

  // ──────────────────────────────────────────
  // 打开书籍
  // ──────────────────────────────────────────

  Future<void> openBook(Book book) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // 读取文本内容
      final text = await _fileService.readTxtFile(book.filePath);
      _currentText = text;

      // 恢复进度
      final progressData =
          await _settingsService.loadBookProgress(book.id);
      _currentBook = book.copyWith(
        totalChars: text.length,
        currentPosition: progressData?['currentPosition'] ?? 0,
        currentPage: progressData?['currentPage'] ?? 0,
        lastOpenedAt: DateTime.now(),
      );

      // 更新最近列表
      _addToRecent(_currentBook!);
      await _settingsService.saveRecentBooks(_recentBooks);

      // 翻页模式预分页
      if (_settings.readingMode == ReadingMode.pageTurn) {
        _buildPages();
      }
    } catch (e) {
      _errorMessage = '无法读取文件: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ──────────────────────────────────────────
  // 分页（翻页模式）
  // ──────────────────────────────────────────

  /// 按指定字符数分页（粗略估算）
  void buildPagesWithSize(int charsPerPage) {
    if (_currentText.isEmpty || charsPerPage <= 0) {
      _pages = [];
      return;
    }
    _pages = [];
    int start = 0;
    while (start < _currentText.length) {
      int end = (start + charsPerPage).clamp(0, _currentText.length);
      // 避免在词中间断行：找最近的换行符
      if (end < _currentText.length) {
        final nlIndex = _currentText.lastIndexOf('\n', end);
        if (nlIndex > start) end = nlIndex + 1;
      }
      _pages.add(_currentText.substring(start, end));
      start = end;
    }
    notifyListeners();
  }

  void _buildPages() {
    // 默认约500字/页
    buildPagesWithSize(500);
  }

  // ──────────────────────────────────────────
  // 进度保存
  // ──────────────────────────────────────────

  Future<void> saveProgress({int? position, int? page}) async {
    if (_currentBook == null) return;
    _currentBook = _currentBook!.copyWith(
      currentPosition: position ?? _currentBook!.currentPosition,
      currentPage: page ?? _currentBook!.currentPage,
    );
    await _settingsService.saveBookProgress(_currentBook!);
    // 同步更新最近列表中的进度
    _addToRecent(_currentBook!);
    await _settingsService.saveRecentBooks(_recentBooks);
  }

  // ──────────────────────────────────────────
  // 设置
  // ──────────────────────────────────────────

  Future<void> updateSettings(ReadingSettings settings) async {
    _settings = settings;
    await _settingsService.saveReadingSettings(settings);
    if (settings.readingMode == ReadingMode.pageTurn && _currentText.isNotEmpty) {
      _buildPages();
    }
    notifyListeners();
  }

  // ──────────────────────────────────────────
  // TTS高亮同步
  // ──────────────────────────────────────────

  void updateHighlight(int start, int end) {
    _highlightStart = start;
    _highlightEnd = end;
    notifyListeners();
  }

  void clearHighlight() {
    _highlightStart = -1;
    _highlightEnd = -1;
    notifyListeners();
  }

  // ──────────────────────────────────────────
  // 辅助
  // ──────────────────────────────────────────

  void _addToRecent(Book book) {
    _recentBooks.removeWhere((b) => b.id == book.id);
    _recentBooks.insert(0, book);
    if (_recentBooks.length > 50) _recentBooks = _recentBooks.take(50).toList();
  }

  void removeFromRecent(String bookId) {
    _recentBooks.removeWhere((b) => b.id == bookId);
    _settingsService.saveRecentBooks(_recentBooks);
    notifyListeners();
  }
}
