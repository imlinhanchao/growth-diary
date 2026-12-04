# App Store 商店截图（iPhone）

面向 App Store Connect「App 预览和截屏」上传位整理好的截图。所有图都是在 **iOS 模拟器里真实运行 App**
（用 `integration_test` 驱动点击/路由）截取的原生画面，不是拼 UI；状态栏由 `simctl status_bar` 统一成
Apple 官方的 `9:41 · 满电 · 满格 Wi-Fi`。

## 目录

```
appstore/
├── screenshots/            # ① 可以直接上传 App Store Connect（无 alpha，RGB）
│   ├── 6.9-inch/           #   1320×2868（iPhone 16/17/18 Pro Max）
│   └── 6.5-inch/           #   1242×2688（iPhone 11 Pro Max 等 6.5" 机型）
├── marketing/6.9-inch/     # ② 带中文标题文案的「广告图」版本（同样是 1320×2868）
├── raw/                    # 采集到的全部候选原图（含未选用的页面/滚动位置）
├── frames/                 # Apple 官方 iPhone 18 Pro Max 机模 PNG（合成营销图用）
└── README.md
```

## 上传位置与尺寸

| App Store Connect 位置 | 使用目录 | 像素 |
|---|---|---|
| iPhone 6.9 英寸显示屏 | `screenshots/6.9-inch/` | 1320×2868 |
| iPhone 6.5 英寸显示屏（可选，老机型回退用） | `screenshots/6.5-inch/` | 1242×2688 |

App 只声明了 iPhone（`TARGETED_DEVICE_FAMILY = 1`），**不需要 iPad 截图**。

### 推荐上传顺序（两套同名同顺序，任选一套）

| 顺序 | 文件 | 画面 | 文案（营销版） |
|---|---|---|---|
| 1 | `01-home.png` | 时间轴首页（封面 + 月龄条 + 记录卡片） | 记录每个成长瞬间 |
| 2 | `02-detail.png` | 记录详情（文字 + 照片） | 照片、视频、文字都在一处 |
| 3 | `03-add.png` | 展开的「添加视频 / 照片 / 写日记」 | 随手记下今天 |
| 4 | `04-timeline.png` | 向下滚动的时间轴（5月龄、3月龄分组） | 按月龄自动归档 |
| 5 | `05-settings.png` | 设置（宝宝信息 / WebDAV / 投屏 / 应用） | 宝宝信息与云存储一处管理 |
| 6 | `06-privacy.png` | 隐私政策 | 日记只存在你的服务器 |

* `screenshots/` 是纯净的 App 截图，最稳妥、审核零风险；
* `marketing/` 是在同样的截图外套了机模 + 中文标题，更吸引点击，Apple 允许商店截图做这种排版
  （文案必须与功能一致，不能夸大）；目录里的 `check-contact-sheet.jpg` 只是 3×2 预览图，**不要上传**。
* 营销版第一张建议用 `01-home.png`（整屏 hero 封面 + 月龄戳 + 完整一条记录，缩略图下最有辨识度）；
  `04-timeline.png` 顶部那条细边是真实滚动状态裁切出来的上一条记录图片，属原生 UI。

两套都满足：PNG、RGB（无 alpha）、sRGB、单张 < 10 MB、iPhone 竖屏。

## 重新生成

```bash
# 1) 在 mac-mini 的 iOS 模拟器上重新采集（同步项目 + 构建 + 驱动 + 截屏 + 拉回）
tool/appstore/capture.sh <模拟器UDID> 6.9-inch
tool/appstore/capture.sh <6.5寸模拟器UDID> 6.5-inch

# 2) 挑选并按商店顺序命名、去掉 alpha
python3 tool/appstore/curate.py appstore/raw/6.9-inch appstore/screenshots/6.9-inch
python3 tool/appstore/curate.py appstore/raw/6.5-inch appstore/screenshots/6.5-inch

# 3) 生成营销版（需要 PIL 与 Noto Sans CJK 字体）
python3 tool/appstore/marketing.py --raw-dir appstore/raw/6.9-inch --out-dir appstore/marketing/6.9-inch
#    单张快调 / 清理旧图 / raw 未到时用垫图：
#    python3 tool/appstore/marketing.py --only 04-timeline --clean
#    python3 tool/appstore/marketing.py --placeholder

# 4) 校验尺寸 / 色彩模式 / 文件大小
python3 tool/appstore/validate.py
```

### 采集是怎么做的

模拟器是无头的，`simctl` 不提供点按注入，所以用 Flutter 集成测试驱动 UI：

* `integration_test/appstore_screenshot_flow_test.dart`：启动 App → 初始设置 →「体验演示模式」→
  依次进入首页、详情、全屏照片、添加菜单、设置、隐私政策等页面；每到一页把页面名写进沙盒
  `<Documents>/screenshot_step.txt`，并停住画面约 2.8 秒。
* `tool/appstore/capture_mac.sh`（在 mac 上跑）：轮询这个标记文件，一旦变化就
  `xcrun simctl io <udid> screenshot` 截整屏（含真实状态栏），因此拿到的是原生分辨率像素。

### 截图里的数据

用 App 自带的**演示模式**（无需 WebDAV 服务器）填充 5 条示例记录与插画。为了让商店图更像真实使用：

* `lib/constants/store_screenshot.dart` 的 `kStoreScreenshotMode` 只在
  `--dart-define=APPSTORE_SCREENSHOT=true` 时生效（`capture.sh` 已带上），作用是隐藏「演示模式」提示条、
  把宝宝昵称显示为「小团子」、设置里的 WebDAV 说明改成「连接你自己的 WebDAV 服务器」；
* 不传这个 define 时行为与线上完全一致，正式包不受影响。

## 本次采集环境

| 项 | 值 |
|---|---|
| 构建机 | mac-mini（Apple M4，macOS 27.0.1） |
| Xcode / 模拟器 | Xcode 27.2，iOS 27.2 runtime |
| 6.9 英寸设备 | iPhone 18 Pro Max（`4DEBFC94-CC42-49BE-92B3-B1CD87C92910`） |
| 6.5 英寸设备 | iPhone 11 Pro Max（`B1A9B7A1-EF7A-4202-8605-230C03399834`，模拟器名 `ASC-6.5-iPhone11ProMax`） |
| Flutter | 3.38.9 stable |
| 采集日期 | 2026-12-04 |

## 提交前检查清单

- [x] 6.9" 与 6.5" 各 6 张，均为 RGB 无 alpha，单张 < 10 MB
- [x] 状态栏统一 9:41、满电、满格，浅色外观
- [x] 截图为 App 真实页面，演示数据，无人像/隐私信息
- [x] 无 Apple 徽标、无评分、无「第一/最好」等夸大表述
- [ ] 上传后按上表顺序排列（ASC 里可拖动排序）
- [ ] 「App 预览」视频（可选）未包含在本目录
