import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/voice_package.dart';
import '../providers/tts_provider.dart';

class VoiceSettingsScreen extends StatefulWidget {
  const VoiceSettingsScreen({super.key});

  @override
  State<VoiceSettingsScreen> createState() => _VoiceSettingsScreenState();
}

class _VoiceSettingsScreenState extends State<VoiceSettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Consumer<TtsProvider>(
      builder: (context, tts, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('语音设置'),
            actions: [
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                tooltip: '添加自定义语音',
                onPressed: () => _showAddVoiceDialog(context, tts),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── 内置语音包 ──
              _SectionHeader(
                icon: Icons.library_music_outlined,
                title: '内置语音包',
                subtitle: '5种免费预设，完全离线可用',
              ),
              const SizedBox(height: 10),
              ...tts.voicePackages
                  .where((v) => v.isBuiltIn)
                  .map((pkg) => _VoiceCard(
                        pkg: pkg,
                        isActive: tts.activePackage.id == pkg.id,
                        onTap: () => tts.switchVoicePackage(pkg),
                        onEdit: () =>
                            _showEditVoiceDialog(context, tts, pkg),
                      )),
              // ── 自定义语音包 ──
              if (tts.voicePackages.any((v) => !v.isBuiltIn)) ...[
                const SizedBox(height: 20),
                _SectionHeader(
                  icon: Icons.tune,
                  title: '自定义语音包',
                  subtitle: '您添加的自定义配置',
                ),
                const SizedBox(height: 10),
                ...tts.voicePackages
                    .where((v) => !v.isBuiltIn)
                    .map((pkg) => _VoiceCard(
                          pkg: pkg,
                          isActive: tts.activePackage.id == pkg.id,
                          onTap: () => tts.switchVoicePackage(pkg),
                          onEdit: () =>
                              _showEditVoiceDialog(context, tts, pkg),
                          onDelete: () => _confirmDelete(context, tts, pkg),
                        )),
              ],
              const SizedBox(height: 24),
              // ── 系统可用voices ──
              _SectionHeader(
                icon: Icons.settings_voice,
                title: '系统TTS声音列表',
                subtitle: '设备上已安装的语音引擎',
              ),
              const SizedBox(height: 10),
              tts.systemVoices.isEmpty
                  ? Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        '未检测到系统TTS声音。\n请在手机"设置 → 语言和输入法 → 文字转语音"中下载离线语音包。',
                        style: TextStyle(fontSize: 13),
                      ),
                    )
                  : _SystemVoiceList(voices: tts.systemVoices),
              const SizedBox(height: 24),
              // ── 帮助说明 ──
              _HelpCard(),
            ],
          ),
        );
      },
    );
  }

  // ──────────────────────────────────────────
  // 对话框
  // ──────────────────────────────────────────

  void _showAddVoiceDialog(BuildContext context, TtsProvider tts) {
    _showVoiceEditorDialog(
      context: context,
      tts: tts,
      title: '添加自定义语音',
      initial: VoicePackage(
        id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
        name: '自定义语音',
        description: '我的自定义配置',
        icon: '🎵',
        language: 'zh-CN',
        speed: 1.0,
        pitch: 1.0,
        volume: 1.0,
      ),
      onSave: (pkg) => tts.addVoicePackage(pkg),
    );
  }

  void _showEditVoiceDialog(
      BuildContext context, TtsProvider tts, VoicePackage pkg) {
    _showVoiceEditorDialog(
      context: context,
      tts: tts,
      title: pkg.isBuiltIn ? '调整语音参数' : '编辑语音包',
      initial: pkg,
      onSave: (updated) => tts.updateVoicePackage(updated),
    );
  }

  void _confirmDelete(
      BuildContext context, TtsProvider tts, VoicePackage pkg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('删除语音包'),
        content: Text('确定删除"${pkg.name}"吗？'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消')),
          FilledButton(
            onPressed: () {
              tts.removeVoicePackage(pkg.id);
              Navigator.pop(context);
            },
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  void _showVoiceEditorDialog({
    required BuildContext context,
    required TtsProvider tts,
    required String title,
    required VoicePackage initial,
    required void Function(VoicePackage) onSave,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _VoiceEditorSheet(
        title: title,
        initial: initial,
        systemVoices: tts.systemVoices,
        onSave: (pkg) {
          onSave(pkg);
          Navigator.pop(context);
        },
      ),
    );
  }
}

// ──────────────────────────────────────────
// 语音卡片
// ──────────────────────────────────────────

class _VoiceCard extends StatelessWidget {
  final VoicePackage pkg;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  const _VoiceCard({
    required this.pkg,
    required this.isActive,
    required this.onTap,
    required this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isActive
              ? colorScheme.primary
              : colorScheme.outlineVariant,
          width: isActive ? 2 : 1,
        ),
      ),
      color: isActive
          ? colorScheme.primaryContainer.withOpacity(0.3)
          : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // 图标
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isActive
                      ? colorScheme.primaryContainer
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Center(
                    child: Text(pkg.icon,
                        style: const TextStyle(fontSize: 22))),
              ),
              const SizedBox(width: 12),
              // 信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(pkg.name,
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: isActive
                                    ? colorScheme.primary
                                    : null)),
                        if (isActive) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text('使用中',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10)),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(pkg.description,
                        style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.outline)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _ParamChip(
                            label: '速度 ${pkg.speed.toStringAsFixed(1)}x'),
                        const SizedBox(width: 6),
                        _ParamChip(
                            label: '音调 ${pkg.pitch.toStringAsFixed(1)}'),
                        const SizedBox(width: 6),
                        _ParamChip(
                            label: pkg.language),
                      ],
                    ),
                  ],
                ),
              ),
              // 操作按钮
              IconButton(
                icon: const Icon(Icons.tune, size: 20),
                onPressed: onEdit,
              ),
              if (onDelete != null)
                IconButton(
                  icon: Icon(Icons.delete_outline,
                      size: 20,
                      color: colorScheme.error),
                  onPressed: onDelete,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParamChip extends StatelessWidget {
  final String label;
  const _ParamChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 10,
              color: Theme.of(context).colorScheme.outline)),
    );
  }
}

// ──────────────────────────────────────────
// 系统Voices列表
// ──────────────────────────────────────────

class _SystemVoiceList extends StatefulWidget {
  final List<Map<String, String>> voices;
  const _SystemVoiceList({required this.voices});

  @override
  State<_SystemVoiceList> createState() => _SystemVoiceListState();
}

class _SystemVoiceListState extends State<_SystemVoiceList> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final shown = _expanded
        ? widget.voices
        : widget.voices.take(5).toList();
    return Column(
      children: [
        ...shown.map((v) => ListTile(
              dense: true,
              leading: const Icon(Icons.record_voice_over, size: 18),
              title: Text(v['name'] ?? ''),
              subtitle: Text(v['locale'] ?? ''),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 8),
            )),
        if (widget.voices.length > 5)
          TextButton(
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Text(_expanded
                ? '收起'
                : '查看全部 ${widget.voices.length} 个声音'),
          ),
      ],
    );
  }
}

// ──────────────────────────────────────────
// 语音编辑底部弹窗
// ──────────────────────────────────────────

class _VoiceEditorSheet extends StatefulWidget {
  final String title;
  final VoicePackage initial;
  final List<Map<String, String>> systemVoices;
  final void Function(VoicePackage) onSave;

  const _VoiceEditorSheet({
    required this.title,
    required this.initial,
    required this.systemVoices,
    required this.onSave,
  });

  @override
  State<_VoiceEditorSheet> createState() => _VoiceEditorSheetState();
}

class _VoiceEditorSheetState extends State<_VoiceEditorSheet> {
  late TextEditingController _nameCtrl;
  late TextEditingController _descCtrl;
  late String _icon;
  late String _language;
  late double _speed;
  late double _pitch;
  late double _volume;
  String? _systemVoiceName;

  final _languages = [
    {'code': 'zh-CN', 'name': '中文（普通话）'},
    {'code': 'zh-TW', 'name': '中文（台湾）'},
    {'code': 'zh-HK', 'name': '中文（粤语）'},
    {'code': 'en-US', 'name': '英语（美国）'},
    {'code': 'en-GB', 'name': '英语（英国）'},
    {'code': 'ja-JP', 'name': '日语'},
    {'code': 'ko-KR', 'name': '韩语'},
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    _nameCtrl = TextEditingController(text: p.name);
    _descCtrl = TextEditingController(text: p.description);
    _icon = p.icon;
    _language = p.language;
    _speed = p.speed;
    _pitch = p.pitch;
    _volume = p.volume;
    _systemVoiceName = p.systemVoiceName;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(widget.title,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold)),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    widget.onSave(widget.initial.copyWith(
                      name: _nameCtrl.text.isEmpty
                          ? widget.initial.name
                          : _nameCtrl.text,
                      description: _descCtrl.text,
                      icon: _icon,
                      language: _language,
                      speed: _speed,
                      pitch: _pitch,
                      volume: _volume,
                      systemVoiceName: _systemVoiceName,
                    ));
                  },
                  child: const Text('保存'),
                ),
              ],
            ),
            const Divider(),
            // 名称
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: '语音名称',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            // 描述
            TextField(
              controller: _descCtrl,
              decoration: const InputDecoration(
                labelText: '描述',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 16),
            // 语言
            DropdownButtonFormField<String>(
              value: _language,
              decoration: const InputDecoration(
                labelText: '语言',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: _languages.map((l) => DropdownMenuItem(
                    value: l['code'],
                    child: Text(l['name']!),
                  )).toList(),
              onChanged: (v) => setState(() => _language = v!),
            ),
            // 系统voice选择
            if (widget.systemVoices.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                value: _systemVoiceName,
                decoration: const InputDecoration(
                  labelText: '系统声音（可选）',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem(
                      value: null, child: Text('使用默认声音')),
                  ...widget.systemVoices.map((v) => DropdownMenuItem(
                        value: v['name'],
                        child: Text(
                            '${v['name']} (${v['locale']})',
                            overflow: TextOverflow.ellipsis),
                      )),
                ],
                onChanged: (v) => setState(() => _systemVoiceName = v),
              ),
            ],
            const SizedBox(height: 16),
            // 语速
            _SliderRow(
              label: '语速',
              value: _speed,
              min: 0.3,
              max: 2.0,
              onChanged: (v) => setState(() => _speed = v),
              display: '${_speed.toStringAsFixed(2)}x',
            ),
            // 音调
            _SliderRow(
              label: '音调',
              value: _pitch,
              min: 0.3,
              max: 2.0,
              onChanged: (v) => setState(() => _pitch = v),
              display: _pitch.toStringAsFixed(2),
            ),
            // 音量
            _SliderRow(
              label: '音量',
              value: _volume,
              min: 0.1,
              max: 1.0,
              onChanged: (v) => setState(() => _volume = v),
              display: '${(_volume * 100).toInt()}%',
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final String display;

  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.display,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
            width: 40,
            child: Text(label, style: const TextStyle(fontSize: 13))),
        Expanded(
          child: Slider(
            value: value,
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(display,
              style: const TextStyle(fontSize: 12),
              textAlign: TextAlign.center),
        ),
      ],
    );
  }
}

// ──────────────────────────────────────────
// 分区标题
// ──────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _SectionHeader(
      {required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, color: colorScheme.primary, size: 20),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 15)),
            Text(subtitle,
                style: TextStyle(
                    fontSize: 12, color: colorScheme.outline)),
          ],
        ),
      ],
    );
  }
}

// ──────────────────────────────────────────
// 帮助卡片
// ──────────────────────────────────────────

class _HelpCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: Colors.blue, size: 18),
              SizedBox(width: 6),
              Text('如何添加更多离线语音？',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.blue)),
            ],
          ),
          SizedBox(height: 8),
          Text(
            '1. 打开手机"设置"\n'
            '2. 进入"语言和输入法" → "文字转语音输出"\n'
            '3. 选择 Google TTS / 三星TTS 等引擎\n'
            '4. 点击"安装声音数据"下载中文离线包\n'
            '5. 回到本应用，系统声音列表会自动更新',
            style: TextStyle(fontSize: 12, height: 1.6),
          ),
        ],
      ),
    );
  }
}
