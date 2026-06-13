/// 书籍/文件模型
class Book {
  final String id;
  final String title;
  final String filePath;
  final int fileSize;
  final DateTime addedAt;
  final DateTime lastOpenedAt;
  final int totalChars;
  int currentPosition;       // 滑动模式：字符偏移量
  int currentPage;           // 翻页模式：当前页码

  Book({
    required this.id,
    required this.title,
    required this.filePath,
    required this.fileSize,
    required this.addedAt,
    required this.lastOpenedAt,
    this.totalChars = 0,
    this.currentPosition = 0,
    this.currentPage = 0,
  });

  /// 阅读进度百分比（0.0 ~ 1.0）
  double get progress {
    if (totalChars == 0) return 0.0;
    return (currentPosition / totalChars).clamp(0.0, 1.0);
  }

  /// 格式化文件大小
  String get fileSizeStr {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Book copyWith({
    int? currentPosition,
    int? currentPage,
    DateTime? lastOpenedAt,
    int? totalChars,
  }) {
    return Book(
      id: id,
      title: title,
      filePath: filePath,
      fileSize: fileSize,
      addedAt: addedAt,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
      totalChars: totalChars ?? this.totalChars,
      currentPosition: currentPosition ?? this.currentPosition,
      currentPage: currentPage ?? this.currentPage,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'filePath': filePath,
        'fileSize': fileSize,
        'addedAt': addedAt.millisecondsSinceEpoch,
        'lastOpenedAt': lastOpenedAt.millisecondsSinceEpoch,
        'totalChars': totalChars,
        'currentPosition': currentPosition,
        'currentPage': currentPage,
      };

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      filePath: json['filePath'] ?? '',
      fileSize: json['fileSize'] ?? 0,
      addedAt: DateTime.fromMillisecondsSinceEpoch(json['addedAt'] ?? 0),
      lastOpenedAt:
          DateTime.fromMillisecondsSinceEpoch(json['lastOpenedAt'] ?? 0),
      totalChars: json['totalChars'] ?? 0,
      currentPosition: json['currentPosition'] ?? 0,
      currentPage: json['currentPage'] ?? 0,
    );
  }
}
