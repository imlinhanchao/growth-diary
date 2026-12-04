# 成长日记：软著申请改造清单 & Apple 审核改造清单

- 对象：`/home/hancel/project/growth-diary`（Flutter，`com.growthdiary.growthDiary`，`1.0.3+1`）
- 范围：只讨论两件事——**(1) 获取软件著作权需要改什么；(2) 通过 Apple 审核需要改什么。**
- 不包含：工信部 App 备案/ICP、国区上架资质、税务、安卓渠道。备案是另一条线，和这两件事可以并行，但不要混在一起做。
- 本文只列“需要做的修改”，不改代码。

---

## 一、获取软著（计算机软件著作权登记）

### 1.1 先定 6 个登记字段，否则材料会白做

软著登记不审查代码质量、不要求上架、不要求 Apple 审核通过；它审的是**申请表 + 源程序鉴别材料 + 文档鉴别材料**是否一致。先把下面几个字段定下来：

| 字段 | 当前情况/建议 | 需要你确认 |
|---|---|---|
| 软件全称 | 建议 `成长日记母婴成长记录软件`；如坚持用 `成长日记软件` 也可，但名称越通用，越容易和已有登记撞名 | 二选一或给自定义名称 |
| 软件简称 | `成长日记` | 可选 |
| 版本号 | 建议 `V1.0.3`，与 `pubspec.yaml` 的 `1.0.3+1` 对齐；当前 UI 仍显示 `v1.0.0`，必须改 | 确认用 V1.0.3 还是 V1.0 |
| 著作权人 | 个人姓名 + 身份证 | 必须确认 |
| 开发完成日期 | 功能完成、代码冻结的日期 | 必须确认（YYYY-MM-DD） |
| 发表状态/首次发表日期 | 如果只是内部 OTA/测试分发，建议“未发表”；如果官网 `itms-services` 链接已公开给用户下载，可能构成“已发表” | 必须确认，涉及是否填首次发表日期 |
| 开发方式/权利取得/权利范围 | 单独开发 / 原始取得 / 全部权利 | 一般直接确认 |
| 软件分类 | 应用软件 | 一般直接确认 |
| 编程语言 | Dart、Kotlin、Swift、ArkTS、C++（按实际提交范围） | 确认是否包含 OHOS 端 |
| 源程序量 | 按当前生产源码约 **1.99 万行**（`lib` 19,094 行 + Android/iOS/OHOS 原生壳约 800 行，不含 `depends/`、`oh_modules/`、`build/`、生成文件和测试） | 最终以统计脚本为准 |
| 页数 | 代码鉴别材料实际页数；前 30 + 后 30 页模式填 `60`；不足 60 页填全部页数 | 生成后确认 |

### 1.2 代码侧要做的修改（P0）

| # | 修改 | 现状 | 改成什么 | 涉及文件 |
|---|---|---|---|---|
| 1 | 统一软件名称和版本号 | `pubspec.yaml` 是 1.0.3，设置页/关于页仍显示 `v1.0.0` | 统一为 `V1.0.3`，并在 README、关于页、操作手册、代码材料页眉使用同一软件全称/版本 | `lib/screens/settings_screen.dart:600,733`、`lib/screens/app_settings_screen.dart:469`、`pubspec.yaml:4`、`README.md` |
| 2 | 给核心源码加版权声明 | `lib/` 下没有版权头 | 在入口和核心文件顶部加 2–3 行注释：`// 成长日记母婴成长记录软件 V1.0.3` + `// Copyright (c) 2026 <著作权人>`；不必全库批量改 | `lib/main.dart`、`lib/screens/home_screen.dart`、`lib/screens/setup_screen.dart`、`lib/screens/entry_detail_screen.dart`、`lib/services/webdav_service.dart`、`lib/services/media_upload_service.dart` |
| 3 | 清理不应出现在鉴别材料里的敏感信息 | `lib/services/qr_service.dart` 有硬编码 XOR key；代码里可能出现内网地址/测试账号 | 删除硬编码密钥、测试账号、个人服务器地址；改成安全存储或环境配置。软著材料虽然不公开全文，但代码页会交给审核员，别把密钥和隐私带进去 | `lib/services/qr_service.dart:5-6,29`、`lib/screens/webdav_config_screen.dart:658` 等 |
| 4 | 把第三方代码/生成物排除出“自己的源程序” | 仓库含 `depends/webdav_client-1.2.2`、`depends/video_player_android-*`、`ohos/oh_modules`、`build/`、`GeneratedPluginRegistrant.*`、`Pods/`、`.dart_tool/`、`.fvm/` | 软著代码材料只抽 **`lib/` 原创 Dart + 自己的 Android/iOS/OHOS 壳代码**；第三方依赖只作为运行库，不当作自己的源程序提交 | `depends/`、`ohos/oh_modules/`、`build/`、`ios/Pods/`、`ios/Runner/GeneratedPluginRegistrant.m` |
| 5 | 代码选材：够 60 页即可，不要全量提交 | 全量 `lib` 有 1.9 万行，远超 60 页；全量提交既没必要也不利于展示核心功能 | 选 6 个左右核心文件，约 3,300–3,600 行可凑约 60 页；或选 8,000 行左右，提交前 30/后 30 页。按“启动/设置 → 主页 → 记录详情 → 云同步/上传”的顺序排 | 见 1.4 |
| 6 | 不需要为软著改业务逻辑 | 软著不要求功能上线、不要求 Apple 审核通过、不要求隐私合规 | 保持现有功能即可；只需让代码材料能读懂、能体现真实功能 | — |

**版权头补哪里最划算：** 入口 + 5 个核心页面/服务即可；软著真正看的是生成的代码 Word 页眉（软件全称 + 版本 + 页码），不是每个文件都必须有版权注释。加版权头主要是权属表达，不是登记硬性要求。

### 1.3 材料侧要做的修改（软著真正的工作量）

| 材料 | 要求 | 当前状态 | 需要做什么 |
|---|---|---|---|
| 源程序鉴别材料 | 前、后各连续 30 页；每页不少于 50 行；页眉含软件全称和版本号；页码连续 | 没有现成材料 | 生成 60 页代码 Word/PDF：`main.dart`、`setup_screen.dart`、`home_screen.dart`、`entry_detail_screen.dart`、`webdav_service.dart`、`media_upload_service.dart` 等；前 30 页覆盖启动/设置/主页，后 30 页覆盖详情/云同步/上传 |
| 文档鉴别材料 | 前、后各连续 30 页；每页不少于 30 行；不足 60 页提交全部 | 只有 `README.md` 和一份 WebDAV 设计文档；没有操作手册 | 新写 **操作手册**，至少 30 页（建议 40–60 页），按真实页面写：启动与首次设置、主页时间轴、新建记录、记录详情/视频播放、编辑/删除、多宝宝切换、WebDAV 配置、缓存/上传任务、设置/关于、TV 投送/扫码。每页要有足够文字密度，不能只放截图 |
| 申请表信息 | 软件全称、版本、著作权人、日期、开发方式、软硬件环境、编程语言、源程序量、开发目的、领域、主要功能 500–1300 字、技术特点、页数 | 无 | 按 1.1 的字段填写；主要功能必须来自本 App 真实功能，不能套模板 |
| 身份/签字材料 | 个人身份证；申请表/材料按要求签字 | 无 | 按中国版权保护中心当前要求准备；如委托代理，另加委托书 |
| 截图 | 操作手册配图，便于审核员理解 | 无 | 手机模拟器/真机截 8–12 张核心页面；或用 Flutter Web 演示模式 + Playwright 自动截图。截图不是硬性必需，但操作手册有图更稳 |

**注意：** 文档材料不是“研发设计文档”越技术越好。软著操作手册要让普通审核员看懂“这个页面干什么、用户怎么点、操作后看到什么”，不要写框架、接口、状态管理、异步队列。

### 1.4 推荐的代码选材方案

**方案 A：60 页精简版（约 3,400 行，最省事）**

| 顺序 | 文件 | 行数 | 选它的理由 |
|---|---|---|---|
| 1 | `lib/main.dart` | 151 | 应用入口、启动流程、首屏路由 |
| 2 | `lib/screens/setup_screen.dart` | 1,093 | 首次设置、宝宝信息、WebDAV 配置、扫码导入 |
| 3 | `lib/screens/entry_detail_screen.dart` | 711 | 记录详情、照片/视频、编辑/删除 |
| 4 | `lib/screens/diary_editor_screen.dart` | 247 | 新建/编辑记录的交互 |
| 5 | `lib/services/webdav_service.dart` | 831 | 云存储、同步、上传下载核心逻辑 |
| 6 | `lib/models/app_config.dart` | 220 | 宝宝/WebDAV 配置模型 |
| 7 | `lib/models/diary_entry.dart` | 145 | 日记条目模型 |

合计约 3,398 行，按每页约 55 行估算接近 60 页；如果生成后不足 60 页，再补 `local_storage_service.dart`（108 行）或 `entry_creation_service.dart`（175 行）；超过 60 页就取前 30/后 30 页。

**方案 B：功能全景版（约 8,200 行，适合想展示主页 UI）**

`main.dart` + `setup_screen.dart` + `home_screen.dart` + `entry_detail_screen.dart` + `webdav_service.dart` + `media_upload_service.dart`。这个方案页数约 150 页，只提交前 30/后 30 页；前 30 页覆盖启动/设置/主页，后 30 页覆盖云同步/上传。

**不要选：** `depends/`、`ohos/oh_modules/`、`build/`、`GeneratedPluginRegistrant`、`Pods/`、测试文件、`.dart_tool/`。这些不是你的原创源程序。

### 1.5 软著不需要做的事

- 不需要 App Store 上架，也不需要 Apple 审核通过；软著可以先办。
- 不需要先办 ICP/App 备案；软著和备案是两条线。
- 不需要把 App Store 的隐私政策、隐私清单、权限文案写进软著材料。
- 不需要为了凑页数写无意义代码；当前约 2 万行原创源码已经远超 60 页。
- 不需要软件名称和 App Store 名称完全一致；但软著材料内部的“软件全称/版本/功能描述”必须一致。

### 1.6 软著风险点

1. **软件名称撞名/商标风险**：`成长日记` 很通用，建议全称加“母婴成长记录”限定；提交前在中国版权保护中心/商标网做一次名称检索。
2. **第三方代码混入**：不要把 `depends/webdav_client`、OpenHarmony 的 `oh_modules` 当成自己的代码提交；这是最常见的材料瑕疵。
3. **代码里的密钥/隐私**：硬编码 XOR key、测试服务器、个人地址先清掉。
4. **版本/名称前后不一致**：申请表写 V1.0.3，代码 Word 页眉写 V1.0.0，或操作手册写“成长日记软件”而申请表写“成长日记母婴成长记录软件”，会被要求补正。
5. **操作手册太薄/太技术**：30 页、每页 30 行是硬要求；只有 README 和设计文档不够。
6. **发表状态填错**：已经公开 OTA 下载却填“未发表”，或反之；先确认官网 `itms-services` 链接是否对外公开。

---

## 二、通过 Apple 审核需要做的修改

### 2.1 先分清三种“卡点”

| 类型 | 后果 | 典型项 |
|---|---|---|
| 上传/构建卡点 | 包传不上去，或上传后收到 ITMS 警告 | 隐私清单、必列 SDK 清单/签名、出口合规、签名/描述文件、Podfile.lock、UIScene |
| 审核拒审卡点 | 审核员直接拒 | 2.1 无法演示、5.1.1 无隐私政策/权限文案、2.3.1 虚假宣传、2.5.4 后台模式、4.2 功能不完整 |
| 元数据/体验卡点 | 被问询、延迟或拒 | App 隐私标签、年龄分级、iPad 截图、描述措辞、审核备注 |

### 2.2 P0 必改清单（按拒审概率排序）

| # | 条款/风险 | 现状 | 需要改成什么 | 位置 |
|---|---|---|---|---|
| 1 | **2.1 App Completeness：审核员无法使用** | 不配置 WebDAV 就进不了主界面；没有演示模式/测试账号 | 加“演示模式”（内置样例数据、零配置可浏览全部界面）；审核备注提供测试 WebDAV 地址/账号/示例二维码；说明数据只存用户服务器 | `lib/main.dart`、`lib/screens/setup_screen.dart`、新增 demo 数据/页面、ASC 审核备注 |
| 2 | **2.1：iOS 上扫码入口必然失败** | `qr_scanner_screen.dart` 调鸿蒙桥 `OhosMediaBridge.scanBarcode()`，iOS 无实现，界面仍写“打开鸿蒙扫码” | iOS 用 `mobile_scanner` 实现扫码，或在 iOS 隐藏“投送配置到电视/扫码”入口；不要留必然失败的按钮 | `lib/screens/qr_scanner_screen.dart:44-62,248`、`lib/services/ohos_media_bridge.dart:205-209` |
| 3 | **2.3.1 Accurate Metadata：虚假宣传** | 官网写“云端端对端加密”；App 内写“配置信息已加密处理”“已加密存储”；实际 `config.json` 明文含密码、媒体裸传、二维码只是硬编码 XOR | 删除“端到端加密”表述，改成“数据仅存储在您自行配置的服务器；我们无法访问”；密码改 Keychain、二维码改 AES-GCM/一次性配对码后再谈“加密” | `site/index.html:312`、`lib/screens/app_settings_screen.dart:204`、`lib/screens/setup_screen.dart:124`、`lib/services/qr_service.dart` |
| 4 | **5.1.1(i) 隐私政策** | 无隐私政策 URL，App 内无入口；关于页只有版本号 | ASC 填隐私政策 URL（HTTPS、可访问）；App 内“关于”加入口；政策写清收集什么/怎么用/存哪/保留多久/如何删除和撤回同意/第三方共享 | `lib/screens/settings_screen.dart:732`、`lib/screens/app_settings_screen.dart:469`、新增隐私政策页、`site/` |
| 5 | **5.1.1(ii) 同意 + 权限文案** | 首启直接收集宝宝信息；无同意页；`webdav_config_screen.dart:62` 打开页面就自动申请定位；缺麦克风/本地网络用途；多余的 Always 定位、无效通知键 | 首启隐私政策 + 用户协议 + 同意/暂不同意；定位改为用户点击时申请并先说明（或去掉自动切换）；补 `NSMicrophoneUsageDescription`（如保留录像）、`NSLocalNetworkUsageDescription`（如保留 TV/局域网）；删 Always 定位、无效通知键 | `lib/main.dart`、`lib/screens/webdav_config_screen.dart:62`、`lib/services/network_service.dart`、`ios/Runner/Info.plist` |
| 6 | **5.1.1(iii) 数据最小化 / 5.1.2(i) 第三方共享** | 位置权限只为读 WiFi SSID；WiFi SSID、deviceId、受孕日随 `config.json` 上传；没有向用户说明 WebDAV 是第三方存储 | 能去掉的权限/数据就去掉：WiFi 自动切换改为手动选择镜像；SSID 只存本地；受孕日如非必要不同步；隐私政策和同意页明确“数据会传输到用户自选 WebDAV，开发者不接收”；App 隐私标签按实际申报 | `lib/services/webdav_service.dart:202-213`、`lib/models/webdav_mirror.dart`、`lib/services/network_service.dart`、隐私政策 |
| 7 | **2.5.4 后台模式** | `Info.plist` 声明 `fetch`/`processing`，但无任何后台任务实现 | 删除两个 background mode；如确实要后台同步，先实现 `BGTaskScheduler` 并在审核备注说明用途 | `ios/Runner/Info.plist:50-54` |
| 8 | **隐私清单 / 必列 SDK** | Runner 无 `PrivacyInfo.xcprivacy`；实际插件有清单，但 `Podfile.lock` 含旧 SDK；App 隐私标签未申报 | 新增 App 级 `PrivacyInfo.xcprivacy`（Tracking=false；按需声明 UserDefaults/FileTimestamp；CollectedDataTypes 与 App 隐私标签一致）；干净重新 `pod install`，确保 Flutter/插件清单和签名齐全 | `ios/Runner/PrivacyInfo.xcprivacy`（新增）、`ios/Podfile.lock`、Runner Copy Bundle Resources |
| 9 | **出口合规** | `Info.plist` 无 `ITSAppUsesNonExemptEncryption` | 加 `ITSAppUsesNonExemptEncryption=false`（仅系统 TLS/哈希时通常豁免），并在 ASC 出口合规问卷如实回答 | `ios/Runner/Info.plist` |
| 10 | **能上传 App Store 包** | ExportOptions `method=development`、手动描述文件 `diary1114`、`Podfile.lock` 与 `pubspec.yaml` 不一致、UIScene 半迁移、`file_picker` 重复注册 | 改 App Store 分发描述文件/ExportOptions；目标分支删 `Podfile.lock` 重新 `pod install`；补 `UIApplicationSceneManifest`；解决 `file_picker`/`file_picker_ohos` 同名注册；修完再 archive | `ios/GithubActionsExportOptions.plist:11-13`、`ios/Runner.xcodeproj/project.pbxproj:485,674,703`、`ios/Runner/Info.plist`、`ios/Runner/GeneratedPluginRegistrant.m:78-79` |
| 11 | **iPad / 年龄分级 / 类目** | 已声明 `TARGETED_DEVICE_FAMILY="1,2"`；无 iPad 截图；未定年龄分级 | 要么补 iPad 截图并逐屏验证，要么改成仅 iPhone；年龄 4+；类目“生活/亲子”；**不要进 Kids Category**，描述要明确“面向家长”，避免“For Kids/儿童专属”措辞 | `project.pbxproj:473`、ASC 元数据 |
| 12 | **审核备注** | 无 | 写清：无账号/无自建服务器；测试 WebDAV；演示模式；数据只存用户服务器；无广告/分析 SDK；权限用途；TV 功能如何测试 | ASC “Notes for Review” |

### 2.3 App 隐私标签怎么填（最容易自相矛盾）

**不要直接选“Data Not Collected”。** 这个 App 会把照片/视频/文字/受孕日/deviceId/WiFi SSID 写入 WebDAV；而且 `photo_manager` 的隐私清单本身声明了 Photos/Videos。直接标“不收集”容易和 SDK 清单、实际数据流冲突。

建议至少按下面口径申报，并在隐私政策/审核备注解释“仅传输到用户自选 WebDAV，开发者不运营该服务器、不访问数据”：

| 数据类型 | 何时需要申报 | 说明 |
|---|---|---|
| User Content → Photos or Videos | 用户添加照片/视频并同步 | 核心数据 |
| User Content → Other User Content | 日记文字、宝宝昵称等 | 核心数据 |
| Health | 受孕日/孕期信息随 `config.json` 上传 | 如果改为仅本地存储，可不申报 |
| Coarse Location | WiFi SSID 随配置上传时 | 如果 SSID 只存本地，可不申报 |
| Identifiers → Device ID | `deviceId` 随条目上传时 | 如果移出远端数据，可不申报 |
| Tracking | 不申报 | 无广告/无 ATT/无跨 App 追踪 |

如果坚持“Data Not Collected”，需要先做架构改造：照片/视频/文字/受孕日/SSID/deviceId 都不离开设备，或做真正的端到端加密且服务端不可读；这不是当前状态。

### 2.4 逐文件修改清单（Apple 审核相关）

| 文件 | 改什么 | 对应条款 |
|---|---|---|
| `ios/Runner/Info.plist` | 补 `NSMicrophoneUsageDescription`（如保留录像）、`NSLocalNetworkUsageDescription`（如保留 TV/局域网）；删 `NSLocationAlwaysAndWhenInUseUsageDescription`、`NSUserNotificationsUsageDescription`、`UIBackgroundModes`；补 `ITSAppUsesNonExemptEncryption=false`、`UIApplicationSceneManifest`、`zh-Hans` 本地化 | 5.1.1、2.5.4、出口合规 |
| `ios/Runner/PrivacyInfo.xcprivacy`（新增） | Tracking=false、TrackingDomains 空、按需 required-reason API、CollectedDataTypes 与 App 隐私一致；加入 Runner Copy Bundle Resources | 隐私清单 |
| `lib/main.dart` | 首启同意门禁；演示模式入口；未同意前不联网、不收集 | 5.1.1(ii) |
| 新增 `lib/screens/consent_screen.dart` | 隐私政策 + 用户协议 + 儿童个人信息规则 + 同意/暂不同意；独立勾选 | 5.1.1、5.1.4 |
| 新增 `lib/screens/privacy_policy_screen.dart` | App 内隐私政策全文，可从关于页/同意页进入 | 5.1.1(i) |
| 新增 `lib/screens/about_screen.dart` | 隐私政策、用户协议、权限说明、第三方 SDK 清单、联系方式、版本号 | 5.1.1(i) |
| `lib/screens/setup_screen.dart` | 加“查看演示/稍后配置”入口；隐私政策链接；不要强制 WebDAV 才能进主界面 | 2.1、5.1.1(ii) |
| `lib/screens/webdav_config_screen.dart` | 删除打开页面自动申请定位；改为用户点击“识别 WiFi”再申请 + 前置说明；默认只允许 HTTPS；HTTP 仅限可信局域网并提示 | 5.1.1(ii)(iii)、5.1.2 |
| `lib/services/network_service.dart` | 不再自动请求定位；定位仅用于可选 WiFi 识别；拒绝不影响核心功能 | 5.1.1(ii)、5.1.2(i) |
| `lib/screens/qr_scanner_screen.dart` | iOS 用 `mobile_scanner` 实现扫码，或在 iOS 隐藏入口；删除“鸿蒙扫码”文案 | 2.1 |
| `lib/services/qr_service.dart` | 去掉硬编码 XOR key；改 AES-GCM/一次性配对码；不再宣称“加密”除非真的加密 | 2.3.1、5.1.1 |
| `lib/models/app_config.dart`、`lib/services/local_storage_service.dart` | 密码不进 `toJson()`、不进 SharedPreferences；改 Keychain/安全存储；远端 `config.json` 不含密码 | 5.1.1、2.3.1 |
| `lib/services/webdav_service.dart` | 远端 config 去掉密码/SSID 等敏感字段；默认 HTTPS；增加“删除全部数据”能力 | 5.1.1、5.1.2 |
| `lib/services/media_service.dart` | `isAuth` 改 `hasAccess`；保存相册用 `addOnly`；处理 limited | 5.1.1 |
| `lib/utils/file_utils.dart` | 如果保留相机录像，补麦克风用途；如果没接线，删除死代码/入口 | 5.1.1 |
| `lib/screens/settings_screen.dart`、`app_settings_screen.dart` | 关于页加隐私政策/用户协议/联系方式；版本号统一；增加“撤回同意/删除全部数据” | 5.1.1、5.1.1(v)（本 App 无账号，但要有数据删除） |
| `site/index.html`、`README.md` | 删除“端到端加密”；改“数据仅存用户自选服务器，开发者不访问”；官网 iOS 下载从 `itms-services` 改 App Store 链接 | 2.3.1 |
| `ios/GithubActionsExportOptions.plist`、`project.pbxproj` | App Store 分发描述文件/自动签名/ExportOptions；不要用 `diary1114` 开发描述文件 | 上传门槛 |
| `ios/Podfile.lock` | 目标分支删除后重新 `pod install`；不要沿用含 `mobile_scanner`/`workmanager`/`SDWebImage` 的旧锁文件 | 上传门槛、隐私清单一致性 |
| `ios/Runner/GeneratedPluginRegistrant.m` | 重新生成；解决 `file_picker` 与 `file_picker_ohos` 同名 `FilePickerPlugin` 重复注册 | 构建门槛 |

### 2.5 审核备注模板（可直接改）

```text
本 App 是家长使用的宝宝成长记录工具，无账号体系，无自建服务器，无广告/分析/崩溃 SDK。
用户需自行配置 WebDAV 服务器；所有照片、视频、文字仅存储在用户自己的服务器，开发者无法访问。
审核测试：
1) 启动后选择“演示模式”，可零配置浏览全部界面；
2) 或使用测试 WebDAV：https://...  账号：...  密码：...（有效期至 ...）；
3) TV 投送/扫码功能如保留，测试步骤：...
权限说明：
- 相册/相机：仅用于用户主动添加照片/视频；
- 定位/WiFi：仅用于识别当前 WiFi 以切换用户自建镜像（如保留），拒绝不影响核心记录功能；
- 本地网络：仅用于局域网电视配对/局域网 WebDAV（如保留）。
数据与隐私：隐私政策见 https://...；App 内“设置-关于-隐私政策”也可访问。
年龄分级：4+；本 App 面向家长，不是儿童独立使用的 App。
```

### 2.6 Apple 审核不需要做的事

- **账号删除（5.1.1(v)）**：本 App 无账号，不适用；但要有“删除全部数据”。
- **IAP（3.1.1）**：免费、无数字商品，不适用。
- **ATT（App Tracking Transparency）**：无追踪、无广告，不适用。
- **UGC 审核（1.2）**：没有公开社区/发帖；系统分享面板分享到其他 App 不算 App 内 UGC。审核备注说明即可。
- **Kids Category（5.1.4）**：不要进 Kids Category；进了会带来额外限制。但儿童数据仍要按 5.1.4 有隐私政策。
- **医疗资质（5.1.3）**：不做诊断/建议；孕期记录加“仅记录，不构成医疗建议”。
- **软著**：Apple 审核不要求软著；不要为了 Apple 审核去办软著，反之亦然。

### 2.7 最小通过顺序

1. **先让包能传**：修 ExportOptions/签名/Podfile.lock/UIScene/file_picker/出口合规。
2. **再让审核员能用**：演示模式 + 测试 WebDAV + 修 iOS 扫码 + 审核备注。
3. **再补隐私**：隐私政策 URL + App 内入口 + 首启同意 + 权限文案 + 删除/撤回。
4. **再对齐数据申报**：App 隐私标签 + 隐私清单 + SDK 清单。
5. **最后修元数据**：删虚假宣传、年龄/类目、截图、iPad/iPhone 选择。
6. TestFlight 内测 → 提交审核。

---

## 三、两件事的合并执行顺序

| 阶段 | 软著线 | Apple 线 | 说明 |
|---|---|---|---|
| 0. 定口径 | 软件全称、版本、著作权人、日期、发表状态 | 确认提交分支（`master`/`feat/ohos`）、是否保留 TV/扫码/定位 | 这些决定后面所有材料 |
| 1. 代码清洁（一次做，两边受益） | 统一版本、加版权头、清密钥/第三方/生成物 | 删虚假加密、密码 Keychain、版本统一 | 同一批改动 |
| 2. Apple P0 | 暂不影响 | 演示模式、隐私政策/同意、权限、隐私清单、构建 | 先拿到可审核包 |
| 3. 软著材料 | 代码选材 + 操作手册 + 申请表 + 截图 | 可并行，不依赖 Apple 审核结果 | 软著可先提交 |
| 4. 提交 | 中国版权保护中心提交 | TestFlight → App Review | 两条线独立 |

**关键提醒：** 软著登记不需要等 Apple 审核通过；Apple 审核也不要求软著。不要串行等，先并行准备。

---

## 四、需要你确认的信息

1. **软著全称**：`成长日记母婴成长记录软件` 还是 `成长日记软件`？简称是否 `成长日记`？
2. **版本号**：用 `V1.0.3`（与 pubspec 对齐）还是 `V1.0`？
3. **著作权人**：个人姓名；开发完成日期；是否已发表/首次发表日期（官网 `itms-services` 是否算公开）。
4. **软著范围**：只登记 Flutter + iOS/Android，还是把 OHOS 端也纳入？
5. **提交分支**：App Store 包从 `master` 还是 `feat/ohos` 出？两者 iOS 依赖集完全不同。
6. **功能取舍**：TV 投送/扫码、WiFi 自动切换、相机录像是否保留？这直接决定 iOS 权限、审核备注和软著操作手册章节。
7. **审核测试条件**：是否能提供测试 WebDAV（HTTPS、有效期覆盖审核期）；是否接受加“演示模式”。
8. **是否要我直接改**：确认后我可以先做 Apple P0 代码改动，或先按软著流程生成代码/操作手册/申请表草稿。

---

## 五、依据

- 《计算机软件著作权登记办法》第十条：鉴别材料由源程序和文档的前、后各连续 30 页组成；不足 60 页提交全部；程序每页不少于 50 行，文档每页不少于 30 行。
- 中国版权保护中心软件著作权登记指南（现行要求以官网为准）：https://www.ccopyright.com.cn/
- Apple App Review Guidelines（2.1、2.3.1、2.5.4、4.2、5.1.1、5.1.2、5.1.4）：https://developer.apple.com/app-store/review/guidelines/
- Apple 第三方 SDK 隐私清单与签名要求：https://developer.apple.com/support/third-party-SDK-requirements/
- Apple 隐私清单：https://developer.apple.com/documentation/bundleresources/privacy-manifest-files
- Apple 出口合规：https://developer.apple.com/help/app-store-connect/manage-app-information/overview-of-export-compliance

---

*本文是改造清单，不构成法律意见；软著材料的具体格式、页数和签字要求以中国版权保护中心当期指南为准。*
