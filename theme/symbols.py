"""The small line icons of the top bar, the Control Centre and the system menu, on a canvas of 24 by 24. icons.py puts them into the theme.
They take the colour of the text around them."""


def line(d, more=""):
    return f'<path d="{d}" class="ColorScheme-Text" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" {more}/>'


def fill(d, more=""):
    return f'<path d="{d}" class="ColorScheme-Text" fill="currentColor" {more}/>'


def dot(x, y, r, more=""):
    return f'<circle cx="{x}" cy="{y}" r="{r}" class="ColorScheme-Text" fill="currentColor" {more}/>'


FAINT = 'opacity=".32"'
SLASH = line("M4.5 4L20 19.5")
ARCS = ("M8.6 15.9A4.8 4.8 0 0 1 15.4 15.9", "M5.4 12.6A9.4 9.4 0 0 1 18.6 12.6", "M2.2 9.3A13.9 13.9 0 0 1 21.8 9.3")
SPEAKER = fill("M10.9 5.1L6.8 8.4H4.2A1.7 1.7 0 0 0 2.5 10.1V13.9A1.7 1.7 0 0 0 4.2 15.6H6.8L10.9 18.9A1 1 0 0 0 12.5 18.1V5.9A1 1 0 0 0 10.9 5.1Z")
WAVES = ("M15.6 9.6A3.6 3.6 0 0 1 15.6 14.4", "M18.3 7A7.3 7.3 0 0 1 18.3 17")
SHIELD = "M12 2.9L19 5.4V11.3C19 15.9 16.2 19.4 12 21.1C7.8 19.4 5 15.9 5 11.3V5.4Z"
BELL = "M6.4 16.6C7.3 15.5 7.4 13.9 7.4 10.8A4.6 4.6 0 0 1 16.6 10.8C16.6 13.9 16.7 15.5 17.6 16.6ZM10.3 19.6A2 2 0 0 0 13.7 19.6"
MOON = "M19.6 14.3A8.1 8.1 0 1 1 10 4.3A6.4 6.4 0 0 0 19.6 14.3Z"
RAYS = "M12 2.6V4.4M12 19.6V21.4M2.6 12H4.4M19.6 12H21.4M5.35 5.35L6.6 6.6M17.4 17.4L18.65 18.65M5.35 18.65L6.6 17.4M17.4 6.6L18.65 5.35"

SYMBOLS = {
    **{f"wifi-{n}": dot(12, 19.1, 1.6) + "".join(line(d, "" if i < n else FAINT) for i, d in enumerate(ARCS)) for n in range(4)},
    "wifi-off": dot(12, 19.1, 1.6, FAINT) + "".join(line(d, FAINT) for d in ARCS) + SLASH,
    "wired": line("M9.4 3.4H14.6A1 1 0 0 1 15.6 4.4V8.2A1 1 0 0 1 14.6 9.2H9.4A1 1 0 0 1 8.4 8.2V4.4A1 1 0 0 1 9.4 3.4ZM12 9.2V12M5.8 15V13A1 1 0 0 1 6.8 12H17.2A1 1 0 0 1 18.2 13V15")
             + line("M4 15H7.6A.8 .8 0 0 1 8.4 15.8V19.4A.8 .8 0 0 1 7.6 20.2H4A.8 .8 0 0 1 3.2 19.4V15.8A.8 .8 0 0 1 4 15ZM16.4 15H20A.8 .8 0 0 1 20.8 15.8V19.4A.8 .8 0 0 1 20 20.2H16.4A.8 .8 0 0 1 15.6 19.4V15.8A.8 .8 0 0 1 16.4 15Z"),
    "offline": line("M12 3.2A8.8 8.8 0 1 1 12 20.8A8.8 8.8 0 1 1 12 3.2M3.4 12H20.6M12 3.2C8 7.4 8 16.6 12 20.8M12 3.2C16 7.4 16 16.6 12 20.8", FAINT) + SLASH,
    **{f"volume-{n}": SPEAKER + "".join(line(d, "" if i < n else FAINT) for i, d in enumerate(WAVES)) for n in range(3)},
    "volume-off": SPEAKER + line("M16 9.6L20.8 14.4M20.8 9.6L16 14.4"),
    "bluetooth": line("M6.8 7.4L17 16.4L12 20.8V3.2L17 7.6L6.8 16.6"),
    "bluetooth-off": line("M6.8 7.4L17 16.4L12 20.8V3.2L17 7.6L6.8 16.6", FAINT) + SLASH,
    "bell": line(BELL), "bell-off": line(BELL, FAINT) + SLASH,
    "moon": line(MOON), "moon-full": fill(MOON),
    "sun": line("M12 7.8A4.2 4.2 0 1 1 12 16.2A4.2 4.2 0 1 1 12 7.8") + line(RAYS),
    "nightlight": line("M12 3.2A8.8 8.8 0 1 1 12 20.8A8.8 8.8 0 1 1 12 3.2") + fill("M12 6.4A5.6 5.6 0 0 1 12 17.6Z"),
    "lock": line("M8 10.6V7.6A4 4 0 0 1 16 7.6V10.6") + fill("M7 10.2H17A1.9 1.9 0 0 1 18.9 12.1V18.6A1.9 1.9 0 0 1 17 20.5H7A1.9 1.9 0 0 1 5.1 18.6V12.1A1.9 1.9 0 0 1 7 10.2Z"),
    "power": line("M12 3.4V11.4M7.2 6.2A7.9 7.9 0 1 0 16.8 6.2"),
    "restart": line("M19.4 12A7.4 7.4 0 1 1 16.9 6.4M17.4 2.9V6.9H13.4"),
    "sleep": line(MOON),
    "logout": line("M13.6 4.2H7A2 2 0 0 0 5 6.2V17.8A2 2 0 0 0 7 19.8H13.6M10.4 12H20M16.6 8.4L20.2 12L16.6 15.6"),
    "settings": line("M4 7.4H11.4M17 7.4H20M4 16.6H7M12.6 16.6H20") + line("M14.2 4.8A2.6 2.6 0 1 1 14.2 10A2.6 2.6 0 1 1 14.2 4.8M9.8 14A2.6 2.6 0 1 1 9.8 19.2A2.6 2.6 0 1 1 9.8 14"),
    "shield": line(SHIELD) + line("M8.9 11.9L11.2 14.2L15.3 9.6"), "shield-warning": line(SHIELD) + line("M12 8V12.4") + dot(12, 15.6, 1.2),
    "next": line("M9.4 5.6L15.8 12L9.4 18.4"), "back": line("M14.6 5.6L8.2 12L14.6 18.4"),
    "search": line("M10.6 4A6.6 6.6 0 1 1 10.6 17.2A6.6 6.6 0 1 1 10.6 4M15.5 15.5L20.2 20.2"),
    "apps": "".join(f'<rect x="{x}" y="{y}" width="6.6" height="6.6" rx="2" class="ColorScheme-Text" fill="none" stroke="currentColor" stroke-width="1.9"/>' for x in (4, 13.4) for y in (4, 13.4)),
    "star": line("M12 3.8L14.5 9L20.2 9.8L16.1 13.8L17.1 19.5L12 16.8L6.9 19.5L7.9 13.8L3.8 9.8L9.5 9Z"),
    "recent": line("M12 3.4A8.6 8.6 0 1 1 12 20.6A8.6 8.6 0 1 1 12 3.4M12 7.4V12L15.2 14"),
    "camera": line("M4 8.4V6A2 2 0 0 1 6 4H8.4M15.6 4H18A2 2 0 0 1 20 6V8.4M20 15.6V18A2 2 0 0 1 18 20H15.6M8.4 20H6A2 2 0 0 1 4 18V15.6") + dot(12, 12, 3.2),
    "picture": line("M6 4.6H18A2.4 2.4 0 0 1 20.4 7V17A2.4 2.4 0 0 1 18 19.4H6A2.4 2.4 0 0 1 3.6 17V7A2.4 2.4 0 0 1 6 4.6ZM4 16.4L8.6 12L12.6 15.8L15.4 13.4L20 17.2") + dot(15.4, 9, 1.5),
    "dropper": line("M13.2 7.4L16.6 10.8M4.4 19.6L5.2 16.2L13.6 7.8L16.2 10.4L7.8 18.8ZM14 6.2L16 4.2A2.4 2.4 0 0 1 19.8 8L17.8 10"),
    "add": line("M12 5V19M5 12H19"), "check": line("M5 12.6L9.8 17.4L19 7.4"),
    "info": line("M12 3.4A8.6 8.6 0 1 1 12 20.6A8.6 8.6 0 1 1 12 3.4M12 11.2V16.2") + dot(12, 7.9, 1.25),
    "user": line("M12 3.6A4 4 0 1 1 12 11.6A4 4 0 1 1 12 3.6M4.6 20.2A7.4 7.4 0 0 1 19.4 20.2"),
    "users": line("M9.2 4.2A3.7 3.7 0 1 1 9.2 11.6A3.7 3.7 0 1 1 9.2 4.2M2.6 19.8A6.6 6.6 0 0 1 15.8 19.8M16 4.7A3.5 3.5 0 0 1 16 11.1M18.4 14.6A6.4 6.4 0 0 1 21.4 19.8"),
    "store": line("M8.6 8.6V7.4A3.4 3.4 0 0 1 15.4 7.4V8.6M5.8 8.6H18.2L19.2 18.2A2 2 0 0 1 17.2 20.4H6.8A2 2 0 0 1 4.8 18.2Z"),
    "headphones": line("M4.4 14.6V12A7.6 7.6 0 0 1 19.6 12V14.6") + fill("M5.6 13.6H6.8A1.6 1.6 0 0 1 8.4 15.2V18A1.6 1.6 0 0 1 6.8 19.6H5.6A2.2 2.2 0 0 1 3.4 17.4V15.8A2.2 2.2 0 0 1 5.6 13.6ZM17.2 13.6H18.4A2.2 2.2 0 0 1 20.6 15.8V17.4A2.2 2.2 0 0 1 18.4 19.6H17.2A1.6 1.6 0 0 1 15.6 18V15.2A1.6 1.6 0 0 1 17.2 13.6Z"),
}

# In the App Store
SYMBOLS |= {
    "close": line("M6.6 6.6L17.4 17.4M17.4 6.6L6.6 17.4"),
    "download": line("M12 4V15M7.2 10.4L12 15.2L16.8 10.4M5 19.8H19"),
    "filter": line("M4 6.8H20M7 12H17M10 17.2H14"),
    "verified": fill("M12 3A9 9 0 1 1 12 21A9 9 0 1 1 12 3ZM16.4 7.9L10.7 13.7L7.8 10.8L6.2 12.4L10.7 16.9L18 9.5Z", 'fill-rule="evenodd"'),
    "star-full": fill("M12 2.8L14.8 8.6L21.2 9.5L16.6 13.9L17.7 20.2L12 17.2L6.3 20.2L7.4 13.9L2.8 9.5L9.2 8.6Z"),
    "play": line("M8 5.4V18.6L18.8 12Z"),
    "briefcase": line("M5 8H19A1.8 1.8 0 0 1 20.8 9.8V17.6A1.8 1.8 0 0 1 19 19.4H5A1.8 1.8 0 0 1 3.2 17.6V9.8A1.8 1.8 0 0 1 5 8ZM8.8 8V6.2A1.6 1.6 0 0 1 10.4 4.6H13.6A1.6 1.6 0 0 1 15.2 6.2V8M3.2 12.8H20.8"),
    "book": line("M12 6.6C10 5 7 4.6 3.8 5V18.2C7 17.8 10 18.2 12 19.8C14 18.2 17 17.8 20.2 18.2V5C17 4.6 14 5 12 6.6ZM12 6.6V19.8"),
    "code": line("M8.2 7L3.4 12L8.2 17M15.8 7L20.6 12L15.8 17M13.4 5L10.6 19"),
    "wrench": line("M20 7.4A4.8 4.8 0 0 1 13.6 13L7.4 19.2A1.9 1.9 0 0 1 4.8 16.6L11 10.4A4.8 4.8 0 0 1 16.6 4L13.9 6.9L14.5 9.5L17.1 10.1Z"),
    "link": line("M13.8 4.6H19.4V10.2M19.4 4.6L11 13M17 14V18A1.8 1.8 0 0 1 15.2 19.8H6A1.8 1.8 0 0 1 4.2 18V8.8A1.8 1.8 0 0 1 6 7H10"),
    "undo": line("M8.6 5.2L4.4 9.4L8.6 13.6M4.6 9.4H14.2A5 5 0 0 1 14.2 19.4H9"),
}

# Only on the tiles of System Settings (apps.py)
SYMBOLS |= {
    "globe": line("M12 3.2A8.8 8.8 0 1 1 12 20.8A8.8 8.8 0 1 1 12 3.2M3.4 12H20.6M12 3.2C8 7.4 8 16.6 12 20.8M12 3.2C16 7.4 16 16.6 12 20.8"),
    "keyboard": line("M4.4 6.4H19.6A1.8 1.8 0 0 1 21.4 8.2V15.8A1.8 1.8 0 0 1 19.6 17.6H4.4A1.8 1.8 0 0 1 2.6 15.8V8.2A1.8 1.8 0 0 1 4.4 6.4ZM8.6 14.2H15.4") + "".join(dot(x, 10.2, 1.2) for x in (6.9, 10.3, 13.7, 17.1)),
    "mouse": line("M12 3.2A5.4 5.4 0 0 1 17.4 8.6V15.4A5.4 5.4 0 0 1 6.6 15.4V8.6A5.4 5.4 0 0 1 12 3.2M12 7.2V10"),
    "touchpad": line("M5 5H19A2 2 0 0 1 21 7V17A2 2 0 0 1 19 19H5A2 2 0 0 1 3 17V7A2 2 0 0 1 5 5M3 14.2H21M12 14.2V19"),
    "monitor": line("M5 4.4H19A2 2 0 0 1 21 6.4V14.4A2 2 0 0 1 19 16.4H5A2 2 0 0 1 3 14.4V6.4A2 2 0 0 1 5 4.4M12 16.4V20.2M8.4 20.2H15.6"),
    "printer": line("M7 8.6V3.8H17V8.6M7 17H5A1.8 1.8 0 0 1 3.2 15.2V10.4A1.8 1.8 0 0 1 5 8.6H19A1.8 1.8 0 0 1 20.8 10.4V15.2A1.8 1.8 0 0 1 19 17H17M7 13.6H17V20.4H7Z"),
    "gamepad": line("M7.4 6.8H16.6A5 5 0 0 1 21.4 11L21.9 15.4A2.4 2.4 0 0 1 17.9 17.4L15.6 15H8.4L6.1 17.4A2.4 2.4 0 0 1 2.1 15.4L2.6 11A5 5 0 0 1 7.4 6.8ZM8.4 9.3V12.3M6.9 10.8H9.9") + dot(15.8, 10.8, 1.3),
    "letter": line("M4.8 19.2L11.2 4.4H12.8L19.2 19.2M7.4 14H16.6"),
    "cursor": fill("M5.6 3.2L18.9 13.4L12.9 14.1L16.1 20.2L13.4 21.5L10.2 15.3L5.6 19.3Z"),
    "window": line("M5 4.4H19A2 2 0 0 1 21 6.4V17.6A2 2 0 0 1 19 19.6H5A2 2 0 0 1 3 17.6V6.4A2 2 0 0 1 5 4.4M3 9.4H21"),
    "windows": line("M9 8.6H19A1.8 1.8 0 0 1 20.8 10.4V18.4A1.8 1.8 0 0 1 19 20.2H9A1.8 1.8 0 0 1 7.2 18.4V10.4A1.8 1.8 0 0 1 9 8.6M3.2 14.4V5.6A1.8 1.8 0 0 1 5 3.8H16"),
    "person": dot(12, 4.9, 2.1) + line("M5 9.2L12 10.4L19 9.2M12 10.4V14.4L8.8 20.6M12 14.4L15.2 20.6"),
    "disk": line("M6.4 5H17.6L21 13V17.4A1.8 1.8 0 0 1 19.2 19.2H4.8A1.8 1.8 0 0 1 3 17.4V13ZM3.4 13H20.6") + dot(16.8, 16.1, 1.2),
    "bolt": fill("M13.4 2.6L5.2 13.6H11L10.2 21.4L18.8 10.2H12.8Z"),
    "palette": line("M12 3.4A8.6 8.6 0 1 0 12 20.6C13.8 20.6 13.8 18.8 13.2 17.8C12.4 16.2 13.6 14.8 15.2 14.8H17.6C19.4 14.8 20.6 13.6 20.6 11.6C20.6 7 16.8 3.4 12 3.4Z") + "".join(dot(x, y, 1.3) for x, y in ((7.6, 12.6), (9, 8.6), (13, 7.2), (16.6, 9.8))),
    "sparkle": fill("M12 2.8L14.1 9.9L21.2 12L14.1 14.1L12 21.2L9.9 14.1L2.8 12L9.9 9.9Z"),
    "folder": line("M3.4 7A2 2 0 0 1 5.4 5H9.4L11.6 7.4H18.6A2 2 0 0 1 20.6 9.4V17A2 2 0 0 1 18.6 19H5.4A2 2 0 0 1 3.4 17Z"),
    "phone": line("M8.4 3H15.6A2 2 0 0 1 17.6 5V19A2 2 0 0 1 15.6 21H8.4A2 2 0 0 1 6.4 19V5A2 2 0 0 1 8.4 3M11 17.8H13"),
}


def svg(body):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24"><defs><style type="text/css" id="current-color-scheme">'
            f'.ColorScheme-Text{{color:#f0f1f5}}</style></defs>{body}</svg>\n')
