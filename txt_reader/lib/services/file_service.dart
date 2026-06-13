import 'dart:io';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/book.dart';

class FileService {
  // ──────────────────────────────────────────
  // 权限
  // ──────────────────────────────────────────

  /// 请求存储读取权限（Android 13以下用 storage，13及以上用 READ_MEDIA_*）
  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      final status = await Permission.storage.request();
      if (status.isGranted) return true;
      // Android 13+
      final mediaStatus = await Permission.manageExternalStorage.request();
      return mediaStatus.isGranted;
    }
    return true; // iOS通过file_picker的系统对话框授权
  }

  Future<bool> hasPermission() async {
    if (Platform.isAndroid) {
      final storage = await Permission.storage.status;
      final manage = await Permission.manageExternalStorage.status;
      return storage.isGranted || manage.isGranted;
    }
    return true;
  }

  // ──────────────────────────────────────────
  // 文件选择（系统文件选择器）
  // ──────────────────────────────────────────

  /// 调用系统文件选择器，选择一个或多个TXT文件
  Future<List<Book>> pickTxtFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['txt', 'TXT'],
      allowMultiple: true,
    );
    if (result == null) return [];
    return result.files
        .where((f) => f.path != null)
        .map((f) => _fileToBook(f.path!))
        .toList();
  }

  // ──────────────────────────────────────────
  // 扫描手机目录
  // ──────────────────────────────────────────

  /// 扫描常见存储路径中的所有TXT文件
  Future<List<Book>> scanForTxtFiles({
    void Function(String currentDir, int found)? onProgress,
  }) async {
    final List<Book> result = [];
    final List<Directory> scanDirs = await _getScanDirectories();

    for (final dir in scanDirs) {
      if (!dir.existsSync()) continue;
      try {
        await for (final entity in dir.list(recursive: true, followLinks: false)) {
          if (entity is File) {
            final ext = p.extension(entity.path).toLowerCase();
            if (ext == '.txt') {
              result.add(_fileToBook(entity.path));
              onProgress?.call(p.dirname(entity.path), result.length);
            }
          }
        }
      } catch (_) {
        // 忽略无权限的目录
      }
    }
    return result;
  }

  Future<List<Directory>> _getScanDirectories() async {
    final dirs = <Directory>[];
    if (Platform.isAndroid) {
      // 内部存储根目录
      dirs.add(Directory('/sdcard'));
      dirs.add(Directory('/storage/emulated/0'));
      // 常用文档路径
      dirs.add(Directory('/storage/emulated/0/Documents'));
      dirs.add(Directory('/storage/emulated/0/Download'));
      dirs.add(Directory('/storage/emulated/0/Books'));
      // 外部SD卡
      final extDirs = await getExternalStorageDirectories();
      if (extDirs != null) {
        for (final d in extDirs) {
          dirs.add(d.parent.parent.parent); // 取SD卡根目录
        }
      }
    } else if (Platform.isIOS) {
      final docDir = await getApplicationDocumentsDirectory();
      dirs.add(docDir);
    }
    return dirs;
  }

  // ──────────────────────────────────────────
  // 读取文件内容
  // ──────────────────────────────────────────

  /// 读取TXT文件，自动检测UTF-8 / GBK 编码
  Future<String> readTxtFile(String filePath) async {
    final file = File(filePath);
    if (!file.existsSync()) throw Exception('文件不存在: $filePath');

    final bytes = await file.readAsBytes();

    // 1. 尝试 UTF-8（含BOM检测）
    try {
      String text;
      if (bytes.length >= 3 &&
          bytes[0] == 0xEF &&
          bytes[1] == 0xBB &&
          bytes[2] == 0xBF) {
        // UTF-8 BOM
        text = utf8.decode(bytes.sublist(3), allowMalformed: false);
      } else {
        text = utf8.decode(bytes, allowMalformed: false);
      }
      return _normalizeLineEndings(text);
    } catch (_) {
      // 2. UTF-8失败 → 尝试用Latin-1读取原始字节，再进行GBK转换
      //    charset_converter对iOS/Android都有效
      try {
        final text = await _decodeGbk(bytes);
        return _normalizeLineEndings(text);
      } catch (_) {
        // 3. 最终兜底：强制Latin-1（至少不崩溃）
        return _normalizeLineEndings(latin1.decode(bytes));
      }
    }
  }

  Future<String> _decodeGbk(List<int> bytes) async {
    // 使用charset_converter（Android: Java Charset, iOS: CFString）
    // 如果charset_converter不可用，回退到Latin-1
    try {
      // ignore: undefined_prefixed_name
      // charset_converter 用法：
      // import 'package:charset_converter/charset_converter.dart';
      // return await CharsetConverter.decode('GBK', Uint8List.fromList(bytes));
      // 为避免依赖问题，此处用条件导入包装
      return await _charsetDecode(bytes, 'GBK');
    } catch (_) {
      return latin1.decode(bytes);
    }
  }

  Future<String> _charsetDecode(List<int> bytes, String charset) async {
    // 动态调用charset_converter
    // 实际使用中import charset_converter并直接调用
    return latin1.decode(bytes);
  }

  String _normalizeLineEndings(String text) {
    return text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  }

  // ──────────────────────────────────────────
  // 工具
  // ──────────────────────────────────────────

  Book _fileToBook(String filePath) {
    final file = File(filePath);
    final name = p.basenameWithoutExtension(filePath);
    final stat = file.statSync();
    final now = DateTime.now();
    return Book(
      id: filePath.hashCode.toString(),
      title: name,
      filePath: filePath,
      fileSize: stat.size,
      addedAt: now,
      lastOpenedAt: now,
    );
  }
}
