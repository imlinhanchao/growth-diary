#!/usr/bin/env python3
"""校验 App Store 截图：尺寸、位深/色彩模式、是否含透明通道、文件大小。

用法：
    python3 tool/appstore/validate.py appstore/screenshots/6.9-inch
    python3 tool/appstore/validate.py            # 默认检查 appstore/screenshots 下全部

App Store Connect 对 iPhone 截图的要求（2026）：
  * 6.9"（iPhone 16/17/18 Pro Max）：1320×2868 或 1290×2796，竖屏
  * 6.5"（iPhone Xs Max / 11 Pro Max / 12–15 Pro Max）：1242×2688 或 1284×2778，竖屏
  * PNG 或 JPEG，sRGB，**不能带 alpha 通道**，单张 ≤ 10 MB，每个尺寸 3–10 张
"""
import glob
import os
import sys

from PIL import Image

ALLOWED = {
    "6.9-inch": {(1320, 2868), (1290, 2796)},
    "6.5-inch": {(1242, 2688), (1284, 2778)},
}
MAX_BYTES = 10 * 1024 * 1024


def check_dir(path: str) -> bool:
    label = os.path.basename(path.rstrip("/"))
    allowed = ALLOWED.get(label)
    files = sorted(glob.glob(os.path.join(path, "*.png")))
    print(f"\n== {label}: {len(files)} 张" + ("" if allowed else "（未登记尺寸，仅做基础检查）"))
    ok_all = True
    for f in files:
        with Image.open(f) as im:
            size = im.size
            mode = im.mode
            alpha = "A" in mode or (mode == "P" and "transparency" in im.info)
            w, h = size
        size_ok = allowed is None or size in allowed
        mode_ok = mode in ("RGB", "L")
        bytes_ = os.path.getsize(f)
        size_mb = bytes_ / 1024 / 1024
        prob = []
        if not size_ok:
            prob.append(f"尺寸 {w}x{h} 不在 {sorted(allowed)}")
        if not mode_ok:
            prob.append(f"色彩模式 {mode} 不是 RGB")
        if alpha:
            prob.append("含透明通道")
        if bytes_ > MAX_BYTES:
            prob.append(f"超过 10MB ({size_mb:.1f}MB)")
        ok = not prob
        ok_all = ok_all and ok
        print(f"  {'OK  ' if ok else 'FAIL'} {os.path.basename(f):<28} {w}x{h} {mode:<5} {size_mb:5.2f}MB"
              + ("  ← " + "；".join(prob) if prob else ""))
    return ok_all


def main() -> int:
    root = os.path.join(os.path.dirname(__file__), "..", "..", "appstore", "screenshots")
    targets = sys.argv[1:] or [
        os.path.join(root, d) for d in ("6.9-inch", "6.5-inch")
    ]
    ok = True
    for t in targets:
        if not os.path.isdir(t):
            print(f"跳过不存在的目录：{t}")
            continue
        ok = check_dir(t) and ok
    print("\n结论：" + ("全部通过 ✅" if ok else "存在问题 ❌"))
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
