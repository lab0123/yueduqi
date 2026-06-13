import 'dart:ui';
import 'package:flutter/material.dart';

/// 阅读模式
enum ReadingMode { scroll, pageTurn }

/// 预设阅读主题
enum ReadingTheme { white, sepia, green, dark, night }

/// 各主题的颜色配置
class ReadingThemeConfig {
  final String name;
  final Color background;
  final Color text;
  final Color secondaryText;

  const ReadingThemeConfig({
    required this.name,
    required this.background,
    required this.text,
    required this.secondaryText,
  });

  static const Map<ReadingTheme, ReadingThemeConfig> configs = {
    ReadingTheme.white: ReadingThemeConfig(
      name: '白纸黑字',
      background: Color(0xFFFFFFF0),
      text: Color(0xFF1A1A1A),
      secondaryText: Color(0xFF666666),
    ),
    ReadingTheme.sepia: ReadingThemeConfig(
      name: '羊皮纸',
      background: Color(0xFFF4ECD8),
      text: Color(0xFF3D2B1F),
      secondaryText: Color(0xFF8B6914),
    ),
    ReadingTheme.green: ReadingThemeConfig(
      name: '护眼绿',
      background: Color(0xFFCCE8CF),
      text: Color(0xFF1A3620),
      secondaryText: Color(0xFF3A6B40),
    ),
    ReadingTheme.dark: ReadingThemeConfig(
      name: '暗夜灰',
      background: Color(0xFF2D2D2D),
      text: Color(0xFFD4D4D4),
      secondaryText: Color(0xFF909090),
    ),
    ReadingTheme.night: ReadingThemeConfig(
      name: '午夜黑',
      background: Color(0xFF0D0D0D),
      text: Color(0xFFB8B8B8),
      secondaryText: Color(0xFF666666),
    ),
  };
}

/// 阅读器设置
class ReadingSettings {
  final ReadingMode readingMode;
  final ReadingTheme theme;
  final double fontSize;
  final double lineHeight;

  const ReadingSettings({
    this.readingMode = ReadingMode.scroll,
    this.theme = ReadingTheme.sepia,
    this.fontSize = 18.0,
    this.lineHeight = 1.8,
  });

  ReadingSettings copyWith({
    ReadingMode? readingMode,
    ReadingTheme? theme,
    double? fontSize,
    double? lineHeight,
  }) {
    return ReadingSettings(
      readingMode: readingMode ?? this.readingMode,
      theme: theme ?? this.theme,
      fontSize: fontSize ?? this.fontSize,
      lineHeight: lineHeight ?? this.lineHeight,
    );
  }

  Map<String, dynamic> toJson() => {
        'readingMode': readingMode.index,
        'theme': theme.index,
        'fontSize': fontSize,
        'lineHeight': lineHeight,
      };

  factory ReadingSettings.fromJson(Map<String, dynamic> json) {
    return ReadingSettings(
      readingMode: ReadingMode.values[json['readingMode'] ?? 0],
      theme: ReadingTheme.values[json['theme'] ?? 1],
      fontSize: (json['fontSize'] ?? 18.0).toDouble(),
      lineHeight: (json['lineHeight'] ?? 1.8).toDouble(),
    );
  }

  ReadingThemeConfig get themeConfig =>
      ReadingThemeConfig.configs[theme]!;
}
