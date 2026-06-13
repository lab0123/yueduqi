import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/book.dart';
import '../providers/reader_provider.dart';
import '../providers/tts_provider.dart';
import 'reader_screen.dart';
import 'voice_settings_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  Future<void> _init() async {
    if (_initialized) return;
    _initialized = true;
    final readerProvider = context.read<ReaderProvider>();
    final ttsProvider = context.read<TtsProvider>();
    await readerProvider.initialize();
    await ttsProvider.initialize();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('TXT 阅读器',
            style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: false,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.record_voice_over_outlined),
            tooltip: '语音设置',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const VoiceSettingsScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: '阅读设置',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.history), text: '最近阅读'),
            Tab(icon: Icon(Icons.folder_open), text: '扫描文件'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _RecentBooksTab(),
          _ScanTab(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.read<ReaderProvider>().pickFiles(),
        icon: const Icon(Icons.add),
        label: const Text('添加文件'),
      ),
    );
  }
}

// ──────────────────────────────────────────
// 最近阅读 Tab
// ──────────────────────────────────────────

class _RecentBooksTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<ReaderProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (provider.recentBooks.isEmpty) {
          return _EmptyState(
            icon: Icons.book_outlined,
            title: '还没有阅读记录',
            subtitle: '点击右下角"添加文件"按钮\n或扫描手机中的TXT文件',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: provider.recentBooks.length,
          itemBuilder: (context, index) {
            return _BookCard(
              book: provider.recentBooks[index],
              onOpen: () => _openBook(context, provider.recentBooks[index]),
              onDelete: () =>
                  provider.removeFromRecent(provider.recentBooks[index].id),
            );
          },
        );
      },
    );
  }

  void _openBook(BuildContext context, Book book) {
    if (!File(book.filePath).existsSync()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('文件已被移动或删除')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReaderScreen(book: book)),
    );
  }
}

// ──────────────────────────────────────────
// 扫描文件 Tab
// ──────────────────────────────────────────

class _ScanTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<ReaderProvider>(
      builder: (context, provider, _) {
        return Column(
          children: [
            // 扫描按钮 + 状态
            Container(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      provider.isScanning
                          ? provider.scanStatus
                          : (provider.scannedBooks.isEmpty
                              ? '点击扫描按钮搜索手机中的TXT文件'
                              : provider.scanStatus),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(width: 8),
                  provider.isScanning
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : FilledButton.icon(
                          icon: const Icon(Icons.search, size: 18),
                          label: const Text('扫描'),
                          onPressed: () =>
                              provider.scanForFiles(),
                        ),
                ],
              ),
            ),
            if (provider.errorMessage != null)
              Container(
                color: Colors.red.shade50,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline,
                        color: Colors.red, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(provider.errorMessage!,
                          style: const TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              ),
            // 扫描结果列表
            Expanded(
              child: provider.scannedBooks.isEmpty
                  ? _EmptyState(
                      icon: Icons.folder_outlined,
                      title: '暂无扫描结果',
                      subtitle: '点击"扫描"按钮搜索手机中的TXT文件',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: provider.scannedBooks.length,
                      itemBuilder: (context, index) {
                        return _BookCard(
                          book: provider.scannedBooks[index],
                          onOpen: () => _openBook(
                              context, provider.scannedBooks[index]),
                          showProgress: false,
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  void _openBook(BuildContext context, Book book) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReaderScreen(book: book)),
    );
  }
}

// ──────────────────────────────────────────
// 书籍卡片
// ──────────────────────────────────────────

class _BookCard extends StatelessWidget {
  final Book book;
  final VoidCallback onOpen;
  final VoidCallback? onDelete;
  final bool showProgress;

  const _BookCard({
    required this.book,
    required this.onOpen,
    this.onDelete,
    this.showProgress = true,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // 书籍图标
              Container(
                width: 48,
                height: 56,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.article_outlined,
                    color: colorScheme.onPrimaryContainer, size: 28),
              ),
              const SizedBox(width: 14),
              // 书籍信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 15),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      book.fileSizeStr,
                      style: TextStyle(
                          color: colorScheme.outline, fontSize: 12),
                    ),
                    if (showProgress && book.totalChars > 0) ...[
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: book.progress,
                          minHeight: 3,
                          backgroundColor: colorScheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation(
                              colorScheme.primary),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '已读 ${(book.progress * 100).toStringAsFixed(1)}%',
                        style: TextStyle(
                            fontSize: 11, color: colorScheme.outline),
                      ),
                    ],
                  ],
                ),
              ),
              // 操作按钮
              if (onDelete != null)
                IconButton(
                  icon: Icon(Icons.delete_outline,
                      color: colorScheme.outline, size: 20),
                  onPressed: onDelete,
                ),
              Icon(Icons.chevron_right,
                  color: colorScheme.outline, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────
// 空状态
// ──────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState(
      {required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 72, color: colorScheme.outlineVariant),
          const SizedBox(height: 16),
          Text(title,
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.outline)),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: colorScheme.outline),
          ),
        ],
      ),
    );
  }
}
