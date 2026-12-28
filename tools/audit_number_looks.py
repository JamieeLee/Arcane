#!/usr/bin/env python3
"""Static regression checks for the damage-number looks (Custom, Elemental, Comic, Royal, Grim):
every font and crit backdrop a look names exists, its art is a texture the game can draw, every
word it shows is translated, and Custom keeps the numbers exactly as the player set them."""
from __future__ import annotations

import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LOOK_ORDER = ["custom", "elemental", "comic", "royal", "grim"]
SCHOOLS = [1, 2, 4, 8, 16, 32, 64]


def fail(message: str) -> None:
    print("FAIL:", message, file=sys.stderr)
    raise SystemExit(1)


def source(name: str) -> str:
    path = ROOT / name
    if not path.is_file():
        fail(f"{name} is missing")
    return path.read_text(encoding="utf-8")


numbers = source("Numbers/Numbers.lua")
looks = source("Numbers/Looks.lua")
widgets = source("Numbers/Widgets.lua")
animation = source("Numbers/Animation.lua")
options = source("Numbers/Options.lua")
commands = source("Numbers/Commands.lua")


def block(source: str, start: str) -> str:
    """The text of a Lua table from `start` to its matching closing brace."""
    at = source.find(start)
    if at < 0:
        fail(f"missing {start!r}")
    depth, i = 0, source.index("{", at)
    begin = i
    while i < len(source):
        if source[i] == "{":
            depth += 1
        elif source[i] == "}":
            depth -= 1
            if depth == 0:
                return source[begin:i + 1]
        i += 1
    fail(f"unclosed table after {start!r}")


def strings_in(text: str) -> list[str]:
    return re.findall(r'"((?:[^"\\]|\\.)*)"', text)


# --- the fonts and backdrops there are
fonts = set(re.findall(r'\{\s*name\s*=\s*"([^"]+)",\s*path\s*=', block(numbers, "C.FONTS = ")))
backdrops = block(numbers, "C.CRIT_BACKDROPS = ")
back_tex = dict(re.findall(r'(\w+)\s*=\s*"(Num\w+)"', block(backdrops, "tex = ")))
back_names = dict(re.findall(r'(\w+)\s*=\s*"([^"]+)"', block(backdrops, "names = ")))
back_order = strings_in(block(backdrops, "order = "))
for key in back_order:
    if key != "none" and key not in back_tex:
        fail(f"crit backdrop {key} has no texture")
    if key not in back_names:
        fail(f"crit backdrop {key} has no name")
for key in ("steel", "burst", "gilded"):
    if key not in back_order:
        fail(f"the {key} crit backdrop must be one the player can pick")

# --- every crit backdrop's art: an uncompressed BLP2 no more than 512 a side
for key, tex in back_tex.items():
    path = ROOT / "Art" / f"{tex}.blp"
    if not path.is_file():
        fail(f"Art/{tex}.blp is missing")
    head = path.read_bytes()[:28]
    if head[:4] != b"BLP2":
        fail(f"Art/{tex}.blp is not a BLP2 texture")
    width, height = struct.unpack("<II", head[12:20])
    if width > 512 or height > 512 or width & (width - 1) or height & (height - 1):
        fail(f"Art/{tex}.blp is {width}x{height}: textures must be powers of two, at most 512")
if not (ROOT / "tools/build_crit_backdrops.py").is_file():
    fail("the script that draws NumSteel, NumBurst and NumGilded must stay in tools/")

# Royal variants have the exact original alpha, dimensions, and outside
# pixels. The four diamond faces use the same palette as the class HUD.
palette = source("SkillBar/StylesData.lua")
original = (ROOT / "Art/NumGilded.blp").read_bytes()
width, height = struct.unpack("<II", original[12:20])
offset = struct.unpack("<I", original[20:24])[0]
base = original[offset:]
assert len(base) == width * height * 4
diamonds = ((-1.50, 0, .17, .17), (1.50, 0, .17, .17),
            (0, .49, .085, .085), (0, -.49, .085, .085))
# Match only the four original diamonds, allowing one pixel of antialiasing.
inside = []
for yy in range(height):
    for xx in range(width):
        x, y = (xx + .5) / width * 4 - 2, 1 - (yy + .5) / height * 2
        if any(abs(x - cx) / (w + .025) + abs(y - cy) / (h + .025) <= 1
               for cx, cy, w, h in diamonds):
            inside.append(True)
        else:
            inside.append(False)
variants = set()
for _, record in re.findall(r"^\t(\w+) = \{\n(.*?)^\t\},", palette, re.M | re.S):
    emblem = re.search(r'emblem = "(\w+)"', record).group(1)
    match = re.search(r"\bjewel = \{([^}]+)\}", record) or re.search(r"\bgem = \{([^}]+)\}", record)
    rgb = [float(v.strip()) for v in match.group(1).split(",")]
    variant = ROOT / "Art" / f"NumGilded{emblem}.blp"
    variants.add(variant)
    if not variant.is_file():
        fail(f"missing Royal class plaque: {variant.name}")
    data = variant.read_bytes()
    if data[:offset] != original[:offset] or len(data) != len(original):
        fail(f"{variant.name}: altered texture geometry or layout")
    pixels = data[offset:]
    if pixels[3::4] != base[3::4]:
        fail(f"{variant.name}: Royal fade/alpha changed")
    if any(pixels[4*i:4*i+3] != base[4*i:4*i+3] for i, jewel in enumerate(inside) if not jewel):
        fail(f"{variant.name}: changed gold frame, glass, or glow outside the jewels")
    # Sample each jewel's opaque interior: the same palette hue, only its
    # luminance varies with the facet. This catches drift from shared HUD RGB.
    for cx, cy, _, _ in diamonds:
        xx, yy = int((cx + 2) / 4 * width), int((1 - cy) / 2 * height)
        i = (yy * width + xx) * 4
        actual = [pixels[i+2], pixels[i+1], pixels[i]]
        lum = actual[rgb.index(max(rgb))] / (255 * max(rgb))
        if lum < .5 or lum > 1.01 or any(abs(a - x * lum * 255) > 2 for a, x in zip(actual, rgb)):
            fail(f"{variant.name}: one of its four diamond faces does not match the class jewel palette")
if len(variants) != 9 or variants != set((ROOT / "Art").glob("NumGilded?*.blp")):
    fail("Royal class plaques must cover exactly the nine shared HUD classes")

# --- the looks
table = block(numbers, "C.LOOKS = ")
if strings_in(block(table, "order = ")) != LOOK_ORDER:
    fail("the looks must be, in order: " + ", ".join(LOOK_ORDER))
look_names = dict(re.findall(r'(\w+)\s*=\s*"([^"]+)"', block(table, "names = ")))
look_notes = dict(re.findall(r'(\w+)\s*=\s*"((?:[^"\\]|\\.)*)"', block(table, "notes = ")))
for key in LOOK_ORDER:
    if key not in look_names or key not in look_notes:
        fail(f"the {key} look needs a name and a note")
defined = block(table, "looks = ")
if "custom =" in defined:
    fail("Custom is no look: it must keep the player's own picks")
for key in LOOK_ORDER[1:]:
    body = block(defined, f"{key} = ")
    for font in re.findall(r'(?:font|critFont)\s*=\s*"([^"]+)"', body):
        if font not in fonts:
            fail(f"the {key} look names a font that isn't bundled: {font}")
    for back in re.findall(r'back\s*=\s*"(\w+)"', body):
        if back not in back_tex:
            fail(f"the {key} look names a crit backdrop that doesn't exist: {back}")
    if "schools = " not in body and ("crit = " not in body or "back = " not in body):
        fail(f"the {key} look must give its crits colors and a backdrop")
elemental = block(defined, "elemental = ")
for school in SCHOOLS:
    if not re.search(rf"\[{school}\]\s*=\s*\{{[^\n]*font\s*=", elemental):
        fail(f"Elemental must give school {school}'s crits letters, a backdrop and colors")

# --- Custom keeps the numbers as they were; a saved look that no longer exists becomes Custom
if 'look = "royal"' not in block(numbers, "C.DEFAULTS = ") or "royalJewels = true" not in block(numbers, "C.DEFAULTS = "):
    fail("new profiles and Reset must select Royal with class-colored jewels")
if not re.search(r'if not C\.LOOKS\.names\[C\.db\.look or ""\] then\s*C\.db\.look = "custom"', numbers):
    fail("a saved look that no longer exists must become Custom")
for fragment, message in (
    ("if not look then\n\t\treturn C.db.font", "Custom must draw numbers in the player's own font"),
    ("return C.CRIT_BACKDROPS.tex[C.db.backdrop or \"none\"]", "Custom must keep the player's own crit backdrop"),
    ("color = C.COLOR_CRIT", "Custom crits must stay gold"),
    ("return look and look.critScale or 1.15", "Custom crits must keep their size"),
    ('"NumGilded" .. AUI.BarStyles.BookClassSuffix()', "Royal must use the actual shared class"),
    ("royalStamp ~= stamp", "Royal must cache class texture resolution"),
    ("if look.classJewels and C.db.royalJewels then", "original gold Royal must remain selectable"),
):
    if fragment not in looks:
        fail(message)

# --- drawing: every number asks its look; nothing of the old fixed color is left
for fragment, message in (
    ("N.Widgets.SetFace(w, N.Looks.Font(label), label.miss)", "each number must take its look's letters"),
    ("N.Looks.Color(label, now)", "each number must take its look's colors"),
    ("N.Looks.Backdrop(label)", "each crit must take its look's backdrop"),
    ("N.Looks.Flash(label)", "a look's crit must land in its flash"),
    ("label.critAt = now", "a crit's backdrop and flash must start when it becomes a crit"),
):
    if fragment not in animation:
        fail(message)
if "local function LabelColor" in animation:
    fail("the old fixed crit color must not come back beside the looks")
if "if w.face == path then" not in widgets:
    fail("a number's face must only be set when it changes")
if "if word and AUI.Face then return AUI.Face(font.path) end" not in widgets:
    fail("a word (Miss, Immune) must keep the face its language draws its letters with")
if "w.block = block" not in widgets:
    fail("a crit's backdrop must be sized to the number it is behind")

# --- the options and the slash command
if options.count("index = math.mod(index - 1 + step + count, count) + 1") != 2:
    fail("stepping back from the first look or backdrop must go round to the last (Lua 5.0's math.mod keeps the sign)")
for fragment, message in (
    ('C.LText(lookHead, "Look")', "the options must offer the looks"),
    ("OwnPicks()", "picking a font or backdrop by hand must go back to Custom"),
    ("o.fontHead:SetAlpha(own)", "your own font and backdrop must show they wait while a look is on"),
    ('MakeCheck(appearance, -340, "Royal class-colored jewels", "royalJewels")', "Royal must have its own jewel preference"),
):
    if fragment not in options:
        fail(message)
if "elseif C.LOOKS.names[command] then" not in commands:
    fail("/Arcane numbers <look> must put a look on")

# --- visual controls have their own page, not a longer behavior list
for fragment, message in (
    ('local behavior = CreateFrame("Frame", nil, o)', "Behavior page must own combat-number controls"),
    ('local appearance = CreateFrame("Frame", nil, o)', "Appearance page must own visual controls"),
    ('C.LText(o.behaviorTab.text, "Behavior")', "Behavior tab needs a translated label"),
    ('C.LText(o.appearanceTab.text, "Appearance")', "Appearance tab needs a translated label"),
    ('o.ShowPage = function(page)', "the pages must share a single options window"),
    ('MakeCheck(behavior,', "number behavior switches must live on Behavior"),
    ('MakeButton(appearance,', "font, backdrop and looks must live on Appearance"),
    ('preview:SetPoint("BOTTOMLEFT"', "Preview must be shared by both pages"),
    ('reset:SetPoint("BOTTOMLEFT"', "Reset must be shared by both pages"),
):
    if fragment not in options:
        fail(message)

for fragment, message in (
    ("local PANEL_WIDTH, PAD = 360, 14", "the options panel must fit long labels"),
    ("check.label:SetWidth(CHECK_LABEL_WIDTH)", "checkbox descriptions must wrap within their row"),
    ("check.label:SetHeight(check:GetHeight())", "wrapped checkbox text must use its row height"),
    ('MakeCheck(behavior, -517, "Merge every spell: one number a second", "bySpell")', "the last merge option must not overlap the previous row"),
):
    if fragment not in options:
        fail(message)

# --- every word a look shows, in every language
phrases = set(look_names.values()) | set(look_notes.values()) | set(back_names.values())
phrases |= {"Look", "Behavior", "Appearance", "Critical hit backdrop", "Royal class-colored jewels", "number look: ",
            "/Arcane numbers custom | elemental | comic | royal | grim - pick a look"}
english = source("Locales/Locale.lua")
for phrase in sorted(phrases):
    quoted = '"' + phrase.replace("\\", "\\\\").replace('"', '\\"') + '"'
    if not re.search(r"\{\s*" + re.escape(quoted) + r"\s*,", english):
        fail(f"Locales/Locale.lua must translate {phrase!r}")
    for code in ("zh", "ru", "ja", "ko", "pl", "tr"):
        text = source(f"Locales/Locale_{code}.lua")
        if f"[{quoted}]" not in text:
            fail(f"Locales/Locale_{code}.lua must translate {phrase!r}")

print(f"PASS: {len(LOOK_ORDER)} damage-number looks, {len(back_tex)} crit backdrops and {len(phrases)} words "
      "check out; nine exact class jewel variants, Custom keeps the player's own picks")
