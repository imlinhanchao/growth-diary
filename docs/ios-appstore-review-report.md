# 成长日记 · iOS App Store 过审更新报告

- **报告对象**：`/home/hancel/project/growth-diary`
- **核对分支**：`master`（基线提交 `3532a14` + 仓库侧修复）
- **版本**：`1.0.3+1`；Bundle ID：`com.growthdiary.growthDiary`；Team ID：`GCKCR4BE94`
- **核对时间**：2026-12-03（Asia/Shanghai）
- **范围**：仅 Apple 提审链路（构建/签名、App Review、隐私、元数据、TestFlight）。**不含**中国大陆 ICP/App 备案、软著、Android/OHOS 渠道。
- **核对方式**：仓库静态核对 + Linux 侧 `flutter analyze` / `flutter test` / plist 校验。当前机器为 Linux，无法执行 `pod install` 与 Xcode archive；App Store Connect、开发者账号、证书/描述文件状态未验证，需在 macOS 上复核。
- **验证更新（2026-12-04）**：已在 mac-mini（Xcode 27.2 + iOS 27.2 模拟器）完成构建、安装、启动与集成测试，结果见 [ios-simulator-verification.md](ios-simulator-verification.md)。

---

## 0. 结论摘要

**仓库基线状态不能直接 archive 提审；本次已按修正后的审核评估完成仓库侧所有可修复项，剩余工作集中在 macOS 打包（`pod install` / 签名描述文件 / Archive）与 App Store Connect 后台配置。**

- 最初核对发现 Apple 侧需先解决 **构建/上传配置、审核可用性、隐私链条、跨平台/残留文案与隐式行为** 等问题（其中原报告存在几处事实偏差，已在 0.1 节与对应章节修正）。
- 最关键的三个卡点：
  1. **包与签名配置**：原导出配置为 `development` + 手动开发描述文件、`pbxproj` Release/Profile 写死 `iPhone Developer`；工作区有 OHOS 构建残留；`Podfile.lock` 缺 `permission_handler_apple`（以及需在移除未使用插件后重新生成）。
  2. **审核员用不了（2.1）**：原首启强制配置 WebDAV，无演示模式。**已新增内存级“演示模式”**，零配置可浏览并体验时间轴、详情、新建与设置。
  3. **隐私与准确描述（5.1.1 / 2.3.1 / 2.3.10）**：原无 App 内隐私政策/关于页、缺麦克风/本地网络用途、无 `PrivacyInfo.xcprivacy`、`Info.plist` 含多余后台模式与 Always 定位、多处存在虚假“加密/端到端加密”与 `v1.0.0` 版本不一致，且 UI 含 “Android” 字样、iPhone 首启无条件启 8888 端口服务并残留调试 IP。**以上仓库侧问题已全部修复**。
- 建议按“**macOS 重新 `pod install` 与验证签名 → TestFlight 验证 → 托管隐私/支持页并完善 ASC 元数据 → 提审**”推进。
- 剔除不必要的安全协议重构和国内安卓式强制弹窗后，纯 Apple 过审工程量约为 **3–5 个工作日**（不含 Apple 审核排队、账号/证书办理、国区备案）；仓库侧代码与配置修改现已就绪。

### 0.1 本次核对与修正要点

相对仓库旧文档（`appstore-cn-compliance.md`、`soft-copyright-and-apple-review.md`）及初版报告，本次逐行核对代码与 `.pub-cache` 后修正如下：

1. **当前 `master` 的扫码已用 `mobile_scanner`**，不存在“iOS 调用鸿蒙桥必然失败”的问题（该结论属于 `feat/ohos`）。提审前须锁定 `master`，不要在提审窗口合入 `feat/ohos`。
2. **修正 `path_provider_foundation` 误判**：`pubspec.lock` 中的 `path_provider_foundation 2.6.0` 为**纯 Dart + Objective-C FFI 插件**（仅声明 `dartPluginClass: PathProviderFoundation`，无原生 `pluginClass` 与 CocoaPods podspec）。因此 `HEAD` 版 `GeneratedPluginRegistrant.m` 与 `ios/Podfile.lock` 不包含它是**正常行为**；工作区出现它是因为被旧版/OHOS 构建覆盖。`Podfile.lock` 真正缺失的是 `permission_handler_apple`（以及需在移除 `workmanager`、`flutter_local_notifications` 后在 macOS 上重建）。
3. **修正 App Privacy 申报口径**：本 App 无自建后端、无统计/广告 SDK，所有数据仅直连用户自选的 WebDAV 服务器，开发者与第三方均无法接收。按 Apple 对 “Collect” 的定义，应申报为 **`Data Not Collected`**（`PrivacyInfo.xcprivacy` 的 `NSPrivacyCollectedDataTypes` 同步留空），避免误报 `Health` / `Coarse Location` 触发额外审查。
4. **拆分 5.1.1(ii) 与 2.3.1 边界**：Apple 提审不要求无账号工具首启强弹勾选框且反感“不同意即退出 App”（该项属于国区合规，另行决策）；2.3.1 的 P0 是立即删去虚假“加密/端到端加密”文案并统一版本号 `v1.0.3`，Keychain 与配对加密改造归为 P1（且若引入自定义加密需重新评估出口合规）。
5. **补入 4 项新发现的代码隐患**：
   - `webdav_config_screen.dart`、TV 配对默认名与官网首页出现 “Android” 字样（2.3.10 风险）；
   - `SetupScreen` 在手机端 `initState()` 无条件启动 8888 HTTP 服务且 `TvPairingServer` 硬编码调试 IP `192.168.50.4`（无故触发本地网络）；
   - `share_plus` 未传 `sharePositionOrigin` 与 `DeviceType.isTV` 仅靠宽高比判定导致 iPad 风险（确认 v1 改为仅 iPhone + 代码加固）；
   - `app_settings_screen.dart` 分栏标题“账户管理”易引发 5.1.1(v) 账号注销误解。

---

## 1. 当前项目状态与修复对照

### 1.1 分支与工作区

| 项目 | 初始现状 | 影响 | 当前状态 |
|---|---|---|---|
| 提交分支 | `master`，`feat/ohos` 比 master 多 4 个提交 | 两个分支 iOS 依赖集不同 | 锁定 `master` |
| `GeneratedPluginRegistrant.m` | 工作区含 OHOS 残留（`file_picker_ohos`） | archive 失败或插件缺失 | **已修复**：恢复 `master` 并移除已删除插件注册；macOS `flutter build ipa` 将最终校验生成 |
| `.dart_tool` / `.flutter-plugins-dependencies` | 曾含 OHOS 插件产物 | 依赖解析不可信 | **已修复**：移除 `workmanager`/`flutter_local_notifications` 后已重跑 `fvm flutter pub get` |
| `ios/Podfile.lock` | 缺 `permission_handler_apple` 且含已移除的 `workmanager_apple`/`flutter_local_notifications`；本机无 `ios/Pods` | CocoaPods 依赖图与 `pubspec.yaml` 不一致 | **待 macOS**：在 macOS 删除 `ios/Podfile.lock` 后执行 `pod install` |

### 1.2 签名、导出与构建目标

- [GithubActionsExportOptions.plist](../ios/GithubActionsExportOptions.plist)：原为 `method=development`、`uploadSymbols=false`。**已更新**为 `method=app-store-connect`、`uploadSymbols=true`（Xcode 15.4+ 推荐值）。
- [project.pbxproj](../ios/Runner.xcodeproj/project.pbxproj)：
  - 原 Project 级 `Release`/`Profile` 写死 `"CODE_SIGN_IDENTITY[sdk=iphoneos*]" = "iPhone Developer"`，已改为 `"Apple Distribution"`；
  - 原 Project 级 `IPHONEOS_DEPLOYMENT_TARGET = 13.0` 与 Target 级 `15` 不一致，**已统一为 `15.0`**（[Podfile](../ios/Podfile#L2) 同步启用 `platform :ios, '15.0'`）；
  - 原 `TARGETED_DEVICE_FAMILY = "1,2"`，**已改为 `"1"`（仅 iPhone）**；
  - **待 macOS 确认**：`diary1114` 需替换为 App Store Distribution 描述文件名称（或切换为 Automatic Signing），并同步更新 GitHub Actions Secrets（若走 CI 上传）。
- [Runner.entitlements](../ios/Runner/Runner.entitlements#L5)：保留 `com.apple.developer.networking.wifi-info`（Access WiFi Information）。若选择在正式打包前启用该能力，App Store 描述文件必须勾选 Access WiFi Information；若确定不需要 WiFi 自动切换，可整体移除。

### 1.3 UIScene 生命周期

- [AppDelegate.swift](../ios/Runner/AppDelegate.swift) 已使用 `FlutterImplicitEngineDelegate`；
- [SceneDelegate.swift](../ios/Runner/SceneDelegate.swift) 已存在并继承 `FlutterSceneDelegate`；
- [Info.plist](../ios/Runner/Info.plist) 原缺失 `UIApplicationSceneManifest`。**已补齐 `UIApplicationSceneManifest`**，并将 `UISceneDelegateClassName` 对齐为 `$(PRODUCT_MODULE_NAME).SceneDelegate`。需在 macOS Xcode 上验证冷启动。

### 1.4 权限、隐私与隐式行为

- [Info.plist](../ios/Runner/Info.plist)：**已补充** `NSMicrophoneUsageDescription`（录像录音）、`NSLocalNetworkUsageDescription`（局域网 WebDAV / TV 投送）、`ITSAppUsesNonExemptEncryption=false`、`NSAppTransportSecurity`（仅 `NSAllowsLocalNetworking=true`，不放开任意 HTTP）；**已更新**相册与相机文案；**已删除** `NSLocationAlwaysAndWhenInUseUsageDescription`、无效的 `NSUserNotificationsUsageDescription` 与 `UIBackgroundModes`。
- [Podfile](../ios/Podfile) 与 [network_service.dart](../lib/services/network_service.dart)：已从 `PERMISSION_LOCATION=1` / `Permission.location` 收窄为 `PERMISSION_LOCATION_WHENINUSE=1` / `Permission.locationWhenInUse`，不再编入 Always 定位代码。
- [ios/Runner/PrivacyInfo.xcprivacy](../ios/Runner/PrivacyInfo.xcprivacy)：**已新增**并加入 `project.pbxproj` Runner Resources；声明 `NSPrivacyTracking=false`，`NSPrivacyCollectedDataTypes=[]`，`NSPrivacyAccessedAPITypes` 仅声明实际使用的 `UserDefaults`（`CA92.1`）与 `FileTimestamp`（`C617.1`）。
- App 内隐私政策与关于页：**已新增** [privacy_policy_screen.dart](../lib/screens/privacy_policy_screen.dart) 与 [about_screen.dart](../lib/screens/about_screen.dart)，并在 [setup_screen.dart](../lib/screens/setup_screen.dart) 底部与 [settings_screen.dart](../lib/screens/settings_screen.dart) 中挂载入口。
- 手机端隐式监听：**已修改** [setup_screen.dart](../lib/screens/setup_screen.dart)，不再在手机端 `initState()` 无条件启动 8888 端口 HTTP 服务，改为仅在 TV 模式或用户展开“作为接收端”面板时懒启动；并**已移除** [tv_pairing_service.dart](../lib/services/tv_pairing_service.dart) 中硬编码的调试 IP `192.168.50.4`。

### 1.5 审核可用性（2.1）

- **已新增**内存级 [DemoCloudStorageService](../lib/services/demo_cloud_storage_service.dart) 与 [setup_screen.dart](../lib/screens/setup_screen.dart) 中的「**体验演示模式（无需配置服务器）**」入口。
- 进入演示模式后预置 5 条成长记录样例（零网络请求、仅内存保留），可在 [home_screen.dart](../lib/screens/home_screen.dart) 完整体验时间轴浏览、详情、编辑/新建与设置，并可随时通过顶部提示条或设置页返回初始配置页。

### 1.6 宣传口径、版本与跨平台文案（2.3.1 / 2.3.10）

- **版本统一**：新增 [app_info.dart](../lib/constants/app_info.dart)，将 [settings_screen.dart](../lib/screens/settings_screen.dart) 与 [app_settings_screen.dart](../lib/screens/app_settings_screen.dart) 中的 `v1.0.0` 统一为 `v1.0.3`（与 `pubspec.yaml` 的 `1.0.3+1` 一致）。
- **删除虚假加密表述**：已清理 [setup_screen.dart](../lib/screens/setup_screen.dart) 的“（已加密存储）”、[app_settings_screen.dart](../lib/screens/app_settings_screen.dart) 的“配置信息已加密处理”及 [site/index.html](../site/index.html) 的“云端端对端加密”，统一改为准确描述（数据仅存本地与用户自选 WebDAV）。
- **清理“Android”等跨平台文案**：已清理 [webdav_config_screen.dart](../lib/screens/webdav_config_screen.dart) 中两处“Android 系统规定/要求…”提示及 [tv_pairing_service.dart](../lib/services/tv_pairing_service.dart) 默认设备名 `'Android TV'`；已新增独立无 Android 链接的 [site/privacy.html](../site/privacy.html) 与 [site/support.html](../site/support.html) 供 App Store Connect 使用。
- **消除“账号”误导**：已将 [app_settings_screen.dart](../lib/screens/app_settings_screen.dart) 分栏标题“账户管理”改为“配置管理”。

---

## 2. 提审阻塞与风险追踪表

### 2.1 构建/上传配置

| ID | 事项 | 原始问题 | 处理动作 | 当前状态 |
|---|---|---|---|---|
| A1 | 生成文件与依赖清理 | 工作区 `GeneratedPluginRegistrant.m` 与 `.dart_tool` 含 OHOS 产物 | 锁定 `master`，移除未用插件，重跑 `fvm flutter pub get`，恢复 registrant | **已修复（仓库侧）**（macOS 构建会最终覆盖生成 registrant） |
| A2 | `Podfile.lock` 重建 | 缺 `permission_handler_apple`，且含已删依赖 `workmanager_apple`/`flutter_local_notifications` | 在 macOS 删除 `ios/Podfile.lock` 后重跑 `pod install` | **待 macOS 执行** |
| A3 | 签名与导出配置 | ExportOptions 为 `development`、`uploadSymbols=false`；`pbxproj` Release 写死 `iPhone Developer`；Target 版本不统一 | ExportOptions 改 `app-store-connect` + `uploadSymbols=true`；`pbxproj` 改 `Apple Distribution`、统一 iOS 15.0 | **仓库已改；待 macOS 换 App Store 描述文件** |
| A4 | UIScene 半迁移 | `Info.plist` 无 `UIApplicationSceneManifest` | 补齐 manifest 并对齐 `$(PRODUCT_MODULE_NAME).SceneDelegate` | **已修复（待 Xcode 启动实测）** |
| A5 | App 隐私清单 | Runner 无 `PrivacyInfo.xcprivacy` | 新增清单（`UserDefaults: CA92.1`、`FileTimestamp: C617.1`，无采集项）并加入 Copy Bundle Resources | **已修复（待 Archive 邮件验证）** |

### 2.2 App Review 核心卡点

| ID | 条款 | 原始问题 | 处理动作 | 当前状态 |
|---|---|---|---|---|
| A6 | 出口合规 | `Info.plist` 无 `ITSAppUsesNonExemptEncryption`（非上传阻断，但每次传包需手动填问卷） | 新增 `ITSAppUsesNonExemptEncryption=false` | **已修复** |
| A7 | 2.1 App Completeness | 首启强制配 WebDAV，审核员无法体验 | 新增零配置“演示模式”（含样例数据与独立内存存储） | **已修复** |
| A8 | 5.1.1(i) 隐私政策 | 无 App 内与独立网页隐私政策 | 新增 `PrivacyPolicyScreen`、`AboutScreen` 及 `site/privacy.html` / `site/support.html` | **仓库已改；待 HTTPS 部署上线** |
| A9 | 5.1.1(ii) 权限合规 | 缺麦克风/本地网络；多 Always 定位与无效通知键；打开 WebDAV 配置自动弹定位；首启无条件启 8888 端口服务 | 补/删 Info.plist 键；收窄 `PERMISSION_LOCATION_WHENINUSE=1` 与 `Permission.locationWhenInUse`；改按需触发定位与懒启动配对服务 | **已修复**（国区强制勾选弹窗按需另议，不纳入 Apple 阻断） |
| A10 | 2.3.1 准确元数据 | “已加密存储”“端到端加密”与实现不符；UI 显示 `v1.0.0` vs `1.0.3` | 清理虚假加密文案，统一 `AppInfo.version = '1.0.3'`，新增健康/孕期记录免责文案 | **已修复**（密码 Keychain 与配对加密加固列为 P1） |
| A11 | 2.5.4 后台模式 | `UIBackgroundModes=fetch/processing` 与未使用的 `workmanager`/`flutter_local_notifications` | 从 `Info.plist` 和 `pubspec.yaml` 彻底移除 | **已修复** |
| A12 | 2.3.10 非目标平台文案 | UI/默认名/官网含 “Android” 字样 | 清理 Dart 文案；提供无 Android 链接的独立 `privacy.html` / `support.html` | **已修复** |

---

## 3. P1 风险与后续加固项

| ID | 风险 | 现状与本次处置 | 建议 |
|---|---|---|---|
| B1 | 相册 limited 处理 | **已修复**：[media_service.dart](../lib/services/media_service.dart) 改用 `IosAccessLevel.addOnly` + `permission.hasAccess` | 真机验证“仅添加照片”与“受限访问”保存流程 |
| B2 | 定位权限与 Wi-Fi 切换 | **已修复**：改为打开页面不主动申请权限（`requestPermission: false`），改用 `locationWhenInUse` | 若确认 v1 不需要按 Wi-Fi 自动切换镜像，建议直接移除 `network_info_plus` 与定位权限 |
| B3 | 凭据安全与数据最小化（后续加固） | WebDAV 密码仍存在 `SharedPreferences` 并随 `config.json` 同步 | 后续版本可迁入 Keychain（`flutter_secure_storage`）、远端 `config.json` 去密码；若修改二维码加入自定义对称加密，需同步复核出口合规 |
| B4 | 儿童/健康合规 | **已加免责文案**与隐私政策儿童监护人专章 | 分类选“生活（Lifestyle）”，**不要**进 Kids Category 或 Health & Fitness |
| B5 | iPad 适配 | **已将 `TARGETED_DEVICE_FAMILY` 改为 `1`（仅 iPhone）**，并修复 `DeviceType` iOS 不误判 TV 及 `share_plus` `sharePositionOrigin` | v1 仅发 iPhone；后续如需支持 iPad 再补全截图与分屏测试 |
| B6 | App 名称占用 | `成长日记` 较通用 | 上架前在 ASC 检索重名，必要时加副标题或改名（如“成长日记-宝宝成长记录”） |
| B7 | 第三方 SDK 隐私清单 | `SDWebImage 5.21.3` 已自带 `PrivacyInfo.xcprivacy`；`flutter_video_info` 等不在 Apple 强制清单，其 `attributesOfItem` 已由 App 级 `C617.1` 覆盖 | Archive 后检查是否有 `ITMS-91053` 邮件再按需增补 |
| B8 | 本地网络与 ATS | `Info.plist` 已配置 `NSLocalNetworkUsageDescription` 与 `NSAllowsLocalNetworking=true` | 保持仅放行局域网 HTTP，不开启 `NSAllowsArbitraryLoads` |
| B9 | 字体家族警告 | `main.dart` 原写 `fontFamily: 'SF Pro'`，**已移除**以使用 iOS 原生系统字体 | 真机确认中文与数字排版正常 |
| B10 | 商店截图与元数据 | 仓库不含截图与商店描述 | 使用“演示模式”或脱敏数据在真机/模拟器截取 6.9"/6.5" iPhone 截图 |

---

## 4. App Store Connect 提审配置建议

### 4.1 App 信息
- Bundle ID：`com.growthdiary.growthDiary`；主语言：`zh-Hans`；年龄分级：`4+`。
- 分类：建议 **生活（Lifestyle）**；不要选医疗/健康或儿童分类。
- 隐私政策 URL：托管 `site/privacy.html` 的公开 HTTPS 地址；技术支持 URL：托管 `site/support.html` 的公开 HTTPS 地址（避免直接把带 Android APK 按钮的首页填作支持页）。

### 4.2 App 隐私申报（建议口径：`Data Not Collected`）
- 本 App 无开发者账号系统、无自建后端、无任何分析/广告/崩溃统计 SDK。
- 所有照片、视频、文字及宝宝信息仅存于用户设备本地及用户**自行配置的个人 WebDAV 服务器**，开发者和任何第三方均无法访问或接收数据。
- 按 Apple App Privacy 定义，建议在 App Store Connect 勾选 **“不，我们不会从此 App 中收集数据”（Data Not Collected）**，与 `PrivacyInfo.xcprivacy`（`NSPrivacyCollectedDataTypes` 为空）保持一致。

### 4.3 审核备注模板

```text
本 App 为家长使用的宝宝成长记录工具，无账号体系、无自建后端、无广告或第三方统计 SDK。
用户记录的照片、视频、文字与宝宝信息仅保存在本地或用户自行配置的 WebDAV 服务器中，开发者无法访问。

审核体验步骤：
1) 首次启动可在初始设置页直接点击「体验演示模式（无需配置服务器）」，零配置浏览时间轴、详情、新建记录与设置等全部核心功能；
2) 如需测试真实同步功能，也可使用以下测试 WebDAV：
   URL: https://...
   用户名: ...
   密码: ...（有效期至 ...）

权限说明：
- 照片/相机/麦克风：仅用于用户主动选择或拍摄照片/视频创建成长日记，或保存媒体到相册；
- 本地网络：仅用于连接局域网 WebDAV 或与电视端扫码配对；
- 位置信息（使用期间）：仅用于在 WebDAV 镜像设置页识别当前 Wi-Fi 名称以切换内网地址（拒绝不影响核心记录功能）。

隐私政策：https://...（App 内「设置 -> 隐私政策」与「初始设置页底部」亦可查看）。
```

---

## 5. 剩余待办（需在 macOS 与 App Store Connect 完成）

1. **重建 Pods 与验证编译**：
   ```bash
   rm -f ios/Podfile.lock
   fvm flutter clean && fvm flutter pub get
   cd ios && pod install --repo-update && cd ..
   ```
2. **签名与描述文件**：在 Xcode 中打开 `ios/Runner.xcworkspace`，确认 `Runner` 的 Team（`GCKCR4BE94`）和 App Store Distribution 描述文件（替换 `diary1114` 或切为 Automatic Signing）；同步更新 `ios/GithubActionsExportOptions.plist` 与 CI Secrets。
3. **Archive 与真机/TestFlight 验证**：
   - 运行 `fvm flutter build ipa --release --export-options-plist=ios/GithubActionsExportOptions.plist`；
   - 上传至 TestFlight，检查是否有 `ITMS-91053` 邮件；
   - 在 iPhone 真机实测：UIScene 冷启动、演示模式全流程、拍照/录像权限、相册受限保存、隐私政策打开、拒绝各项权限后核心功能可用性。
4. **上线网页与提审**：部署 `site/privacy.html` 与 `site/support.html` 到 HTTPS 域名，补全 6.9"/6.5" iPhone 截图与 ASC 表单（选 `Data Not Collected`）后提交审核。
