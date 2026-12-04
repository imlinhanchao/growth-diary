#!/usr/bin/env python3
"""从采集到的原始截图里挑出上架用的几张，按商店顺序命名并压成无 alpha 的 RGB PNG。

用法：
    python3 tool/appstore/curate.py appstore/raw/6.9-inch appstore/screenshots/6.9-inch
    python3 tool/appstore/curate.py appstore/raw/6.5-inch appstore/screenshots/6.5-inch
"""
import os
import shutil
import sys

from PIL import Image

# (输出文件名, 原始截图名, 商店里这张的用途)
CURATED = [
    ("01-home.png", "02-home.png", "时间轴首页"),
    ("02-detail.png", "03-detail.png", "记录详情"),
    ("03-add.png", "05-add-menu.png", "添加记录（展开菜单）"),
    ("04-timeline.png", "10-home-scrolled.png", "按月龄归档的时间轴"),
    ("05-settings.png", "06-settings.png", "设置"),
    ("06-privacy.png", "08-privacy.png", "隐私政策"),
]


def main() -> int:
    raw = sys.argv[1] if len(sys.argv) > 1 else "appstore/raw/6.9-inch"
    out = sys.argv[2] if len(sys.argv) > 2 else "appstore/screenshots/6.9-inch"
    os.makedirs(out, exist_ok=True)
    for name in os.listdir(out):
        if name.endswith(".png"):
            os.remove(os.path.join(out, name))
    for out_name, raw_name, _purpose in CURATED:
        src = os.path.join(raw, raw_name)
        if not os.path.exists(src):
            print(f"缺少 {src}")
            return 1
        with Image.open(src) as im:
            # 商店截图不能带 alpha：统一铺白底转 RGB
            if im.mode in ("RGBA", "LA", "P"):
                im = im.convert("RGBA")
                bg = Image.new("RGB", im.size, (255, 255, 255))
                bg.paste(im, mask=im.getchannel("A"))
                flat = bg
            else:
                flat = im.convert("RGB")
            dst = os.path.join(out, out_name)
            flat.save(dst, "PNG", optimize=True)
            print(f"{out_name:<18} ← {raw_name:<22} {flat.size[0]}x{flat.size[1]} RGB")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
