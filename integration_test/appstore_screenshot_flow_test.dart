import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

import 'package:growth_diary/main.dart' as app;

/// App Store 商店截图采集流程。
///
/// 用法（在 mac-mini 的 iOS 模拟器上执行）：
/// ```
/// flutter test integration_test/appstore_screenshot_flow_test.dart \
///   -d <SIMULATOR_UDID> --dart-define=APPSTORE_SCREENSHOT=true
/// ```
/// 每到一个可拍摄的页面，就把页面名写入 App 沙盒的
/// `<Documents>/screenshot_step.txt`，mac 侧脚本轮询该文件，
/// 一旦内容变化就调用 `xcrun simctl io <udid> screenshot` 落盘。
/// 这样既用真实的点击/路由驱动 App，又能拿到包含系统状态栏的整屏像素。
void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  /// 在真实（live）binding 下按时间推进帧，而不是 pumpAndSettle
  /// （首页有持续动画/网络等待，pumpAndSettle 容易超时）。
  Future<void> pumpFor(WidgetTester tester, int ms) async {
    final DateTime end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// 轮询等待某个 finder 出现。
  Future<bool> waitFor(
    WidgetTester tester,
    Finder finder, {
    int timeoutMs = 20000,
  }) async {
    final DateTime end = DateTime.now().add(Duration(milliseconds: timeoutMs));
    while (DateTime.now().isBefore(end)) {
      if (finder.evaluate().isNotEmpty) return true;
      await tester.pump(const Duration(milliseconds: 100));
    }
    return finder.evaluate().isNotEmpty;
  }

  /// 标记当前页面：写标记文件 + 停住画面，等 mac 侧截屏。
  Future<void> mark(
    WidgetTester tester,
    String step, {
    int holdMs = 2800,
  }) async {
    final Directory docs = await getApplicationDocumentsDirectory();
    final File file = File('${docs.path}/screenshot_step.txt');
    await file.writeAsString(step, flush: true);
    debugPrint('APPSTORE-SHOT-MARK $step');
    await pumpFor(tester, holdMs);
  }

  /// 走系统返回（等价于点导航栏返回键 / iOS 侧滑返回）。
  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await pumpFor(tester, 1300);
  }

  Finder mainFab() => find.byWidgetPredicate(
        (Widget w) => w is FloatingActionButton && w.heroTag == 'main_fab',
      );

  testWidgets(
    '采集 App Store 商店截图',
    (WidgetTester tester) async {
      app.main();
      await pumpFor(tester, 3000);

      // ── 01 初始设置 ────────────────────────────────
      final Finder demoButton = find.text('体验演示模式（无需配置服务器）');
      final bool onSetup = await waitFor(tester, demoButton, timeoutMs: 15000);
      await mark(tester, '01-setup');

      // ── 进入演示模式 ───────────────────────────────
      if (onSetup) {
        await tester.tap(demoButton.first);
        await pumpFor(tester, 1200);
      }

      // ── 02 时间轴首页 ──────────────────────────────
      final Finder firstEntry = find.text('周末公园晒太阳');
      await waitFor(tester, firstEntry, timeoutMs: 25000);
      await pumpFor(tester, 2500); // 等封面/插图加载完
      await mark(tester, '02-home');

      // ── 03 记录详情 ────────────────────────────────
      if (firstEntry.evaluate().isNotEmpty) {
        await tester.tap(firstEntry.first);
        await pumpFor(tester, 3000);
        await mark(tester, '03-detail');

        // ── 04 全屏看照片 ────────────────────────────
        final Finder images = find.byType(Image);
        if (images.evaluate().isNotEmpty) {
          await tester.tap(images.first, warnIfMissed: false);
          await pumpFor(tester, 2500);
          await mark(tester, '04-photo');
          await back(tester); // 关闭全屏图
        }
        await back(tester); // 详情 → 首页
      }

      // ── 05 「添加记录」展开态 ──────────────────────
      await pumpFor(tester, 800);
      if (mainFab().evaluate().isNotEmpty) {
        await tester.tap(mainFab().first);
        await pumpFor(tester, 1200);
        await mark(tester, '05-add-menu', holdMs: 2200);
        await tester.tap(mainFab().first); // 收起
        await pumpFor(tester, 600);
      }

      // ── 06 设置页 ──────────────────────────────────
      final Finder settingsButton = find.byTooltip('设置');
      if (settingsButton.evaluate().isNotEmpty) {
        await tester.tap(settingsButton.first);
        await pumpFor(tester, 2200);
        await mark(tester, '06-settings');

        // ── 07 设置页下半部分 ────────────────────────
        final Finder listView = find.byType(ListView);
        if (listView.evaluate().isNotEmpty) {
          await tester.drag(listView.first, const Offset(0, -420));
          await pumpFor(tester, 1200);
        }
        await mark(tester, '07-settings-scrolled');

        // ── 08 隐私政策 ──────────────────────────────
        final Finder privacy = find.text('隐私政策');
        if (privacy.evaluate().isEmpty && listView.evaluate().isNotEmpty) {
          await tester.drag(listView.first, const Offset(0, -320));
          await pumpFor(tester, 900);
        }
        if (privacy.evaluate().isNotEmpty) {
          await tester.tap(privacy.first);
          await pumpFor(tester, 2200);
          await mark(tester, '08-privacy');
          await back(tester);
        }

        // ── 09 关于 ──────────────────────────────────
        final Finder about = find.text('关于');
        if (about.evaluate().isEmpty && listView.evaluate().isNotEmpty) {
          await tester.drag(listView.first, const Offset(0, -260));
          await pumpFor(tester, 900);
        }
        if (about.evaluate().isNotEmpty) {
          await tester.tap(about.first);
          await pumpFor(tester, 1800);
          await mark(tester, '09-about');
          await back(tester);
        }
        await back(tester); // 设置 → 首页
      }

      // ── 10 时间轴（向下滚动，露出多条记录） ────────
      final Finder scrollView = find.byType(CustomScrollView);
      if (scrollView.evaluate().isNotEmpty) {
        await tester.drag(scrollView.first, const Offset(0, -1060));
        await pumpFor(tester, 1600);
      }
      await mark(tester, '10-home-scrolled', holdMs: 2200);

      await mark(tester, '99-done', holdMs: 300);
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}
