import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:growth_diary/models/app_config.dart';
import 'package:growth_diary/models/diary_entry.dart';
import 'package:growth_diary/services/demo_cloud_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DemoCloudStorageService', () {
    test('AppConfig.isDemo distinguishes demo config from normal configs', () {
      final demo = DemoCloudStorageService.createDemoConfig();
      final normal = AppConfig(
        id: 'baby_1',
        webdavUrl: 'https://example.com/dav',
        username: 'user',
        babyName: '宝宝',
      );

      expect(demo.isDemo, isTrue);
      expect(demo.id, AppConfig.demoConfigId);
      expect(normal.isDemo, isFalse);
    });

    test('initializes with sample entries and supports CRUD in memory', () async {
      final config = DemoCloudStorageService.createDemoConfig();
      final service = DemoCloudStorageService(initialConfig: config);

      expect(service.isInitialized, isFalse);
      await service.initialize(config);
      expect(service.isInitialized, isTrue);

      final metas = await service.listEntryMeta();
      expect(metas, isNotEmpty);

      final entries = await service.readEntries(metas.map((m) => m.id).toList());
      expect(entries.length, metas.length);

      final newEntry = DiaryEntry(
        id: 'demo_custom_1',
        date: DateTime(2026, 12, 1),
        title: '新建测试日记',
        description: '演示模式写入内存测试',
        ageInMonths: 8,
      );

      final saved = await service.saveDiaryEntry(newEntry);
      expect(saved.rev, 1);

      final loaded = await service.readEntry('demo_custom_1');
      expect(loaded, isNotNull);
      expect(loaded!.title, '新建测试日记');

      await service.uploadData('media/custom.bin', Uint8List.fromList([1, 2, 3]));
      expect(await service.fileExists('media/custom.bin'), isTrue);
      expect(await service.downloadFile('media/custom.bin'),
          equals(Uint8List.fromList([1, 2, 3])));

      await service.deleteEntry(saved);
      expect(await service.readEntry('demo_custom_1'), isNull);
    });

    test('downloads bundled asset bytes for built-in demo images', () async {
      final service = DemoCloudStorageService();
      final bytes = await service.downloadFile('thumbnails/demo_1.png');
      expect(bytes, isNotNull);
      expect(bytes!, isNotEmpty);
    });
  });
}
