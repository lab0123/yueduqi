import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../models/reading_settings.dart';
import '../providers/reader_provider.dart';
import '../providers/tts_provider.dart';
import '../services/tts_service.dart';
import '../widgets/scroll_reader.dart';
import '../widgets/page_reader.dart';
import '../widgets/tts_control_bar.dart';
import 'settings_screen.dart';

class ReaderScreen extends StatefulWidget {
  final Book book;
  const ReaderScreen({super.key, required this.book});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  bool _showUI = true;
  bool _loadStarted = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadBook());
  }

  Future<void> _loadBook() async {
    if (_loadStarted) return;
    _loadStarted = true;
    final readerProvider = context.read<ReaderProvider>();
    await readerProvider.openBook(widget.book);
  }

  @override
  void dispose() {
    context.read<TtsProvider>().stop();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual,
        overlays: SystemUiOverlay.values);
    super.dispose();
  }

  void _toggleUI() {
    setState(() => _showUI = !_showUI);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<ReaderProvider, TtsProvider>(
      builder: (context, reader, tts, _) {
        final cfg = reader.settings.themeConfig;

        return Scaffold(
          backgroundColor: cfg.background,
          body: reader.isLoading
              ? _buildLoading(cfg)
              : reader.errorMessage != null
                  ? _buildError(reader.errorMessage!, cfg)
                  : GestureDetector(
                      onTap: _toggleUI,
                      child: Stack(
                        children: [
                          // 主阅读区域
                          _buildReadingArea(reader, tts, cfg),
                          // 顶部工具栏
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeInOut,
                            top: _showUI ? 0 : -120,
                            left: 0,
                            right: 0,
                            child: _buildTopBar(reader, cfg),
                          ),
                          // 底部TTS控制栏
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeInOut,
                            bottom: _showUI ? 0 : -180,
                            left: 0,
                            right: 0,
                            child: TtsControlBar(
                              reader: reader,
                              tts: tts,
                              themeConfig: cfg,
                            ),
                          ),
                        ],
                      ),
                    ),
        );
      },
    );
  }

  // ──────────────────────────────────────────
  // 阅读区域路由
  // ──────────────────────────────────────────

  Widget _buildReadingArea(
      ReaderProvider reader, TtsProvider tts, themeConfig) {
    if (reader.settings.readingMode == ReadingMode.scroll) {
      return ScrollReader(
        text: reader.currentText,
        settings: reader.settings,
        initialPosition: reader.currentBook?.currentPosition ?? 0,
        highlightStart: reader.highlightStart,
        highlightEnd: reader.highlightEnd,
        onPositionChanged: (pos) => reader.saveProgress(position: pos),
      );
    } else {
      return PageReader(
        pages: reader.pages,
        settings: reader.settings,
        initialPage: reader.currentBook?.currentPage ?? 0,
        onPageChanged: (page) => reader.saveProgress(page: page),
        onPageSizeCalculated: (charsPerPage) =>
            reader.buildPagesWithSize(charsPerPage),
      );
    }
  }

  // ──────────────────────────────────────────
  // 顶部工具栏
  // ──────────────────────────────────────────

  Widget _buildTopBar(ReaderProvider reader, themeConfig) {
    final bgColor = themeConfig.background.withOpacity(0.95);
    final textColor = themeConfig.text;
    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            IconButton(
              icon: Icon(Icons.arrow_back_ios_new, color: textColor, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            Expanded(
              child: Text(
                reader.currentBook?.title ?? widget.book.title,
                style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // 阅读模式切换
            IconButton(
              icon: Icon(
                reader.settings.readingMode == ReadingMode.scroll
                    ? Icons.auto_stories
                    : Icons.view_stream,
                color: textColor,
                size: 22,
              ),
              tooltip: reader.settings.readingMode == ReadingMode.scroll
                  ? '切换到翻页模式'
                  : '切换到滑动模式',
              onPressed: () {
                final newMode =
                    reader.settings.readingMode == ReadingMode.scroll
                        ? ReadingMode.pageTurn
                        : ReadingMode.scroll;
                reader.updateSettings(
                    reader.settings.copyWith(readingMode: newMode));
              },
            ),
            // 设置
            IconButton(
              icon: Icon(Icons.settings_outlined, color: textColor, size: 22),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoading(themeConfig) {
    return Scaffold(
      backgroundColor: themeConfig.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
                color: themeConfig.text.withOpacity(0.5)),
            const SizedBox(height: 16),
            Text('正在加载文件...',
                style: TextStyle(color: themeConfig.text)),
          ],
        ),
      ),
    );
  }

  Widget _buildError(String msg, themeConfig) {
    return Scaffold(
      backgroundColor: themeConfig.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline,
                color: themeConfig.text.withOpacity(0.5), size: 56),
            const SizedBox(height: 16),
            Text(msg,
                style: TextStyle(color: themeConfig.text),
                textAlign: TextAlign.center),
            const SizedBox(height: 24),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('返回'),
            ),
          ],
        ),
      ),
    );
  }
}
