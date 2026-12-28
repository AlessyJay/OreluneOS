#!/usr/bin/env python3
"""Writes the light and dark colour schemes: colors.py OUTPUT_DIR"""
import sys

ACCENT = "46,107,230"

SCHEMES = {
    "OreluneDark": dict(
        name="Orelune Dark", window="30,31,36", window2="37,38,44", view="23,24,28", view2="28,29,34", button="52,54,62",
        header="36,37,43", tooltip="40,42,48", text="240,241,245", quiet="164,167,178", link="128,174,255", visited="190,160,240",
        bad="255,128,128", warn="245,178,80", good="98,208,140", active="128,174,255", selection=ACCENT, selected="255,255,255", contrast="4"),
    "OreluneLight": dict(
        name="Orelune Light", window="246,247,250", window2="238,240,244", view="255,255,255", view2="248,249,252", button="255,255,255",
        header="250,251,253", tooltip="255,255,255", text="28,29,35", quiet="96,99,110", link="24,84,200", visited="112,70,170",
        bad="184,34,34", warn="138,76,0", good="14,110,60", active="24,84,200", selection=ACCENT, selected="255,255,255", contrast="4"),
}
NIGHT = SCHEMES["OreluneDark"]


def colours(group, back, back2, c, text=None, quiet=None):
    text, quiet = text or c["text"], quiet or c["quiet"]
    return f"""[{group}]
BackgroundAlternate={back2}
BackgroundNormal={back}
DecorationFocus={ACCENT}
DecorationHover={ACCENT}
ForegroundActive={c['active']}
ForegroundInactive={quiet}
ForegroundLink={c['link']}
ForegroundNegative={c['bad']}
ForegroundNeutral={c['warn']}
ForegroundNormal={text}
ForegroundPositive={c['good']}
ForegroundVisited={c['visited']}
"""


def scheme(key, c):
    return "\n".join([
        """[ColorEffects:Disabled]
Color=56,56,56
ColorAmount=0
ColorEffect=0
ContrastAmount=0.65
ContrastEffect=1
IntensityAmount=0.1
IntensityEffect=2

[ColorEffects:Inactive]
ChangeSelectionColor=true
Color=112,111,110
ColorAmount=0.025
ColorEffect=2
ContrastAmount=0.1
ContrastEffect=2
Enable=false
IntensityAmount=0
IntensityEffect=0
""",
        colours("Colors:Button", c["button"], c["window2"], c),
        # The sign-in and lock screens lie on dark pictures, so this group is dark in both
        colours("Colors:Complementary", "20,21,25", "28,29,34", NIGHT),
        colours("Colors:Header", c["header"], c["window"], c),
        colours("Colors:Header][Inactive", c["window"], c["header"], c),
        colours("Colors:Selection", c["selection"], c["selection"], c, c["selected"], c["selected"]),
        colours("Colors:Tooltip", c["tooltip"], c["window"], c),
        colours("Colors:View", c["view"], c["view2"], c),
        colours("Colors:Window", c["window"], c["window2"], c),
        f"""[General]
ColorScheme={key}
Name={c['name']}
shadeSortColumn=true

[KDE]
contrast={c['contrast']}

[WM]
activeBackground={c['header']}
activeBlend={c['text']}
activeForeground={c['text']}
inactiveBackground={c['window']}
inactiveBlend={c['quiet']}
inactiveForeground={c['quiet']}
"""])


def contrast(a, b):
    def light(colour):
        parts = [int(v) / 255 for v in colour.split(",")]
        parts = [v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in parts]
        return .2126 * parts[0] + .7152 * parts[1] + .0722 * parts[2]
    high, low = sorted((light(a), light(b)), reverse=True)
    return (high + .05) / (low + .05)


if __name__ == "__main__":
    for key, c in SCHEMES.items():
        for ink in "text", "quiet", "link", "visited", "bad", "warn", "good", "active":
            for paper in "window", "window2", "view", "view2", "button", "header", "tooltip":
                assert contrast(c[ink], c[paper]) >= 4.5, f"{key}: {ink} is hard to read on {paper}, {contrast(c[ink], c[paper]):.1f}"
        assert contrast(c["selected"], c["selection"]) >= 4.5
        with open(f"{sys.argv[1]}/{key}.colors", "w", newline="\n") as out:
            out.write(scheme(key, c))
