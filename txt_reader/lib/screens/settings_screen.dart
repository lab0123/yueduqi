import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/reading_settings.dart';
import '../providers/reader_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ReaderProvider>(
      builder: (context, provider, _) {
        final settings = provider.settings;
        final cfg = settings.themeConfig;
        return Scaffold(
          backgroundColor: cfg.background,
          appBar: AppBar(
            backgroundColor: cfg.background,
            foregroundColor: cfg.text,
            title: Text('阅读设置',
                style: TextStyle(color: cfg.text)),
            elevation: 0,
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // 阅读模式
              _SettingSection(
                title: '阅读模式',
                textColor: cfg.text,
                child: _ModeSelector(
                  current: settings.readingMode,
                  onChanged: (mode) => provider.updateSettings(
                      settings.copyWith(readingMode: mode)),
                  textColor: cfg.text,
                ),
              ),
              const SizedBox(height: 16),
              // 背景主题
              _SettingSection(
                title: '背景主题',
                textColor: cfg.text,
                child: _ThemeSelector(
                  current: settings.theme,
                  onChanged: (theme) => provider.updateSettings(
                      settings.copyWith(theme: theme)),
                ),
              ),
              const SizedBox(height: 16),
              // 字体大小
              _SettingSection(
                title: '字体大小  ${settings.fontSize.toInt()}px',
                textColor: cfg.text,
                child: Slider(
                  value: settings.fontSize,
                  min: 12,
                  max: 32,
                  divisions: 20,
                  activeColor: cfg.text.withOpacity(0.7),
                  inactiveColor: cfg.secondaryText.withOpacity(0.3),
                  onChanged: (v) => provider.updateSettings(
                      settings.copyWith(fontSize: v)),
                ),
              ),
              const SizedBox(height: 16),
              // 行距
              _SettingSection(
                title: '行距  ${settings.lineHeight.toStringAsFixed(1)}x',
                textColor: cfg.text,
                child: Slider(
                  value: settings.lineHeight,
                  min: 1.2,
                  max: 3.0,
                  divisions: 18,
                  activeColor: cfg.text.withOpacity(0.7),
                  inactiveColor: cfg.secondaryText.withOpacity(0.3),
                  onChanged: (v) => provider.updateSettings(
                      settings.copyWith(lineHeight: v)),
                ),
              ),
              const SizedBox(height: 32),
              // 预览文字
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cfg.background,
                  border: Border.all(
                      color: cfg.secondaryText.withOpacity(0.2)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '预览：春眠不觉晓，处处闻啼鸟。夜来风雨声，花落知多少。\n\n'
                  'Preview: The quick brown fox jumps over the lazy dog.',
                  style: TextStyle(
                    fontSize: settings.fontSize,
                    height: settings.lineHeight,
                    color: cfg.text,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SettingSection extends StatelessWidget {
  final String title;
  final Widget child;
  final Color textColor;

  const _SettingSection(
      {required this.title, required this.child, required this.textColor});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: TextStyle(
                color: textColor,
                fontSize: 14,
                fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        child,
      ],
    );
  }
}

// 阅读模式选择器
class _ModeSelector extends StatelessWidget {
  final ReadingMode current;
  final ValueChanged<ReadingMode> onChanged;
  final Color textColor;

  const _ModeSelector(
      {required this.current,
      required this.onChanged,
      required this.textColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _ModeButton(
          icon: Icons.view_stream,
          label: '滑动阅读',
          selected: current == ReadingMode.scroll,
          onTap: () => onChanged(ReadingMode.scroll),
          textColor: textColor,
        ),
        const SizedBox(width: 12),
        _ModeButton(
          icon: Icons.auto_stories,
          label: '翻页阅读',
          selected: current == ReadingMode.pageTurn,
          onTap: () => onChanged(ReadingMode.pageTurn),
          textColor: textColor,
        ),
      ],
    );
  }
}

class _ModeButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color textColor;

  const _ModeButton(
      {required this.icon,
      required this.label,
      required this.selected,
      required this.onTap,
      required this.textColor});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected
                ? textColor.withOpacity(0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? textColor.withOpacity(0.5)
                  : textColor.withOpacity(0.15),
            ),
          ),
          child: Column(
            children: [
              Icon(icon,
                  color: textColor.withOpacity(selected ? 1.0 : 0.4),
                  size: 28),
              const SizedBox(height: 6),
              Text(label,
                  style: TextStyle(
                      color: textColor.withOpacity(selected ? 1.0 : 0.4),
                      fontSize: 13,
                      fontWeight: selected
                          ? FontWeight.bold
                          : FontWeight.normal)),
            ],
          ),
        ),
      ),
    );
  }
}

// 主题选择器
class _ThemeSelector extends StatelessWidget {
  final ReadingTheme current;
  final ValueChanged<ReadingTheme> onChanged;

  const _ThemeSelector({required this.current, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: ReadingTheme.values.map((theme) {
        final cfg = ReadingThemeConfig.configs[theme]!;
        final selected = current == theme;
        return GestureDetector(
          onTap: () => onChanged(theme),
          child: Container(
            width: 70,
            height: 50,
            decoration: BoxDecoration(
              color: cfg.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: selected ? Colors.blue : Colors.grey.shade300,
                width: selected ? 2.5 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('文',
                    style: TextStyle(
                        color: cfg.text,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                Text(cfg.name,
                    style: TextStyle(
                        color: cfg.secondaryText, fontSize: 9)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
