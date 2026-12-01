#!/usr/bin/env python3
"""Draws docs/banner.svg, the README's OMASPELL banner.

    python3 docs/banner.py

Block letters, with every block and double line drawn as a shape rather than
text, so the banner looks the same whatever fonts the reader has. The art and
the initials of the tagline are in the link orange of the Forgejo theme, for
light and dark mode.
"""
from pathlib import Path
from xml.sax.saxutils import escape

WORD = "OMASPELL"
TAGLINE = ["Oscar", "Mike", "Alfa", "Sierra", "Papa", "Echo", "Lima", "Lima"]
ORANGE_LIGHT, ORANGE_DARK = "#c2410c", "#fb923c"
GRAY_LIGHT, GRAY_DARK = "#6b7280", "#9ca3af"

LETTERS = {
    "O": [" ██████╗ ", "██╔═══██╗", "██║   ██║", "██║   ██║", "╚██████╔╝", " ╚═════╝ "],
    "M": ["███╗   ███╗", "████╗ ████║", "██╔████╔██║", "██║╚██╔╝██║", "██║ ╚═╝ ██║", "╚═╝     ╚═╝"],
    "A": [" █████╗ ", "██╔══██╗", "███████║", "██╔══██║", "██║  ██║", "╚═╝  ╚═╝"],
    "S": ["███████╗", "██╔════╝", "███████╗", "╚════██║", "███████║", "╚══════╝"],
    "P": ["██████╗ ", "██╔══██╗", "██████╔╝", "██╔═══╝ ", "██║     ", "╚═╝     "],
    "E": ["███████╗", "██╔════╝", "█████╗  ", "██╔══╝  ", "███████╗", "╚══════╝"],
    "L": ["██╗     ", "██║     ", "██║     ", "██║     ", "███████╗", "╚══════╝"],
}

CW, CH = 12, 24  # one character cell
D, SW = 3.5, 1.6  # half the gap of a double line, and its stroke width
PAD = 8


def art_rows():
    for letter, rows in LETTERS.items():
        assert len({len(r) for r in rows}) == 1, letter
    return ["".join(LETTERS[c][i] for c in WORD).rstrip() for i in range(6)]


def shapes(art):
    """Rectangles for the blocks, path segments for the double lines."""
    rects, paths = [], []
    for r, row in enumerate(art):
        y0 = PAD + r * CH
        c = 0
        while c < len(row):
            if row[c] == "█":  # a run of blocks as one rectangle, so no seams
                start = c
                while c < len(row) and row[c] == "█":
                    c += 1
                rects.append(f'<rect x="{PAD + start * CW}" y="{y0}" width="{(c - start) * CW}" height="{CH}"/>')
                continue
            x0 = PAD + c * CW
            cx, cy = x0 + CW / 2, y0 + CH / 2
            ch = row[c]
            if ch == "═":
                for s in (-D, D):
                    paths.append(f"M{x0} {cy + s}H{x0 + CW}")
            elif ch == "║":
                for s in (-D, D):
                    paths.append(f"M{cx + s} {y0}V{y0 + CH}")
            elif ch in "╔╗╚╝":
                h = -1 if ch in "╗╝" else 1  # the side its horizontal arm goes to
                v = 1 if ch in "╔╗" else -1  # the way its vertical arm goes
                hx = x0 if h < 0 else x0 + CW
                vy = y0 + CH if v > 0 else y0
                for s in (-1, 1):  # outer line, then inner
                    paths.append(f"M{hx} {cy - s * v * D}H{cx - s * h * D}V{vy}")
            elif ch != " ":
                raise SystemExit(f"no shape for {ch!r}")
            c += 1
    return rects, paths


def svg():
    art = art_rows()
    rects, paths = shapes(art)
    width = max(len(r) for r in art) * CW + 2 * PAD
    tag_y = PAD + len(art) * CH + 34
    height = tag_y + 14
    # Each word's first letter in orange, spelling the name.
    tagline = escape(" · ").join(f'<tspan class="o">{escape(w[0])}</tspan>{escape(w[1:])}' for w in TAGLINE)
    label = "Omaspell: " + ", ".join(TAGLINE)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}" role="img" aria-label="{escape(label)}">
<style>
.o {{ fill: {ORANGE_LIGHT}; }}
.l {{ stroke: {ORANGE_LIGHT}; }}
.t {{ fill: {GRAY_LIGHT}; }}
@media (prefers-color-scheme: dark) {{
  .o {{ fill: {ORANGE_DARK}; }}
  .l {{ stroke: {ORANGE_DARK}; }}
  .t {{ fill: {GRAY_DARK}; }}
}}
</style>
<g class="o" shape-rendering="crispEdges">{"".join(rects)}</g>
<path class="l" fill="none" stroke-width="{SW}" d="{"".join(paths)}"/>
<text class="t" x="{width / 2}" y="{tag_y}" text-anchor="middle" font-family="ui-monospace, SFMono-Regular, Menlo, Consolas, monospace" font-size="15">{tagline}</text>
</svg>
'''


if __name__ == "__main__":
    out = Path(__file__).with_name("banner.svg")
    out.write_text(svg(), encoding="utf-8")
    print("wrote", out)
