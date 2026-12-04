/// App Store 截图专用开关。
///
/// 通过 `--dart-define=APPSTORE_SCREENSHOT=true` 在采集商店截图时打开：
/// 演示数据使用干净的宝宝昵称，并隐藏「演示模式」提示条，
/// 让商店截图展示的是真实使用形态，而不是体验模式提示。
///
/// 默认（不传该 define）为 `false`，对正式构建与日常开发没有任何影响。
const bool kStoreScreenshotMode =
    bool.fromEnvironment('APPSTORE_SCREENSHOT');
