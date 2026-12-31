"""Draws the app's woodcuts as SVG, in build/art. All of it is original.

Icons are single-colour shapes that the app tints. render.py turns them into
the images in assets/art.
"""
import math
import random
from pathlib import Path

OUT = Path("build/art")
INK, BONE, EMBER = "#0e0c0a", "#e6d9bd", "#e09a3e"
R = random.Random(1692)


def pts(points):
    return " ".join(f"{x:.1f},{y:.1f}" for x, y in points)


def rough(name, scale, freq=0.045):
    """Makes edges uneven, like ink pressed from a carved block."""
    return (
        f'<filter id="{name}" x="-5%" y="-5%" width="110%" height="110%">'
        f'<feTurbulence type="fractalNoise" baseFrequency="{freq}" numOctaves="3" seed="7" result="n"/>'
        f'<feDisplacementMap in="SourceGraphic" in2="n" scale="{scale}" xChannelSelector="R" yChannelSelector="G"/></filter>'
    )


def cut(x1, y1, x2, y2, w, bow=0.0):
    """One stroke of the carving knife: thick in the middle, sharp at the ends."""
    dx, dy = x2 - x1, y2 - y1
    n = math.hypot(dx, dy) or 1
    nx, ny, mx, my = -dy / n, dx / n, (x1 + x2) / 2, (y1 + y2) / 2
    a, b = bow + w / 2, bow - w / 2
    return f"M{x1:.1f},{y1:.1f}Q{mx + nx * a * 2:.1f},{my + ny * a * 2:.1f} {x2:.1f},{y2:.1f}Q{mx + nx * b * 2:.1f},{my + ny * b * 2:.1f} {x1:.1f},{y1:.1f}Z"


# ---------------------------------------------------------------- the cover


def sky(cx, cy, r0, r1, step):
    out, r = [], r0
    while r < r1:
        fade = (r - r0) / (r1 - r0)
        a = R.uniform(0, 1)
        while a < math.tau + 0.5:
            span = R.uniform(14, 62) / r * (1 + fade)
            if R.random() > 0.10 + 0.34 * fade:
                w = (2.9 - 2.3 * fade) * R.uniform(0.7, 1.15)
                p = [(cx + math.cos(a + span * t) * (r + s), cy + math.sin(a + span * t) * (r + s))
                     for s, ts in ((w / 2, (0, .25, .5, .75, 1)), (-w / 2, (.75, .5, .25)))
                     for t in ts]
                p[0] = (cx + math.cos(a) * r, cy + math.sin(a) * r)
                p[4] = (cx + math.cos(a + span) * r, cy + math.sin(a + span) * r)
                out.append(f'<polygon points="{pts(p)}" opacity="{1 - 0.72 * fade:.2f}"/>')
            a += span + R.uniform(3, 9) / r
        r += step * (1 + 0.55 * fade)
    return "".join(out)


def tree(x, y, angle, length, width, depth, spread=0.5, lean=0.0, light=None):
    if depth == 0 or width < 0.35:
        return ""
    ex, ey = x + math.cos(angle) * length, y + math.sin(angle) * length
    nx, ny, w2 = -math.sin(angle), math.cos(angle), width * 0.66
    kink = R.uniform(-0.12, 0.12) * length
    mx, my = (x + ex) / 2 + nx * kink, (y + ey) / 2 + ny * kink
    d = (f"M{x + nx * width / 2:.1f},{y + ny * width / 2:.1f}Q{mx + nx * width * .42:.1f},{my + ny * width * .42:.1f} {ex + nx * w2 / 2:.1f},{ey + ny * w2 / 2:.1f}"
         f"L{ex - nx * w2 / 2:.1f},{ey - ny * w2 / 2:.1f}Q{mx - nx * width * .42:.1f},{my - ny * width * .42:.1f} {x - nx * width / 2:.1f},{y - ny * width / 2:.1f}Z")
    if light is not None and width > 2.2:  # Moonlight and bark, on the side facing the moon.
        for k in range(1 + int(width / 5)):
            off = width * (.42 - .2 * k)
            a, b = R.uniform(.02, .2), R.uniform(.7, .98)
            light.append(cut(x + (ex - x) * a + nx * off, y + (ey - y) * a + ny * off, x + (ex - x) * b + nx * off * .8, y + (ey - y) * b + ny * off * .8, max(.9, min(2.4, width * .16)) / (1 + .5 * k), kink * .5))
    for i in range(R.choice((2, 2, 3))):
        side = (-1, 1, 0.2)[i]
        d += tree(ex, ey, angle + side * spread * R.uniform(0.55, 1.25) + lean, length * R.uniform(0.66, 0.86), w2 * R.uniform(0.72, 0.98), depth - 1, spread, lean, light)
    return d


def window(x, y, w, h, lit=True):
    c = EMBER if lit else INK
    out = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{c}" stroke="{BONE}" stroke-width="1.6"/>']
    out.append(f'<clipPath id="w{x}{y}"><rect x="{x}" y="{y}" width="{w}" height="{h}"/></clipPath><g clip-path="url(#w{x}{y})" stroke="{INK if lit else BONE}" stroke-width="{1.1 if lit else .5}">')
    for k in range(-8, 20):
        out.append(f'<path d="M{x + k * 6},{y}l{h},{h}M{x + k * 6},{y}l{-h},{h}"/>')
    out.append(f'</g><path d="M{x + w / 2},{y}v{h}" stroke="{INK if lit else BONE}" stroke-width="1.8"/>')
    return "".join(out)


def boards(x, y, w, h, gap=6.5, opacity=0.8):
    d = "".join(cut(x + R.uniform(0, 3), yy, x + w * R.uniform(0.35, 0.62), yy + R.uniform(-.5, .5), 1.3)
                + cut(x + w * R.uniform(0.6, 0.7), yy, x + w - R.uniform(0, 4), yy + R.uniform(-.5, .5), 1.1)
                for yy in [y + gap * (i + 1) for i in range(int(h / gap) - 1)])
    return f'<path d="{d}" fill="{BONE}" opacity="{opacity}"/>'


def gable(x, base, w, wall, roof, lit=(), opacity=0.8):
    """The end of a steep-roofed house, with an overhanging upper floor."""
    top, mid = base - wall, x + w / 2
    out = [f'<path d="M{x},{base}V{top}L{mid},{top - roof}L{x + w},{top}V{base}Z" fill="{INK}"/>']
    out.append(f'<clipPath id="g{x}{w}"><path d="M{x},{base}V{top}L{mid},{top - roof}L{x + w},{top}V{base}Z"/></clipPath><g clip-path="url(#g{x}{w})">{boards(x, top - roof, w, roof + wall, opacity=opacity)}</g>')
    out.append(f'<path d="{cut(x - 7, top + 8, mid + 1, top - roof - 3, 5.5)}{cut(mid - 1, top - roof - 3, x + w + 7, top + 8, 5.5)}" fill="{BONE}"/>')
    out.append(f'<path d="M{x},{top}V{base}M{x + w},{top}V{base}" stroke="{BONE}" stroke-width="1.5"/>')
    return "".join(out) + "".join(window(*a) for a in lit)


def slope(x1, x2, ridge, e1, e2, eave, rows=9):
    """A shingled roof seen from the side."""
    shape = f"M{x1},{ridge}L{x2},{ridge}L{e2},{eave}L{e1},{eave}Z"
    d = ""
    for i in range(1, rows):
        t = i / rows
        y, a, b = ridge + (eave - ridge) * t, x1 + (e1 - x1) * t, x2 + (e2 - x2) * t
        x = a + R.uniform(0, 8)
        while x < b - 4:
            n = R.uniform(7, 15)
            if R.random() > 0.2:
                d += cut(x, y, min(x + n, b), y, 1.7, 0.7)
            if R.random() > 0.45:
                d += cut(x, y, x + (x - (x1 + x2) / 2) * .02, y + (eave - ridge) / rows * .8, 1.0)
            x += n + 2
    return (f'<path d="{shape}" fill="{INK}"/><path d="{d}" fill="{BONE}" opacity=".62"/>'
            f'<path d="{cut(x1 - 6, ridge, x2 + 6, ridge, 4)}{cut(e1 - 5, eave, e2 + 5, eave, 4.5)}{cut(x1, ridge, e1 - 4, eave, 3)}{cut(x2, ridge, e2 + 4, eave, 3)}" fill="{BONE}"/>')


def chimney(x, y, w, h):
    d = "".join(cut(x + 2, y + 6 + i * 5, x + w - 2, y + 6 + i * 5, 1.2) for i in range(int(h / 5) - 1))
    return (f'<path d="M{x},{y + h}V{y}H{x + w}V{y + h}Z" fill="{INK}" stroke="{BONE}" stroke-width="1.8"/><rect x="{x - 3}" y="{y - 4}" width="{w + 6}" height="6" fill="{BONE}"/>'
            f'<path d="{d}" fill="{BONE}" opacity=".7"/>')


CAT_BODY = (
    "M37,44C24,58 17,84 18,108C18,126 30,134 50,134C70,134 82,126 82,108C83,84 76,58 63,44Z"
    "M31,33C30,46 39,52 50,52C61,52 70,46 69,33C69,22 61,18 50,18C39,18 31,22 31,33Z"
    "M31,31L45,20L29,5ZM69,31L71,5L55,20Z"
)
CAT_TAIL = "M72,126C92,126 106,138 104,158C102,176 90,184 82,178"


def headstone(x, y, w, h, tilt):
    d = f"M0,0V{-h * .7}Q0,{-h} {w * .18},{-h * .86}Q{w * .5},{-h * 1.18} {w * .82},{-h * .86}Q{w},{-h} {w},{-h * .7}V0Z"
    lines = "".join(cut(w * .22, -h * k, w * .78, -h * k, 1.4) for k in (.52, .4, .28))
    return (f'<g transform="translate({x},{y}) rotate({tilt})"><path d="{d}" fill="{INK}" stroke="{BONE}" stroke-width="2"/>'
            f'<path d="{lines}" fill="{BONE}"/><circle cx="{w / 2}" cy="{-h * .74}" r="{w * .13}" fill="{BONE}"/></g>')


def cover():
    cx, cy, r = 215, 196, 92
    craters = "".join(cut(cx + x, cy + y, cx + x + n, cy + y + n * .12, 1.8, .8) for x, y, n in
                      [(-58, -30, 26), (-52, -22, 34), (-44, -14, 26), (18, -58, 24), (24, -50, 30), (34, -42, 20), (-18, 20, 30), (-10, 28, 36), (0, 36, 22), (44, 8, 26), (50, 16, 20), (-66, 22, 18)])
    grass = "".join(cut(x, y, x + R.uniform(-4, 4), y - R.uniform(6, 15), 1.8, R.uniform(-1, 1))
                    for x, y in ((R.uniform(-5, 435), R.uniform(520, 640)) for _ in range(330)) if R.random() < 1.25 - (y - 520) / 100)
    fence = "".join(f'<path d="M{x},536V{502 + R.uniform(-3, 3):.0f}L{x + 4},{494 + R.uniform(-3, 3):.0f}L{x + 8},{502 + R.uniform(-3, 3):.0f}V536Z" fill="{INK}" stroke="{BONE}" stroke-width="1.5" transform="rotate({R.uniform(-4, 4):.1f} {x} 536)"/>' for x in range(292, 440, 15))
    bark, far_bark = [], []
    big = tree(40, 545, -math.pi / 2 - .02, 104, 30, 9, .40, .0, bark)
    far = tree(404, 480, -math.pi / 2 - .05, 62, 11, 8, .42, .0, far_bark)
    s = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 430 640"><defs>{rough("r", 3.2)}{rough("f", 1.6, .09)}
<linearGradient id="t" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{INK}"/><stop offset=".13" stop-color="{INK}" stop-opacity="0"/><stop offset=".84" stop-color="{INK}" stop-opacity="0"/><stop offset=".98" stop-color="{INK}"/></linearGradient></defs>
<rect width="430" height="640" fill="{INK}"/>
<g filter="url(#r)"><g fill="{BONE}">{sky(cx, cy, r + 13, 470, 9)}</g>
<circle cx="{cx}" cy="{cy}" r="{r}" fill="{BONE}"/><path d="{craters}" fill="{INK}" opacity=".8"/></g>
<path d="{far}" fill="{INK}" stroke="{INK}" stroke-width="1.6" filter="url(#f)"/><path d="{"".join(far_bark)}" fill="{BONE}" opacity=".8" filter="url(#f)"/>
<g filter="url(#f)">{gable(318, 512, 66, 74, 70, [(332, 452, 14, 18), (354, 452, 14, 18)], .5)}{gable(-14, 520, 62, 60, 64, [(12, 474, 14, 16)], .5)}
{chimney(268, 246, 24, 50)}{slope(136, 300, 288, 104, 332, 378)}
<path d="M112,378H324V526H112Z" fill="{INK}"/>{boards(112, 380, 212, 146)}<path d="M112,378V526M324,378V526" stroke="{BONE}" stroke-width="1.8"/>
{gable(128, 440, 78, 62, 76, [(154, 392, 26, 26)])}
<path d="{cut(104, 442, 332, 442, 5)}" fill="{BONE}"/>{window(236, 396, 26, 28)}{window(284, 396, 24, 28, False)}{window(132, 464, 28, 30)}{window(284, 464, 26, 30)}
<path d="M204,526V462Q222,446 240,462V526Z" fill="{INK}" stroke="{BONE}" stroke-width="2.2"/><path d="M213,526V460M222,526V455M231,526V460" stroke="{BONE}" stroke-width="1"/><circle cx="235" cy="496" r="2" fill="{BONE}"/></g>
<g transform="translate(190,210) scale(.64)" fill="{INK}"><path d="{CAT_BODY}"/><path d="{CAT_TAIL}" fill="none" stroke="{INK}" stroke-width="9" stroke-linecap="round"/></g>
<path d="M-10,528C60,508 120,532 215,526C300,520 360,534 440,520V650H-10Z" fill="{INK}"/><path d="{cut(-10, 528, 220, 526, 3.4, -3)}{cut(200, 526, 440, 521, 3, 2)}" fill="{BONE}"/>
<path d="{big}" fill="{INK}" stroke="{INK}" stroke-width="2.4" filter="url(#f)"/><path d="{"".join(bark)}" fill="{BONE}" opacity=".9" filter="url(#f)"/>
<g filter="url(#f)">{fence}<path d="{cut(286, 512, 440, 508, 3)}{cut(286, 525, 440, 522, 3)}" fill="{BONE}"/>{headstone(70, 556, 34, 46, -6)}{headstone(122, 566, 30, 38, 4)}{headstone(22, 574, 32, 42, 7)}
<path d="{grass}" fill="{BONE}" opacity=".72"/></g>
<rect width="430" height="640" fill="url(#t)"/></svg>'''
    (OUT / "cover.svg").write_text(s)


# ---------------------------------------------------------------- the icons


def icon(name, body, box="0 0 120 120", scale=1.6):
    (OUT / f"{name}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{box}"><defs>{rough("r", scale, .06)}'
        f'<mask id="m" maskUnits="userSpaceOnUse" x="-20" y="-20" width="300" height="300">{body}</mask></defs>'
        f'<g filter="url(#r)"><rect x="-20" y="-20" width="300" height="300" fill="#000" mask="url(#m)"/></g></svg>')


def W(d, **k):  # shows
    return _p(d, "#fff", k)


def K(d, **k):  # cuts away
    return _p(d, "#000", k)


def _p(d, c, k):
    if "w" in k:
        return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{k["w"]}" stroke-linecap="round" stroke-linejoin="round"/>'
    return f'<path d="{d}" fill="{c}"/>'


def ring(cx, cy, r):
    return f"M{cx - r},{cy}A{r},{r} 0 1 0 {cx + r},{cy}A{r},{r} 0 1 0 {cx - r},{cy}Z"


def icons():
    # The Black Cat, facing us.
    whisk = "".join(cut(50 + s * 9, 41, 50 + s * 33, 41 + v, 1.3, s * -.6) for s in (-1, 1) for v in (-5, 1, 7))
    icon("cat", f'<g transform="translate(6,-1) scale(.9 .84)">{W(CAT_BODY)}{W("M74,126C96,126 108,112 100,92C96,82 88,84 90,92", w=8)}'
         + K("M36,32Q42,26 47,34Q41,38 36,32ZM64,32Q58,26 53,34Q59,38 64,32Z") + K("M47.5,41H52.5L50,44.5Z") + K("M50,44Q50,48 45.5,48M50,44Q50,48 54.5,48", w=1.1)
         + W("M41.4,29.5L42.8,35.6M58.6,29.5L57.2,35.6", w=1.6)
         + K("".join(cut(38 + i * 2.4, 72 + i * 9, 35 + i * 1.4, 84 + i * 9, 1.8) + cut(62 - i * 2.4, 72 + i * 9, 65 - i * 1.4, 84 + i * 9, 1.8) for i in range(4)))
         + K("M50,104V132", w=1.6) + f'<g transform="translate(0,1)">{K(whisk)}</g></g>')

    # The winged skull from New England gravestones of the 1690s.
    wings = ""
    for s in (-1, 1):
        for row, (n, reach, thick) in enumerate(((7, 74, 9.5), (6, 52, 8), (4, 32, 7))):
            for i in range(n):
                a = math.radians(-24 + i * (13.5 + row * 3))
                x0, y0 = 120 + s * 20, 54 + i * 1.6
                k = reach * (1 - .055 * i)
                wings += W(cut(x0, y0, x0 + s * math.cos(a) * k, y0 + math.sin(a) * k, thick, s * -2.5))
                wings += K(cut(x0 + s * 8, y0 + 1, x0 + s * math.cos(a) * k * .84, y0 + math.sin(a) * k * .84, 1.4, s * -1.4))
    skull = (W("M120,14C96,14 85,32 87,50C88,62 95,66 98,72L100,90C108,96 132,96 140,90L142,72C145,66 152,62 153,50C155,32 144,14 120,14Z")
             + K("M97,50C97,40 113,40 114,51C114,62 100,64 97,50ZM143,50C143,40 127,40 126,51C126,62 140,64 143,50Z") + K("M120,58L114.5,69Q120,66 125.5,69Z")
             + K("M101,76H139M108,71V90M114,71V92M120,71V93M126,71V92M132,71V90", w=1.7) + K(cut(98, 28, 108, 20, 1.6, -1) + cut(96, 36, 104, 26, 1.4, -1) + cut(142, 28, 132, 20, 1.6, 1)))
    icon("skull", f"{wings}{K('M120,10C92,10 81,32 83,51C84,64 91,68 94,74L96,93C106,100 134,100 144,93L146,74C149,68 156,64 157,51C159,32 148,10 120,10Z')}{skull}", "18 0 204 120")

    # The Constable's gavel.
    head = "M30,24H78V58H30Z"
    grain = "".join(cut(44, y, 64, y + 1, 1.5) for y in (33, 39, 45, 51))
    icon("gavel", f'<g transform="rotate(-32 60 50)">{W("M50,56H58L60,116Q54,121 48,116Z")}{K("M53.5,66V110", w=1.4)}{W(head)}{W("M22,20H33V62H22ZM75,20H86V62H75Z")}{K("M36.5,22V60M71.5,22V60", w=2)}{K(grain)}</g>'
         + W("M12,104H56Q60,104 60,108V114H8V108Q8,104 12,104Z") + K("M14,109H54", w=1.4))

    # Eyes closed, eyes open.
    lashes = "".join(cut(60 + 46 * math.cos(a), 46 + 24 * math.sin(a), 60 + 63 * math.cos(a), 46 + 44 * math.sin(a), 4.6, 0) for a in [math.radians(d) for d in range(18, 163, 18)])
    folds = cut(16, 40, 104, 40, 3.2, 10) + cut(22, 26, 98, 26, 2.4, -7)
    icon("eye_closed", W("M10,42C28,74 92,74 110,42C92,64 28,64 10,42Z") + W(lashes) + W(folds))
    rays = "".join(cut(60 + 9 * math.cos(a), 60 + 9 * math.sin(a), 60 + 18 * math.cos(a), 60 + 18 * math.sin(a), 1.9) for a in [math.tau * i / 18 for i in range(18)])
    over = "".join(cut(60 + 50 * math.cos(a), 60 + 34 * math.sin(a), 60 + 62 * math.cos(a), 60 + 52 * math.sin(a), 4) for a in [math.radians(d) for d in range(-156, -20, 19)])
    icon("eye_open", W("M6,60C28,24 92,24 114,60C92,94 28,94 6,60Z") + K("M15,60C34,32 86,32 105,60C86,86 34,86 15,60Z") + W(ring(60, 58, 23)) + K(rays) + K(ring(60, 58, 8.5)) + W(ring(60, 58, 7)) + K(ring(63.5, 54.5, 2.4)) + W(over) + W(cut(22, 76, 98, 76, 2, 9)))

    # An almanac sun and moon.
    beams = ""
    for i in range(16):
        a = math.tau * i / 16
        c, s_ = math.cos(a), math.sin(a)
        if i % 2:
            beams += W(f"M{60 + 31 * c:.1f},{60 + 31 * s_:.1f}q{7 * c - 5 * s_:.1f},{7 * s_ + 5 * c:.1f} {12 * c:.1f},{12 * s_:.1f}t{12 * c:.1f},{12 * s_:.1f}", w=3.4)
        else:
            beams += W(pts_path([(60 + 30 * math.cos(a - .15), 60 + 30 * math.sin(a - .15)), (60 + 57 * c, 60 + 57 * s_), (60 + 30 * math.cos(a + .15), 60 + 30 * math.sin(a + .15))]))
    face = K(cut(46, 52, 56, 52, 2.6, -1.6) + cut(64, 52, 74, 52, 2.6, -1.6) + cut(45, 46, 57, 45, 2, -1.8) + cut(63, 45, 75, 46, 2, -1.8) + cut(51, 71, 69, 71, 2.6, 2)) + K("M61,50L57,64H62", w=1.7) + K(ring(51, 53.6, 1.7) + ring(69, 53.6, 1.7))
    icon("sun", beams + W(ring(60, 60, 26)) + K(ring(60, 60, 28.6)) + W(ring(60, 60, 26)) + face + K(cut(41, 62, 46, 72, 1.4, 1) + cut(44, 61, 48, 69, 1.2, 1) + cut(79, 62, 74, 72, 1.4, -1) + cut(76, 61, 72, 69, 1.2, -1)))
    stars = "".join(W("M{0},{1}l2,{2}l{2},2l-{2},2l-2,{2}l-2,-{2}l-{2},-2l{2},-2Z".format(x, y, n).replace("--", "")) for x, y, n in ())
    icon("moon", W("M72,8C40,8 18,31 18,60C18,89 40,112 72,112C80,112 87,110 92,107C73,103 61,90 57,76L64,73L58,67L66,62L55,55C56,35 70,18 92,13C86,10 79,8 72,8Z")
         + K(cut(38, 48, 50, 47, 2.6, -1.5) + cut(37, 41, 50, 40, 1.8, -1.8) + cut(44, 82, 56, 77, 2.4, 1)) + K(ring(46, 49.6, 1.8))
         + K("".join(cut(24 + abs(i - 5) * 1.4, 34 + i * 5.6, 31 + abs(i - 5) * 1.6, 35 + i * 5.6, 1.6) for i in range(11))) + stars
         + W("M94,34l3,8l8,3l-8,3l-3,8l-3,-8l-8,-3l8,-3ZM82,72l2,5.4l5.4,2l-5.4,2l-2,5.4l-2,-5.4l-5.4,-2l5.4,-2Z"))

    # The town crier's bell, for calling the other phones.
    ringing = "".join(cut(60 + s * x, 40 + abs(x - 44) * .1, 60 + s * (x + 4), 74, 3.4, s * -2.2) for s in (-1, 1) for x in (44, 53))
    icon("bell", W("M56,6H64L66,30H54Z") + W("M46,32C46,26 74,26 74,32C76,56 80,72 92,84V92H28V84C40,72 44,56 46,32Z") + K("M33,85H87", w=2) + K(cut(52, 40, 46, 76, 2.4, 1.4) + cut(59, 40, 55, 76, 1.8, .8)) + W("M52,95H68C68,106 52,106 52,95Z") + W(ringing) + K("M57,12H63", w=1.6))

    # Small tools: a quill for names, a book for rules.
    barbs = "".join(cut(44 + i * 7, 78 - i * 9, 58 + i * 7.6, 71 - i * 8.4, 1.5) for i in range(7))
    icon("quill", W("M24,106L34,84C32,52 62,18 106,8C108,48 84,86 46,92L30,108Z") + K("M30,102C48,70 70,42 98,18", w=2) + K(barbs) + W("M12,112H70", w=3))
    icon("book", W("M8,24C24,16 46,18 58,28V104C46,94 24,92 8,100ZM112,24C96,16 74,18 62,28V104C74,94 96,92 112,100Z")
         + K("".join(cut(16, y, 50, y + 5, 2, -1) + cut(70, y + 5, 104, y, 2, -1) for y in range(34, 88, 9))))

    # A printer's ornament.
    leaf = "".join(W(f"M120,20C{120 + s * 14},{20 + v * 15} {120 + s * 34},{20 + v * 13} {120 + s * 44},20C{120 + s * 30},{20 + v * 5} {120 + s * 16},{20 + v * 4} 120,20Z") for s in (-1, 1) for v in (-1, 1))
    curl = "".join(W(f"M{120 + s * 40},20C{120 + s * 56},8 {120 + s * 70},10 {120 + s * 68},20C{120 + s * 66},28 {120 + s * 57},25 {120 + s * 60},19", w=2.6) + W(cut(120 + s * 66, 20, 120 + s * 118, 20, 2.6)) for s in (-1, 1))
    icon("ornament", leaf + curl + K("M120,12L126,20L120,28L114,20Z") + W("M120,14.6L124,20L120,25.4L116,20Z"), "0 0 240 40", 1.0)


def app_icon():
    cx, cy, r = 256, 236, 150
    s = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512"><defs>{rough("r", 7, .02)}</defs><rect width="512" height="512" fill="{INK}"/>
<g filter="url(#r)"><g fill="{BONE}">{sky(cx, cy, r + 24, 400, 21)}</g><circle cx="{cx}" cy="{cy}" r="{r}" fill="{BONE}"/>
<path d="M-20,420L256,372L532,420V540H-20Z" fill="{INK}"/><path d="{cut(-20, 422, 262, 372, 13)}{cut(250, 372, 532, 422, 13)}" fill="{BONE}"/>
<g transform="translate(163,126) scale(1.86)" fill="{INK}"><path d="{CAT_BODY}"/><path d="{CAT_TAIL}" fill="none" stroke="{INK}" stroke-width="9" stroke-linecap="round"/></g></g></svg>'''
    (OUT / "app_icon.svg").write_text(s)


def pts_path(p):
    return "M" + "L".join(f"{x:.1f},{y:.1f}" for x, y in p) + "Z"


OUT.mkdir(parents=True, exist_ok=True)
cover()
app_icon()
icons()
