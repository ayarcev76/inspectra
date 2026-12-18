# -*- coding: utf-8 -*-
"""Сборка логотипа «Инспектра»: SVG-концепции, финальный пакет, PNG и презентационный лист."""
import base64
import math
import os
import re
import subprocess
import sys
import tempfile

from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen

HERE = os.path.dirname(os.path.abspath(__file__))
BRAND = os.path.dirname(HERE)
CONCEPTS = os.path.join(BRAND, "concepts")
FINAL = os.path.join(BRAND, "final")
PNG_DIR = os.path.join(FINAL, "png")

CYR_FONT = os.path.join(HERE, "manrope-cyrillic.woff2")
LAT_FONT = os.path.join(HERE, "manrope-latin.woff2")

CHROME = None
for _cand in [
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
]:
    if os.path.exists(_cand):
        CHROME = _cand
        break

INK = "#0A1F4E"
BLUE = "#1B6BFF"
CYAN = "#18B5E8"
TEAL = "#1FD1A8"
SLATE = "#4A5B7A"

for _d in (CONCEPTS, FINAL, PNG_DIR):
    os.makedirs(_d, exist_ok=True)


# ----------------------------------------------------------------------------
# Шрифт: Manrope (вариативный), перевод надписей в кривые
# ----------------------------------------------------------------------------
_font_cache = {}
_text_cache = {}


def get_font(wght):
    if wght not in _font_cache:
        f = TTFont(CYR_FONT)
        _font_cache[wght] = instantiateVariableFont(f, {"wght": wght})
    return _font_cache[wght]


def text_metrics(text, wght, em, tracking=0.0):
    key = (text, wght, em, tracking)
    if key in _text_cache:
        return _text_cache[key]
    font = get_font(wght)
    gs = font.getGlyphSet()
    cmap = font.getBestCmap()
    upm = font["head"].unitsPerEm
    scale = em / upm
    x = 0.0
    cmds = []
    minx = miny = float("inf")
    maxx = maxy = float("-inf")
    for ch in text:
        gname = cmap.get(ord(ch))
        if gname is None:
            x += em * 0.28 + tracking
            continue
        pen = SVGPathPen(gs)
        gs[gname].draw(TransformPen(pen, (scale, 0, 0, -scale, x, 0)))
        d = pen.getCommands()
        if d:
            cmds.append(d)
        bpen = BoundsPen(gs)
        gs[gname].draw(TransformPen(bpen, (scale, 0, 0, -scale, x, 0)))
        if bpen.bounds:
            x0, y0, x1, y1 = bpen.bounds
            minx, miny = min(minx, x0), min(miny, y0)
            maxx, maxy = max(maxx, x1), max(maxy, y1)
        x += font["hmtx"][gname][0] * scale + tracking
    res = (" ".join(cmds), (minx, miny, maxx, maxy), x)
    _text_cache[key] = res
    return res


# ----------------------------------------------------------------------------
# Символы концепций
# ----------------------------------------------------------------------------
def _grad(gid, c1, c2, x1=0, y1=0, x2=1, y2=1, mid=None):
    stops = f'<stop offset="0" stop-color="{c1}"/>'
    if mid:
        stops += f'<stop offset="{mid[0]}" stop-color="{mid[1]}"/>'
    stops += f'<stop offset="1" stop-color="{c2}"/>'
    return (
        f'<linearGradient id="{gid}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">'
        f"{stops}</linearGradient>"
    )


TILE_GRAD = ("#0B2D7F", "#1B6BFF", "#19A8F0")
FOCUS_FRAME = (
    "M28 12 H52 M68 12 H92 A16 16 0 0 1 108 28 V44 M108 76 V92 A16 16 0 0 1 92 108 "
    "H68 M52 108 H28 A16 16 0 0 1 12 92 V76 M12 44 V28 A16 16 0 0 1 28 12"
)
FOCUS_CHECK = "M40 61 L55 76 L82 45"


def _focus_marks(frame_col, check_col):
    return (
        f'<path d="{FOCUS_FRAME}" fill="none" stroke="{frame_col}" stroke-width="10" stroke-linecap="round"/>'
        f'<path d="{FOCUS_CHECK}" fill="none" stroke="{check_col}" stroke-width="12" '
        f'stroke-linecap="round" stroke-linejoin="round"/>'
    )


def focus_symbol(prefix, mode="color"):
    if mode == "tile":
        defs = _grad(f"{prefix}-tile", *TILE_GRAD)
        body = (
            f'<rect x="2" y="2" width="116" height="116" rx="28" fill="url(#{prefix}-tile)"/>'
            + _focus_marks("#FFFFFF", "#8CEBFF")
        )
        return defs, body
    if mode == "dark":
        defs = _grad(f"{prefix}-frame", "#7FB2FF", "#2CC6F5")
        return defs, _focus_marks(f"url(#{prefix}-frame)", "#3AD9F5")
    if mode == "mono":
        return "", _focus_marks(INK, INK)
    if mode == "mono-white":
        return "", _focus_marks("#FFFFFF", "#FFFFFF")
    defs = _grad(f"{prefix}-frame", INK, BLUE)
    return defs, _focus_marks(f"url(#{prefix}-frame)", CYAN)


def vector_symbol(prefix, mode="color"):
    defs = _grad(f"{prefix}-tile", *TILE_GRAD)
    body = (
        f'<rect x="2" y="2" width="116" height="116" rx="28" fill="url(#{prefix}-tile)"/>'
        '<rect x="30" y="38" width="14" height="46" rx="7" fill="#fff"/>'
        '<rect x="76" y="48" width="14" height="36" rx="7" fill="#fff"/>'
        '<line x1="37" y1="80" x2="88" y2="38" stroke="#fff" stroke-width="15" stroke-linecap="round"/>'
        '<path d="M75 25 H99 V49" fill="none" stroke="#fff" stroke-width="14" '
        'stroke-linecap="round" stroke-linejoin="round"/>'
    )
    return defs, body


def prism_symbol(prefix, mode="color"):
    if mode == "dark":
        defs = _grad(f"{prefix}-prism", "#6EA6FF", "#23B8F0", x1=0, y1=1, x2=1, y2=0)
        beam = "#DCE8FF"
        rays = ("#5B9BFF", "#45D6FF", "#45E8C4")
    elif mode == "mono":
        defs = ""
        beam = rays = (INK,)
    elif mode == "mono-white":
        defs = ""
        beam = rays = ("#FFFFFF",)
    else:
        defs = _grad(f"{prefix}-prism", "#0B2D7F", "#1B6BFF", x1=0, y1=1, x2=1, y2=0)
        beam = INK
        rays = (BLUE, CYAN, TEAL)
    r0, r1, r2 = rays[0], rays[1 % len(rays)], rays[2 % len(rays)]
    body = (
        f'<path d="M60 24 L102 92 L18 92 Z" fill="none" stroke="url(#{prefix}-prism)" '
        f'stroke-width="10" stroke-linejoin="round"/>'
        f'<line x1="2" y1="60" x2="35.5" y2="60" stroke="{beam}" stroke-width="7" stroke-linecap="round"/>'
        f'<line x1="85" y1="60" x2="107" y2="25" stroke="{r0}" stroke-width="7" stroke-linecap="round"/>'
        f'<line x1="85" y1="60" x2="114" y2="52" stroke="{r1}" stroke-width="7" stroke-linecap="round"/>'
        f'<line x1="85" y1="60" x2="108" y2="79" stroke="{r2}" stroke-width="7" stroke-linecap="round"/>'
    )
    return defs, body


def spectrum_symbol(prefix, mode="color"):
    if mode == "dark":
        cols = ["#5B9BFF", "#3D8BFF", "#2FB4FF", "#3AD9F2"]
    elif mode == "mono":
        cols = [INK] * 4
    elif mode == "mono-white":
        cols = ["#FFFFFF"] * 4
    else:
        cols = ["#0A2A6E", "#1450D6", BLUE, "#19B5EC"]
    ox, oy, r = 22, 96, 94
    parts = []
    for i, ang in enumerate([15, 33, 51, 69]):
        a = math.radians(ang)
        x2 = ox + r * math.cos(a)
        y2 = oy - r * math.sin(a)
        parts.append(
            f'<line x1="{ox}" y1="{oy}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{cols[i]}" '
            f'stroke-width="12" stroke-linecap="round"/>'
        )
    return "", "".join(parts)


# ----------------------------------------------------------------------------
# SVG: иконка, горизонтальный и вертикальный лок-апы
# ----------------------------------------------------------------------------
def icon_svg(symbol_fn, prefix, mode="color"):
    defs, body = symbol_fn(prefix, mode)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="120" height="120" viewBox="0 0 120 120">'
        f"<defs>{defs}</defs>{body}</svg>"
    )


WORDMARK_EM = 94
WORDMARK = "Инспектра"
TAGLINE = "КОНСАЛТИНГ И ИНСПЕКЦИИ"


def _word_fill(mode):
    return "#FFFFFF" if mode in ("dark", "mono-white") else INK


def horizontal_svg(symbol_fn, prefix, mode="color", tagline=False):
    H = 160
    sym, sx = 108, 16
    sy = (H - sym) / 2
    scale = sym / 120.0
    defs, body = symbol_fn(prefix, mode)
    symbol = f'<g transform="translate({sx},{sy}) scale({scale:.4f})">{body}</g>'

    d, b, _ = text_metrics(WORDMARK, 800, WORDMARK_EM)
    bx0, by0, bx1, by1 = b
    wm_x = sx + sym + 34
    baseline = H / 2 - (by0 + by1) / 2
    tx = wm_x - bx0
    wm = (
        f'<path d="{d}" fill="{_word_fill(mode)}" '
        f'transform="translate({tx:.2f},{baseline:.2f})"/>'
    )

    extra = ""
    if tagline:
        td, tb, _ = text_metrics(TAGLINE, 600, 12.5, 2.6)
        tb0, tby0, tb1, tby1 = tb
        tag_top = baseline + by1 + 10
        t_baseline = tag_top - tby0
        ttx = wm_x - tb0
        extra = (
            f'<path d="{td}" fill="{SLATE}" '
            f'transform="translate({ttx:.2f},{t_baseline:.2f})"/>'
        )

    W = math.ceil(tx + bx1 + 26)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
        f'<defs>{defs}</defs>{symbol}{wm}{extra}</svg>'
    )


def vertical_svg(symbol_fn, prefix, mode="color"):
    W = 560
    sym = 116
    sx = (W - sym) / 2
    sy = 14
    scale = sym / 120.0
    defs, body = symbol_fn(prefix, mode)
    symbol = f'<g transform="translate({sx},{sy}) scale({scale:.4f})">{body}</g>'

    d, b, _ = text_metrics(WORDMARK, 800, WORDMARK_EM)
    bx0, by0, bx1, by1 = b
    wm_w = bx1 - bx0
    wm_top = sy + sym + 38
    baseline = wm_top - by0
    tx = (W - wm_w) / 2 - bx0
    wm = (
        f'<path d="{d}" fill="{_word_fill(mode)}" '
        f'transform="translate({tx:.2f},{baseline:.2f})"/>'
    )
    H = math.ceil(baseline + by1 + 28)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
        f'<defs>{defs}</defs>{symbol}{wm}</svg>'
    )


# ----------------------------------------------------------------------------
# Концепции
# ----------------------------------------------------------------------------
CONCEPTS_LIST = [
    {
        "num": "01",
        "slug": "prism",
        "name": "Призма",
        "fn": prism_symbol,
        "idea": "Луч проходит через призму и раскладывается на спектр: аналитика превращает разрозненные данные в ясную картину.",
        "why": "Смысл: глубина, структура, экспертиза. Лучше всего звучит в консалтинговых материалах.",
        "recommended": False,
        "dark_icon": True,
    },
    {
        "num": "02",
        "slug": "vector",
        "name": "Вектор",
        "fn": vector_symbol,
        "idea": "Монограмма «И» с восходящей стрелкой в градиентном тайле: направление, рост и движение вперёд.",
        "why": "Самый технологичный вариант: уверенно живёт в интерфейсе, приложении и иконке.",
        "recommended": False,
        "dark_icon": True,
    },
    {
        "num": "03",
        "slug": "focus",
        "name": "Фокус",
        "fn": focus_symbol,
        "idea": "Рамка сканирования и галочка: инспекция, которая заканчивается подтверждённым результатом.",
        "why": "Строго и лаконично, одинаково уместно в системе и в консалтинге.",
        "recommended": False,
        "dark_icon": True,
    },
    {
        "num": "04",
        "slug": "spectrum",
        "name": "Спектр",
        "fn": spectrum_symbol,
        "idea": "Веер расходящихся лучей — спектр компетенций и направлений, широта охвата и экспертизы.",
        "why": "Самый эмоциональный и «человечный» из вариантов; хорош для соцсетей и презентаций.",
        "recommended": False,
        "dark_icon": True,
    },
]


def build_concepts():
    for c in CONCEPTS_LIST:
        base = f"{c['num']}-{c['slug']}"
        with open(os.path.join(CONCEPTS, base + "-lockup.svg"), "w", encoding="utf-8") as f:
            f.write(horizontal_svg(c["fn"], c["slug"], "color"))
        with open(os.path.join(CONCEPTS, base + "-icon.svg"), "w", encoding="utf-8") as f:
            f.write(icon_svg(c["fn"], c["slug"], "color"))


# ----------------------------------------------------------------------------
# Финальный пакет (рекомендованный знак «Фокус»)
# ----------------------------------------------------------------------------
def build_final():
    prefix = "insp"
    fn = focus_symbol

    files = {
        "inspectra-focus-horizontal-light.svg": horizontal_svg(fn, prefix, "color"),
        "inspectra-focus-horizontal-dark.svg": horizontal_svg(fn, prefix, "dark"),
        "inspectra-focus-horizontal-mono.svg": horizontal_svg(fn, prefix, "mono"),
        "inspectra-focus-horizontal-mono-white.svg": horizontal_svg(fn, prefix, "mono-white"),
        "inspectra-focus-horizontal-tagline.svg": horizontal_svg(fn, prefix, "color", tagline=True),
        "inspectra-focus-vertical-light.svg": vertical_svg(fn, prefix, "color"),
        "inspectra-focus-vertical-dark.svg": vertical_svg(fn, prefix, "dark"),
        "inspectra-focus-icon-light.svg": icon_svg(fn, prefix, "color"),
        "inspectra-focus-icon-dark.svg": icon_svg(fn, prefix, "dark"),
        "inspectra-focus-icon-mono.svg": icon_svg(fn, prefix, "mono"),
        "inspectra-focus-icon-mono-white.svg": icon_svg(fn, prefix, "mono-white"),
        "inspectra-focus-appicon.svg": icon_svg(fn, prefix, "tile"),
    }
    for name, content in files.items():
        with open(os.path.join(FINAL, name), "w", encoding="utf-8") as f:
            f.write(content)

    # PNG-экспорт
    def render_png(svg_name, png_name, width, height, transparent=True):
        svg_path = os.path.join(FINAL, svg_name)
        with open(svg_path, "r", encoding="utf-8") as f:
            svg = f.read()
        svg = re.sub(r'width="[^"]+"', f'width="{width}"', svg, count=1)
        svg = re.sub(r'height="[^"]+"', f'height="{height}"', svg, count=1)
        tmp_dir = tempfile.mkdtemp(prefix="inspectra-logo-", dir=r"C:\Users\8523~1\AppData\Local\Temp\gigatool")
        tmp_svg = os.path.join(tmp_dir, "render.svg")
        with open(tmp_svg, "w", encoding="utf-8") as f:
            f.write(svg)
        out = os.path.join(PNG_DIR, png_name)
        cmd = [
            CHROME,
            "--headless=new",
            "--disable-gpu",
            "--hide-scrollbars",
            "--force-device-scale-factor=1",
            "--default-background-color=00000000",
            f"--window-size={width},{height}",
            f"--screenshot={out}",
            "file:///" + tmp_svg.replace("\\", "/"),
        ]
        subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)

    def svg_size(svg_name):
        with open(os.path.join(FINAL, svg_name), "r", encoding="utf-8") as f:
            s = f.read()
        w = int(re.search(r'width="(\d+)"', s).group(1))
        h = int(re.search(r'height="(\d+)"', s).group(1))
        return w, h

    wh = svg_size("inspectra-focus-horizontal-light.svg")
    render_png("inspectra-focus-horizontal-light.svg", "inspectra-focus-horizontal-light-2400.png", 2400, round(2400 * wh[1] / wh[0]))
    render_png("inspectra-focus-horizontal-light.svg", "inspectra-focus-horizontal-light-1200.png", 1200, round(1200 * wh[1] / wh[0]))
    render_png("inspectra-focus-horizontal-dark.svg", "inspectra-focus-horizontal-dark-2400.png", 2400, round(2400 * wh[1] / wh[0]))

    for size in (1024, 512, 256, 64, 32):
        render_png("inspectra-focus-icon-light.svg", f"inspectra-focus-icon-light-{size}.png", size, size)
    for size in (1024, 512):
        render_png("inspectra-focus-icon-dark.svg", f"inspectra-focus-icon-dark-{size}.png", size, size)
    for size in (512, 256, 64):
        render_png("inspectra-focus-appicon.svg", f"inspectra-focus-appicon-{size}.png", size, size)

    # favicon.ico из appicon-256
    try:
        from PIL import Image

        src = Image.open(os.path.join(PNG_DIR, "inspectra-focus-appicon-256.png")).convert("RGBA")
        ico = src.resize((256, 256), Image.LANCZOS)
        ico.save(
            os.path.join(FINAL, "favicon.ico"),
            format="ICO",
            sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
        )
    except Exception as exc:  # pragma: no cover
        print("favicon skip:", exc, file=sys.stderr)


# ----------------------------------------------------------------------------
# Презентационный лист
# ----------------------------------------------------------------------------
def _b64(path):
    with open(path, "rb") as f:
        return base64.b64encode(f.read()).decode("ascii")


def build_board():
    cyr = _b64(CYR_FONT)
    lat = _b64(LAT_FONT)

    def svg_inline(svg, cls=""):
        return svg.replace("<svg ", f'<svg class="{cls}" ', 1)

    cards = []
    for i, c in enumerate(CONCEPTS_LIST):
        p = f"b{i}"
        lockup = horizontal_svg(c["fn"], p + "l", "color")
        icon56 = svg_inline(icon_svg(c["fn"], p + "i1", "color"), "ic56")
        icon36 = svg_inline(icon_svg(c["fn"], p + "i2", "color"), "ic36")
        icon24 = svg_inline(icon_svg(c["fn"], p + "i3", "color"), "ic24")
        icon_dark = svg_inline(icon_svg(c["fn"], p + "id", "dark" if c["fn"] is not vector_symbol else "color"), "ic-dark")
        badge = '<span class="badge">рекомендую</span>' if c["recommended"] else ""
        cards.append(
            f"""
      <section class="card{' rec' if c['recommended'] else ''}">
        <div class="card-top">
          <div class="card-title"><span class="num">{c['num']}</span><h2>{c['name']}</h2></div>
          {badge}
        </div>
        <div class="lockup">{svg_inline(lockup, 'lock')}</div>
        <p class="idea">{c['idea']}</p>
        <p class="why">{c['why']}</p>
        <div class="uses">
          <div class="sizes">
            <span class="uses-label">Иконка</span>
            {icon56}{icon36}{icon24}
          </div>
          <div class="dark-chip">{icon_dark}</div>
        </div>
      </section>"""
        )

    hero_icon = icon_svg(focus_symbol, "hero", "tile")
    html = f"""<!doctype html>
<html lang="ru">
<head>
<meta charset="utf-8">
<title>Инспектра — концепции логотипа</title>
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
.page {{ width: 1600px; padding: 56px 60px 48px; }}
.hero {{ display: flex; align-items: center; justify-content: space-between; margin-bottom: 34px; }}
.eyebrow {{ font-size: 13px; font-weight: 700; letter-spacing: 3.2px; color: #5A6E92; margin-bottom: 12px; }}
h1 {{ margin: 0; font-size: 68px; line-height: 1; font-weight: 800; letter-spacing: -1.5px; }}
.sub {{ margin: 16px 0 0; font-size: 20px; line-height: 1.45; color: #3E5072; max-width: 880px; font-weight: 500; }}
.hero-icon {{ width: 148px; height: 148px; flex: none; margin-left: 40px; }}
.hero-icon svg {{ width: 148px; height: 148px; display: block; filter: drop-shadow(0 18px 26px rgba(15, 55, 130, .25)); }}
.grid {{ display: grid; grid-template-columns: 1fr 1fr; gap: 26px; }}
.card {{ background: #fff; border-radius: 26px; padding: 28px 32px 26px; box-shadow: 0 2px 3px rgba(16, 42, 90, .04), 0 18px 40px rgba(16, 42, 90, .07); border: 1px solid #E3EAF5; }}
.card.rec {{ border: 2px solid #1B6BFF; box-shadow: 0 2px 3px rgba(16, 42, 90, .04), 0 22px 48px rgba(27, 107, 255, .16); }}
.card-top {{ display: flex; align-items: center; justify-content: space-between; height: 40px; }}
.card-title {{ display: flex; align-items: baseline; gap: 14px; }}
.num {{ font-size: 15px; font-weight: 800; letter-spacing: 1.5px; color: #1B6BFF; }}
h2 {{ margin: 0; font-size: 27px; font-weight: 800; letter-spacing: -0.4px; }}
.badge {{ font-size: 11px; font-weight: 800; letter-spacing: 2px; text-transform: uppercase; color: #fff; background: linear-gradient(100deg, #1B6BFF, #19A8F0); padding: 7px 12px 6px 14px; border-radius: 100px; }}
.lockup {{ height: 186px; margin: 16px 0 18px; border-radius: 18px; background: #F6F8FC; border: 1px solid #E9EEF7; display: flex; align-items: center; justify-content: center; padding: 18px 26px; }}
.lockup svg.lock {{ width: 100%; height: auto; max-height: 150px; display: block; }}
.idea {{ margin: 0 0 8px; font-size: 16px; line-height: 1.5; font-weight: 600; color: #1B2B4B; }}
.why {{ margin: 0 0 16px; font-size: 14px; line-height: 1.5; color: #5A6B8A; font-weight: 500; min-height: 42px; }}
.uses {{ display: flex; align-items: center; justify-content: space-between; border-top: 1px solid #E9EEF7; padding-top: 16px; }}
.sizes {{ display: flex; align-items: center; gap: 16px; }}
.uses-label {{ font-size: 11px; font-weight: 800; letter-spacing: 1.8px; text-transform: uppercase; color: #8090AC; margin-right: 6px; }}
.sizes svg {{ display: block; }}
.sizes svg.ic56 {{ width: 56px; height: 56px; }}
.sizes svg.ic36 {{ width: 36px; height: 36px; }}
.sizes svg.ic24 {{ width: 24px; height: 24px; }}
.dark-chip {{ width: 78px; height: 78px; border-radius: 18px; background: #0B1B3F; display: flex; align-items: center; justify-content: center; }}
.dark-chip svg {{ width: 46px; height: 46px; display: block; }}
.footer {{ display: flex; align-items: center; justify-content: space-between; margin-top: 30px; padding: 0 8px; font-size: 14px; color: #5A6B8A; font-weight: 600; }}
.pal {{ display: flex; align-items: center; gap: 10px; }}
.dot {{ width: 16px; height: 16px; border-radius: 50%; display: inline-block; margin-right: 2px; vertical-align: -2px; }}
.sep {{ color: #B6C2D6; margin: 0 4px; }}
</style>
</head>
<body>
<div class="page">
  <div class="hero">
    <div>
      <div class="eyebrow">КОНЦЕПЦИИ ЛОГОТИПА · 2026</div>
      <h1>Инспектра</h1>
      <p class="sub">Четыре направления единого знака — для системы инспекций и консалтинговой компании</p>
    </div>
    <div class="hero-icon">{hero_icon}</div>
  </div>
  <div class="grid">{''.join(cards)}
  </div>
  <div class="footer">
    <div class="pal">Шрифт: Manrope <span class="sep">·</span> Палитра:
      <span><span class="dot" style="background:#0A1F4E"></span>#0A1F4E</span>
      <span><span class="dot" style="background:#1B6BFF"></span>#1B6BFF</span>
      <span><span class="dot" style="background:#18B5E8"></span>#18B5E8</span>
      <span><span class="dot" style="background:#1FD1A8"></span>#1FD1A8</span>
    </div>
    <div>Выбранное направление — «Призма» <span class="sep">·</span> доработка: brand/inspectra-prism-variants.png</div>
  </div>
</div>
</body>
</html>"""

    html_path = os.path.join(BRAND, "inspectra-logo-concepts.html")
    with open(html_path, "w", encoding="utf-8") as f:
        f.write(html)

    if CHROME:
        out = os.path.join(BRAND, "inspectra-logo-concepts.png")
        cmd = [
            CHROME,
            "--headless=new",
            "--disable-gpu",
            "--hide-scrollbars",
            "--force-device-scale-factor=1",
            "--virtual-time-budget=2500",
            "--window-size=1600,1900",
            f"--screenshot={out}",
            "file:///" + html_path.replace("\\", "/"),
        ]
        subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)
        # подрезаем лишнее поле снизу до фактической высоты макета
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
    build_concepts()
    build_final()
    build_board()
    print("brand build complete")


if __name__ == "__main__":
    main()
