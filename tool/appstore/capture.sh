#!/bin/bash
# 在 Linux 开发机上运行：同步项目到 mac-mini → 在指定 iOS 模拟器上
# 驱动 App 采集商店截图 → 把整屏 PNG 与日志拉回本地。
#
# 用法：
#   tool/appstore/capture.sh <simulator-udid> <本地输出标签>
# 例：
#   tool/appstore/capture.sh 4DEBFC94-CC42-49BE-92B3-B1CD87C92910 6.9-inch
set -euo pipefail

MAC="${MAC:-hancel@192.168.50.10}"
MAC_HOME="${MAC_HOME:-/Users/hancel}"
REMOTE_PROJ="${REMOTE_PROJ:-$MAC_HOME/flutter-work/growth-diary}"
BUNDLE="${BUNDLE:-com.growthdiary.growthDiary}"

UDID="${1:?需要模拟器 UDID}"
LABEL="${2:?需要输出标签，如 6.9-inch}"

SRC="$(cd "$(dirname "$0")/../.." && pwd)"
LOCAL_OUT="$SRC/appstore/raw/$LABEL"
REMOTE_OUT="/tmp/appstore-raw-$LABEL"

echo "== 同步项目到 $MAC:$REMOTE_PROJ"
cd "$SRC"
tar czf - \
  --exclude=./build \
  --exclude=./.git \
  --exclude=./.dart_tool \
  --exclude=./.fvm \
  --exclude=./ios/Pods \
  --exclude=./ios/Flutter/Generated.xcconfig \
  --exclude=./ios/Flutter/Flutter-Generated.xcconfig \
  --exclude=./ohos \
  --exclude=./harmony \
  --exclude=./site \
  --exclude=./appstore \
  . | ssh -o BatchMode=yes "$MAC" "mkdir -p '$REMOTE_PROJ' && tar xzf - -C '$REMOTE_PROJ'"

echo "== 上传截屏脚本"
scp -q -o BatchMode=yes "$SRC/tool/appstore/capture_mac.sh" "$MAC:/tmp/appstore_capture.sh"

echo "== 在 mac 上构建驱动并截屏（首次构建可能需要几分钟）"
ssh -o BatchMode=yes "$MAC" \
  "PROJ='$REMOTE_PROJ' bash /tmp/appstore_capture.sh '$UDID' '$REMOTE_OUT' '$BUNDLE'" \
  2>&1 | tee /tmp/appstore-capture-$LABEL.log

echo "== 拉回截图"
mkdir -p "$LOCAL_OUT"
rm -f "$LOCAL_OUT"/*.png 2>/dev/null || true
scp -q -o BatchMode=yes "$MAC:$REMOTE_OUT/*.png" "$LOCAL_OUT/" 2>/dev/null || true
scp -q -o BatchMode=yes "$MAC:/tmp/appstore-shot-test.log" "/tmp/appstore-test-$LABEL.log" 2>/dev/null || true

echo "== 本地结果："
ls -la "$LOCAL_OUT"
python3 - "$LOCAL_OUT" <<'PY'
import glob, os, sys
from PIL import Image
d = sys.argv[1]
for f in sorted(glob.glob(os.path.join(d, '*.png'))):
    with Image.open(f) as im:
        print(f"{os.path.basename(f)}: {im.size[0]}x{im.size[1]}")
PY
