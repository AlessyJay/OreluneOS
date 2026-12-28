#!/usr/bin/env python3
"""Stops the build when a text of our own is missing in a language: texts.py PROJECT_DIR
Texts that name one of KDE's catalogues as well fall back to KDE's translation, so those may be missing."""
import glob, re, sys

project = sys.argv[1]
texts = set()
for path in glob.glob(f"{project}/**/*.qml", recursive=True):
    code = open(path, encoding="utf-8").read()
    texts.update(re.findall(r'i18nd\("orelune", "([^"]+)"', code))
    for call in re.findall(r'(?<!function )\btr\(((?:[^"()]|"[^"]*")*)\)', code):
        text, catalogue = re.fullmatch(r'(.*?)(?:,\s*"([^"]*)".*)?', call, re.S).groups()
        if catalogue in (None, "orelune"):
            texts.update(re.findall(r'"([^"]+)"', text))
for path in glob.glob(f"{project}/src/**/*.cpp", recursive=True):
    texts.update(re.findall(r'i18nd\("orelune", "([^"]+)"', open(path, encoding="utf-8").read()))
assert len(texts) > 45, f"only {len(texts)} texts found"
for po in glob.glob(f"{project}/po/*.po"):
    missing = texts - set(re.findall(r'^msgid "(.+)"$', open(po, encoding="utf-8").read(), re.M))
    assert not missing, f"{po} lacks {sorted(missing)}"
