# -*- coding: utf-8 -*-
"""Доработка концепции «Призма»: 5 вариантов с написанием «Инспектра» (с заглавной И)."""
import math
import os
import re
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_logo as bl  # noqa: E402

BRAND = os.path.dirname(HERE)
OUT = os.path.join(BRAND, "prism")
PNG_DIR = os.path.join(OUT, "png")
for _d in (OUT, PNG_DIR):
    os.makedirs(_d, exist_ok=True)

INK = "#0A1F4E"
BLUE = "#1B6BFF"
CYAN = "#18B5E8"
TEAL = "#1FD1A8"
SLATE = "#4A5B7A"
WORDMARK = "Инспектра"
WORDMARK_EM = 94
TMP_ROOT = r"C:\Users\8523~1\AppData\Local\Temp\gigatool"


def grad(gid, c1, c2, x1=0, y1=0, x2=1, y2=1, mid=None):
    return bl._grad(gid, c1, c2, x1, y1, x2, y2, mid)


def ln(x1, y1, x2, y2, c, w):
    return (
        f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" '
        f'stroke="{c}" stroke-width="{w}" stroke-linecap="round"/>'
    )


def rays(ex, ey, angles, length, cols, w):
    out = []
    for ang, col in zip(angles, cols):
        a = math.radians(ang)
        out.append(ln(ex, ey, ex + length * math.cos(a), ey + length * math.sin(a), col, w))
    return "".join(out)


# ----------------------------------------------------------------------------
# Символы пяти вариантов (viewBox 0 0 120 120)
# ----------------------------------------------------------------------------
def v_classic(prefix, mode="color"):
    if mode == "dark":
        defs = grad(f"{prefix}-tri", "#5B9BFF", "#2CC6F5")
        beam, cols = "#DCE8FF", ["#6FAEFF", "#47D5FF", "#45E8C4"]
    else:
        defs = grad(f"{prefix}-tri", "#0B2D7F", "#1B6BFF")
        beam, cols = INK, [BLUE, CYAN, TEAL]
    body = (
        f'<path d="M56 24 L14 92 L98 92 Z" fill="none" stroke="url(#{prefix}-tri)" '
        f'stroke-width="10" stroke-linejoin="round"/>'
        + ln(5, 60, 29, 60, beam, 7.5)
        + rays(82.5, 60, [-41, -14, 13], 34, cols, 7.5)
    )
    return defs, f'<g transform="translate(0,2)">{body}</g>'


def v_solid(prefix, mode="color"):
    if mode == "dark":
        defs = grad(f"{prefix}-tri", "#3D7BFF", "#2BC0F5")
        beam, cols = "#DCE8FF", ["#7FB6FF", "#52DCFF", "#52EBC8"]
    else:
        defs = grad(f"{prefix}-tri", "#1450D6", "#22B8F0")
        beam, cols = INK, [BLUE, CYAN, TEAL]
    body = (
        f'<path d="M56 20 L10 94 L102 94 Z" fill="url(#{prefix}-tri)" stroke="url(#{prefix}-tri)" '
        f'stroke-width="12" stroke-linejoin="round"/>'
        + ln(4, 60, 27.5, 60, beam, 7.5)
        + rays(82.5, 60, [-41, -14, 13], 34, cols, 7.5)
    )
    return defs, f'<g transform="translate(0,2)">{body}</g>'


def v_tile(prefix, mode="color"):
    defs = grad(f"{prefix}-tile", "#0B2D7F", "#19A8F0", 0, 0, 1, 1, mid=(0.55, "#1B6BFF"))
    body = (
        f'<rect x="2" y="2" width="116" height="116" rx="28" fill="url(#{prefix}-tile)"/>'
        '<path d="M56 26 L13 90 L99 90 Z" fill="none" stroke="#fff" stroke-width="8" stroke-linejoin="round"/>'
        + ln(20, 60, 29.5, 60, "#fff", 6)
        + rays(79.5, 60, [-41, -14, 13], 26.5, ["#FFFFFF", "#8CEBFF", "#7BF0D0"], 6.5)
    )
    return defs, body


def v_check(prefix, mode="color"):
    if mode == "dark":
        defs = (
            grad(f"{prefix}-tri", "#5B9BFF", "#2CC6F5")
            + f'<linearGradient id="{prefix}-chk" x1="0" y1="1" x2="1" y2="0">'
            f'<stop offset="0" stop-color="#6FAEFF"/><stop offset="0.55" stop-color="#47D5FF"/>'
            f'<stop offset="1" stop-color="#45E8C4"/></linearGradient>'
        )
        beam = "#DCE8FF"
    else:
        defs = (
            grad(f"{prefix}-tri", "#0B2D7F", "#1B6BFF")
            + f'<linearGradient id="{prefix}-chk" x1="0" y1="1" x2="1" y2="0">'
            f'<stop offset="0" stop-color="{BLUE}"/><stop offset="0.55" stop-color="{CYAN}"/>'
            f'<stop offset="1" stop-color="{TEAL}"/></linearGradient>'
        )
        beam = INK
    body = (
        f'<path d="M52 24 L10 92 L94 92 Z" fill="none" stroke="url(#{prefix}-tri)" '
        f'stroke-width="10" stroke-linejoin="round"/>'
        + ln(5, 60, 25.5, 60, beam, 7.5)
        + f'<path d="M84 60 L95 74 L115 32" fill="none" stroke="url(#{prefix}-chk)" '
        f'stroke-width="9.5" stroke-linecap="round" stroke-linejoin="round"/>'
    )
    return defs, f'<g transform="translate(0,2)">{body}</g>'


def v_open(prefix, mode="color"):
    if mode == "dark":
        defs = grad(f"{prefix}-tri", "#5B9BFF", "#2CC6F5")
        beam, cols = "#DCE8FF", ["#6FAEFF", "#47D5FF", "#45E8C4"]
    else:
        defs = grad(f"{prefix}-tri", "#0B2D7F", "#1B6BFF")
        beam, cols = INK, [BLUE, CYAN, TEAL]
    body = (
        f'<path d="M56 24 L14 92 L98 92" fill="none" stroke="url(#{prefix}-tri)" '
        f'stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>'
        + ln(5, 60, 29, 60, beam, 7.5)
        + rays(74, 60, [-41, -14, 13], 40, cols, 7.5)
    )
    return defs, f'<g transform="translate(0,2)">{body}</g>'


VARIANTS = [
    {
        "num": "01",
        "slug": "classic",
        "name": "Классика",
        "tag": "выверенная геометрия",
        "fn": v_classic,
        "idea": "Луч входит точно в грань, три луча расходятся из одной точки ровным веером. Стыки чистые, треугольник стал устойчивее, знак лучше читается в малом размере.",
        "recommended": True,
    },
    {
        "num": "02",
        "slug": "solid",
        "name": "Сплошная",
        "tag": "плотнее и увереннее",
        "fn": v_solid,
        "idea": "Залитая градиентом призма вместо контура. Более плотное пятно знака: увереннее смотрится в мелком размере, на печати и в фавиконе.",
        "recommended": False,
    },
    {
        "num": "03",
        "slug": "tile",
        "name": "Тайл",
        "tag": "системный вариант",
        "fn": v_tile,
        "idea": "Белая призма и спектр в фирменном градиентном тайле — готовый знак для интерфейса, иконки приложения и аватара в соцсетях.",
        "recommended": False,
    },
    {
        "num": "04",
        "slug": "check",
        "name": "Галочка",
        "tag": "инспекция внутри",
        "fn": v_check,
        "idea": "Выходящие лучи собраны в галочку с градиентом синий → бирюзовый. Знак сразу говорит о проверке и подтверждённом результате.",
        "recommended": False,
    },
    {
        "num": "05",
        "slug": "open",
        "name": "Открытая",
        "tag": "больше динамики",
        "fn": v_open,
        "idea": "Правая грань раскрыта, и спектр вырывается из призмы. Легче и современнее, при этом сохраняет узнаваемый треугольник.",
        "recommended": False,
    },
]


# ----------------------------------------------------------------------------
# SVG-сборка
# ----------------------------------------------------------------------------
def icon_svg(symbol_fn, prefix, mode="color"):
    defs, body = symbol_fn(prefix, mode)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="120" height="120" viewBox="0 0 120 120">'
        f"<defs>{defs}</defs>{body}</svg>"
    )


def horizontal_svg(symbol_fn, prefix, mode="color"):
    H = 160
    sym, sx = 108, 16
    sy = (H - sym) / 2
    scale = sym / 120.0
    defs, body = symbol_fn(prefix, mode)
    symbol = f'<g transform="translate({sx},{sy}) scale({scale:.4f})">{body}</g>'

    d, b, _ = bl.text_metrics(WORDMARK, 800, WORDMARK_EM)
    bx0, by0, bx1, by1 = b
    wm_x = sx + sym + 34
    baseline = H / 2 - (by0 + by1) / 2
    tx = wm_x - bx0
    fill = "#FFFFFF" if mode == "dark" else INK
    wm = f'<path d="{d}" fill="{fill}" transform="translate({tx:.2f},{baseline:.2f})"/>'
    W = math.ceil(tx + bx1 + 26)
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
        f"<defs>{defs}</defs>{symbol}{wm}</svg>"
    )


def build_svgs():
    for v in VARIANTS:
        base = f"{v['num']}-{v['slug']}"
        with open(os.path.join(OUT, base + "-lockup.svg"), "w", encoding="utf-8") as f:
            f.write(horizontal_svg(v["fn"], v["slug"], "color"))
        with open(os.path.join(OUT, base + "-icon.svg"), "w", encoding="utf-8") as f:
            f.write(icon_svg(v["fn"], v["slug"], "color"))


def render_png(svg_content, png_path, width, height):
    tmp_dir = tempfile.mkdtemp(prefix="inspectra-prism-", dir=TMP_ROOT)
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


def build_pngs():
    for v in VARIANTS:
        base = f"{v['num']}-{v['slug']}"
        icon = icon_svg(v["fn"], v["slug"], "color")
        render_png(icon, os.path.join(PNG_DIR, base + "-icon-512.png"), 512, 512)
        lock = horizontal_svg(v["fn"], v["slug"], "color")
        w = int(re.search(r'width="(\d+)"', lock).group(1))
        h = int(re.search(r'height="(\d+)"', lock).group(1))
        target_w = 2000
        target_h = round(target_w * h / w)
        scaled = re.sub(r'width="\d+"', f'width="{target_w}"', lock, count=1)
        scaled = re.sub(r'height="\d+"', f'height="{target_h}"', scaled, count=1)
        render_png(scaled, os.path.join(PNG_DIR, base + "-lockup-2000.png"), target_w, target_h)


# ----------------------------------------------------------------------------
# Презентационный лист
# ----------------------------------------------------------------------------
def _b64(path):
    import base64

    with open(path, "rb") as f:
        return base64.b64encode(f.read()).decode("ascii")


def build_board():
    cyr = _b64(bl.CYR_FONT)
    lat = _b64(bl.LAT_FONT)

    def svg_inline(svg, cls=""):
        return svg.replace("<svg ", f'<svg class="{cls}" ', 1)

    rows = []
    for i, v in enumerate(VARIANTS):
        p = f"p{i}"
        lockup = horizontal_svg(v["fn"], p + "l", "color")
        icon56 = svg_inline(icon_svg(v["fn"], p + "i1", "color"), "ic56")
        icon36 = svg_inline(icon_svg(v["fn"], p + "i2", "color"), "ic36")
        icon24 = svg_inline(icon_svg(v["fn"], p + "i3", "color"), "ic24")
        icon_dark = svg_inline(icon_svg(v["fn"], p + "id", "dark"), "ic-dark")
        badge = '<span class="badge">рекомендую</span>' if v["recommended"] else ""
        rows.append(
            f"""
      <section class="card{' rec' if v['recommended'] else ''}">
        <div class="lockup">{svg_inline(lockup, 'lock')}</div>
        <div class="info">
          <div class="card-top">
            <div class="card-title"><span class="num">{v['num']}</span><h2>{v['name']}</h2><span class="tag">{v['tag']}</span></div>
            {badge}
          </div>
          <p class="idea">{v['idea']}</p>
          <div class="uses">
            <div class="sizes">
              <span class="uses-label">Иконка</span>
              {icon56}{icon36}{icon24}
            </div>
            <div class="dark-chip">{icon_dark}</div>
          </div>
        </div>
      </section>"""
        )

    hero_icon = icon_svg(v_classic, "hero", "color")
    html = f"""<!doctype html>
<html lang="ru">
<head>
<meta charset="utf-8">
<title>Инспектра — варианты доработки «Призмы»</title>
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
.hero {{ display: flex; align-items: center; justify-content: space-between; margin-bottom: 28px; }}
.eyebrow {{ font-size: 13px; font-weight: 700; letter-spacing: 3.2px; color: #5A6E92; margin-bottom: 12px; }}
h1 {{ margin: 0; font-size: 60px; line-height: 1; font-weight: 800; letter-spacing: -1.5px; }}
.sub {{ margin: 14px 0 0; font-size: 19px; line-height: 1.45; color: #3E5072; max-width: 980px; font-weight: 500; }}
.hero-icon {{ width: 128px; height: 128px; flex: none; margin-left: 40px; background: #fff; border-radius: 30px; display: flex; align-items: center; justify-content: center; box-shadow: 0 14px 34px rgba(16, 42, 90, .10); border: 1px solid #E3EAF5; }}
.hero-icon svg {{ width: 96px; height: 96px; display: block; }}
.rows {{ display: flex; flex-direction: column; gap: 20px; }}
.card {{ display: grid; grid-template-columns: 720px 1fr; align-items: stretch; background: #fff; border-radius: 24px; padding: 24px; box-shadow: 0 2px 3px rgba(16, 42, 90, .04), 0 16px 36px rgba(16, 42, 90, .07); border: 1px solid #E3EAF5; }}
.card.rec {{ border: 2px solid #1B6BFF; box-shadow: 0 2px 3px rgba(16, 42, 90, .04), 0 20px 44px rgba(27, 107, 255, .15); }}
.lockup {{ height: 178px; border-radius: 18px; background: #F6F8FC; border: 1px solid #E9EEF7; display: flex; align-items: center; justify-content: center; padding: 18px 30px; }}
.lockup svg.lock {{ width: 100%; height: auto; max-height: 130px; display: block; }}
.info {{ padding: 4px 8px 2px 30px; display: flex; flex-direction: column; }}
.card-top {{ display: flex; align-items: center; justify-content: space-between; height: 36px; }}
.card-title {{ display: flex; align-items: baseline; gap: 12px; }}
.num {{ font-size: 14px; font-weight: 800; letter-spacing: 1.5px; color: #1B6BFF; }}
h2 {{ margin: 0; font-size: 26px; font-weight: 800; letter-spacing: -0.4px; }}
.tag {{ font-size: 15px; font-weight: 600; color: #6C7C99; }}
.badge {{ font-size: 11px; font-weight: 800; letter-spacing: 2px; text-transform: uppercase; color: #fff; background: linear-gradient(100deg, #1B6BFF, #19A8F0); padding: 7px 12px 6px 14px; border-radius: 100px; white-space: nowrap; }}
.idea {{ margin: 12px 0 0; font-size: 16px; line-height: 1.5; font-weight: 500; color: #2A3A5A; }}
.uses {{ margin-top: auto; display: flex; align-items: center; justify-content: space-between; border-top: 1px solid #E9EEF7; padding-top: 14px; }}
.sizes {{ display: flex; align-items: center; gap: 16px; }}
.uses-label {{ font-size: 11px; font-weight: 800; letter-spacing: 1.8px; text-transform: uppercase; color: #8090AC; margin-right: 6px; }}
.sizes svg {{ display: block; }}
.sizes svg.ic56 {{ width: 54px; height: 54px; }}
.sizes svg.ic36 {{ width: 36px; height: 36px; }}
.sizes svg.ic24 {{ width: 24px; height: 24px; }}
.dark-chip {{ width: 66px; height: 66px; border-radius: 16px; background: #0B1B3F; display: flex; align-items: center; justify-content: center; }}
.dark-chip svg {{ width: 42px; height: 42px; display: block; }}
.footer {{ display: flex; align-items: center; justify-content: space-between; margin-top: 26px; padding: 0 8px; font-size: 14px; color: #5A6B8A; font-weight: 600; }}
.pal {{ display: flex; align-items: center; gap: 10px; }}
.dot {{ width: 16px; height: 16px; border-radius: 50%; display: inline-block; margin-right: 2px; vertical-align: -2px; }}
.sep {{ color: #B6C2D6; margin: 0 4px; }}
</style>
</head>
<body>
<div class="page">
  <div class="hero">
    <div>
      <div class="eyebrow">ИНСПЕКТРА · КОНЦЕПЦИЯ «ПРИЗМА» · ДОРАБОТКА</div>
      <h1>Пять вариаций призмы</h1>
      <p class="sub">Написание — «Инспектра», с заглавной «И». Знак доработан в пяти направлениях: от выверенной классики до системного тайла и знака с галочкой.</p>
    </div>
    <div class="hero-icon">{hero_icon}</div>
  </div>
  <div class="rows">{''.join(rows)}
  </div>
  <div class="footer">
    <div class="pal">Шрифт: Manrope 800 <span class="sep">·</span> Палитра:
      <span><span class="dot" style="background:#0A1F4E"></span>#0A1F4E</span>
      <span><span class="dot" style="background:#1B6BFF"></span>#1B6BFF</span>
      <span><span class="dot" style="background:#18B5E8"></span>#18B5E8</span>
      <span><span class="dot" style="background:#1FD1A8"></span>#1FD1A8</span>
    </div>
    <div>SVG и PNG — в папке brand/prism/</div>
  </div>
</div>
</body>
</html>"""

    html_path = os.path.join(BRAND, "inspectra-prism-variants.html")
    with open(html_path, "w", encoding="utf-8") as f:
        f.write(html)

    if bl.CHROME:
        out = os.path.join(BRAND, "inspectra-prism-variants.png")
        cmd = [
            bl.CHROME,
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
    print("prism variants build complete")


if __name__ == "__main__":
    main()
