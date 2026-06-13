import 'package:flutter/material.dart';

import '../models/reading_settings.dart';

/// 滑动阅读组件
class ScrollReader extends StatefulWidget {
  final String text;
  final ReadingSettings settings;
  final int initialPosition;
  final int highlightStart;
  final int highlightEnd;
  final void Function(int position) onPositionChanged;

  const ScrollReader({
    super.key,
    required this.text,
    required this.settings,
    required this.initialPosition,
    required this.onPositionChanged,
    this.highlightStart = -1,
    this.highlightEnd = -1,
  });

  @override
  State<ScrollReader> createState() => _ScrollReaderState();
}

class _ScrollReaderState extends State<ScrollReader> {
  late ScrollController _scrollCtrl;
  bool _restored = false;

  @override
  void initState() {
    super.initState();
    _scrollCtrl = ScrollController();
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_restored && widget.text.isNotEmpty) {
      _restored = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _restorePosition();
      });
    }
  }

  void _restorePosition() {
    if (!_scrollCtrl.hasClients) return;
    if (widget.initialPosition <= 0) return;
    final maxScroll = _scrollCtrl.position.maxScrollExtent;
    final textLength = widget.text.length;
    if (textLength > 0) {
      final scrollOffset =
          (widget.initialPosition / textLength) * maxScroll;
      _scrollCtrl.jumpTo(scrollOffset.clamp(0.0, maxScroll));
    }
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    final maxScroll = _scrollCtrl.position.maxScrollExtent;
    if (maxScroll <= 0) return;
    final ratio = _scrollCtrl.offset / maxScroll;
    final pos = (ratio * widget.text.length).toInt();
    widget.onPositionChanged(pos);
  }

  @override
  void dispose() {
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.settings.themeConfig;
    final safeArea = MediaQuery.of(context).padding;

    return SingleChildScrollView(
      controller: _scrollCtrl,
      padding: EdgeInsets.fromLTRB(
          20, safeArea.top + 72, 20, safeArea.bottom + 120),
      child: _buildRichText(cfg),
    );
  }

  Widget _buildRichText(themeConfig) {
    if (widget.highlightStart < 0 ||
        widget.highlightEnd < 0 ||
        widget.highlightStart >= widget.text.length) {
      // 无高亮，直接显示
      return Text(
        widget.text,
        style: TextStyle(
          fontSize: widget.settings.fontSize,
          height: widget.settings.lineHeight,
          color: themeConfig.text,
        ),
      );
    }

    // 有TTS高亮，用RichText
    final start =
        widget.highlightStart.clamp(0, widget.text.length);
    final end = widget.highlightEnd.clamp(0, widget.text.length);
    final before = widget.text.substring(0, start);
    final highlight = widget.text.substring(start, end);
    final after = widget.text.substring(end);

    final baseStyle = TextStyle(
      fontSize: widget.settings.fontSize,
      height: widget.settings.lineHeight,
      color: themeConfig.text,
    );

    return RichText(
      text: TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: before),
          TextSpan(
            text: highlight,
            style: baseStyle.copyWith(
              backgroundColor:
                  themeConfig.text.withOpacity(0.15),
              color: themeConfig.text,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(text: after),
        ],
      ),
    );
  }
}
