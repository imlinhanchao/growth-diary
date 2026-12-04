import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import '../constants/store_screenshot.dart';
import '../models/app_config.dart';
import '../models/diary_entry.dart';
import 'cloud_storage_service.dart';

/// 内存级演示模式存储服务，不发起任何网络请求，用于免配置体验与审核演示。
class DemoCloudStorageService implements CloudStorageService {
  DemoCloudStorageService({AppConfig? initialConfig})
      : _config = initialConfig ?? createDemoConfig() {
    _seedDemoData();
  }

  /// 内置演示图片：按 demo 文件名映射到打包资源（已压缩为 JPEG）。
  static const Map<String, String> _demoImageAssets = {
    'demo_1': 'assets/images/demo/demo_1.jpg',
    'demo_2': 'assets/images/demo/demo_2.jpg',
    'demo_3': 'assets/images/demo/demo_3.jpg',
    'demo_4': 'assets/images/demo/demo_4.jpg',
    'demo_5': 'assets/images/demo/demo_5.jpg',
    'demo_cover': 'assets/images/demo/demo_cover.jpg',
  };

  AppConfig _config;
  bool _initialized = false;
  final Map<String, DiaryEntry> _entries = {};
  final Map<String, Uint8List> _virtualFiles = {};
  void Function(DiaryEntry conflict)? _conflictListener;

  /// 创建默认演示宝宝配置
  static AppConfig createDemoConfig() {
    return AppConfig(
      id: AppConfig.demoConfigId,
      webdavUrl: 'demo://local',
      username: 'demo',
      password: '',
      // 采集 App Store 截图时使用干净的昵称，避免商店图里出现「演示」字样
      babyName: kStoreScreenshotMode ? '小团子' : '小团子（演示）',
      babyBirthDate: DateTime.now().subtract(const Duration(days: 260)),
      babyCoverImagePath: 'media/demo_cover.jpg',
    );
  }

  void _seedDemoData() {
    final now = DateTime.now();
    final birthDate =
        _config.babyBirthDate ?? now.subtract(const Duration(days: 260));

    final samples = <DiaryEntry>[
      DiaryEntry(
        id: 'demo_entry_1',
        date: birthDate,
        title: '你好呀，小团子',
        description: '第一次听到你的哭声，小小的手抓紧了妈妈的手指。欢迎来到这个世界，往后余生，请多指教。',
        imagePaths: const ['media/demo_1.jpg'],
        imageThumbnails: const ['thumbnails/demo_1.jpg'],
        ageInMonths: 0,
        updatedAt: birthDate.millisecondsSinceEpoch,
        rev: 1,
        deviceId: 'demo-device',
      ),
      DiaryEntry(
        id: 'demo_entry_2',
        date: birthDate.add(const Duration(days: 30)),
        title: '满月纪念日',
        description: '不知不觉已经满月啦！今天换上外婆织的小毛衣拍了第一张正经照片，睡得香香的。',
        imagePaths: const ['media/demo_2.jpg'],
        imageThumbnails: const ['thumbnails/demo_2.jpg'],
        ageInMonths: 1,
        updatedAt: birthDate.add(const Duration(days: 30)).millisecondsSinceEpoch,
        rev: 1,
        deviceId: 'demo-device',
      ),
      DiaryEntry(
        id: 'demo_entry_3',
        date: birthDate.add(const Duration(days: 105)),
        title: '学会自己翻身了',
        description: '下午在地垫上哼哼唧唧使了好大的劲，终于成功翻身俯卧，抬起小脑袋得意地笑了好久。',
        imagePaths: const ['media/demo_3.jpg'],
        imageThumbnails: const ['thumbnails/demo_3.jpg'],
        ageInMonths: 3,
        updatedAt:
            birthDate.add(const Duration(days: 105)).millisecondsSinceEpoch,
        rev: 1,
        deviceId: 'demo-device',
      ),
      DiaryEntry(
        id: 'demo_entry_4',
        date: birthDate.add(const Duration(days: 183)),
        title: '半岁辅食初体验',
        description: '第一口米粉下肚，先是皱起小眉头，过两秒又张大嘴巴等着下一勺，真是个小吃货。',
        imagePaths: const ['media/demo_4.jpg'],
        imageThumbnails: const ['thumbnails/demo_4.jpg'],
        ageInMonths: 6,
        updatedAt:
            birthDate.add(const Duration(days: 183)).millisecondsSinceEpoch,
        rev: 1,
        deviceId: 'demo-device',
      ),
      DiaryEntry(
        id: 'demo_entry_5',
        date: now.subtract(const Duration(days: 3)),
        title: '周末公园晒太阳',
        description: '阳光正好，推着小车在草坪边看风吹动树叶，咯咯笑个不停。希望你每天都像今天一样开心。',
        imagePaths: const ['media/demo_5.jpg'],
        imageThumbnails: const ['thumbnails/demo_5.jpg'],
        ageInMonths: 8,
        updatedAt: now.subtract(const Duration(days: 3)).millisecondsSinceEpoch,
        rev: 1,
        deviceId: 'demo-device',
      ),
    ];

    for (final entry in samples) {
      _entries[entry.id] = entry;
    }
  }

  Future<Uint8List?> _loadBuiltInAsset(String path) async {
    final match = RegExp(r'demo_(cover|\d+)').firstMatch(path);
    final assetPath =
        match == null ? null : _demoImageAssets['demo_${match.group(1)}'];
    if (assetPath == null) return null;
    try {
      final data = await rootBundle.load(assetPath);
      return data.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  @override
  bool get isInitialized => _initialized;

  @override
  set conflictListener(void Function(DiaryEntry conflict)? listener) {
    _conflictListener = listener;
  }

  void Function(DiaryEntry conflict)? get conflictListener => _conflictListener;

  @override
  Future<void> initialize(AppConfig config) async {
    _config = config;
    _initialized = true;
  }

  @override
  Future<void> saveConfig(AppConfig config) async {
    _config = config;
  }

  @override
  Future<AppConfig?> loadConfig() async {
    return _config;
  }

  @override
  Future<DiaryEntry> saveDiaryEntry(DiaryEntry entry) async {
    final saved = entry.copyWith(
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      rev: entry.rev + 1,
      deviceId: 'demo-device',
    );
    _entries[saved.id] = saved;
    return saved;
  }

  @override
  Future<List<DiaryEntry>> loadAllEntries() async {
    final list = _entries.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  @override
  Future<List<RemoteEntryMeta>> listEntryMeta() async {
    final list = await loadAllEntries();
    return list
        .map(
          (e) => RemoteEntryMeta(
            id: e.id,
            etag: 'demo-v${e.rev}',
            mtimeMs: e.updatedAt,
            size: e.description.length + 128,
          ),
        )
        .toList();
  }

  @override
  Future<DiaryEntry?> readEntry(String id) async {
    return _entries[id];
  }

  @override
  Future<List<DiaryEntry>> readEntries(List<String> ids,
      {int concurrency = 4}) async {
    final result = <DiaryEntry>[];
    for (final id in ids) {
      final item = _entries[id];
      if (item != null) result.add(item);
    }
    return result;
  }

  @override
  Future<Uint8List?> downloadFile(String path) async {
    final cached = _virtualFiles[path];
    if (cached != null) return cached;
    if (path.contains('demo_')) {
      return _loadBuiltInAsset(path);
    }
    return null;
  }

  @override
  Future<File?> downloadToFile(String path,
      {String? targetFilePath, Function(double)? onProgress}) async {
    final bytes = await downloadFile(path);
    if (bytes == null) return null;
    final file = targetFilePath != null
        ? File(targetFilePath)
        : File(
            '${Directory.systemTemp.path}/demo_${DateTime.now().millisecondsSinceEpoch}_${path.split('/').last}');
    await file.writeAsBytes(bytes);
    onProgress?.call(1.0);
    return file;
  }

  @override
  Future<bool> fileExists(String path) async {
    return _virtualFiles.containsKey(path) || path.contains('demo_');
  }

  @override
  Future<bool> uploadFile(String path, File file,
      {Function(double)? onProgress}) async {
    if (await file.exists()) {
      _virtualFiles[path] = await file.readAsBytes();
      onProgress?.call(1.0);
      return true;
    }
    return false;
  }

  @override
  Future<bool> uploadData(String path, Uint8List data,
      {Function(double)? onProgress}) async {
    _virtualFiles[path] = data;
    onProgress?.call(1.0);
    return true;
  }

  @override
  Future<String> uploadMedia(File file, String fileName) async {
    final mediaPath = 'media/$fileName';
    await uploadFile(mediaPath, file);
    return mediaPath;
  }

  @override
  Future<String> uploadImageWithThumbnails(File file, String fileName) async {
    final mediaPath = 'media/$fileName';
    final mediumPath = 'thumbnails/${fileName}_medium.jpg';
    final smallPath = 'thumbnails/${fileName}_small.jpg';
    if (await file.exists()) {
      final bytes = await file.readAsBytes();
      _virtualFiles[mediaPath] = bytes;
      _virtualFiles[mediumPath] = bytes;
      _virtualFiles[smallPath] = bytes;
    }
    return '$mediaPath|$mediumPath|$smallPath';
  }

  @override
  Future<String> uploadVideoWithThumbnails(File file, String fileName) async {
    final mediaPath = 'media/$fileName';
    await uploadFile(mediaPath, file);
    return mediaPath;
  }

  @override
  Future<void> deleteEntry(DiaryEntry entry) async {
    _entries.remove(entry.id);
  }

  @override
  Future<void> clearCache() async {
    _virtualFiles.clear();
  }

  @override
  Future<File?> saveToTempFile(String path, Uint8List? data) async {
    final bytes = data ?? await downloadFile(path);
    if (bytes == null) return null;
    final file = File(
        '${Directory.systemTemp.path}/demo_share_${DateTime.now().millisecondsSinceEpoch}_${path.split('/').last}');
    await file.writeAsBytes(bytes);
    return file;
  }
}
