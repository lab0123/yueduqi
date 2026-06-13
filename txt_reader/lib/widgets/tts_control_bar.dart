import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/reading_settings.dart';
import '../models/voice_package.dart';
import '../providers/reader_provider.dart';
import '../providers/tts_provider.dart';
import '../services/tts_service.dart';
import '../screens/voice_settings_screen.dart';

/// TTS控制栏 — 固定显示在阅读器底部
class TtsControlBar extends StatelessWidget {
  final ReaderProvider reader;
  final TtsProvider tts;
  final ReadingThemeConfig themeConfig;

  const TtsControlBar({
    super.key,
    required this.reader,
    required this.tts,
    required this.themeConfig,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = themeConfig.background.withOpacity(0.95);
    final fgColor = themeConfig.text;
    final safeBottom = MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.10),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(12, 10, 12, safeBottom + 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 第一行：播放进度 + 段落信息
          Row(
            children: [
              Icon(Icons.headphones, color: fgColor.withOpacity(0.5), size: 14),
              const SizedBox(width: 4),
              Text(
                tts.totalParagraphs > 0
                    ? '段落 ${tts.currentParagraphIndex + 1} / ${tts.totalParagraphs}'
                    : '准备朗读',
                style: TextStyle(
                    color: fgColor.withOpacity(0.5), fontSize: 11),
              ),
              const Spacer(),
              // 当前语音包名称
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const VoiceSettingsScreen()),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: fgColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(tts.activePackage.icon,
                          style: const TextStyle(fontSize: 12)),
                      const SizedBox(width: 4),
                      Text(
                        tts.activePackage.name,
                        style: TextStyle(
                            fontSize: 11,
                            color: fgColor.withOpacity(0.6)),
                      ),
                      const SizedBox(width: 2),
                      Icon(Icons.keyboard_arrow_down,
                          size: 14,
                          color: fgColor.withOpacity(0.4)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // 第二行：主控制按钮
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 语速显示（点击调速）
              _SpeedButton(
                  speed: tts.activePackage.speed,
                  fgColor: fgColor,
                  onTap: () => _showSpeedPicker(context, tts)),
              // 上一段
              _ControlButton(
                icon: Icons.skip_previous_rounded,
                color: fgColor,
                size: 28,
                onTap: () => tts.playPrevParagraph(),
              ),
              // 播放/暂停
              _PlayButton(
                state: tts.state,
                fgColor: fgColor,
                bgColor: fgColor.withOpacity(0.12),
                onPlay: () => _startOrResume(reader, tts),
                onPause: () => tts.pause(),
                onStop: () => tts.stop(),
              ),
              // 下一段
              _ControlButton(
                icon: Icons.skip_next_rounded,
                color: fgColor,
                size: 28,
                onTap: () => tts.playNextParagraph(),
              ),
              // 停止
              _ControlButton(
                icon: Icons.stop_circle_outlined,
                color: fgColor.withOpacity(0.6),
                size: 24,
                onTap: () => tts.stop(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _startOrResume(ReaderProvider reader, TtsProvider tts) {
    if (tts.isStopped) {
      // 从当前阅读位置开始朗读
      final text = reader.currentText;
      final pos = reader.currentBook?.currentPosition ?? 0;
      tts.startReading(text, startCharOffset: pos);
    } else {
      tts.resume();
    }
  }

  void _showSpeedPicker(BuildContext context, TtsProvider tts) {
    final speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('朗读语速',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          ...speeds.map((s) {
            final isSelected =
                (tts.activePackage.speed - s).abs() < 0.05;
            return ListTile(
              title: Text('${s}x'),
              trailing: isSelected
                  ? const Icon(Icons.check, color: Colors.blue)
                  : null,
              onTap: () {
                final updated =
                    tts.activePackage.copyWith(speed: s);
                tts.updateVoicePackage(updated);
                Navigator.pop(context);
              },
            );
          }),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────
// 子组件
// ──────────────────────────────────────────

class _PlayButton extends StatelessWidget {
  final TtsState state;
  final Color fgColor;
  final Color bgColor;
  final VoidCallback onPlay;
  final VoidCallback onPause;
  final VoidCallback onStop;

  const _PlayButton({
    required this.state,
    required this.fgColor,
    required this.bgColor,
    required this.onPlay,
    required this.onPause,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    IconData icon;
    VoidCallback action;

    switch (state) {
      case TtsState.playing:
        icon = Icons.pause_rounded;
        action = onPause;
        break;
      case TtsState.paused:
        icon = Icons.play_arrow_rounded;
        action = onPlay;
        break;
      default:
        icon = Icons.play_arrow_rounded;
        action = onPlay;
    }

    return GestureDetector(
      onTap: action,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: bgColor,
          shape: BoxShape.circle,
          border: Border.all(color: fgColor.withOpacity(0.2)),
        ),
        child: Icon(icon, color: fgColor, size: 32),
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final VoidCallback onTap;

  const _ControlButton({
    required this.icon,
    required this.color,
    required this.size,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(icon, color: color, size: size),
      ),
    );
  }
}

class _SpeedButton extends StatelessWidget {
  final double speed;
  final Color fgColor;
  final VoidCallback onTap;

  const _SpeedButton(
      {required this.speed,
      required this.fgColor,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: fgColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          '${speed}x',
          style: TextStyle(
              color: fgColor,
              fontSize: 13,
              fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
