# 成长日记 · 中国大陆区 App Store 上架合规清单与差距分析

- 审计对象：`/home/hancel/project/growth-diary`（Flutter，Bundle ID `com.growthdiary.growthDiary`，v1.0.3+1）
- 前提：个人开发者；已有自有域名 + 云服务器；尚未办理 App/ICP 备案；本次只需要合规清单和差距分析，暂不改代码。
- 结论：**当前仓库状态不能直接提交中国大陆区 App Store**。不是“补一份隐私政策”就能过，先要解决 5 个硬门槛，再修 10 项 P0 代码/配置；备案链约 1–2 个月，是决定上线时间的关键路径。

---

## 一、先看结论：5 个硬门槛

| # | 门槛 | 为什么是硬门槛 | 你要做什么 |
|---|---|---|---|
| 1 | 工信部 App 备案 / ICP 备案号 | 未备案不得从事 App 互联网信息服务；分发平台不得为未备案 App 提供分发；Apple 国区 App 信息页有 ICP 备案号字段 | 用你的域名 + 大陆云服务器先做网站 ICP 备案，再在同一主体下补充 App 备案；拿到备案号后填入 App Store Connect，并在 App 内“关于”页展示 |
| 2 | 首启隐私政策 + 用户协议 + 儿童监护人同意 | App 处理儿童昵称/生日/受孕日/照片视频，属于敏感个人信息；目前首启直接进设置页，无任何告知同意 | 新增首启同意页；隐私政策 + 儿童个人信息处理规则 + 家长/监护人确认；同意前不联网、不收集 |
| 3 | 审核可演示 | App 不配置 WebDAV 就进不了主界面，审核员看不到任何功能，Apple 2.1 会直接拒 | 增加“演示模式”（内置样例数据、零配置可浏览），并在审核备注提供测试 WebDAV 地址/账号/示例二维码 |
| 4 | 能产出 App Store 分发包 | 当前导出配置是 `development`、手动描述文件 `diary1114`、`Podfile.lock` 与 `pubspec.yaml` 严重不一致、iOS UIScene 半迁移、`file_picker` 重复注册 | 目标分支重新 `pod install`；改为 App Store 分发描述文件；补 UIScene 配置；修插件冲突；修 iOS 上必然失败的扫码入口 |
| 5 | 隐私清单 + 权限文案 + App 隐私申报 | Apple 强制隐私清单和必列 SDK 清单；当前 Runner 无 `PrivacyInfo.xcprivacy`，缺麦克风/本地网络用途，后台模式无实现，定位权限用途存疑 | 新增 App 级隐私清单；补齐/删减 Info.plist 权限键；按真实数据流申报 App 隐私，不能简单选“不收集” |

一句话：**90% 的上架成本在“主体—域名—服务器—备案”这条链 + 首启同意/隐私政策，不在功能开发。**

---

## 二、硬门槛详解

### 2.1 App 备案 / ICP 备案（最优先，1–2 个月）

**法规要求**（工信部信管〔2023〕105 号）：

- “在中华人民共和国境内从事互联网信息服务的 APP 主办者，应当……履行备案手续，未履行备案手续的，不得从事 APP 互联网信息服务。”
- “APP 主办者应当在 APP 显著位置标明其备案编号，并在备案编号下方按要求链接备案系统网址。”
- “网络接入服务提供者、分发平台……不得为未履行备案手续的 APP 提供网络接入、分发、预置等服务。”
- 材料齐全准确的，省级通信管理局应在 **20 个工作日内** 备案并发放备案编号。

**“无自建后端”不能免备案。** 备案审查的是“主办者 + 境内网络资源 + 接入服务提供者”，不是“你有没有业务服务器”。这个 App 会联网同步到用户配置的 WebDAV，属于互联网信息服务；没有接入商就无法完成备案，也就拿不到备案号，进不了国区。

Apple 侧原文的措辞是“MIIT 要求**部分** App 具备有效的 ICP 备案号”，并说明该号码需与 App 信息页的名称/主体匹配、主要针对简体中文本地化，审核通过后会展示在产品页。你的 App 以中文为主且有联网同步，建议按“必填”准备；最终以 App Store Connect → App 信息 → 中国大陆 的实际提示为准。

**个人主体能不能办？** 可以。105 号文明确接入商/分发平台需查验“组织或个人的用户真实身份”，个人可以作为 App 主办者。但要注意：

- 个人备案通常只能做**非经营性**服务；本 App 免费、无支付、无广告，符合。
- 部分省管局对个人备案有额外限制（域名后缀、网站内容、备案数量、服务器租期等），以你所在省管局和接入商的要求为准。
- 个人备案主体名称要与 Apple 开发者账号的 seller/主体信息一致；Apple 侧 ICP 备案号与 App 信息页的名称、主体要能对上。

**可执行路径（个人 + 自有域名 + 云服务器）：**

1. 域名完成实名认证；云服务器必须在中国大陆境内、由有资质的接入商提供。
2. 用该服务器做**网站 ICP 备案**（备案用途写“App 官网 / 隐私政策 / 技术支持”，不要写 WebDAV 中转）。
3. 在同一主体、同一接入商下补充 **App 备案**：App 名称、Bundle ID、平台、图标、公钥/签名等信息按接入商表单提交。
4. 等待管局审核（约 20 个工作日，可能补正），拿到备案编号。
5. 在 App Store Connect → App 信息 → 中国大陆 → ICP 备案号填入；审核通过后产品页会展示。
6. App 内“关于”页展示备案号，下方链接 `https://beian.miit.gov.cn`。

**关键提醒：**

- **不要把 WebDAV 中转/镜像放在这台备案服务器上。** 一旦你的服务器接触用户数据，你就从“工具提供者”变成“个人信息处理者”，PIPL 的义务会从纸面变成实际（告知同意、加密、删除、审计、数据出境等全部压上来）。这台服务器只放官网、隐私政策、支持页。
- 备案后 App 名称、主体、域名、接入商、包名/签名变化，要做**备案变更**；不要在上架前随意换证书或 Bundle ID。
- 备案号下来前可以先上其他区/TestFlight，但**国区不能先提交**；Apple 国区 ICP 字段为空会卡住。
- 你的云服务器如果在境外（Vercel、海外 VPS 等），无法做 ICP 备案，需要换大陆服务器。

### 2.2 Apple 中国区合规声明（AI / 安全评估）

Apple 的“View China mainland compliance information”页面要求：所有在国区上架的 App 都要完成两类声明：

- **AI 生成/合成内容**：是否提供 AI 聊天、图像/视频生成、换脸/变声等；如提供，需提交大模型/算法备案号。
- **需要安全评估的功能**：如分发 AI 生成内容、端到端加密即时通信（EIM）等；如提供，需提交安全评估证明和报告。

存量 App 的截止日期是 **2027-01-31**；新 App 在提交/上架前完成声明。本 App **没有 AI、没有 E2E 即时通信**，两项都应选 **No**，但必须完成声明，否则国区不可售。

另外，Apple 的《反电信网络诈骗法》《网络安全法》合规信息主要面向**中国大陆组织主体**（展示公司中文名、统一社会信用代码/USCI）；个人主体以 App Store Connect 合规页实际提示为准。

### 2.3 隐私政策 URL + 支持 URL

- Apple 审核指南 5.1.1 要求 App 有隐私政策；App Store Connect 必填隐私政策 URL。
- 用备案域名托管 HTTPS 页面，中文，内容至少包括：
  - 开发者/运营者名称、联系方式、生效日期；
  - 处理哪些信息、目的、方式、存储位置和期限；
  - 数据流向：**仅传输到用户自行配置的 WebDAV 服务器，开发者不运营该服务器、不访问其中数据**；
  - 权限清单（相册、相机、麦克风、定位/WiFi、本地网络、通知）及用途；
  - 第三方 SDK 清单（Flutter 及插件）及用途；
  - 儿童个人信息专章、监护人同意方式；
  - 用户权利：查询、更正、删除、撤回同意、注销/退出（本 App 无账号，写“删除全部数据”）；
  - 安全措施、数据出境提示（用户选择境外 WebDAV 时）、投诉渠道；
  - 未成年人模式说明（本 App 面向家长，不面向未成年人独立使用）。
- 同时准备“用户协议/EULA”；Apple 可以用标准 EULA，但中国法下建议有中文用户协议。

### 2.4 审核可演示（Apple 2.1）

审核员不会自己准备 WebDAV。必须提供以下至少一种：

- **演示模式**：首次启动可“跳过配置，查看演示数据”，内置样例照片/时间线和全部界面；
- **测试 WebDAV**：审核备注里给出可用的 HTTPS WebDAV 地址、用户名、密码（有效期覆盖审核期）；
- **示例二维码**：电视配对/配置导入的示例码；
- 审核备注说明：数据只存储在用户自选服务器，开发者无法访问；哪些功能需要两台设备/电视才能测试。

否则大概率 2.1 App Completeness 拒审。

### 2.5 能产出 App Store 分发包（工程阻断，非合规但会卡上架）

当前审计发现：

- `ios/GithubActionsExportOptions.plist`：`method=development`、`signingStyle=manual`、描述文件 `diary1114`，不是 App Store 分发配置；
- `ios/Runner.xcodeproj/project.pbxproj`：手动签名 + `PROVISIONING_PROFILE_SPECIFIER=diary1114`；
- `ios/Podfile.lock` 与 `pubspec.yaml` 严重不一致（锁文件含 `mobile_scanner`、`flutter_local_notifications`、`workmanager_apple`、`video_compress`、`DKImagePickerController`、`SDWebImage` 等当前依赖里没有的库）；
- `Info.plist` 没有 `UIApplicationSceneManifest`，但 `AppDelegate.swift` 已使用 `FlutterImplicitEngineDelegate`、`SceneDelegate.swift` 已编译；
- `GeneratedPluginRegistrant.m` 同时注册 `file_picker` 和 `file_picker_ohos` 的 `FilePickerPlugin`；
- iOS 上的扫码入口调用鸿蒙桥 `OhosMediaBridge.scanBarcode()`，在 iOS 上必然失败，界面却仍显示“打开鸿蒙扫码”。

这些需要先在**确定要提交的分支**（`master` 还是 `feat/ohos`）上修好，否则连可上传的 archive 都可能产不出来。

---

## 三、App 内合规改造清单（按优先级）

### P0：不改就无法上架

| 项目 | 现状/证据 | 要改成什么 |
|---|---|---|
| 首启同意 | `lib/main.dart` 启动后直接进 `SetupScreen`；全库无隐私政策/同意/勾选框 | 新增 `ConsentScreen`：隐私政策 + 用户协议 + 儿童个人信息规则 + “我是家长/监护人”确认；独立勾选，不默认勾选；提供“暂不同意（仅本地使用）” |
| 隐私政策/用户协议入口 | `settings_screen.dart`、`app_settings_screen.dart` 的“关于”只有版本号 | 关于页加入：隐私政策、用户协议、儿童规则、权限说明、第三方 SDK 清单、联系方式、备案号 + 备案系统链接 |
| 儿童监护人同意 | 首屏即要求宝宝昵称、生日、受孕日；无监护人确认 | 涉及不满 14 周岁儿童信息时，单独弹窗取得监护人同意；同意前不采集、不上传；提供拒绝选项 |
| 虚假“端到端加密”宣传 | `site/index.html` 写“云端端对端加密”；App 内写“配置信息已加密处理”“已加密存储”；实际 `config.json` 明文含 WebDAV 密码，媒体裸传，二维码只是硬编码 XOR | 删除或改成准确表述：“数据仅存储在您自行配置的服务器；我们无法访问”；密码改 Keychain；二维码改 AES-GCM/一次性配对码；媒体走 HTTPS |
| 权限用途字符串 | 缺 `NSMicrophoneUsageDescription`、`NSLocalNetworkUsageDescription`；多余的 `NSLocationAlwaysAndWhenInUseUsageDescription`；无效的 `NSUserNotificationsUsageDescription`；后台模式 `fetch/processing` 无实现 | 按真实功能逐项补齐/删除；定位改为用户点击“识别 WiFi”时再申请并先说明用途；能去掉“按 WiFi 自动切换”就整体去掉定位权限 |
| 隐私清单 | 全仓无 `PrivacyInfo.xcprivacy`；插件自带清单（photo_manager 声明 Photos/Videos，shared_preferences 声明 UserDefaults 等） | 新增 `ios/Runner/PrivacyInfo.xcprivacy`：Tracking=false、TrackingDomains 空、按需声明 UserDefaults/FileTimestamp 等 required-reason API，并加入 Runner Copy Bundle Resources |
| App 隐私申报 | 尚未申报 | 不要直接选“Data Not Collected”：App 会把照片/视频/文字/受孕日/deviceId/WiFi SSID 写入 WebDAV。建议保守申报“用户内容（照片/视频/文字）”“健康（受孕日）”“位置（WiFi SSID，若随配置上传）”“标识符（deviceId）”，并在隐私政策/审核备注说明仅传至用户自选服务器、开发者不访问 |
| 审核演示 | 无 demo 模式、无测试 WebDAV | 增加演示模式；审核备注提供测试 WebDAV/账号/示例二维码；确保审核期可用 |
| App Store 分发包 | 导出配置 development、手动描述文件、Podfile.lock 不一致、UIScene 缺失、插件重复注册 | 目标分支重做签名/描述文件/ExportOptions；删除旧 Podfile.lock 重新 pod install；补 UIScene；解决 file_picker 冲突；修或隐藏 iOS 扫码入口 |
| 导出合规 | `Info.plist` 无 `ITSAppUsesNonExemptEncryption` | 仅用系统 TLS/哈希，通常填“豁免”；在 ASC 出口合规问卷中如实回答；加 `ITSAppUsesNonExemptEncryption=false` 可减少每次上传阻断 |

### P1：合规必需，建议同批完成

| 项目 | 现状/证据 | 要改成什么 |
|---|---|---|
| 明文凭据 | WebDAV 密码明文存 `SharedPreferences`，并写入上传的 `config.json`；二维码含密码 | 密码/凭据改 Keychain（如 `flutter_secure_storage`）；远端 `config.json` 不含密码；二维码不含长期密码或改为一次性配对码 |
| HTTP 明文 | 允许 `http://` 任意地址；Basic Auth 凭据和儿童照片明文过网 | 默认只允许 HTTPS；局域网 HTTP 需显式提示“仅限可信局域网”；对非 HTTPS 给出风险提示 |
| WiFi SSID 上传 | `wifiSsid` 写入 `WebDavMirror.toJson()`，随 `config.json` 上传 | 尽量只存本地；必须同步时在隐私政策披露，并考虑与位置权限解绑（手动填 WiFi 名） |
| 相册 limited 处理 | `media_service.dart` 用 `permission.isAuth` 判断，limited 被当成无权限；保存时默认 readWrite | 改 `hasAccess`；保存场景申请 `addOnly`；补 limited 访问说明 |
| 权限拒绝路径 | 定位/相册拒绝后部分流程体验断裂；定位在页面打开时自动弹 | 所有权限先说明再申请；拒绝后不阻断核心功能；提供“去设置” |
| 数据权利 | 只有单条删除和“清除本地配置，云端保留”；无“删除全部云端数据”、无导出、无撤回同意 | 设置页增加：撤回隐私同意、删除该宝宝全部本地+云端数据、数据导出（可复用现有远端删除接口） |
| 儿童/敏感信息 | 无儿童专章、无监护人同意、无加密存储说明 | 见第四节；补儿童个人信息处理规则；照片/视频/受孕日按敏感信息处理 |
| 年龄分级/类目 | 未定 | 4+；“生活/亲子”类，不要进 Kids Category；孕期记录加“仅记录，不构成医疗建议” |
| 本地网络 | TV 配对、局域网 WebDAV 需要本地网络权限 | 补 `NSLocalNetworkUsageDescription`；如用 Bonjour 补 `NSBonjourServices`；审核备注说明用途 |
| 后台模式 | `UIBackgroundModes=fetch/processing`，但无后台任务实现 | 删除；如确实要后台上传，再补 BGTaskScheduler 实现和说明 |

### P2：建议项（不阻断，但降低风险/成本）

- 办理软件著作权：iOS 国区非强制，但备案、侵权投诉、Android 渠道常用；建议办。
- 补 `zh-Hans` 本地化和 `InfoPlist.strings`；权限文案用中文。
- 统一版本号（pubspec 1.0.3 vs UI 显示 1.0.0）。
- iPad：已声明支持 iPad，准备 iPad 截图并逐屏验证；不想支持就把 `TARGETED_DEVICE_FAMILY` 改为 1。
- `uploadSymbols` 改为 true；媒体缓存从 Documents 移到 Caches 或排除 iCloud 备份。
- 更新 `README.md` 和官网：把“不会上传任何个人信息到第三方服务器”改为“不向开发者服务器上传”；删除“端到端加密”；官网 iOS 下载从 `itms-services` 改为 App Store 链接。
- App 名称/图标做商标与同名检索，避免国区名称冲突。
- 真机验证：相册 limited、定位拒绝、本地网络拒绝三条路径。

---

## 四、儿童与敏感个人信息专项

这个 App 的核心数据是儿童信息，这是国区合规的真正重点，不是年龄分级。

- **法律定性**：不满 14 周岁儿童的个人信息属于敏感个人信息；照片、视频、生日、昵称、受孕日（健康信息）都在内。
- **监护人同意**：PIPL 第 31 条要求取得父母或其他监护人同意；儿童个人信息网络保护规定要求制定**专门的儿童个人信息处理规则**。App 内要有独立于用户协议的监护人确认，不能用一个“同意用户协议”勾选框代替。
- **单独同意**：处理敏感个人信息要单独同意（PIPL 第 29 条），并告知必要性及对个人权益的影响（第 30 条）。
- **最小必要**：昵称、生日、受孕日、照片/视频都要能说明用途；能本地完成的不要上传；WiFi SSID、deviceId 这类可选项尽量本地化。
- **安全措施**：PIPL 第 51 条要求加密、去标识化等；儿童规定第 13 条要求加密存储。至少做到：凭据进 Keychain、传输 HTTPS、敏感字段不明文进 `config.json`、二维码不长期携带密码。
- **删除与撤回**：提供删除全部数据、撤回同意、拒绝非必要处理的路径；删除要覆盖本地缓存和远端 WebDAV 数据。
- **不得用于营销**：不得基于儿童信息做广告/用户画像；本 App 无广告，保持现状。
- **未成年人模式**：本 App 用户是家长，不是未成年人独立使用，通常不触发《移动互联网未成年人模式建设指南》；在隐私政策中说明“不面向未成年人独立使用”。如果未来做“给孩子自己用”的界面/内容，需要重新评估。
- **医疗边界**：孕期/受孕日只是记录，不提供诊断或健康建议；在隐私政策和界面写清“不构成医疗建议”。

---

## 五、明确“不适用/低风险”的项（避免过度合规）

| 事项 | 结论 | 说明 |
|---|---|---|
| 游戏版号 | 不适用 | 非游戏 |
| 网络文化经营许可证 | 不适用 | 无直播、演出、艺术品、比赛等经营性内容 |
| 教育移动应用备案 | 不适用（视定位） | 不提供课程/教学/测评；营销文案避免“早教课程” |
| 医疗/金融资质 | 不适用 | 不做诊断、不涉资金；孕期记录加免责声明 |
| 算法推荐备案 | 不适用 | 无推荐算法 |
| 生成式 AI / 深度合成备案 | 不适用 | 无 AI 生成功能；Apple 中国区声明选 No |
| 数据出境安全评估 | 开发者侧不适用 | 开发者不接收数据；但用户选境外 WebDAV 时，隐私政策要提示；不要默认/推荐境外服务器 |
| 个人信息保护合规审计 | 当前不触发 | 未达监管规定的用户量/处理规模门槛；被监管要求时再做 |
| 账号注销（Apple 5.1.1(v)） | 不适用 | 无账号体系；但仍要提供“删除全部数据” |
| 应用内购买（IAP） | 不适用 | 免费、无数字商品 |
| 未成年人模式 | 基本不适用 | 用户是家长；隐私政策说明即可 |
| 软件著作权 | iOS 非必需 | 建议办理，便于备案/投诉/Android 渠道 |

---

## 六、建议执行顺序（个人主体，最快路径）

| 阶段 | 时间 | 事项 | 产出 |
|---|---|---|---|
| 第 0–1 周 | 并行 | 域名实名、买大陆云服务器、找接入商提交网站 ICP 备案；注册/确认 Apple 个人开发者账号；写隐私政策/用户协议/儿童规则初稿 | 备案受理号；文案初稿 |
| 第 1–2 周 | 并行 | 做 P0 代码/配置：首启同意、关于页、权限文案/流程、隐私清单、删虚假宣传、密码 Keychain、演示模式；修 iOS 构建/签名/Podfile.lock/扫码 | 可内测包 |
| 第 3 周 | 内测 | TestFlight 内测；修权限拒绝/limited/本地网络路径；准备 App Store 截图、隐私政策 URL、支持 URL、审核备注 | TestFlight 通过 |
| 第 4–6 周 | 等备案 | 网站 ICP 备案通过后补 App 备案；拿到备案号后填 App Store Connect 中国大陆 ICP 字段；提交国区审核 | 国区上架 |
| 上架后 | 持续 | 备案变更（主体/域名/名称/包名变化）、隐私政策更新、儿童信息投诉处理、年度自查 | 合规维护 |

**关键路径是备案，不是代码。** 备案 20 个工作日是法定上限，实际可能更久；建议第 0 周就开始，不要等代码做完。

---

## 七、需要你确认的信息

1. 提交分支：`master` 还是 `feat/ohos`？两者 iOS 依赖集完全不同（`feat/ohos` 无 `mobile_scanner`，扫码走鸿蒙桥），必须先定分支再修构建。
2. 你所在省份个人备案的额外要求（域名后缀、服务器租期、App 数量），以接入商/省管局为准。
3. Apple 开发者账号是否已注册、是否个人主体；`diary1114` 描述文件是否为 App Store 分发描述文件、是否含 wifi-info 能力。
4. 是否有可给审核用的测试 WebDAV（HTTPS、有效期覆盖审核期）。
5. 是否保留“按 WiFi 自动切换 WebDAV 镜像”：保留则要位置权限 + 单独同意 + 审核说明；去掉可显著降低审核和合规成本。
6. 是否计划同时上 Android/鸿蒙：需要软著、各渠道备案/隐私检测，节奏不同。
7. App 隐私标签倾向：保守申报“用户内容/健康/位置/标识符”，还是先做本地化/加密改造后再争取“Data Not Collected”。
8. 是否已有隐私政策/用户协议文本；没有的话建议先出中文初稿再送法务/合规复核。

---

## 八、参考来源

- 工信部信管〔2023〕105 号《关于开展移动互联网应用程序备案工作的通知》：https://www.gov.cn/zhengce/zhengceku/202308/content_6897341.htm
- 上述通知官方解读：https://www.gov.cn/zhengce/202308/content_6897437.htm
- Apple App 信息与合规信息（中国大陆 ICP 备案号）：https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information
- Apple 查看中国大陆合规信息（AI/安全评估声明、2027-01-31 存量截止）：https://developer.apple.com/help/app-store-connect/manage-compliance-information/view-china-mainland-compliance-information
- Apple 第三方 SDK 隐私清单与签名要求（Flutter、image_picker_ios、path_provider_ios、shared_preferences_ios、video_player_avfoundation、share_plus、file_picker 等在列）：https://developer.apple.com/support/third-party-SDK-requirements/
- Apple 隐私清单：https://developer.apple.com/documentation/bundleresources/privacy-manifest-files
- Apple App 审核指南：https://developer.apple.com/app-store/review/guidelines/
- Apple 出口合规：https://developer.apple.com/help/app-store-connect/manage-app-information/overview-of-export-compliance
- 《个人信息保护法》：https://www.npc.gov.cn/npc/c2/c30834/202108/t20210820_313088.html
- 《儿童个人信息网络保护规定》：https://www.gov.cn/zhengce/zhengceku/2019-08/22/content_5458118.htm
- 《网络数据安全管理条例》（2025-01-01 施行）：https://www.gov.cn/zhengce/content/202409/content_6977766.htm

---

*本文是合规差距分析，不构成法律意见；涉及备案、儿童个人信息、隐私政策的具体口径，建议以省管局/接入商和执业律师的最终意见为准。*
