#!/usr/bin/env python3
"""Draws the taskbar, menus and highlights as a Plasma style: plasma-style.py OUTPUT_DIR
Plasma cuts each picture into corners, edges and a centre by their ids, and colours it from the user's colour scheme and accent.
What is not drawn here falls back to KDE's own style."""
import os, sys

out = sys.argv[1]
CSS = """<style type="text/css" id="current-color-scheme">
.ColorScheme-Text{color:#f0f1f5}.ColorScheme-Background{color:#1e1f24}.ColorScheme-Highlight{color:#2e6be6}
.ColorScheme-NegativeText{color:#e5484d}.ColorScheme-PositiveText{color:#46a758}</style>"""


class Picture:
    def __init__(self):
        self.parts, self.y = [CSS], 0

    def add(self, i, body):
        self.parts.append(f'<g id="{i}">{body}</g>' if i else body)

    def hints(self, prefix='', **sizes):
        """Invisible boxes whose size Plasma reads as margins"""
        for name, n in sizes.items():
            self.parts.append(f'<rect id="{prefix}hint-{name.replace("_", "-")}" x="{300 + n}" y="{self.y}" width="{n}" height="{n}" fill="#0f0"/>')
            self.y += n + 2

    def frame(self, prefix, r, fill, opacity, line='Text', line_opacity=0.0, solid_mask=False, mark=None, gap=(0, 0)):
        """Nine pieces of a rounded box, with a hairline inside its edge. mark = (class, width, opacity): a pill at the bottom.
        gap = (sides, top and bottom): empty space around the box, for a box without a hairline"""
        m, y0, (gx, gy) = 24, self.y, gap
        self.y += 2 * (r + gy) + m + 8
        style = f'class="ColorScheme-{fill}" fill="currentColor" fill-opacity="{opacity}"' if not solid_mask else 'fill="#000"'
        hair = f'class="ColorScheme-{line}" fill="currentColor" fill-opacity="{line_opacity}"'
        clear = 'fill="#000" fill-opacity="0"'
        for v, name_v in enumerate(('top', '', 'bottom')):
            for h, name_h in enumerate(('left', '', 'right')):
                w_, h_ = (r + gx, m, r + gx)[h], (r + gy, m, r + gy)[v]
                x, y = (0, r + gx + 2, r + gx + m + 4)[h], y0 + (0, r + gy + 2, r + gy + m + 4)[v]
                b = f'<rect x="{x}" y="{y}" width="{w_}" height="{h_}" {clear}/>'
                end = y + h_
                x, w_ = x + (gx if h == 0 else 0), w_ - (gx if h != 1 else 0)
                y, h_ = y + (gy if v == 0 else 0), h_ - (gy if v != 1 else 0)
                if v != 1 and h != 1:       # corner: a quarter disc around the inner corner
                    cx, cy = x + (r if h == 0 else 0), y + (r if v == 0 else 0)
                    ex, ey = x + (0 if h == 0 else r), y + (0 if v == 0 else r)
                    sweep = 1 if (h == 0) == (v == 0) else 0
                    b += f'<path d="M{ex} {cy}A{r} {r} 0 0 {sweep} {cx} {ey}L{cx} {cy}Z" {style}/>'
                    if line_opacity:
                        ix, iy = ex + (1 if h == 0 else -1), ey + (1 if v == 0 else -1)
                        b += f'<path d="M{ex} {cy}A{r} {r} 0 0 {sweep} {cx} {ey}L{cx} {iy}A{r-1} {r-1} 0 0 {1-sweep} {ix} {cy}Z" {hair}/>'
                else:
                    b += f'<rect x="{x}" y="{y}" width="{w_}" height="{h_}" {style}/>'
                    if line_opacity and not (v == 1 and h == 1):
                        lx, ly, lw, lh = ((x, y if v == 0 else y + h_ - 1, w_, 1) if h == 1 else (x if h == 0 else x + w_ - 1, y, 1, h_))
                        b += f'<rect x="{lx}" y="{ly}" width="{lw}" height="{lh}" {hair}/>'
                if mark and v == 2 and h == 1:
                    b += f'<rect x="{x + (w_ - mark[1]) / 2}" y="{end - 4}" width="{mark[1]}" height="4" rx="2" class="ColorScheme-{mark[0]}" fill="currentColor" fill-opacity="{mark[2]}"/>'
                self.add(f'{prefix}{name_v}{name_h}' if v != 1 or h != 1 else f'{prefix}center', b)

    def shadow(self, r, s, strength):
        """A soft shadow of width s that leaves the inside clear, so see-through menus stay clean"""
        fall = [(i / 8, strength * (1 - i / 8) ** 2.2) for i in range(9)]
        n = r + s
        rim = r / n
        stops = f'<stop offset="{rim:.4f}" stop-opacity="0"/>' + ''.join(f'<stop offset="{rim + (1 - rim) * t:.4f}" stop-opacity="{a:.4f}"/>' for t, a in fall)
        flat = ''.join(f'<stop offset="{t:.4f}" stop-opacity="{a:.4f}"/>' for t, a in fall)
        y0 = self.y
        self.y += 2 * n + 40
        a, b = n + 2, n + 24                 # second and third column
        box = {'topleft': (0, 0), 'topright': (b, 0), 'bottomleft': (0, b), 'bottomright': (b, b)}
        for name, (x, y) in box.items():
            cx, cy = x + (n if 'left' in name else 0), y0 + y + (n if 'top' in name else 0)
            self.add('', f'<radialGradient id="g-{name}" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" r="{n}">{stops}</radialGradient>')
            self.add(f'shadow-{name}', f'<rect x="{x}" y="{y0 + y}" width="{n}" height="{n}" fill="url(#g-{name})"/>')
        for name, (x, y, w, h, x1, y1, x2, y2) in {
                'top': (a, n - s, 20, s, 0, n, 0, n - s), 'bottom': (a, b, 20, s, 0, b, 0, b + s),
                'left': (n - s, a, s, 20, n, 0, n - s, 0), 'right': (b, a, s, 20, b, 0, b + s, 0)}.items():
            self.add('', f'<linearGradient id="g-{name}" gradientUnits="userSpaceOnUse" x1="{x1}" y1="{y0 + y1}" x2="{x2}" y2="{y0 + y2}">{flat}</linearGradient>')
            self.add(f'shadow-{name}', f'<rect x="{x}" y="{y0 + y}" width="{w}" height="{h}" fill="url(#g-{name})"/>')
        self.add('shadow-center', f'<rect x="{a}" y="{y0 + a}" width="20" height="20" fill="#000" fill-opacity="0"/>')
        self.hints('shadow-', top_margin=s, bottom_margin=s, left_margin=s, right_margin=s)

    def save(self, name):
        path = os.path.join(out, name + '.svg')
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w') as f:
            f.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="600" height="{self.y + 10}" viewBox="0 0 600 {self.y + 10}">' + ''.join(self.parts) + '</svg>')


def surface(name, r, opacity, margin, shadow=(26, .20), thick=0):
    p = Picture()
    p.frame('', r, 'Background', opacity, line_opacity=.10)
    p.frame('mask-', r, '', 1, solid_mask=True)
    p.shadow(r, *shadow)
    p.hints(top_margin=margin, bottom_margin=margin, left_margin=margin, right_margin=margin, stretch_borders=4)
    if thick:
        p.hints('thick-', top_margin=thick, bottom_margin=thick, left_margin=thick, right_margin=thick)
        p.add('thick-center', '<rect x="400" y="0" width="4" height="4" fill="#000" fill-opacity="0"/>')
    p.save(name)


# Glass (patches/kwin-glass.patch, which keeps text readable by itself), and nearly solid where there is none
for folder, panel, menu in (('', .95, .97), ('translucent/', .22, .34), ('solid/', .97, 1), ('opaque/', 1, 1)):
    # The bar can't be thinner than two of its corners
    surface(folder + 'widgets/panel-background', 16, panel, 3, thick=8)
    surface(folder + 'dialogs/background', 20, menu, 6)
    surface(folder + 'widgets/tooltip', 9, menu, 6, shadow=(14, .16))

p = Picture()
p.frame('normal-', 10, 'Text', 0)
p.frame('hover-', 10, 'Text', .07)
p.frame('selected-', 10, 'Highlight', .30)
p.frame('selected+hover-', 10, 'Highlight', .40)
p.hints(stretch_borders=4)
p.save('widgets/viewitem')

# Air between the box behind an app and the edges of the dock (sides, top and bottom); the pill sits in it
TASK_GAP = 14, 12
p = Picture()
for side in ('', 'north-', 'west-', 'east-'):
    look = dict(gap=(TASK_GAP[1], TASK_GAP[0]) if side in ('west-', 'east-') else TASK_GAP)
    p.frame(side + 'normal-', 14, 'Text', 0, mark=('Text', 4, .7), **look)
    p.frame(side + 'minimized-', 14, 'Text', 0, mark=('Text', 4, .35), **look)
    p.frame(side + 'hover-', 14, 'Text', .10, mark=('Text', 4, .7), **look)
    p.frame(side + 'focus-', 14, 'Text', .10, mark=('Highlight', 14, 1), **look)
    p.frame(side + 'attention-', 14, 'NegativeText', .30, mark=('NegativeText', 14, 1), **look)
    p.frame(side + 'progress-', 14, 'PositiveText', .30, **look)
p.hints('normal-', top_margin=TASK_GAP[1], bottom_margin=TASK_GAP[1], left_margin=1, right_margin=1)
p.hints(stretch_borders=4)
for i, d in enumerate(('M0 6 4 0 8 6Z', 'M0 0 4 6 8 0Z', 'M6 0 0 4 6 8Z', 'M0 0 6 4 0 8Z')):
    p.add('group-expander-' + ('top', 'bottom', 'left', 'right')[i], f'<path transform="translate({420 + i * 12} 0)" d="{d}" class="ColorScheme-Text" fill="currentColor" fill-opacity=".6"/>')
p.save('widgets/tasks')

# The button whose pop-up is open, and the chosen tab in pop-ups
p = Picture()
for side in ('north-', 'south-', 'east-', 'west-'):
    p.frame(side + 'active-tab-', 8, 'Text', .13)
p.hints(**{side + '_margin': 4 for side in ('top', 'bottom', 'left', 'right')}, stretch_borders=4)
p.save('widgets/tabbar')

# Headings of tray pop-ups: no tint, because its square corners would stick out of our round ones
p = Picture()
p.frame('header-', 4, 'Text', 0)
p.frame('footer-', 4, 'Text', 0)
p.hints(top_margin=4, bottom_margin=4, left_margin=4, right_margin=4, stretch_borders=4)
p.save('widgets/plasmoidheading')

with open(os.path.join(out, 'metadata.json'), 'w') as f:
    f.write('{"KPlugin":{"Id":"orelune","Name":"Orelune","License":"GPL-2.0-or-later","Description":"Round, frosted panels and menus"},"X-Plasma-API":"5.0"}\n')
with open(os.path.join(out, 'plasmarc'), 'w') as f:
    f.write('[ContrastEffect]\nenabled=true\ncontrast=1.0\nsaturation=1.7\n\n[BlurBehindEffect]\nenabled=true\n\n[AdaptiveTransparency]\nenabled=true\n')
