# TXT 阅读器 · 离线语音朗读版

一款完全离线运行的 Android / iOS TXT 文件阅读 App，基于 Flutter 开发。

---

## 功能特性

| 功能 | 说明 |
|------|------|
| 📂 文件扫描 | 自动扫描手机存储中的所有 `.txt` 文件 |
| 📖 滑动阅读 | 连续滚动，支持断点续读 |
| 📄 翻页阅读 | 仿书页左右滑动翻页，自动分页 |
| 🎨 5种背景主题 | 白纸黑字 / 羊皮纸 / 护眼绿 / 暗夜灰 / 午夜黑 |
| 🔤 字号 & 行距 | 12px ~ 32px，行距 1.2x ~ 3.0x |
| 🔊 自动语音朗读 | 基于系统 TTS 引擎，完全离线 |
| 🎭 5个内置音色 | 小红女声 / 小明播音腔 / 小雅轻柔 / 小强快读 / Emma英文 |
| ➕ 自定义音色 | 可创建任意数量的自定义语音配置 |
| 📻 朗读控制 | 播放/暂停/停止/上下段/快速调速 |
| 🌐 中文编码 | 自动检测 UTF-8 / GBK / GB2312 编码 |
| 💾 进度保存 | 自动保存每本书的阅读位置 |

---

## 项目结构

```
lib/
├── main.dart                  # 入口
├── app.dart                   # 应用配置
├── models/
│   ├── book.dart              # 书籍模型
│   ├── reading_settings.dart  # 阅读设置（含5种主题）
│   └── voice_package.dart     # 语音包模型（含5个内置预设）
├── services/
│   ├── file_service.dart      # 文件扫描 & 读取
│   ├── tts_service.dart       # TTS语音合成封装
│   └── settings_service.dart  # SharedPreferences持久化
├── providers/
│   ├── reader_provider.dart   # 阅读器状态
│   └── tts_provider.dart      # TTS状态 & 段落播放管理
├── screens/
│   ├── home_screen.dart       # 首页（最近阅读 + 文件扫描）
│   ├── reader_screen.dart     # 阅读器主界面
│   ├── settings_screen.dart   # 阅读设置
│   └── voice_settings_screen.dart # 语音设置（音色管理）
└── widgets/
    ├── scroll_reader.dart     # 滑动阅读组件
    ├── page_reader.dart       # 翻页阅读组件
    └── tts_control_bar.dart   # TTS底部控制栏
```

---

## 快速开始

### 前置要求

- Flutter SDK ≥ 3.3.0
- Android SDK 21+ (Android 5.0+)
- iOS 12+（可选）

### 安装依赖

```bash
cd txt_reader
flutter pub get
```

### 运行

```bash
# 调试模式
flutter run

# 构建 Release APK
flutter build apk --release

# 构建 Release AAB（上架 Play Store）
flutter build appbundle --release
```

---

## TTS 离线语音说明

本 App 使用设备系统 TTS 引擎，**无需联网**：

### Android
- 使用 **Google TTS**（大多数设备预装）
- 进入 `设置 → 语言和输入法 → 文字转语音输出`
- 选择引擎 → 安装中文离线语音包
- 推荐：`zh-CN-Standard-A` / `zh-CN-Standard-B`（Google TTS）

### iOS
- 使用 **AVSpeechSynthesizer**（系统原生）
- 进入 `设置 → 辅助功能 → 朗读内容 → 声音`
- 下载 `普通话（中国大陆）` 增强版离线声音

### 内置5个音色预设

| 音色 | 特点 | 适合场景 |
|------|------|---------|
| 👩 小红·标准女声 | 温柔清晰，语速适中 | 日常阅读 |
| 👨 小明·播音男声 | 浑厚有力，播音腔调 | 新闻资讯 |
| 🌙 小雅·温柔朗读 | 轻柔舒缓，语速偏慢 | 睡前听书 |
| ⚡ 小强·快速精读 | 1.2倍速，高效 | 长篇小说 |
| 🇺🇸 Emma·英文朗读 | 美式英语女声 | 英文TXT |

> 音色实际效果取决于设备安装的 TTS 引擎和声音包。

---

## 添加自定义音色包

1. 在 App 语音设置页点击右上角 `+` 按钮
2. 输入名称、描述，选择语言
3. 调整语速（0.3x ~ 2.0x）、音调（0.3x ~ 2.0x）、音量
4. 可选：从设备已安装声音中指定具体音色
5. 保存即可立即使用

---

## 权限说明

| 权限 | 用途 | 可拒绝 |
|------|------|--------|
| READ_EXTERNAL_STORAGE | 扫描手机中的TXT文件 | 可拒绝，改用手动选择文件 |
| MANAGE_EXTERNAL_STORAGE | Android 11+全目录扫描 | 可拒绝，仅扫描下载/文档目录 |

> **本 App 不联网、不收集数据、不需要账号。**

---

## 已知限制

- TTS 段落高亮同步（iOS）：iOS 的 AVSpeechSynthesizer 仅支持 word boundary，精度较 Android 略低
- GBK 解码：charset_converter 在极少数机型上可能回退到 Latin-1，此时乱码文件建议手动转码为 UTF-8 后导入
- 翻页分页：当前基于字符数估算，混合排版（代码块、长英文单词）可能有少量偏差

---

## License

MIT
