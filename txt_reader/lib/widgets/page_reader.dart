import 'package:flutter/material.dart';

import '../models/reading_settings.dart';

/// 翻页阅读组件（仿书本翻页效果）
class PageReader extends StatefulWidget {
  final List<String> pages;
  final ReadingSettings settings;
  final int initialPage;
  final void Function(int page) onPageChanged;
  final void Function(int charsPerPage) onPageSizeCalculated;

  const PageReader({
    super.key,
    required this.pages,
    required this.settings,
    required this.initialPage,
    required this.onPageChanged,
    required this.onPageSizeCalculated,
  });

  @override
  State<PageReader> createState() => _PageReaderState();
}

class _PageReaderState extends State<PageReader> {
  late PageController _pageCtrl;
  int _currentPage = 0;
  bool _sizeCalculated = false;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage;
    _pageCtrl = PageController(initialPage: widget.initialPage);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final safeArea = MediaQuery.of(context).padding;
    final cfg = widget.settings.themeConfig;

    // 计算分页大小
    if (!_sizeCalculated) {
      _sizeCalculated = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final charsPerPage = _estimateCharsPerPage(
          width: size.width - 40,
          height: size.height -
              safeArea.top -
              safeArea.bottom -
              72 -  // top bar
              120,  // bottom bar
          fontSize: widget.settings.fontSize,
          lineHeight: widget.settings.lineHeight,
        );
        widget.onPageSizeCalculated(charsPerPage);
      });
    }

    if (widget.pages.isEmpty) {
      return Container(
        color: cfg.background,
        child: Center(
          child: Text('正在分页...',
              style: TextStyle(color: cfg.text)),
        ),
      );
    }

    return Stack(
      children: [
        // 页面内容
        PageView.builder(
          controller: _pageCtrl,
          itemCount: widget.pages.length,
          onPageChanged: (page) {
            setState(() => _currentPage = page);
            widget.onPageChanged(page);
          },
          itemBuilder: (context, index) {
            return _PageContent(
              text: widget.pages[index],
              settings: widget.settings,
              safeArea: safeArea,
            );
          },
        ),
        // 页码指示器
        Positioned(
          bottom: safeArea.bottom + 88,
          left: 0,
          right: 0,
          child: _PageIndicator(
            current: _currentPage,
            total: widget.pages.length,
            textColor: cfg.secondaryText,
          ),
        ),
        // 左右翻页点击区域（宽60px两侧）
        Positioned(
          left: 0,
          top: safeArea.top + 72,
          bottom: safeArea.bottom + 88,
          width: 60,
          child: GestureDetector(
            onTap: _prevPage,
            behavior: HitTestBehavior.translucent,
            child: const SizedBox.expand(),
          ),
        ),
        Positioned(
          right: 0,
          top: safeArea.top + 72,
          bottom: safeArea.bottom + 88,
          width: 60,
          child: GestureDetector(
            onTap: _nextPage,
            behavior: HitTestBehavior.translucent,
            child: const SizedBox.expand(),
          ),
        ),
      ],
    );
  }

  void _prevPage() {
    if (_currentPage > 0) {
      _pageCtrl.previousPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut);
    }
  }

  void _nextPage() {
    if (_currentPage < widget.pages.length - 1) {
      _pageCtrl.nextPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut);
    }
  }

  int _estimateCharsPerPage({
    required double width,
    required double height,
    required double fontSize,
    required double lineHeight,
  }) {
    // CJK字符宽度约等于fontSize，行高=fontSize*lineHeight
    final charsPerLine = (width / fontSize).floor();
    final linesPerPage =
        (height / (fontSize * lineHeight)).floor();
    return (charsPerLine * linesPerPage * 0.9).toInt().clamp(200, 2000);
  }
}

// ──────────────────────────────────────────
// 单页内容
// ──────────────────────────────────────────

class _PageContent extends StatelessWidget {
  final String text;
  final ReadingSettings settings;
  final EdgeInsets safeArea;

  const _PageContent({
    required this.text,
    required this.settings,
    required this.safeArea,
  });

  @override
  Widget build(BuildContext context) {
    final cfg = settings.themeConfig;
    return Container(
      color: cfg.background,
      padding: EdgeInsets.fromLTRB(
          20, safeArea.top + 76, 20, safeArea.bottom + 96),
      child: Text(
        text,
        style: TextStyle(
          fontSize: settings.fontSize,
          height: settings.lineHeight,
          color: cfg.text,
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────
// 页码指示器
// ──────────────────────────────────────────

class _PageIndicator extends StatelessWidget {
  final int current;
  final int total;
  final Color textColor;

  const _PageIndicator({
    required this.current,
    required this.total,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '${current + 1} / $total',
        style: TextStyle(
          fontSize: 12,
          color: textColor,
        ),
      ),
    );
  }
}
