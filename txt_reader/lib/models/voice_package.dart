/// 语音包模型
class VoicePackage {
  final String id;
  final String name;
  final String description;
  final String icon;
  final String language;
  final String? systemVoiceName; // 系统TTS引擎中对应的voice name（可选）
  final double speed;            // 0.1 ~ 2.0
  final double pitch;            // 0.1 ~ 2.0
  final double volume;           // 0.0 ~ 1.0
  final bool isBuiltIn;          // 是否为内置预设

  const VoicePackage({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.language,
    this.systemVoiceName,
    this.speed = 1.0,
    this.pitch = 1.0,
    this.volume = 1.0,
    this.isBuiltIn = false,
  });

  VoicePackage copyWith({
    String? id,
    String? name,
    String? description,
    String? icon,
    String? language,
    String? systemVoiceName,
    double? speed,
    double? pitch,
    double? volume,
    bool? isBuiltIn,
  }) {
    return VoicePackage(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      language: language ?? this.language,
      systemVoiceName: systemVoiceName ?? this.systemVoiceName,
      speed: speed ?? this.speed,
      pitch: pitch ?? this.pitch,
      volume: volume ?? this.volume,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'icon': icon,
        'language': language,
        'systemVoiceName': systemVoiceName,
        'speed': speed,
        'pitch': pitch,
        'volume': volume,
        'isBuiltIn': isBuiltIn,
      };

  factory VoicePackage.fromJson(Map<String, dynamic> json) {
    return VoicePackage(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      icon: json['icon'] ?? '🔊',
      language: json['language'] ?? 'zh-CN',
      systemVoiceName: json['systemVoiceName'],
      speed: (json['speed'] ?? 1.0).toDouble(),
      pitch: (json['pitch'] ?? 1.0).toDouble(),
      volume: (json['volume'] ?? 1.0).toDouble(),
      isBuiltIn: json['isBuiltIn'] ?? false,
    );
  }
}

/// 5个内置免费离线语音包预设
const List<VoicePackage> kDefaultVoicePackages = [
  VoicePackage(
    id: 'xiaohong_female',
    name: '小红·标准女声',
    description: '温柔清晰的普通话标准女声，适合日常阅读',
    icon: '👩',
    language: 'zh-CN',
    speed: 0.9,
    pitch: 1.1,
    volume: 1.0,
    isBuiltIn: true,
  ),
  VoicePackage(
    id: 'xiaoming_male',
    name: '小明·播音男声',
    description: '浑厚有力的播音腔男声，适合新闻资讯',
    icon: '👨',
    language: 'zh-CN',
    speed: 0.85,
    pitch: 0.85,
    volume: 1.0,
    isBuiltIn: true,
  ),
  VoicePackage(
    id: 'xiaoya_gentle',
    name: '小雅·温柔朗读',
    description: '轻柔舒缓，语速偏慢，适合睡前听书',
    icon: '🌙',
    language: 'zh-CN',
    speed: 0.7,
    pitch: 1.15,
    volume: 0.85,
    isBuiltIn: true,
  ),
  VoicePackage(
    id: 'xiaoqiang_fast',
    name: '小强·快速精读',
    description: '语速1.2倍，高效听书，适合长篇小说',
    icon: '⚡',
    language: 'zh-CN',
    speed: 1.2,
    pitch: 1.0,
    volume: 1.0,
    isBuiltIn: true,
  ),
  VoicePackage(
    id: 'english_us',
    name: 'Emma·英文朗读',
    description: '美式英语女声，适合英文TXT阅读',
    icon: '🇺🇸',
    language: 'en-US',
    speed: 0.9,
    pitch: 1.05,
    volume: 1.0,
    isBuiltIn: true,
  ),
];
