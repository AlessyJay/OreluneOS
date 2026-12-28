"""The drawings of our own app, file and trash icons. icons.py puts them into the icon theme.
Every app is a tile of the same shape, lit from above, with one plain sign on it. The canvas is 64 by 64, the tile 4 to 60.
Only what Qt can draw: no clips, no filters."""
import symbols

TILE = "M4 23.5C4 9.6 9.6 4 23.5 4H40.5C54.4 4 60 9.6 60 23.5V40.5C60 54.4 54.4 60 40.5 60H23.5C9.6 60 4 54.4 4 40.5Z"


def ramp(i, stops, x2=0, y2=1):
    return (f'<linearGradient id="{i}" x1="0" y1="0" x2="{x2}" y2="{y2}">' + "".join(
        f'<stop offset="{o}" stop-color="{c}"' + (f' stop-opacity="{a}"' if a != 1 else "") + "/>" for o, c, a in stops) + "</linearGradient>")


def svg(defs, body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><defs>{defs}</defs>{body}</svg>\n'


def raised(sign, colour="#fff", depth=.2):
    """A sign with a soft shadow under it. Write its colour as currentColor"""
    return "".join(f'<g transform="translate(0 {y})" opacity="{depth * k:.3f}">{sign.replace("currentColor", "#000")}</g>' for y, k in ((2, .45), (1, .8))) \
        + sign.replace("currentColor", colour)


def app(top, bottom, art, defs="", edge=.5, foot=.16):
    return svg(
        ramp("t", ((0, top, 1), (1, bottom, 1))) + ramp("e", ((0, "#fff", edge), (.35, "#fff", edge * .25), (.7, "#000", 0), (1, "#000", foot))) + defs,
        "".join(f'<path d="{TILE}" transform="translate(0 {y})" fill="#000" fill-opacity="{a}"/>' for y, a in ((2.2, .07), (1.4, .09), (.7, .11)))
        + f'<path d="{TILE}" fill="url(#t)"/>{art}'
        f'<path d="{TILE}" transform="translate(32 32) scale(.982) translate(-32 -32)" fill="none" stroke="url(#e)" stroke-width="1"/>')


def line(d, w=4, more=""):
    return f'<path d="{d}" fill="none" stroke="currentColor" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {more}/>'


def shape(d, more=""):
    return f'<path d="{d}" fill="currentColor" {more}/>'


def box(x, y, w, h, r, more=""):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="currentColor" {more}/>'


def dot(x, y, r, more=""):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="currentColor" {more}/>'


CRESCENT = "M37.5 15.5A17.5 17.5 0 1 0 49 36.6 A14.6 14.6 0 0 1 37.5 15.5Z"
PAGE = "M22 14H36.5L46 23.5V46A4 4 0 0 1 42 50H22A4 4 0 0 1 18 46V18A4 4 0 0 1 22 14Z"
FOLD = "M36.5 14V20.5A3 3 0 0 0 39.5 23.5H46Z"


def office(top, bottom, sign, ink):
    return app(top, bottom, raised(shape(PAGE)) + shape(FOLD).replace("currentColor", ink).replace("/>", ' fill-opacity=".35"/>') + sign.replace("currentColor", ink))


def sliders():
    out = ""
    for y, x in ((21, 41), (32, 25), (43, 37)):
        out += line(f"M17 {y}H47", 3.6, 'stroke-opacity=".55"') + dot(x, y, 5.2)
    return raised(out)


APPS = {
    "org.kde.dolphin": app("#6fc8ff", "#1a6cf0",
        raised(shape("M14 20.5A4.5 4.5 0 0 1 18.5 16H26.2C27.6 16 28.9 16.6 29.8 17.6L32 20H45.5A4.5 4.5 0 0 1 50 24.5V34H14Z", 'fill-opacity=".72"'))
        + raised(box(12, 25.5, 40, 23, 5), "url(#f)"), ramp("f", ((0, "#ffffff", 1), (1, "#dcecff", 1)))),
    "systemsettings": app("#9aa1b0", "#474c5a", sliders()),
    "plasmadiscover": app("#46dcc3", "#0e86c9",
        raised(line("M25 24V21.5A7 7 0 0 1 39 21.5V24", 3.6) + shape("M18.8 23H45.2A2.6 2.6 0 0 1 47.8 25.4L49.4 44A5 5 0 0 1 44.4 49.5H19.6A5 5 0 0 1 14.6 44L16.2 25.4A2.6 2.6 0 0 1 18.8 23Z"))
        + '<path d="M34.6 29.4A7.6 7.6 0 1 0 39.8 39.2A6.5 6.5 0 0 1 34.6 29.4Z" fill="#0f93bd"/>'),
    "elisa": app("#ff7a93", "#d81e4c",
        raised(shape("M27.6 20.4L45.4 16.2A1.6 1.6 0 0 1 47.4 17.8V40.2A6.4 5.6 0 1 1 43.2 35V25L31.8 27.7V44.4A6.4 5.6 0 1 1 27.6 39.2Z"))),
    "haruna": app("#6d5bf2", "#2b1a86",
        dot(32, 32, 17.5).replace("currentColor", "#fff").replace("/>", ' fill-opacity=".16"/>')
        + raised(shape("M27.5 23.6C27.5 21.9 29.3 20.9 30.7 21.8L43.2 29.9C44.7 30.9 44.7 33.1 43.2 34.1L30.7 42.2C29.3 43.1 27.5 42.1 27.5 40.4Z"))),
    "gwenview": app("#8fc4ff", "#ffe2bd",
        dot(42, 23, 7.5).replace("currentColor", "#fffaf0")
        + shape("M4 38C14 30.5 23 30 32 34.5C41 39 51 38.5 60 32V40.5C60 54.4 54.4 60 40.5 60H23.5C9.6 60 4 54.4 4 40.5Z").replace("currentColor", "url(#a)")
        + shape("M4.6 46C15 47.5 24 45 33 42.5C43 39.8 52 41 59.7 44.5C58.8 55.5 52.8 60 40.5 60H23.5C11.2 60 5.4 55.6 4.6 46Z").replace("currentColor", "url(#b)"),
        ramp("a", ((0, "#5fa2f5", 1), (1, "#2c62c9", 1))) + ramp("b", ((0, "#3a6fd8", 1), (1, "#173a92", 1)))),
    "kate": app("#ffffff", "#e3e7ef",
        "".join(line(f"M16 {y}H{x}", 3).replace("currentColor", "#b4bccb") for y, x in ((20, 46), (28, 36), (36, 28), (44, 22)))
        + raised(f'<g transform="translate(41 34.5) rotate(45)">{box(-4, -19, 8, 27, 1.5)}</g>', "url(#p)", .18)
        + '<g transform="translate(41 34.5) rotate(45)"><path d="M-4 -14.5V-17A3 3 0 0 1 -1 -20H1A3 3 0 0 1 4 -17V-14.5Z" fill="#f0567a"/><rect x="-4" y="-14.8" width="8" height="2.6" fill="#c9cfda"/>'
          '<path d="M-4 8H4L0.9 16.2A1 1 0 0 1 -0.9 16.2Z" fill="#f6d9ae"/><path d="M-1.7 13.8H1.7L0.9 16.2A1 1 0 0 1 -0.9 16.2Z" fill="#2b2f3a"/></g>',
        ramp("p", ((0, "#ffc94a", 1), (1, "#f59a16", 1)), 1, 0), foot=.14),
    "accessories-calculator": app("#5b606d", "#23262e",
        box(14, 14, 36, 11, 3.5).replace("currentColor", "#cfe3d8")
        + "".join(raised(dot(x, y, 4), c, .25) for y, row in ((32.5, "wwwo"), (43.5, "wwwo")) for x, c in zip((18, 27.3, 36.6, 46), ("#f4f5f8" if k == "w" else "#ff9a2e" for k in row)))
        + '<path d="M38 19.5H46" stroke="#33463c" stroke-width="3" stroke-linecap="round"/>'),
    "okular": app("#ff7b62", "#cf2318", raised(shape(PAGE)) + shape(FOLD).replace("currentColor", "#e8b3ab")
        + "".join(line(f"M24 {y}H{x}", 2.8).replace("currentColor", c) for y, x, c in ((29, 40, "#e2574a"), (35.5, 40, "#d9dde4"), (42, 34, "#d9dde4")))),
    "utilities-terminal": app("#3a3f4c", "#0d0f14", raised(line("M18 23L27 32L18 41", 4.4), "#7ef0c0") + raised(line("M32 42H46", 4.4))),
    "spectacle": app("#5ee0d8", "#0b8f9c",
        raised(line("M16 25V20A4 4 0 0 1 20 16H25M39 16H44A4 4 0 0 1 48 20V25M48 39V44A4 4 0 0 1 44 48H39M25 48H20A4 4 0 0 1 16 44V39", 4) + dot(32, 32, 7.6))),
    "ark": app("#ffcb66", "#e08a12",
        raised(box(15, 17, 34, 30, 6)) + "".join(f'<rect x="{x}" y="{y}" width="4.4" height="3.4" rx="1" fill="#e59a26"/>' for i, y in enumerate((17, 21.2, 25.4, 29.6)) for x in ((27.6, 32)[i % 2],))
        + '<path d="M28 34H36L37 41A2.6 2.6 0 0 1 34.4 44H29.6A2.6 2.6 0 0 1 27 41Z" fill="#e08a12"/><rect x="30.4" y="37.6" width="3.2" height="4" rx="1.4" fill="#fff"/>'),
    "skanpage": app("#aab6c9", "#5b6880",
        raised(box(20, 13, 24, 26, 3)) + raised(box(12, 34, 40, 15, 4.5), "#eef2f8")
        + '<rect x="17" y="32.4" width="30" height="3.2" rx="1.6" fill="#2fd3f0"/><circle cx="45" cy="42" r="2" fill="#5b6880"/>'
        + "".join(line(f"M25 {y}H{x}", 2.4).replace("currentColor", "#c3cbd8") for y, x in ((19, 39), (25, 35)))),
    "partitionmanager": app("#7f93ad", "#33435c",
        raised(dot(32, 32, 17)) + '<path d="M32 32V15A17 17 0 0 1 46.7 40.5Z" fill="#35c3a5"/><path d="M32 32L46.7 40.5A17 17 0 0 1 23.5 46.7Z" fill="#ffb648"/><circle cx="32" cy="32" r="6" fill="#4a5c78"/>'),
    "utilities-system-monitor": app("#343a48", "#0f1218",
        "".join(f'<path d="M14 {y}H50" stroke="#fff" stroke-opacity=".10" stroke-width="1.6"/>' for y in (22, 32, 42))
        + raised(line("M13 35H20L25 21L33 45L39 29L42 35H51", 3.8), "#4be38f")),
    "hwinfo": app("#5fb4ff", "#2257d8", raised(dot(32, 20, 4) + line("M27.5 29.5H32.5V44M26.5 44.5H38", 4.6))),
    "kmenuedit": app("#a59bf5", "#5546c8", raised("".join(dot(18.5, y, 3.2) + line(f"M27 {y}H46", 4) for y in (21, 32, 43)))),
    "preferences-desktop-emoticons": app("#ffe27a", "#ffae22",
        '<ellipse cx="24.5" cy="27" rx="3.2" ry="4.6" fill="#5a3410"/><ellipse cx="39.5" cy="27" rx="3.2" ry="4.6" fill="#5a3410"/><path d="M19 36.5H45A13 12 0 0 1 19 36.5Z" fill="#5a3410"/><path d="M22.4 37.6H41.6L40.8 40.4H23.2Z" fill="#fff"/>'),
    "cpu": app("#6fdb8c", "#12884f",
        raised("".join(line(f"M{p} 14V50M14 {p}H50", 3) for p in (25, 32, 39)) + box(18.5, 18.5, 27, 27, 5)) + '<rect x="25" y="25" width="14" height="14" rx="3" fill="#1c9a5b"/>'),
    "system-software-install": app("#2c3f78", "#0a1230", raised(f'<g transform="translate(-1.5 .5)">{shape(CRESCENT)}</g>' + dot(43.5, 23.5, 2.4), "url(#m)"), ramp("m", ((0, "#ffe9b4", 1), (1, "#e2a849", 1)))),
    "orelune-apps": app("#fdfdff", "#d9deea",
        "".join(f'<rect x="{x}" y="{y}" width="9" height="9" rx="3" fill="{c}"/>' for (x, y), c in zip(
            ((x, y) for y in (15, 27.5, 40) for x in (15, 27.5, 40)),
            ("#4a9bff", "#36c9b4", "#58c86b", "#8a72f3", "#ff9d3b", "#ffc83d", "#e65a8f", "#ff6a5a", "#7d8798"))), foot=.14),
    "libreoffice-writer": office("#56b0ff", "#1457cf", "".join(line(f"M24 {y}H{x}", 2.8) for y, x in ((29, 40), (35.5, 40), (42, 33))), "#1b62d6"),
    "libreoffice-calc": office("#5ddb86", "#0f8a48", "".join(box(x, y, 6.6, 4.4, 1.2) for y in (28, 34, 40) for x in (24.4, 33)), "#12924d"),
    "libreoffice-impress": office("#ffae63", "#e2571b", '<path d="M31 28.5A8 8 0 1 0 39 36.5H31Z" fill="currentColor"/><path d="M33.6 26V33.9H41.5A8 8 0 0 0 33.6 26Z" fill="currentColor" fill-opacity=".55"/>', "#e2601f"),
    "libreoffice-draw": office("#ffdc62", "#e0a20c", dot(28.5, 40, 5) + box(31.5, 28, 9, 9, 1.6, 'fill-opacity=".6"'), "#d99a0b"),
    "libreoffice-math": office("#c9a5ff", "#7a3ddb", line("M24 36L27 36L30 43L34 28H41", 2.8), "#7f45dc"),
    "libreoffice-base": office("#e59bd7", "#a23590", '<ellipse cx="32" cy="30" rx="8" ry="3" fill="currentColor"/><path d="M24 33.4C26 36 38 36 40 33.4V41C38 44 26 44 24 41Z" fill="currentColor"/>', "#a83c97"),
    "libreoffice-startcenter": office("#b3bccb", "#5d6a80", "".join(line(f"M24 {y}H{x}", 2.8) for y, x in ((29, 36), (35.5, 40), (42, 38))), "#66748b"),
}
ALSO = {"dolphin": "org.kde.dolphin", "system-file-manager": "org.kde.dolphin", "preferences-system": "systemsettings", "discover": "plasmadiscover", "org.orelune.store": "plasmadiscover",
        "org.kde.kate": "kate", "accessories-text-editor": "kate", "kcalc": "accessories-calculator", "org.kde.konsole": "utilities-terminal", "graphics-viewer-document": "okular",
        "libreoffice-main": "libreoffice-startcenter", "jockey": "cpu", "kde-frameworks": "systemsettings", "kde": "systemsettings", "plasmashell": "systemsettings"}


# The pages of System Settings: a line symbol on a coloured tile. Colours group what belongs together
HUES = {"blue": ("#5aa9ff", "#2166e8"), "sky": ("#6fd0ff", "#2391e6"), "green": ("#6cdc86", "#1f9f4c"), "grey": ("#a3abba", "#59617a"), "indigo": ("#8f8cf8", "#4f46d8"),
        "orange": ("#ffb45c", "#ee6f1e"), "red": ("#ff8178", "#dc3a3a"), "pink": ("#ff8cb4", "#de3f7d"), "purple": ("#c391ff", "#8340dd"), "teal": ("#5fdccb", "#13938a"), "night": ("#5662a8", "#20264f")}
PAGES = {
    "blue": {"system-network": "wifi-3", "system-network-connection": "wired", "system-bluetooth": "bluetooth", "desktop-accessibility": "person", "desktop-default-applications": "star"},
    "sky": {"desktop-display": "monitor", "desktop-display-randr": "monitor", "desktop-wallpaper": "picture", "desktop-search": "search", "desktop-baloo": "search", "web-browser-shortcuts": "globe"},
    "green": {"system-power-management": "bolt", "system-session-services": "check"},
    "grey": {"desktop": "settings", "desktop-keyboard": "keyboard", "desktop-keyboard-shortcut": "keyboard", "desktop-mouse": "mouse", "desktop-touchpad": "touchpad", "desktop-touchscreen": "phone",
             "desktop-tablet": "dropper", "desktop-peripherals": "headphones", "desktop-thunderbolt": "bolt", "devices-printer": "printer", "system-disks": "disk", "system-network-proxy": "globe"},
    "indigo": {"desktop-user": "user", "system-users": "users", "desktop-gaming": "gamepad", "desktop-virtual": "windows", "desktop-activities": "windows", "system-tabbox": "windows"},
    "orange": {"desktop-locale": "globe", "system-time": "recent", "desktop-filetype-association": "folder", "desktop-feedback": "info"},
    "red": {"security": "shield", "security-firewall": "shield", "desktop-notification-bell": "bell"},
    "pink": {"desktop-sound": "volume-2", "desktop-multimedia": "volume-2", "desktop-effects": "sparkle", "desktop-animations": "sparkle", "system-splash": "sparkle"},
    "purple": {"desktop-theme-global": "palette", "desktop-color": "palette", "desktop-icons": "apps", "desktop-font": "letter", "desktop-font-installer": "letter", "desktop-cursors": "cursor"},
    "teal": {"system-windows": "window", "system-windows-actions": "window", "desktop-plasma-theme": "window", "desktop-theme-applications": "window", "desktop-theme-windowdecorations": "window"},
    "night": {"desktop-user-password": "lock", "system-login": "user"}}


def page(hue, sign):
    drawing = symbols.SYMBOLS[sign].replace('class="ColorScheme-Text"', "").replace('stroke-width="1.9"', 'stroke-width="2.2"')
    return app(*HUES[hue], raised(f'<g transform="translate(14.4 14.4) scale(1.467)">{drawing}</g>'))


APPS |= {f"preferences-{name}": page(hue, sign) for hue, pages in PAGES.items() for name, sign in pages.items()}
APPS |= {"applications-all": page("blue", "apps"), "krunner": page("sky", "search"), "plasma-search": page("sky", "search"), "smartphone": page("green", "phone")}


def sheet(sign, label="", ink="#8a94a6"):
    """A file: a white page with a folded corner"""
    text = f'<rect x="12" y="40.5" width="{len(label) * 6.1 + 7}" height="13" rx="4" fill="{ink}"/>' if label else ""
    return svg(ramp("t", ((0, "#ffffff", 1), (1, "#e9edf4", 1))),
        "".join(f'<path d="M20 4H38.5L52 17.5V54A6 6 0 0 1 46 60H20A6 6 0 0 1 14 54V10A6 6 0 0 1 20 4Z" transform="translate(0 {y})" fill="#000" fill-opacity="{a}"/>' for y, a in ((1.8, .07), (.9, .12)))
        + '<path d="M20 4H38.5L52 17.5V54A6 6 0 0 1 46 60H20A6 6 0 0 1 14 54V10A6 6 0 0 1 20 4Z" fill="url(#t)" stroke="#000" stroke-opacity=".10" stroke-width=".8"/>'
        '<path d="M38.5 4V13.5A4 4 0 0 0 42.5 17.5H52Z" fill="#c9d1de"/>' + sign.replace("currentColor", ink) + text)


def lines(*ends, top=26):
    return "".join(line(f"M21 {top + 6.5 * i}H{x}", 2.6) for i, x in enumerate(ends))


FILES = {
    "text": sheet(lines(44, 44, 38, 42, 32)),
    "document": sheet(lines(44, 44, 38, 42, 32), ink="#2f77e6"),
    "pdf": sheet(line("M20.6 45V33.6H24.4A3.5 3.5 0 0 1 24.4 40.6H20.6M30.6 33.6V45H32.4A5.7 5.7 0 0 0 32.4 33.6ZM41.6 45V33.6H46.6M41.6 39.3H45.6", 2.7), ink="#e0372b"),
    "spreadsheet": sheet("".join(box(x, y, 7.4, 5.4, 1.4) for y in (27, 34.4, 41.8) for x in (20.6, 29.6, 38.6)).replace("/>", ' fill-opacity=".85"/>'), ink="#1a9c55"),
    "presentation": sheet('<path d="M32 27.5A10.5 10.5 0 1 0 42.5 38H32Z" fill="currentColor"/><path d="M34.8 24.6V35.2H45.4A10.6 10.6 0 0 0 34.8 24.6Z" fill="currentColor" fill-opacity=".5"/>', ink="#e8671f"),
    "image": sheet('<rect x="20" y="25" width="26" height="22" rx="4" fill="#a9d2ff"/><circle cx="38.5" cy="31.5" r="3.4" fill="#fff6de"/><path d="M20 41C25 35.5 29 35.5 33 39.5C37 43 41 42 46 38V43A4 4 0 0 1 42 47H24A4 4 0 0 1 20 43Z" fill="#2f6fdc"/>'),
    "audio": sheet(shape("M29 27.5L42.4 24.4A1.2 1.2 0 0 1 43.9 25.6V41.4A4.8 4.2 0 1 1 40.7 37.5V31L32.2 33V44.4A4.8 4.2 0 1 1 29 40.5Z"), ink="#e13c63"),
    "video": sheet('<rect x="19.5" y="26" width="27" height="20" rx="5" fill="currentColor"/><path d="M30 31.8C30 30.9 31 30.4 31.7 30.9L37.5 35.1C38.1 35.5 38.1 36.5 37.5 36.9L31.7 41.1C31 41.6 30 41.1 30 40.2Z" fill="#fff"/>', ink="#5d47de"),
    "archive": sheet("".join(f'<rect x="{x}" y="{y}" width="4.6" height="3.4" rx="1" fill="currentColor"/>' for i, y in enumerate((18, 22.2, 26.4, 30.6)) for x in ((28.4, 33)[i % 2],))
        + '<path d="M29 35.5H37L38 43.5A2.8 2.8 0 0 1 35.2 46.6H30.8A2.8 2.8 0 0 1 28 43.5Z" fill="currentColor"/><rect x="31.4" y="39.6" width="3.2" height="4.2" rx="1.4" fill="#fff"/>', ink="#dd8c1a"),
    "web": sheet('<g fill="none" stroke="currentColor" stroke-width="2.4"><circle cx="33" cy="36" r="10.5"/><ellipse cx="33" cy="36" rx="4.6" ry="10.5"/><path d="M22.5 36H43.5"/></g>', ink="#2f77e6"),
    "code": sheet(line("M27.5 29L20.5 36L27.5 43M38.5 29L45.5 36L38.5 43M35.5 27.5L30.5 44.5", 2.8), ink="#5b6880"),
    "font": sheet(line("M22.5 46L33 25L43.5 46M26.6 38.4H39.4", 3), ink="#4a5262"),
    "unknown": sheet(""),
}
# Which of KDE's names for file types gets which page: the first match counts
KINDS = (
    (r"pdf|postscript|djvu|epub", "pdf"), (r"spreadsheet|excel|csv|-calc", "spreadsheet"), (r"presentation|powerpoint|impress", "presentation"), (r"font", "font"),
    (r"^image-|photoshop|krita|drawing|graphics|-draw", "image"), (r"^audio-|playlist|vorbis|flac", "audio"), (r"^video-|matroska|mpeg", "video"),
    (r"zip|compress|archive|tar|rar|7z|lzma|package|-deb|rpm|iso9660|cd-image|bzip|gzip", "archive"), (r"html|xhtml|-uri", "web"),
    (r"text-(plain|x-generic|x-readme|x-log|rtf|markdown)|richtext|application-rtf", "text"), (r"msword|wordprocessing|opendocument-text|office-document|-writer|abiword|text-richtext", "document"),
    (r"^text-|script|json|xml|php|perl|python|ruby|java|sql|yaml", "code"), (r"octet-stream|^unknown|^none", "unknown"))


def trash(full):
    paper = ('<path d="M21 16L26 9L33 13L40 8L43.5 16Z" fill="#fff"/><path d="M26 9L33 13L30 16H21Z" fill="#dfe5ee"/>' if full else "")
    return svg(ramp("t", ((0, "#f8fafd", .95), (1, "#c2cad8", .95))) + ramp("l", ((0, "#ffffff", 1), (1, "#cfd6e2", 1))),
        '<ellipse cx="32" cy="58.4" rx="17" ry="2.4" fill="#000" fill-opacity=".18"/>' + paper
        + '<path d="M14.5 17H49.5L46.6 53.6A5 5 0 0 1 41.6 58.2H22.4A5 5 0 0 1 17.4 53.6Z" fill="url(#t)" stroke="#000" stroke-opacity=".12" stroke-width=".8"/>'
        + "".join(f'<path d="{d}" stroke="#7f8a9d" stroke-opacity=".55" stroke-width="2.4" stroke-linecap="round" fill="none"/>' for d in ("M25 26L26.4 49", "M32 26V49", "M39 26L37.6 49"))
        + '<rect x="11.5" y="13.4" width="41" height="6" rx="3" fill="url(#l)" stroke="#000" stroke-opacity=".12" stroke-width=".8"/>')
