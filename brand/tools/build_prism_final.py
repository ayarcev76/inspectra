# -*- coding: utf-8 -*-
"""Финальный пакет для варианта 01 «Классика» (концепция «Призма»)."""
import base64
import math
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_logo as bl  # noqa: E402
import build_prism_variants as bp  # noqa: E402

BRAND = os.path.dirname(HERE)
OUT = os.path.join(BRAND, "prism", "final")
PNG_DIR = os.path.join(OUT, "png")
for _d in (OUT, PNG_DIR):
    os.makedirs(_d, exist_ok=True)

INK = "#0A1F4E"
BLUE = "#1B6BFF"
CYAN = "#18B5E8"
TEAL = "#1FD1A8"
SLATE = "#4A5B7A"
SLATE_DARK = "#9FB6D9"
WORDMARK = "Инспектра"
WORDMARK_EM = 94
TAGLINE = "КОНСАЛТИНГ И ИНСПЕКЦИИ"
TMP_ROOT = r"C:\Users\8523~1\AppData\Local\Temp\gigatool"

ln = bp.ln
rays = bp.rays
grad = bp.grad


# ----------------------------------------------------------------------------
# Символы
# ----------------------------------------------------------------------------
def classic_symbol(prefix, mode="color"):
    if mode in ("mono", "mono-white"):
        c = INK if mode == "mono" else "#FFFFFF"
        body = (
            f'<path d="M56 24 L14 92 L98 92 Z" fill="none" stroke="{c}" '
            f'stroke-width="10" stroke-linejoin="round"/>'
            + ln(5, 60, 29, 60, c, 7.5)
            + rays(82.5, 60, [-41, -14, 13], 34, [c, c, c], 7.5)
        )
        return "", f'<g transform="translate(0,2)">{body}</g>'
    return bp.v_classic(prefix, mode)


def appicon_symbol(prefix, mode="color"):
    defs = grad(f"{prefix}-tile", "#0B2D7F", "#19A8F0", 0, 0, 1, 1, mid=(0.55, "#1B6BFF"))
    body = (
        f'<rect x="2" y="2" width="116" height="116" rx="28" fill="url(#{prefix}-tile)"/>'
        '<path d="M54 25 L11 91 L97 91 Z" fill="none" stroke="#fff" stroke-width="8.5" stroke-linejoin="round"/>'
        + ln(18, 60, 27.5, 60, "#fff", 6)
        + rays(77.5, 60, [-41, -14, 13], 27.5, ["#FFFFFF", "#8CEBFF", "#7BF0D0"], 6.5)
    )
    return defs, f'<g transform="translate(-1.5,2)">{body}</g>'


# ----------------------------------------------------------------------------
# SVG-сборка
# ----------------------------------------------------------------------------
def icon_svg(symbol_fn, prefix, mode="color"):
    defs, body = symbol_fn(prefix, mode)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="120" height="120" viewBox="0 0 120 120">'
        f"<defs>{defs}</defs>{body}</svg>"
    )


def _text_fill(mode):
    return "#FFFFFF" if mode in ("dark", "mono-white") else INK


def horizontal_svg(mode="color", tagline=False):
    prefix = "insp"
    H = 160
    sym, sx = 108, 16
    sy = (H - sym) / 2
    scale = sym / 120.0
    defs, body = classic_symbol(prefix, mode)
    symbol = f'<g transform="translate({sx},{sy}) scale({scale:.4f})">{body}</g>'

    d, b, _ = bl.text_metrics(WORDMARK, 800, WORDMARK_EM)
    bx0, by0, bx1, by1 = b
    wm_x = sx + sym + 34
    baseline = H / 2 - (by0 + by1) / 2
    tx = wm_x - bx0
    wm = f'<path d="{d}" fill="{_text_fill(mode)}" transform="translate({tx:.2f},{baseline:.2f})"/>'

    extra = ""
    if tagline:
        td, tb, _ = bl.text_metrics(TAGLINE, 600, 12.5, 2.6)
        tb0, tby0, tb1, tby1 = tb
        tag_top = baseline + by1 + 10
        t_baseline = tag_top - tby0
        ttx = wm_x - tb0
        tfill = SLATE_DARK if mode == "dark" else SLATE
        extra = f'<path d="{td}" fill="{tfill}" transform="translate({ttx:.2f},{t_baseline:.2f})"/>'

    W = math.ceil(tx + bx1 + 26)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
        f"<defs>{defs}</defs>{symbol}{wm}{extra}</svg>"
    )


def vertical_svg(mode="color"):
    prefix = "inspv"
    W = 560
    sym = 116
    sx = (W - sym) / 2
    sy = 14
    scale = sym / 120.0
    defs, body = classic_symbol(prefix, mode)
    symbol = f'<g transform="translate({sx},{sy}) scale({scale:.4f})">{body}</g>'

    d, b, _ = bl.text_metrics(WORDMARK, 800, WORDMARK_EM)
    bx0, by0, bx1, by1 = b
    wm_w = bx1 - bx0
    wm_top = sy + sym + 38
    baseline = wm_top - by0
    tx = (W - wm_w) / 2 - bx0
    wm = f'<path d="{d}" fill="{_text_fill(mode)}" transform="translate({tx:.2f},{baseline:.2f})"/>'
    H = math.ceil(baseline + by1 + 28)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
        f"<defs>{defs}</defs>{symbol}{wm}</svg>"
    )


def render_png(svg_content, png_path, width, height):
    tmp_dir = tempfile.mkdtemp(prefix="inspectra-final-", dir=TMP_ROOT)
    tmp_svg = os.path.join(tmp_dir, "render.svg")
    with open(tmp_svg, "w", encoding="utf-8") as f:
        f.write(svg_content)
    cmd = [
        bl.CHROME,
        "--headless=new",
        "--disable-gpu",
        "--hide-scrollbars",
        "--force-device-scale-factor=1",
        "--default-background-color=00000000",
        f"--window-size={width},{height}",
        f"--screenshot={png_path}",
        "file:///" + tmp_svg.replace("\\", "/"),
    ]
    subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)


def scaled(svg, width):
    w = int(re.search(r'width="(\d+)"', svg).group(1))
    h = int(re.search(r'height="(\d+)"', svg).group(1))
    th = round(width * h / w)
    out = re.sub(r'width="\d+"', f'width="{width}"', svg, count=1)
    out = re.sub(r'height="\d+"', f'height="{th}"', out, count=1)
    return out, width, th


def build_svgs():
    files = {
        "inspectra-prism-horizontal-light.svg": horizontal_svg("color"),
        "inspectra-prism-horizontal-dark.svg": horizontal_svg("dark"),
        "inspectra-prism-horizontal-mono.svg": horizontal_svg("mono"),
        "inspectra-prism-horizontal-mono-white.svg": horizontal_svg("mono-white"),
        "inspectra-prism-horizontal-tagline.svg": horizontal_svg("color", tagline=True),
        "inspectra-prism-horizontal-tagline-dark.svg": horizontal_svg("dark", tagline=True),
        "inspectra-prism-vertical-light.svg": vertical_svg("color"),
        "inspectra-prism-vertical-dark.svg": vertical_svg("dark"),
        "inspectra-prism-icon-light.svg": icon_svg(classic_symbol, "icon", "color"),
        "inspectra-prism-icon-dark.svg": icon_svg(classic_symbol, "icond", "dark"),
        "inspectra-prism-icon-mono.svg": icon_svg(classic_symbol, "iconm", "mono"),
        "inspectra-prism-icon-mono-white.svg": icon_svg(classic_symbol, "iconw", "mono-white"),
        "inspectra-prism-appicon.svg": icon_svg(appicon_symbol, "appicon", "color"),
    }
    for name, content in files.items():
        with open(os.path.join(OUT, name), "w", encoding="utf-8") as f:
            f.write(content)


def build_pngs():
    jobs = []
    h_light, hl_w, hl_h = scaled(horizontal_svg("color"), 2400)
    jobs.append((h_light, "inspectra-prism-horizontal-light-2400.png", hl_w, hl_h))
    h_light_s, hls_w, hls_h = scaled(horizontal_svg("color"), 1200)
    jobs.append((h_light_s, "inspectra-prism-horizontal-light-1200.png", hls_w, hls_h))
    h_dark, hd_w, hd_h = scaled(horizontal_svg("dark"), 2400)
    jobs.append((h_dark, "inspectra-prism-horizontal-dark-2400.png", hd_w, hd_h))
    h_tag, ht_w, ht_h = scaled(horizontal_svg("color", tagline=True), 2400)
    jobs.append((h_tag, "inspectra-prism-horizontal-tagline-2400.png", ht_w, ht_h))
    h_tag_d, htd_w, htd_h = scaled(horizontal_svg("dark", tagline=True), 2400)
    jobs.append((h_tag_d, "inspectra-prism-horizontal-tagline-dark-2400.png", htd_w, htd_h))

    v_light, vl_w, vl_h = scaled(vertical_svg("color"), 1120)
    jobs.append((v_light, "inspectra-prism-vertical-light-1120.png", vl_w, vl_h))
    v_dark, vd_w, vd_h = scaled(vertical_svg("dark"), 1120)
    jobs.append((v_dark, "inspectra-prism-vertical-dark-1120.png", vd_w, vd_h))

    icon_light = icon_svg(classic_symbol, "pl", "color")
    icon_dark = icon_svg(classic_symbol, "pd", "dark")
    icon_mono = icon_svg(classic_symbol, "pm", "mono")
    icon_mono_w = icon_svg(classic_symbol, "pw", "mono-white")
    appicon = icon_svg(appicon_symbol, "pa", "color")

    for size in (1024, 512, 256):
        c, _, _ = scaled(icon_light, size)
        jobs.append((c, f"inspectra-prism-icon-light-{size}.png", size, size))
    for size in (1024, 512):
        c, _, _ = scaled(icon_dark, size)
        jobs.append((c, f"inspectra-prism-icon-dark-{size}.png", size, size))
    c, _, _ = scaled(icon_mono, 512)
    jobs.append((c, "inspectra-prism-icon-mono-512.png", 512, 512))
    c, _, _ = scaled(icon_mono_w, 512)
    jobs.append((c, "inspectra-prism-icon-mono-white-512.png", 512, 512))
    for size in (512, 256):
        c, _, _ = scaled(appicon, size)
        jobs.append((c, f"inspectra-prism-appicon-{size}.png", size, size))

    for content, name, w, h in jobs:
        render_png(content, os.path.join(PNG_DIR, name), w, h)

    try:
        from PIL import Image

        def downscale(src_name, dst_name, size):
            im = Image.open(os.path.join(PNG_DIR, src_name)).convert("RGBA")
            im.resize((size, size), Image.LANCZOS).save(os.path.join(PNG_DIR, dst_name))

        downscale("inspectra-prism-icon-light-256.png", "inspectra-prism-icon-light-64.png", 64)
        downscale("inspectra-prism-icon-light-256.png", "inspectra-prism-icon-light-32.png", 32)
        downscale("inspectra-prism-appicon-256.png", "inspectra-prism-appicon-64.png", 64)

        src = Image.open(os.path.join(PNG_DIR, "inspectra-prism-appicon-256.png")).convert("RGBA")
        src.save(
            os.path.join(OUT, "favicon.ico"),
            format="ICO",
            sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
        )
    except Exception as exc:  # pragma: no cover
        print("favicon skip:", exc, file=sys.stderr)


# ----------------------------------------------------------------------------
# Финальный бренд-лист
# ----------------------------------------------------------------------------
def _b64(path):
    with open(path, "rb") as f:
        return base64.b64encode(f.read()).decode("ascii")


def build_board():
    cyr = _b64(bl.CYR_FONT)
    lat = _b64(bl.LAT_FONT)

    def inline(svg, cls=""):
        return svg.replace("<svg ", f'<svg class="{cls}" ', 1)

    hero_lock = inline(horizontal_svg("color"), "lock-hero")
    dark_lock = inline(horizontal_svg("dark"), "lock-dark")
    tag_lock = inline(horizontal_svg("color", tagline=True), "lock-tag")

    v_light = inline(vertical_svg("color"), "lock-vert")
    v_dark = inline(vertical_svg("dark"), "lock-vert")

    ic = lambda mode, pfx, cls: inline(icon_svg(classic_symbol, pfx, mode), cls)
    icon_light_88 = ic("color", "bl1", "i88")
    icon_light_56 = ic("color", "bl2", "i56")
    icon_light_36 = ic("color", "bl3", "i36")
    icon_light_24 = ic("color", "bl4", "i24")
    icon_dark_56 = ic("dark", "bd1", "i56")
    icon_mono_56 = ic("mono", "bm1", "i56")
    icon_mono_w_56 = ic("mono-white", "bw1", "i56")
    app_96 = inline(icon_svg(appicon_symbol, "ba1", "color"), "a96")
    app_56 = inline(icon_svg(appicon_symbol, "ba2", "color"), "a56")
    app_32 = inline(icon_svg(appicon_symbol, "ba3", "color"), "a32")

    html = f"""<!doctype html>
<html lang="ru">
<head>
<meta charset="utf-8">
<title>Инспектра — финальный логотип «Призма» (вариант 01 «Классика»)</title>
<style>
@font-face {{ font-family: 'Manrope'; font-style: normal; font-weight: 200 800;
  src: url(data:font/woff2;base64,{cyr}) format('woff2');
  unicode-range: U+0301, U+0400-045F, U+0490-0491, U+04B0-04B1, U+2116; }}
@font-face {{ font-family: 'Manrope'; font-style: normal; font-weight: 200 800;
  src: url(data:font/woff2;base64,{lat}) format('woff2');
  unicode-range: U+0000-00FF, U+0131, U+0152-0153, U+02BB-02BC, U+02C6, U+02DA,
  U+02DC, U+0304, U+0308, U+0329, U+2000-206F, U+20AC, U+2122, U+2191, U+2193, U+2212, U+2215, U+FEFF, U+FFFD; }}
* {{ box-sizing: border-box; }}
body {{ margin: 0; background: #EDF1F8; color: {INK}; font-family: 'Manrope', 'Segoe UI', sans-serif; }}
.page {{ width: 1600px; padding: 52px 60px 44px; }}
.eyebrow {{ font-size: 13px; font-weight: 700; letter-spacing: 3.2px; color: #5A6E92; margin-bottom: 12px; }}
h1 {{ margin: 0; font-size: 56px; line-height: 1.03; font-weight: 800; letter-spacing: -1.4px; }}
.sub {{ margin: 14px 0 0; font-size: 19px; line-height: 1.45; color: #3E5072; max-width: 1050px; font-weight: 500; }}
.head {{ margin-bottom: 26px; }}
.card {{ background: #fff; border-radius: 26px; box-shadow: 0 2px 3px rgba(16, 42, 90, .04), 0 16px 36px rgba(16, 42, 90, .07); border: 1px solid #E3EAF5; }}
.hero {{ padding: 26px; margin-bottom: 22px; }}
.hero .panel {{ height: 300px; border-radius: 20px; background: #F6F8FC; border: 1px solid #E9EEF7; display: flex; align-items: center; justify-content: center; padding: 30px 50px; }}
.hero .panel svg.lock-hero {{ width: 100%; max-width: 920px; height: auto; display: block; }}
.row2 {{ display: grid; grid-template-columns: 1.25fr 1fr; gap: 22px; margin-bottom: 22px; }}
.darkcard {{ background: #0B1B3F; border: 1px solid #16295A; border-radius: 26px; padding: 26px 30px 30px; box-shadow: 0 16px 36px rgba(11, 27, 63, .22); }}
.darkcard .cap, .cap {{ font-size: 12px; font-weight: 800; letter-spacing: 2px; text-transform: uppercase; color: #8090AC; margin-bottom: 18px; }}
.darkcard .cap {{ color: #7F97C4; }}
.darkcard .lockbox, .tagbox {{ height: 170px; display: flex; align-items: center; justify-content: center; }}
.darkcard svg.lock-dark {{ width: 100%; max-width: 600px; height: auto; }}
.tagcard {{ padding: 26px 30px 30px; }}
.tagcard svg.lock-tag {{ width: 100%; max-width: 560px; height: auto; }}
.row3 {{ display: grid; grid-template-columns: 1fr 1.05fr 1.15fr; gap: 22px; margin-bottom: 22px; }}
.box {{ padding: 26px 28px 26px; }}
.vbox {{ height: 236px; display: flex; align-items: center; justify-content: center; }}
.vbox svg.lock-vert {{ max-height: 236px; width: auto; max-width: 100%; display: block; }}
.vbox.dark {{ background: #0B1B3F; border-radius: 18px; }}
.icons-wrap {{ display: flex; flex-direction: column; gap: 16px; justify-content: center; height: 236px; }}
.icon-row {{ display: flex; align-items: center; gap: 16px; }}
.icon-row .lbl {{ font-size: 11px; font-weight: 800; letter-spacing: 1.6px; text-transform: uppercase; color: #8090AC; width: 66px; flex: none; }}
.icon-row svg {{ display: block; }}
svg.i88 {{ width: 88px; height: 88px; }}
svg.i56 {{ width: 56px; height: 56px; }}
svg.i36 {{ width: 36px; height: 36px; }}
svg.i24 {{ width: 24px; height: 24px; }}
.darkchip {{ width: 72px; height: 72px; border-radius: 16px; background: #0B1B3F; display: flex; align-items: center; justify-content: center; }}
.darkchip svg {{ width: 46px; height: 46px; display: block; }}
.darkchip.inline {{ display: inline-flex; }}
.apps {{ display: flex; align-items: center; gap: 20px; height: 236px; }}
.apps svg {{ display: block; }}
svg.a96 {{ width: 112px; height: 112px; filter: drop-shadow(0 14px 22px rgba(15, 55, 130, .25)); }}
svg.a56 {{ width: 64px; height: 64px; }}
svg.a32 {{ width: 36px; height: 36px; }}
.apps .note {{ font-size: 14px; line-height: 1.5; color: #5A6B8A; font-weight: 500; max-width: 210px; margin-left: 6px; }}
.row4 {{ display: grid; grid-template-columns: 1.15fr 1fr; gap: 22px; }}
.palette {{ display: grid; grid-template-columns: 1fr 1fr; gap: 14px 22px; margin-top: 4px; }}
.sw {{ display: flex; align-items: center; gap: 12px; font-size: 14px; font-weight: 600; color: #2A3A5A; }}
.sw i {{ width: 34px; height: 34px; border-radius: 10px; flex: none; border: 1px solid rgba(10, 31, 78, .08); }}
.sw span {{ color: #7A8AA6; font-weight: 700; font-family: ui-monospace, Consolas, monospace; font-size: 13px; }}
.rules {{ margin: 0; padding: 0; list-style: none; display: flex; flex-direction: column; gap: 9px; }}
.rules li {{ position: relative; padding-left: 18px; font-size: 14px; line-height: 1.45; color: #3B4B6A; font-weight: 500; }}
.rules li::before {{ content: ""; position: absolute; left: 0; top: 8px; width: 7px; height: 7px; border-radius: 50%; background: #1B6BFF; }}
.footer {{ display: flex; align-items: center; justify-content: space-between; margin-top: 24px; padding: 0 8px; font-size: 14px; color: #5A6B8A; font-weight: 600; }}
.sep {{ color: #B6C2D6; margin: 0 4px; }}
</style>
</head>
<body>
<div class="page">
  <div class="head">
    <div class="eyebrow">ИНСПЕКТРА · ЛОГОТИП · КОНЦЕПЦИЯ «ПРИЗМА» · ВАРИАНТ 01 «КЛАССИКА»</div>
    <h1>Финальный знак «Инспектра»</h1>
    <p class="sub">Выверенная геометрия призмы: луч входит в грань, три луча расходятся ровным веером. Название — с заглавной «И», Manrope 800.</p>
  </div>

  <div class="card hero">
    <div class="panel">{hero_lock}</div>
  </div>

  <div class="row2">
    <div class="darkcard">
      <div class="cap">Тёмный фон</div>
      <div class="lockbox">{dark_lock}</div>
    </div>
    <div class="card tagcard">
      <div class="cap">С дескриптором</div>
      <div class="tagbox">{tag_lock}</div>
    </div>
  </div>

  <div class="row3">
    <div class="card box">
      <div class="cap">Вертикальная версия</div>
      <div class="vbox">{v_light}</div>
    </div>
    <div class="card box">
      <div class="cap">Иконка и малые размеры</div>
      <div class="icons-wrap">
        <div class="icon-row"><span class="lbl">Светлая</span>{icon_light_88}{icon_light_56}{icon_light_36}{icon_light_24}</div>
        <div class="icon-row"><span class="lbl">Тёмная</span><span class="darkchip">{icon_dark_56}</span></div>
        <div class="icon-row"><span class="lbl">Монохром</span>{icon_mono_56}<span class="darkchip">{icon_mono_w_56}</span></div>
      </div>
    </div>
    <div class="card box">
      <div class="cap">Иконка приложения и favicon</div>
      <div class="apps">{app_96}{app_56}{app_32}
        <div class="note">Тайл на фирменном градиенте — для приложения, аватара и favicon.ico</div>
      </div>
    </div>
  </div>

  <div class="row4">
    <div class="card box">
      <div class="cap">Палитра</div>
      <div class="palette">
        <div class="sw"><i style="background:#0A1F4E"></i>Тёмно-синий <span>#0A1F4E</span></div>
        <div class="sw"><i style="background:#1B6BFF"></i>Синий <span>#1B6BFF</span></div>
        <div class="sw"><i style="background:#18B5E8"></i>Голубой <span>#18B5E8</span></div>
        <div class="sw"><i style="background:#1FD1A8"></i>Бирюзовый <span>#1FD1A8</span></div>
        <div class="sw"><i style="background:linear-gradient(135deg,#0B2D7F,#1B6BFF 55%,#19A8F0)"></i>Градиент тайла <span>#0B2D7F → #19A8F0</span></div>
        <div class="sw"><i style="background:linear-gradient(135deg,#0B2D7F,#1B6BFF)"></i>Градиент призмы <span>#0B2D7F → #1B6BFF</span></div>
      </div>
    </div>
    <div class="card box">
      <div class="cap">Правила использования</div>
      <ul class="rules">
        <li>Охранное поле — не меньше высоты иконки со всех сторон.</li>
        <li>Минимальная ширина горизонтального логотипа — 140 px, иконка — от 16 px.</li>
        <li>На тёмном фоне — версии dark или mono-white; на фото — монохромные.</li>
        <li>Не растягивать, не поворачивать, не менять цвета лучей и не набирать название другим шрифтом.</li>
      </ul>
    </div>
  </div>

  <div class="footer">
    <div>Шрифт: Manrope 800 <span class="sep">·</span> Написание: «Инспектра» с заглавной «И» <span class="sep">·</span> Надписи в кривых</div>
    <div>SVG, PNG (32–2400 px), favicon.ico — в папке brand/prism/final/</div>
  </div>
</div>
</body>
</html>"""

    html_path = os.path.join(BRAND, "inspectra-prism-final.html")
    with open(html_path, "w", encoding="utf-8") as f:
        f.write(html)

    if bl.CHROME:
        out = os.path.join(BRAND, "inspectra-prism-final.png")
        cmd = [
            bl.CHROME,
            "--headless=new",
            "--disable-gpu",
            "--hide-scrollbars",
            "--force-device-scale-factor=1",
            "--virtual-time-budget=2500",
            "--window-size=1600,2100",
            f"--screenshot={out}",
            "file:///" + html_path.replace("\\", "/"),
        ]
        subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
        try:
            from PIL import Image

            im = Image.open(out).convert("RGB")
            bg = im.getpixel((2, im.height - 2))
            px = im.load()
            bottom = im.height - 1
            while bottom > 0:
                row_same = True
                for x in range(0, im.width, 4):
                    if px[x, bottom] != bg:
                        row_same = False
                        break
                if not row_same:
                    break
                bottom -= 1
            new_h = min(im.height, bottom + 1 + 48)
            im.crop((0, 0, im.width, new_h)).save(out)
        except Exception as exc:  # pragma: no cover
            print("trim skip:", exc, file=sys.stderr)


def main():
    build_svgs()
    build_pngs()
    build_board()
    print("prism final build complete")


if __name__ == "__main__":
    main()
