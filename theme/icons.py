#!/usr/bin/env python3
"""Makes the icon theme: our own app, file and line icons, and KDE's for the rest. icons.py BREEZE_ICONS OUTPUT_DIR
The folders follow the accent colour, and folders for documents, music and so on keep KDE's emblem."""
import glob, os, re, sys

import apps, symbols

breeze, out = sys.argv[1:]
SHEET = "M 4 6 L 4 11 L 4 20 L 3 20"            # how the outline of every folder starts
SHADES = (SHEET[:18], "M 28 6 L 31 11", "M 26 16 L 20 19")
BACK = "M9 9h14.6c1.7 0 3.2.7 4.3 1.9L31.5 15H55a6 6 0 0 1 6 6v12H3V15a6 6 0 0 1 6-6z"
FRONT = "M9 20h46a6 6 0 0 1 6 6v24a6 6 0 0 1-6 6H9a6 6 0 0 1-6-6V26a6 6 0 0 1 6-6z"
SHINE = ('<linearGradient id="shine" x1="0" y1="20" x2="0" y2="56" gradientUnits="userSpaceOnUse">'
         '<stop offset="0" stop-color="#fff" stop-opacity=".3"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient>')

os.makedirs(f"{out}/places/64")
made = 0
for path in sorted(glob.glob(f"{breeze}/places/64/*.svg")):
    name = os.path.basename(path)
    if os.path.islink(path):
        os.symlink(os.readlink(path), f"{out}/places/64/{name}")
        continue
    svg = open(path, encoding="utf-8").read()
    pieces = re.findall(r"<path\b.*?/>", svg, re.S)
    sheet = next((p for p in pieces if SHEET in p), None)
    if not sheet:
        continue                                # not a folder: KDE's own is used
    paint = 'class="ColorScheme-Accent" fill="currentColor"' if "ColorScheme-Accent" in sheet else f'fill="{re.search("fill:(#[0-9a-f]+)", sheet)[1]}"'
    folder = (f'<path d="{BACK}" {paint}/><path d="{BACK}" fill="#000" fill-opacity=".28"/>'
              f'<path d="{FRONT}" {paint}/><path d="{FRONT}" fill="url(#shine)"/>')
    for piece in pieces:
        if piece is sheet:
            svg = svg.replace(piece, folder, 1)
        elif any(f'd="{shade}' in piece for shade in SHADES):
            svg = svg.replace(piece, "", 1)
        else:                                   # the emblem: white, by day as well
            svg = svg.replace(piece, piece.replace('class="ColorScheme-Text"', "").replace("currentColor", "#fff").replace("fill-opacity:0.6", "fill-opacity:0.75"), 1)
    with open(f"{out}/places/64/{name}", "w", encoding="utf-8") as f:
        f.write(svg.replace("</defs>", SHINE + "</defs>", 1))
    made += 1
assert made > 60, f"only {made} folders were recognised: has KDE redrawn them?"
# KDE draws the desktop as an empty frame: a folder like the others, with a screen on it
folder = open(f"{out}/places/64/folder.svg", encoding="utf-8").read()
screen = ('<path d="M24 31.5H40A2 2 0 0 1 42 33.5V42.5A2 2 0 0 1 40 44.5H24A2 2 0 0 1 22 42.5V33.5A2 2 0 0 1 24 31.5ZM28 48H36" '
          'fill="none" stroke="#fff" stroke-opacity=".75" stroke-width="1.3" stroke-linecap="round"/>')
for name in "user-desktop", "folder-desktop", "desktop":
    if os.path.lexists(f"{out}/places/64/{name}.svg"):
        os.remove(f"{out}/places/64/{name}.svg")
    with open(f"{out}/places/64/{name}.svg", "w", encoding="utf-8") as f:
        f.write(folder.replace("</svg>", screen + "</svg>"))
for name in "folder-open", "inode-directory":   # the second is what file windows ask for
    if not os.path.exists(f"{out}/places/64/{name}.svg"):
        os.symlink("folder.svg", f"{out}/places/64/{name}.svg")
for name in os.listdir(f"{out}/places/64"):     # links whose target KDE draws differently
    if not os.path.exists(f"{out}/places/64/{name}"):
        os.remove(f"{out}/places/64/{name}")


def put(folder, name, drawing):
    with open(f"{out}/{folder}/{name}.svg", "w", encoding="utf-8") as f:
        f.write(drawing)


for folder in "apps/64", "mimetypes/64", "actions/24", "status/22":
    os.makedirs(f"{out}/{folder}")
for name, drawing in apps.APPS.items():
    put("apps/64", name, drawing)
for name, target in apps.ALSO.items():
    os.symlink(f"{target}.svg", f"{out}/apps/64/{name}.svg")
for name, drawing in symbols.SYMBOLS.items():
    put("actions/24", f"orelune-{name}-symbolic", symbols.svg(drawing))
# KDE's own bell in the bar, when it stays quiet
put("actions/24", "notifications-disabled", symbols.svg(symbols.SYMBOLS["bell-off"]))
# What turns while something loads
put("status/22", "process-working-symbolic", symbols.svg(symbols.line("M12 3.6A8.4 8.4 0 1 1 12 20.4A8.4 8.4 0 1 1 12 3.6", symbols.FAINT) + symbols.line("M12 3.6A8.4 8.4 0 0 1 20.4 12")))
for name, drawing in apps.FILES.items():
    put("mimetypes/64", f"orelune-{name}", drawing)
known = 0
for name in {os.path.basename(path) for path in glob.glob(f"{breeze}/mimetypes/64/*.svg")}:
    kind = next((kind for pattern, kind in apps.KINDS if re.search(pattern, name[:-4])), None)
    if kind:                                    # KDE's own page stays for the types we have no drawing for
        os.symlink(f"orelune-{kind}.svg", f"{out}/mimetypes/64/{name}")
        known += 1
assert known > 100, f"only {known} file types were recognised: has KDE renamed them?"
for name, full in ("user-trash", False), ("user-trash-full", True):
    if os.path.lexists(f"{out}/places/64/{name}.svg"):
        os.remove(f"{out}/places/64/{name}.svg")
    put("places/64", name, apps.trash(full))

# Small sizes are line drawings: KDE's own, or the big ones would be shrunk for them
small = [d for d in ("16", "16@2x", "16@3x", "22", "22@2x", "22@3x", "24", "24@2x", "24@3x") if os.path.isdir(f"{breeze}/places/{d}")]
for d in small:
    os.symlink(f"../../breeze/places/{d}", f"{out}/places/{d}")
index = ["[Icon Theme]", "Name=Orelune", "Comment=The icons of OreluneOS", "Inherits=breeze,hicolor", "Example=folder", "FollowsColorScheme=true",
         "Directories=" + ",".join(f"places/{d}" for d in small + ["64"]) + ",apps/64,mimetypes/64,actions/24,status/22"]
for d in small:
    size, scale = (d.replace("x", "") + "@1").split("@")[:2]
    index += ["", f"[places/{d}]", f"Size={size}", f"Scale={scale}", "Context=Places", "Type=Fixed"]
for folder, size, least, context in (("places/64", 64, 32, "Places"), ("apps/64", 64, 8, "Applications"), ("mimetypes/64", 64, 32, "MimeTypes"), ("actions/24", 24, 8, "Actions"), ("status/22", 22, 8, "Status")):
    index += ["", f"[{folder}]", f"Size={size}", f"MinSize={least}", "MaxSize=512", f"Context={context}", "Type=Scalable"]
with open(f"{out}/index.theme", "w") as f:
    f.write("\n".join(index) + "\n")
