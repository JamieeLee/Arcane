#!/usr/bin/env python3
"""DEV-only invariants for the single visual UX."""
from pathlib import Path
R = Path(__file__).resolve().parents[1]
def source(name): return (R / name).read_text(encoding="utf-8")
def test(ok, why):
    if not ok: raise SystemExit("FAIL: universal DEV UX: " + why)
style, opts, bar = (source(x) for x in ("SkillBar/Styles.lua","Core/Options.lua","SkillBar/Bar.lua"))
test("if C.UniversalUX then return UNIVERSAL end" in style, "universal mode not forced")
test("Universal UX (DEV)" in opts and "StyleChoice(C.BarStyles." not in opts, "old selector still exposed")
test(all(x in style for x in ("CLASSIC", "HYBRID", "FULL_CLASS", "CONTROLLER")), "legacy renderer lost")
test('function M.MedallionSide()\n\treturn "OFF"\nend' in style
     and 'function M.SetMedallionSide(' not in style,
     "original paired class emblems are permanent in DEV")
test('medalSide = mode == UNIVERSAL and "OFF" or "LEFT"' in style
     and 'panel.barStyleMedallionSide == medalSide' in style,
     "previous medallion preferences must not override the approved default")
test('o.medallionSide = C.Button(' not in opts and 'C.BarStyles.SetMedallionSide(' not in opts,
     "retired A selector must not reappear")
test('medalSide == "OFF"' in style and 'C.Vis(panel.hybridArcane, false)' in style
     and 'C.Vis(panel.hybridGem, false)' in style
     and 'PlaceEmblem(panel.classEmblems[1], panel.frame, "LEFT", theme.emblem)' in style
     and 'PlaceEmblem(panel.classEmblems[2], panel.frame, "RIGHT", theme.emblem)' in style,
     "Universal must use both original class ornaments")
test("C.ControllerUX = Theme" in source("Themes/Controller/Controller.lua"), "controller source lost")
test(all(x in bar for x in ("NeckSlot","Finger0Slot","Finger1Slot","Trinket0Slot","Trinket1Slot")), "jewelry slot lost")
level = source("Frames/LevelUps.lua")
test(all(x in level for x in ('C.Panel(root, false)', 'AZS_OpenStoredLevels', 'NativeStoring()', 'root.count', 'root.gem')), "restored stored-level box lost")
test('TomeNatural' not in level and 'BookClassOrbit' not in level,
     "the normal stored-level button must not return to the retired book")
test('function M.BookClassSuffix()' in style and 'local theme = CurrentTheme()' in style,
     "level-up class jewels must use the canonical class resolver")
# The legacy Controller assets remain available; their use in the live DEV
# box is no longer part of its UI contract.
test((R / "Themes/Controller/Art/Tome.blp").is_file(), "legacy Controller tome missing")
pets = source("Windows/Pets.lua")
test(all(x in pets for x in ("CircleTexture", "CircleCooldown", "SkillRim", "SkillEmpty", "TogglePetAutocast", "CastPetAction")), "pet circle or actions lost")
test('C.Panel(root, false)' not in pets and 'root.deco' not in pets,
     "the pet strip must have no always-visible outer panel")
test('C.Movable(root, "pets", "Pet bar"' in pets and 'C.SetPartScale(root, db.scale)' in pets,
     "pet icons must still move and scale together through the regular mover")
test('f:SetPoint("TOPLEFT", ArcanePlayer, "BOTTOMLEFT", 26, -8)' in pets,
     "keep approved pet strip beneath the player portrait")
test(all("C.WindowPal()" in source(x) for x in ("Windows/Stats.lua","Windows/Meter.lua","Windows/Luck.lua")), "utility accent routing missing")
test("if g > 1 and col > 0 then NewRow() end" in pets and "math.mod(row, 2)" in pets, "summons must remain in staggered groups")
print("PASS: one universal DEV UX; all legacy source and active gameplay contracts retained")
