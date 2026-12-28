#!/usr/bin/env python3
"""Static architecture checks for Arcane's single visual UX and class accent palette."""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CLASSES = (
    "warrior", "paladin", "hunter", "rogue", "priest",
    "shaman", "mage", "warlock", "druid",
)


def fail(message: str) -> None:
    print(f"FAIL: {message}", file=sys.stderr)
    raise SystemExit(1)


def source(name: str) -> str:
    path = ROOT / name
    if not path.is_file():
        fail(f"Required file is missing: {name}")
    return path.read_text(encoding="utf-8")


def count_chunk_level_locals(text: str) -> int:
    """Count file-scope locals; nested/function locals belong to their own scopes."""
    count = 0
    for line in text.splitlines():
        if not line.startswith("local "):
            continue
        declaration = line[len("local "):].split("=", 1)[0].strip()
        if declaration.startswith("function "):
            count += 1
        else:
            count += len([item for item in declaration.split(",") if item.strip()])
    return count


def check_palette_propagation() -> None:
    theme = source("Core/Theme.lua")
    styles = source("SkillBar/Styles.lua")
    panels = source("Core/Panels.lua")

    if not re.search(r"function C\.Pal\(\)\s*return C\.BasePal\(\)\s*end", theme):
        fail("shared UI must retain the non-recursive bronze palette")
    if "local base = C.BasePal()" not in styles or "local base = C.Pal()" in styles:
        fail("class palette must build from BasePal to avoid recursion")
    if 'C.Poll.Add("class.theme", 1, RefreshClass, false)' not in styles or "C.palStamp = C.palStamp + 1" not in styles:
        fail("class refresh must work independently of the skill bar visibility")
    if 'return C.BarStyles.Palette()' not in theme or "return GOLD[1], GOLD[2], GOLD[3]" not in panels:
        fail("utility windows must receive class accents while normal panel metal stays bronze")

    dynamic_consumers = (
        "Frames/Units.lua", "Frames/Party.lua", "Frames/Bosses.lua",
        "Minimap/Minimap.lua", "Minimap/Button.lua",
        "Windows/Stats.lua", "Windows/Meter.lua", "Windows/Luck.lua",
        "Windows/Character.lua",
    )
    for name in dynamic_consumers:
        code = source(name)
        if (("C.Pal()" not in code and "C.WindowPal()" not in code) or "C.palStamp" not in code):
            fail(f"{name} must consume and refresh from the shared active UI palette")

    # The restored level-up box uses gold rails and the action bar class jewels.
    # The DEV pet strip has no permanent surround.
    code = source("Frames/LevelUps.lua")
    if "C.BasePal()" not in code or "S.stamp ~= C.palStamp" not in code or "Theme(pal)" not in code:
        fail("the restored level-up box must update with the active palette")
    pets = source("Windows/Pets.lua")
    if "C.Panel(root, false)" in pets or "root.deco" in pets:
        fail("borderless DEV pet slots must not draw a permanent shared panel")
    if 'C.Movable(root, "pets", "Pet bar"' not in pets:
        fail("the invisible shared pet frame must retain the standard mover")
    party = source("Frames/Party.lua")
    if "C.PanelTheme(menu.deco, pal)" not in party:
        fail("The party context menu must refresh its panel accent with the active UI palette")
    character = source("Windows/Character.lua")
    if "W.name:SetTextColor(pal.title[1], pal.title[2], pal.title[3])" not in character:
        fail("Character window headings must use the active class title accent")
    if "W.level:SetTextColor(pal.title[1], pal.title[2], pal.title[3])" not in character:
        fail("Character window level text must use the active class title accent")
    meter = source("Windows/Meter.lua")
    if "C.TextColor(root.rate, pal.title[1], pal.title[2], pal.title[3])" not in meter:
        fail("Damage meter rate text must use the active class title accent")
    print("PASS: palette routing reaches frames, minimap and utility panels")
    print("PASS: bronze metal and class accents remain independent")


def main() -> None:
    toc = [line.strip() for line in source("Arcane.toc").splitlines()
           if line.strip() and not line.lstrip().startswith("#")]
    required_order = ("SkillBar/StylesData.lua", "SkillBar/Styles.lua", "SkillBar/Bar.lua")
    positions = []
    for name in required_order:
        if name not in toc:
            fail(f"Arcane.toc is missing {name}")
        if not (ROOT / name).is_file():
            fail(f"TOC entry does not exist: {name}")
        positions.append(toc.index(name))
    if positions != sorted(positions):
        fail("Skill-bar style data/controller must load before Bar.lua")
    print("PASS: skill-bar style modules load in dependency order")

    data = source("SkillBar/StylesData.lua")
    styles = source("SkillBar/Styles.lua")
    bar = source("SkillBar/Bar.lua")
    core = source("Core/Panels.lua")
    options = source("Core/Options.lua")
    found = set(re.findall(r"^\t([a-z]+)\s*=\s*\{", data, re.M))
    if found != set(CLASSES):
        fail("Class palette data must define exactly the nine supported classes; "
             f"found {', '.join(sorted(found)) or 'none'}")
    if "Arcane.BarStyleData = {" not in data:
        fail("Bar_Styles_Data.lua must own Arcane.BarStyleData")
    if "local THEMES = C.BarStyleData" not in styles:
        fail("Bar_Styles.lua must consume the shared class data, not duplicate it")
    print("PASS: one shared data table owns all nine class palettes")

    if "local Styles = C.BarStyles" not in bar:
        fail("Bar.lua must consume the style controller")
    for contract in ("Styles.Palette()", "Styles.Theme(root.deco, pal)", "C.PanelMetal(pal)",
                     "C.BarColors(xp, pal.fillA, pal.fillM, pal.fillB)", "C.BarTheme(xp, C.BRONZE)",
                     "local rails = { root.deco.railT, root.deco.railB }",
                     "local railOffsets = { 2, -2 }",
                     'd:SetPoint("CENTER", rails[i], "CENTER", 0, railOffsets[i])',
                     'table.insert(root.deco.classGems, d)'):
        if contract not in bar:
            fail("skill-bar rendering contract missing: " + contract)
    if "if classBar then return p end" not in core:
        fail("do not allocate hidden panel ends for the class HUD")
    if "StyleChoice" in options or "barStyleButtons" in options:
        fail("retired style selectors must not return")
    if not all(x in styles for x in ('PlaceEmblem(panel.classEmblems[1], frame, "LEFT", theme.emblem)',
                                    'PlaceEmblem(panel.classEmblems[2], frame, "RIGHT", theme.emblem)',
                                    "local jewel = theme.jewel or theme.gem")):
        fail("paired ornaments or class jewel palette missing")
    import struct
    assets = []
    for class_name in CLASSES:
        pretty = class_name.capitalize()
        assets.extend((f"PanelEmblem{pretty}L.blp", f"PanelEmblem{pretty}R.blp",
                       f"PanelRail{pretty}T.blp", f"PanelRail{pretty}B.blp"))
    for name in assets + ["SkillEmpty.blp", "Portrait.blp"]:
        path = ROOT / "Art" / name
        if not path.is_file(): fail(f"Missing art: {name}")
        raw = path.read_bytes()
        magic, version, encoding, depth, alpha, mips, w, h = struct.unpack_from("<4sI4BII", raw)
        offset, = struct.unpack_from("<I", raw, 20)
        length, = struct.unpack_from("<I", raw, 84)
        if (magic, version, encoding, depth) != (b"BLP2", 1, 3, 8) or not w or not h or w & (w-1) or h & (h-1) or length != 4*w*h or offset+length != len(raw) or not any(raw[offset+3::4]):
            fail(f"Invalid BLP2 dimensions, pixel payload or alpha: {name}")
        if name.startswith("PanelEmblem") and (w,h) != (512,256):
            fail("measured class ring requires 512x256 source canvas: " + name)
    print("PASS: all 36 original class art files and the pet backing BLP mirror and shared portrait ring validated")
    for name in ("Core.lua", "Core/Panels.lua", "Core/Options.lua", "SkillBar/Bar.lua", "SkillBar/Styles.lua", "SkillBar/StylesData.lua"):
        count = count_chunk_level_locals(source(name))
        if count >= 180:
            fail(f"{name} has {count} file-scope locals; keep a safety margin below Lua's 200 limit")
        print(f"PASS: {name} has {count} file-scope locals (safety ceiling: 179)")
    check_palette_propagation()
    print("PASS: Arcane single-UX architecture audit complete")


if __name__ == "__main__":
    main()
