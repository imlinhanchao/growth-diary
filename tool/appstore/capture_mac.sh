#!/bin/bash
# 在 mac-mini 上运行：启动模拟器 → 装干净 App → 跑截图集成测试 →
# 轮询 App 沙盒里的 screenshot_step.txt，每换一步就 simctl 截一张整屏。
#
# 参数：<SIMULATOR_UDID> <输出目录> [bundle-id]
# 环境变量：PROJ（项目目录，默认 ~/flutter-work/growth-diary）
set -uo pipefail

UDID="${1:?simulator udid required}"
OUT="${2:?output dir required}"
BUNDLE="${3:-com.growthdiary.growthDiary}"
PROJ="${PROJ:-$HOME/flutter-work/growth-diary}"
FLUTTER="${FLUTTER:-/Users/hancel/flutter/bin/flutter}"
LOG=/tmp/appstore-shot-test.log

mkdir -p "$OUT"
rm -f "$OUT"/*.png 2>/dev/null || true
: > "$LOG"

echo "== boot $UDID"
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b
xcrun simctl ui "$UDID" appearance light
xcrun simctl status_bar "$UDID" override \
  --time "9:41" --batteryLevel 100 --wifiBars 3 --cellularBars 4 2>/dev/null || true

# 从干净安装开始，确保首屏是「初始设置」
xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
xcrun simctl uninstall "$UDID" "$BUNDLE" 2>/dev/null || true

# 非登录 SSH 的 PATH 里没有 Homebrew，Flutter 需要 CocoaPods（pod）才能装 iOS 插件
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

cd "$PROJ" || exit 3
echo "== flutter test ($PROJ)"
"$FLUTTER" test integration_test/appstore_screenshot_flow_test.dart \
  -d "$UDID" --dart-define=APPSTORE_SCREENSHOT=true >>"$LOG" 2>&1 &
TESTPID=$!

last=""
captured=0
for _ in $(seq 1 1800); do
  CONTAINER=$(xcrun simctl get_app_container "$UDID" "$BUNDLE" data 2>/dev/null || true)
  if [ -n "$CONTAINER" ] && [ -f "$CONTAINER/Documents/screenshot_step.txt" ]; then
    CUR=$(tr -d '\r\n' <"$CONTAINER/Documents/screenshot_step.txt" 2>/dev/null)
    if [ -n "$CUR" ] && [ "$CUR" != "$last" ]; then
      sleep 0.7
      if xcrun simctl io "$UDID" screenshot "$OUT/${CUR}.png" >/dev/null 2>&1; then
        echo "CAPTURED ${CUR}.png"
        captured=$((captured + 1))
      fi
      last="$CUR"
    fi
  fi
  kill -0 "$TESTPID" 2>/dev/null || break
  sleep 0.2
done

wait "$TESTPID"
RC=$?
echo "== flutter-test-exit=$RC captured=$captured"
grep -E "APPSTORE-SHOT-MARK|Error|error:|failed|FAILED|Exception|✓|✗" "$LOG" | tail -n 30 || true
echo "== log tail"
tail -n 25 "$LOG"
exit $RC
