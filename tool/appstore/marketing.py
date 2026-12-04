#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""成长日记 · App Store 营销截图生成器（1320×2868，RGB，无 alpha）。

把模拟器原生截图（1320×2868，含真实 iOS 状态栏）套进 Apple 官方
iPhone 18 Pro Max 机模，加顶部中文标题 / 副标题，输出可直接上传
App Store Connect 的商店图。

用法（在仓库任意位置执行均可）：
    python3 tool/appstore/marketing.py
    python3 tool/appstore/marketing.py --raw-dir appstore/raw/6.9-inch \
                                       --out-dir appstore/marketing/6.9-inch
    python3 tool/appstore/marketing.py --placeholder      # 原始截图没到时用垫图跑通
    python3 tool/appstore/marketing.py --only 01-home,02-detail

依赖：Pillow 10（本机无 numpy，全部用 PIL 实现）。中文字体用系统
Noto Sans CJK（.ttc index=2 = 简体中文）。
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

# ---------------------------------------------------------------------------
# 模板参数（要改文案 / 配色 / 版式，只改这一段就够）
# ---------------------------------------------------------------------------

REPO_ROOT = Path(__file__).resolve().parents[2]

CANVAS = (1320, 2868)                  # App Store 6.9" 竖屏尺寸，Apple 要求
MARGIN = 96                            # 左右安全边距（px）

# 背景：暖粉竖向渐变 + 柔和光斑
BG_TOP = (255, 248, 250)               # #FFF8FA
BG_BOTTOM = (255, 233, 241)            # #FFE9F1

# (圆心 (x, y), 半径, 颜色, 峰值不透明度 0-255)
GLOWS = [
    ((150, 235), 520, (255, 205, 224), 118),
    ((1205, 690), 560, (255, 213, 232), 96),
    ((330, 2705), 690, (255, 197, 220), 92),
]

# 文案
TITLE_SIZE = 92                        # 主标题字号（spec: 88–96）
TITLE_MIN_SIZE = 78                    # 标题过长时的最小收缩字号
TITLE_COLOR = (163, 27, 79)            # #A31B4F
TITLE_TOP = 140                        # 主标题墨迹顶部 y

SUB_SIZE = 42                          # 副标题字号（spec: 40–44）
SUB_COLOR = (138, 106, 117)            # #8A6A75
TITLE_SUB_GAP = 44                     # 主标题底部到副标题顶部
SUB_LINE_GAP = 0.62                    # 副标题多行时行距（相对字号）

# 机模：Apple Design Resources 的 iPhone 18 Pro Max 边框（1470×3000 RGBA），
# 屏幕透明挖孔在 (75, 66)，尺寸正好 1320×2868，即原生截图尺寸。
FRAME_NAME = "iphone-18-pro-max.png"
FRAME_W, FRAME_H = 1470, 3000
SCREEN_X, SCREEN_Y, SCREEN_W, SCREEN_H = 75, 66, 1320, 2868

SCREEN_DISPLAY_W = 1000                # 画布里屏幕显示宽度（机模总宽约 1114，两侧留白 103）
FRAME_TOP = 420                        # 机模（含边框）顶部 y；底部留白约 175

# 机模投影：两层，近处实 + 远处散；朝下偏移（px）
SHADOWS = [
    dict(blur=18, opacity=58, dy=16, color=(150, 74, 102)),
    dict(blur=58, opacity=34, dy=46, color=(150, 74, 102)),
]

# 字体（.ttc index=2 = Noto Sans CJK SC 简体中文）
FONT_BOLD = "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"
FONT_REGULAR = "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc"
FONT_INDEX_SC = 2

# 每张图的输入 / 输出 / 文案。顺序即输出顺序。
SLIDES = [
    dict(
        raw="02-home.png",
        out="01-home.png",
        title="记录每个成长瞬间",
        subtitle="按宝宝月龄自动归档，翻开就是一条时间线",
    ),
    dict(
        raw="03-detail.png",
        out="02-detail.png",
        title="照片、视频、文字都在一处",
        subtitle="一条记录，留住当时的画面和心情",
    ),
    dict(
        raw="05-add-menu.png",
        out="03-add.png",
        title="随手记下今天",
        subtitle="文字、照片、视频，三种方式随意添加",
    ),
    dict(
        raw="10-home-scrolled.png",
        out="04-timeline.png",
        title="按月龄自动归档",
        subtitle="从出生到现在，每条记录都在它该在的位置",
    ),
    dict(
        raw="06-settings.png",
        out="05-settings.png",
        title="宝宝信息与云存储一处管理",
        subtitle="多宝宝切换、视频压缩、缓存清理",
    ),
    dict(
        raw="08-privacy.png",
        out="06-privacy.png",
        title="日记只存在你的服务器",
        subtitle="纯客户端，无账号、无广告、不上传第三方",
    ),
]

CONTACT_SHEET = "check-contact-sheet.jpg"   # 6 张缩略图 3×2 宫格，快速审核用
CONTACT_BG = (255, 248, 250)
CONTACT_COLS = 3

DEFAULT_RAW_DIR = "appstore/raw/6.9-inch"
DEFAULT_OUT_DIR = "appstore/marketing/6.9-inch"
DEFAULT_FRAMES_DIR = "appstore/frames"
PLACEHOLDER_IMAGE = "docs/ios-sim/demo-home.png"

PNG_COMPRESS_LEVEL = 6


# ---------------------------------------------------------------------------
# 基础绘制工具
# ---------------------------------------------------------------------------


def _smoothstep(t: float) -> float:
    return t * t * (3.0 - 2.0 * t)


def vertical_gradient(size, top, bottom):
    """竖向渐变。逐行生成 1×H 再放大，避免逐像素开销。"""
    w, h = size
    strip = Image.new("RGB", (1, h))
    px = strip.load()
    for y in range(h):
        t = _smoothstep(y / max(1, h - 1))
        px[0, y] = tuple(round(a + (b - a) * t) for a, b in zip(top, bottom))
    return strip.resize((w, h), Image.BILINEAR)


def add_glow(img, center, radius, color, alpha):
    """在已有图像上叠一团柔和光斑（椭圆填充 + 高斯模糊，低透明度）。"""
    w, h = img.size
    mask = Image.new("L", (w, h), 0)
    cx, cy = center
    ImageDraw.Draw(mask).ellipse(
        [cx - radius, cy - radius, cx + radius, cy + radius], fill=255
    )
    mask = mask.filter(ImageFilter.GaussianBlur(radius * 0.5))
    mask = mask.point(lambda v: round(v * alpha / 255))
    img.paste(Image.new("RGB", (w, h), color), (0, 0), mask)


def make_background():
    bg = vertical_gradient(CANVAS, BG_TOP, BG_BOTTOM)
    for glow in GLOWS:
        add_glow(bg, *glow)
    return bg


def load_font(path, size, index=FONT_INDEX_SC):
    return ImageFont.truetype(path, size, index=index)


def text_width(draw, text, font):
    bbox = draw.textbbox((0, 0), text, font=font)
    return bbox[2] - bbox[0]


def fit_font(text, path, size, min_size, max_width, index=FONT_INDEX_SC):
    """从 size 起逐级缩小，直到一行放得进 max_width；返回 (font, size)。"""
    probe = ImageDraw.Draw(Image.new("RGB", (8, 8)))
    while size > min_size:
        font = load_font(path, size, index)
        if text_width(probe, text, font) <= max_width:
            return font, size
        size -= 2
    return load_font(path, min_size, index), min_size


def wrap_cjk(draw, text, font, max_width):
    """按字符折行（中文）——尽量在标点后断，避免行首标点。"""
    lines, cur = [], ""
    for ch in text:
        trial = cur + ch
        if cur and text_width(draw, trial, font) > max_width:
            # 标点不落行首：把上一个字一起带下来
            if ch in "，。、；：！？,.;:!?）)」』" and len(cur) > 1:
                lines.append(cur[:-1])
                cur = cur[-1] + ch
            else:
                lines.append(cur)
                cur = ch
        else:
            cur = trial
    if cur:
        lines.append(cur)
    return lines


def draw_text_centered(img, text, font, color, top, max_width, line_gap=1.45):
    """把文字按“墨迹”水平居中、顶部对齐到 top；返回占用高度（可多行）。"""
    draw = ImageDraw.Draw(img)
    lines = [text]
    if text_width(draw, text, font) > max_width:
        lines = wrap_cjk(draw, text, font, max_width)
    y = top
    for i, line in enumerate(lines):
        l, t, r, b = draw.textbbox((0, 0), line, font=font)
        x = round((img.width - (r - l)) / 2 - l)
        draw.text((x, round(y - t)), line, font=font, fill=color)
        y += (b - t)
        if i < len(lines) - 1:
            y += round(font.size * (line_gap - 1))
    return y - top


# ---------------------------------------------------------------------------
# 机模
# ---------------------------------------------------------------------------


def load_frame(frames_dir):
    path = Path(frames_dir) / FRAME_NAME
    if not path.is_file():
        raise SystemExit(f"[error] 找不到机模：{path}")
    frame = Image.open(path).convert("RGBA")
    if frame.size != (FRAME_W, FRAME_H):
        raise SystemExit(
            f"[error] 机模尺寸不对：{frame.size}，期望 {(FRAME_W, FRAME_H)}"
        )
    return frame


def scaled_frame(frame, screen_display_w):
    """按“屏幕显示宽度”等比缩放机模，返回 (frame, scale, 挖孔在机模里的偏移)。"""
    scale = screen_display_w / SCREEN_W
    fw = round(FRAME_W * scale)
    fh = round(FRAME_H * scale)
    resized = frame.resize((fw, fh), Image.LANCZOS)
    hole_off = (round(SCREEN_X * scale), round(SCREEN_Y * scale))
    return resized, scale, hole_off


def screen_hole_mask(frame_scaled):
    """屏幕挖孔的形状遮罩（挖孔 255、机身 0）。

    用泛洪填充从屏幕中心取「被机身包住的透明区域」，得到挖孔的真实圆角形状；
    不要用方框近似——挖孔是圆角矩形，方框四角会伸出机身圆角之外。
    """
    alpha = frame_scaled.getchannel("A")
    seed = (alpha.width // 2, alpha.height // 2)
    if alpha.getpixel(seed) > 32:
        raise SystemExit("[error] 机模屏幕中心不是透明像素，无法识别屏幕挖孔")
    # 透明/不透明二值化后泛洪：只有与屏幕中心连通的透明区域才是挖孔
    barrier = alpha.point(lambda v: 0 if v <= 16 else 255)
    ImageDraw.floodfill(barrier, seed, 128, thresh=0)
    return barrier.point(lambda v: 255 if v == 128 else 0)


def device_silhouette(frame_scaled):
    """整块机身剪影（屏幕挖孔填实），供投影、以及裁剪截图使用。"""
    alpha = frame_scaled.getchannel("A").copy()
    alpha.paste(255, (0, 0), screen_hole_mask(frame_scaled))
    return alpha


def draw_shadow(canvas, silhouette, pos, blur, opacity, dy, color):
    w, h = canvas.size
    mask = Image.new("L", (w, h), 0)
    mask.paste(silhouette, (pos[0], pos[1] + dy))
    mask = mask.filter(ImageFilter.GaussianBlur(blur))
    mask = mask.point(lambda v: round(v * opacity / 255))
    canvas.paste(Image.new("RGB", (w, h), color), (0, 0), mask)


def fit_cover(img, size):
    """等比缩放到刚好盖满 size，再居中裁切（只有比例不符时才会裁，绝不拉伸）。"""
    tw, th = size
    sw, sh = img.size
    if sw / sh > tw / th:
        scale = th / sh
        new_w = round(sw * scale)
        img = img.resize((new_w, th), Image.LANCZOS)
        left = round((new_w - tw) / 2)
        return img.crop((left, 0, left + tw, th))
    scale = tw / sw
    new_h = round(sh * scale)
    img = img.resize((tw, new_h), Image.LANCZOS)
    top = round((new_h - th) / 2)
    return img.crop((0, top, tw, top + th))


def compose_phone(canvas, screenshot, frame, frame_top):
    """投影 → 截图 → 机模（最上层），返回机模在画布中的矩形。

    frame_top 是机模（含边框）顶部在画布里的 y；屏幕位置由机模挖孔偏移推出。
    """
    screen_w = SCREEN_DISPLAY_W
    raw_w, raw_h = screenshot.size
    screen_h = round(screen_w * raw_h / raw_w)          # 严格等比，不拉伸
    f_scaled, _, hole_off = scaled_frame(frame, screen_w)
    screen_left = round((CANVAS[0] - screen_w) / 2)
    frame_left = screen_left - hole_off[0]
    screen_top = frame_top + hole_off[1]

    silhouette = device_silhouette(f_scaled)
    for spec in SHADOWS:
        draw_shadow(canvas, silhouette, (frame_left, frame_top), **spec)

    shot = screenshot.convert("RGB")
    if (raw_w, raw_h) != (SCREEN_W, SCREEN_H):
        print(
            f"[warn] 截图尺寸 {raw_w}x{raw_h}，不是 {SCREEN_W}x{SCREEN_H}，已等比适配",
            file=sys.stderr,
        )
    shot = fit_cover(shot, (screen_w, screen_h))

    # 截图裁进机身形状：截图的方角不会从机模圆角外露出来（挖孔内完整可见）
    mask = Image.new("L", CANVAS, 0)
    mask.paste(silhouette, (frame_left, frame_top))
    mask = mask.crop(
        (screen_left, screen_top, screen_left + screen_w, screen_top + screen_h)
    )
    canvas.paste(shot, (screen_left, screen_top), mask)

    canvas.paste(f_scaled, (frame_left, frame_top), f_scaled)
    return (frame_left, frame_top, f_scaled.width, f_scaled.height)


# ---------------------------------------------------------------------------
# 单张渲染
# ---------------------------------------------------------------------------


def render_slide(screenshot, frame, title, subtitle, max_text_width):
    canvas = make_background()

    y = TITLE_TOP
    title_font, _ = fit_font(
        title, FONT_BOLD, TITLE_SIZE, TITLE_MIN_SIZE, max_text_width
    )
    y += draw_text_centered(canvas, title, title_font, TITLE_COLOR, y, max_text_width)

    y += TITLE_SUB_GAP
    sub_font = load_font(FONT_REGULAR, SUB_SIZE)
    draw_text_centered(canvas, subtitle, sub_font, SUB_COLOR, y, max_text_width)

    compose_phone(canvas, screenshot, frame, FRAME_TOP)
    return canvas


# ---------------------------------------------------------------------------
# 输出 / 校验 / 联系表
# ---------------------------------------------------------------------------


def save_png(img, path):
    if img.mode != "RGB":
        img = img.convert("RGB")
    if img.size != CANVAS:
        raise SystemExit(f"[error] {path} 尺寸 {img.size} != {CANVAS}")
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, format="PNG", compress_level=PNG_COMPRESS_LEVEL)
    return path


def build_contact_sheet(out_dir, out_path):
    thumbs = []
    for slide in SLIDES:
        p = out_dir / slide["out"]
        if not p.is_file():
            continue
        thumbs.append((slide["out"], Image.open(p).convert("RGB")))
    if not thumbs:
        return None

    thumb_w = 400
    thumb_h = round(thumb_w * CANVAS[1] / CANVAS[0])
    pad = 22
    label_h = 30
    cols = min(CONTACT_COLS, len(thumbs))
    rows = (len(thumbs) + cols - 1) // cols
    cell_w = thumb_w + pad
    cell_h = thumb_h + label_h + pad
    sheet = Image.new(
        "RGB",
        (cols * cell_w + pad, rows * cell_h + pad),
        CONTACT_BG,
    )
    draw = ImageDraw.Draw(sheet)
    label_font = load_font(FONT_REGULAR, 19)
    for i, (name, img) in enumerate(thumbs):
        cx = pad + (i % cols) * cell_w
        cy = pad + (i // cols) * cell_h
        sheet.paste(img.resize((thumb_w, thumb_h), Image.LANCZOS), (cx, cy))
        draw.rectangle(
            [cx, cy, cx + thumb_w - 1, cy + thumb_h - 1], outline=(232, 200, 212)
        )
        draw.text((cx + 2, cy + thumb_h + 6), name, font=label_font, fill=(120, 90, 100))
    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path, format="JPEG", quality=88, optimize=True)
    return out_path


def check_outputs(out_dir):
    rows = []
    for slide in SLIDES:
        p = out_dir / slide["out"]
        if not p.is_file():
            continue
        with Image.open(p) as im:
            rows.append(
                (
                    p.name,
                    f"{im.size[0]}x{im.size[1]}",
                    im.mode,
                    f"{p.stat().st_size / 1024:.0f} KB",
                )
            )
    return rows


# ---------------------------------------------------------------------------
# main
# ---------------------------------------------------------------------------


def parse_args(argv):
    ap = argparse.ArgumentParser(
        description="成长日记 App Store 营销截图（1320×2868）生成器"
    )
    ap.add_argument("--raw-dir", default=DEFAULT_RAW_DIR, help="原始截图目录")
    ap.add_argument("--out-dir", default=DEFAULT_OUT_DIR, help="输出目录")
    ap.add_argument("--frames-dir", default=DEFAULT_FRAMES_DIR, help="Apple 机模目录")
    ap.add_argument(
        "--only",
        default="",
        help="只渲染指定图（输出名或原始名，逗号分隔），如 01-home,02-detail",
    )
    ap.add_argument(
        "--placeholder",
        action="store_true",
        help=f"原始截图缺失时用 {PLACEHOLDER_IMAGE} 垫图（只为跑通模板）",
    )
    ap.add_argument("--no-contact-sheet", action="store_true", help="不生成联系表")
    ap.add_argument(
        "--clean",
        action="store_true",
        help="先删掉输出目录里不属于本次 6 张的旧 PNG（改了文案/换图重跑时用）",
    )
    return ap.parse_args(argv)


def resolve_repo_path(p):
    path = Path(p)
    return path if path.is_absolute() else REPO_ROOT / path


def main(argv=None):
    args = parse_args(argv or sys.argv[1:])
    raw_dir = resolve_repo_path(args.raw_dir)
    out_dir = resolve_repo_path(args.out_dir)
    frames_dir = resolve_repo_path(args.frames_dir)
    placeholder_path = REPO_ROOT / PLACEHOLDER_IMAGE

    only = {s.strip() for s in args.only.split(",") if s.strip()}

    def _selected(slide):
        names = {slide["out"], slide["raw"]}
        names |= {Path(n).stem for n in names}
        return bool(names & only)

    slides = [s for s in SLIDES if not only or _selected(s)]
    if only and not slides:
        raise SystemExit(f"[error] --only {args.only} 没匹配到任何图")

    frame = load_frame(frames_dir)
    max_text_width = CANVAS[0] - 2 * MARGIN

    missing = [s["raw"] for s in slides if not (raw_dir / s["raw"]).is_file()]
    if missing and not args.placeholder:
        raise SystemExit(
            "[error] 缺少原始截图："
            + ", ".join(missing)
            + f"\n       目录：{raw_dir}\n       原始截图还没到时可用 --placeholder 先跑通模板"
        )
    if missing:
        print(f"[warn] 用垫图代替缺的 {len(missing)} 张：{', '.join(missing)}", file=sys.stderr)

    out_dir.mkdir(parents=True, exist_ok=True)
    if args.clean:
        keep = {slide["out"] for slide in SLIDES}
        for stale in sorted(out_dir.glob("*.png")):
            if stale.name not in keep:
                stale.unlink()
                print(f"[clean] 删除旧图 {stale.relative_to(REPO_ROOT)}")
    written = []
    for slide in slides:
        raw_path = raw_dir / slide["raw"]
        used_placeholder = False
        if not raw_path.is_file():
            raw_path = placeholder_path
            used_placeholder = True
        if not raw_path.is_file():
            raise SystemExit(f"[error] 垫图也不存在：{raw_path}")
        with Image.open(raw_path) as im:
            screenshot = im.convert("RGB").copy()

        canvas = render_slide(
            screenshot, frame, slide["title"], slide["subtitle"], max_text_width
        )
        out_path = out_dir / slide["out"]
        save_png(canvas, out_path)
        written.append(out_path)
        tag = " (垫图)" if used_placeholder else ""
        print(f"[ok] {out_path.relative_to(REPO_ROOT)}  {CANVAS[0]}x{CANVAS[1]} RGB{tag}")

    if not args.no_contact_sheet and len(written) == len(SLIDES):
        sheet = build_contact_sheet(out_dir, out_dir / CONTACT_SHEET)
        if sheet:
            print(f"[ok] {sheet.relative_to(REPO_ROOT)}")

    print()
    for name, size, mode, kb in check_outputs(out_dir):
        print(f"  {name:<18} {size:>9}  {mode:<4} {kb:>8}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
