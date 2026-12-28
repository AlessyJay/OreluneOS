#!/usr/bin/env python3
"""Gives KDE's apps names that say what they are for: names.py SYSTEM_ROOT PO_DIR OUTPUT_DIR
"Dolphin" becomes "Files", and in other languages what the app itself calls its kind ("File Manager"). The old name is still found by searching.
The copies go to /usr/local/share/applications, which is read before Ubuntu's own folder.
shortcut: they stay as they are when an update changes an app's own file, make them again with every release"""
import glob, os, re, sys

root, po, out = sys.argv[1:]
NAMES = {
    "org.kde.dolphin": "Files", "org.kde.gwenview": "Photos", "org.kde.elisa": "Music", "org.kde.haruna": "Videos",
    "org.kde.kcalc": "Calculator", "org.kde.kate": "Text Editor", "org.kde.okular": "Document Viewer", "org.kde.konsole": "Terminal",
    "org.kde.spectacle": "Screenshot", "org.kde.ark": "Archive Manager", "org.kde.skanpage": "Scanner", "org.kde.partitionmanager": "Disks",
    "systemsettings": "System Settings", "org.kde.kinfocenter": "About This Computer", "org.kde.plasma.emojier": "Emoji",
    # Questions of the system itself, such as for a password
    "org.kde.plasmashell": "System", "org.kde.kded6": "System", "org.kde.polkit-kde-authentication-agent-1": "System", "org.freedesktop.impl.portal.desktop.kde": "System"}
# Reached from elsewhere, or not for the app list
HIDDEN = "vim", "org.kde.bluedevilsendfile", "org.kde.bluedevilwizard", "org.kde.kmenuedit", "software-properties-drivers-lxqt"

ours = {}                                       # what our own translations say
for path in glob.glob(f"{po}/*.po"):
    words = re.findall(r'^msgid "(.+)"\nmsgstr "(.+)"$', open(path, encoding="utf-8").read(), re.M)
    ours[os.path.basename(path)[:-3]] = dict(words)

os.makedirs(out, exist_ok=True)
for app in [*NAMES, *HIDDEN]:
    source = f"{root}/usr/share/applications/{app}.desktop"
    if app in HIDDEN and not os.path.exists(source):
        continue
    head, *actions = re.split(r"(?=^\[Desktop Action )", open(source, encoding="utf-8").read(), flags=re.M)
    if app in HIDDEN:
        head = re.sub(r"^NoDisplay=.*\n", "", head, flags=re.M).rstrip() + "\nNoDisplay=true\n\n"
    else:
        old, plain = re.search(r"^Name=(.*)$", head, re.M)[1], NAMES[app]
        names = dict(re.findall(r"^GenericName\[(.+?)\]=(.*)$", head, re.M))
        names.update({language: words[plain] for language, words in ours.items() if plain in words})
        head = re.sub(r"^(Name(\[.+?\])?|TryExec)=.*\n", "", head, flags=re.M)
        if "\nKeywords=" not in head:
            head = head.rstrip() + "\nKeywords=\n"
        head = re.sub(r"^(Keywords(?:\[.+?\])?=.*?);?$", rf"\1;{old};", head, flags=re.M).replace("=;", "=")
        program = re.search(r"^Exec=(\S+)", head, re.M)
        lines = [f"Name={plain}"] + [f"Name[{language}]={name}" for language, name in sorted(names.items())] + ([f"TryExec={program[1]}"] if program else [])    # gone with the app
        head = re.sub(r"^\[Desktop Entry\]\n", lambda m: m[0] + "\n".join(lines) + "\n", head, count=1, flags=re.M)
        assert f"\nName={plain}\n" in head, app
    with open(f"{out}/{app}.desktop", "w", encoding="utf-8", newline="\n") as f:
        f.write(head + "".join(actions))
