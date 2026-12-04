# iOS 模拟器构建与验证记录

- **验证对象**：`/home/hancel/project/growth-diary`（master + 本轮合规调整）
- **验证时间**：2026-12-04（Asia/Shanghai）
- **验证方式**：mac-mini 上构建 iOS Simulator `.app` → 安装到模拟器 → 启动 → 截图 + 集成测试
- **范围**：仅 Apple 侧构建/运行验证；不含真机签名、TestFlight、App Store 上传、国区备案

### 本次更新（2026-12-04）

- **iOS 隐藏“作为接收端”入口**：该入口用于 Android TV 接收手机投送配置；在 iPhone 上不再显示（Android/TV 仍保留）。
- **演示模式接入 Grok 生成图片**：6 张与主题一致的暖粉色插画，压缩后放入 `assets/images/demo/`，替代原先复用的 logo/背景图。
- 重新构建、安装、启动并复跑集成测试；截图已更新。

## 1. 环境

| 项 | 值 |
|---|---|
| 构建机 | mac-mini（Apple Silicon，macOS 27.0.1） |
| Xcode | 27.2（27B52），iOS 27.2 SDK |
| 模拟器 | iPhone 17，iOS 27.2（UDID `5D563989-0EEF-49CB-93EF-7B257BDEE2CA`） |
| Flutter | 3.38.9 stable（本轮在 mac-mini 新装，`~/flutter`） |
| CocoaPods | 1.17.0（Homebrew） |
| 项目同步目录 | `~/flutter-work/growth-diary` |

## 2. 构建命令与结果

```bash
cd ~/flutter-work/growth-diary
flutter pub get
flutter build ios --simulator --debug -d 5D563989-0EEF-49CB-93EF-7B257BDEE2CA
```

结果：

- `✓ Built build/ios/iphonesimulator/Runner.app`
- 产物约 149 MB（debug，含 Flutter debug 引擎）
- Bundle ID：`com.growthdiary.growthDiary`
- 版本：`CFBundleShortVersionString = 1.0.3`，`CFBundleVersion = 1`
- 设备族：`UIDeviceFamily = [1]`（仅 iPhone，不再声明 iPad）
- `MinimumOSVersion = 15.0`

### 构建过程中发现并处理的两个环境问题

1. **Xcode 27 不支持 iOS 15 以下的部署目标**
   - CocoaPods 的 Pods target 默认被 Flutter 设为 13.0/12.0/9.0，Xcode 27 直接报 `Target Integrity` 失败。
   - 已在 [ios/Podfile](../ios/Podfile) 的 `post_install` 中统一把 `IPHONEOS_DEPLOYMENT_TARGET` 抬到 15.0（与 App 最低版本一致）。

2. **Flutter 3.38.9 在 Xcode 27 下的多架构 `lipo -verify_arch` 兼容问题**
   - 不带 `-d` 构建模拟器时，Flutter 会同时对 `arm64 x86_64` 执行 `lipo ... -verify_arch arm64 x86_64`；Xcode 27 的 `lipo` 把第二个架构误认为输入文件，报 `does not contain architectures`。
   - 指定模拟器 `-d <UDID>` 后 Flutter 只构建 `arm64`，构建通过：
     `flutter build ios --simulator --debug -d 5D563989-0EEF-49CB-93EF-7B257BDEE2CA`
   - 这是工具链兼容问题，不是业务代码问题；后续 CI/脚本构建模拟器包时建议带 `-d`。

> 另外，从 Linux 工作区同步到 mac 时带上了 Linux/OHOS Flutter 生成的 `ios/Flutter/Generated.xcconfig`（`FLUTTER_ROOT=/home/hancel/harmonyos/flutter_flutter`），会导致 `pod install` 找不到 `podhelper`。在 mac 上删除该生成文件并重新构建即可；该文件本来就在 `.gitignore` 中，不应跨机器同步。

## 3. 安装与启动

```bash
xcrun simctl boot 5D563989-0EEF-49CB-93EF-7B257BDEE2CA
xcrun simctl install 5D563989-0EEF-49CB-93EF-7B257BDEE2CA build/ios/iphonesimulator/Runner.app
xcrun simctl launch 5D563989-0EEF-49CB-93EF-7B257BDEE2CA com.growthdiary.growthDiary
```

- 启动成功，最新一次进程 PID 90743。
- 系统日志确认 `UIScene` 生命周期正常（`sceneID:com.growthdiary.growthDiary-default`），无启动崩溃。
- 首屏为“初始设置”，可见“体验演示模式（无需配置服务器）”入口；iOS 上不再显示“作为接收端”入口。

### 截图

| 页面 | 截图 |
|---|---|
| 初始设置（含演示模式入口，无接收端入口） | ![初始设置](ios-sim/setup.png) |
| 演示模式首页（5 条样例记录 + Grok 插画） | ![演示模式首页](ios-sim/demo-home.png) |
| 隐私政策页 | ![隐私政策](ios-sim/privacy.png) |

## 4. 模拟器上的功能验证

由于 Xcode 27.2 的模拟器是无头的，`simctl` 本身不提供点按注入；本轮用 Flutter `integration_test` 在真实模拟器上驱动 UI：

### 4.1 演示模式

测试路径：启动 → 初始设置 → 点“体验演示模式” → 进入演示首页。

结果：**通过**。日志显示：

```text
Loaded configs: ()
Current config id: null
WebDAV service initialized
[perf] 分批到账 +5 (5/5, 11ms)
[perf] sync done: SyncReport(added:5, changed:0, removed:0, skipped:false, error:null, 12ms)
[perf] entries ready: 5 条
```

验证点：

- 不配置 WebDAV 也能进入主界面；
- 演示数据 5 条正常加载；
- 首页顶部显示“当前为演示模式，数据仅在本次体验中保留”横幅；
- “去配置”入口存在（可用返回真实配置流程）。

### 4.2 隐私政策

测试路径：初始设置 → 滚动到“隐私政策与使用说明” → 点击。

结果：**通过**。可打开隐私政策页，页面包含数据收集方式、权限说明、儿童信息、健康免责声明、数据删除与联系方式。

### 4.3 单元/Widget 测试

在 mac 上执行：

```bash
flutter test
```

结果：**11 个测试全部通过**，包括新增的 `DemoCloudStorageService` 测试与 WebDAV 镜像/QR 测试。

### 4.4 演示图片（Grok 生成 + 压缩）

- 模型：`grok-imagine-image`（本地 Grok 生图服务），1:1，1024×1024，共 6 张，单张 $0.02，合计 **$0.12**。
- 风格：软水彩/绘本插画，暖粉色与奶油色，柔和晨光，无文字、无水印。
- 内容：新生儿小手、满月熟睡、趴卧抬头、半岁辅食、公园推车、宝宝物品平铺（封面）。
- 压缩：统一转 JPEG（quality 82、optimize、progressive），单张约 78–110 KB，6 张合计 **1.37 MB → 542 KB**。
- 文件：`assets/images/demo/demo_1.jpg` … `demo_5.jpg`、`demo_cover.jpg`；由 `DemoCloudStorageService` 按 `demo_N` 路径映射加载。

![演示图片总览](ios-sim/demo-assets.jpg)

## 5. 构建产物合规项抽查

对 `build/ios/iphonesimulator/Runner.app/Info.plist` 与 Bundle 内容检查：

| 项 | 结果 |
|---|---|
| `CFBundleIdentifier` | `com.growthdiary.growthDiary` |
| `CFBundleShortVersionString` | `1.0.3` |
| `CFBundleVersion` | `1` |
| `UIDeviceFamily` | `[1]`（仅 iPhone） |
| `ITSAppUsesNonExemptEncryption` | `false` |
| `NSMicrophoneUsageDescription` | 存在（录制视频采集声音） |
| `NSLocalNetworkUsageDescription` | 存在（局域网 WebDAV / 电视投送） |
| `UIApplicationSceneManifest` | 存在，`UIApplicationSupportsMultipleScenes = false` |
| `PrivacyInfo.xcprivacy` | 已打包进 `Runner.app`（815 bytes） |
| App Icon | `CFBundleIcons` 已生成，1024 图标无 alpha |

## 6. 结论与剩余事项

**本轮 iOS 模拟器构建与运行验证通过**：包能构建、能安装、能启动；演示模式（含 Grok 插画）、隐私政策、单元测试均通过；iOS 已隐藏“作为接收端”入口。

仍需在提交 App Store 前完成/确认（不在本轮模拟器验证范围）：

- 真机/Archive 使用 App Store Distribution 证书与描述文件（当前 mac-mini 未配置签名）；
- `ios/Podfile.lock` 与 `ios/Runner/GeneratedPluginRegistrant.m` 是否随本轮构建更新后提交；
- TestFlight 上传与 App Review；
- 审核备注、测试 WebDAV、截图与 App 隐私申报；
- 国区 ICP/备案与软著（按需求另议）。

---

*本记录只覆盖模拟器构建/运行验证；签名、TestFlight、App Store 审核状态以 Apple 后台和 macOS 实际 archive 为准。*
