#!/usr/bin/env python3
"""Verify the final single-UX package and its active runtime/asset closure."""
from pathlib import Path
import re
R = Path(__file__).resolve().parents[1]
def source(name): return (R / name).read_text(encoding="utf-8")
def test(ok, why):
    if not ok: raise SystemExit("FAIL: unified UX: " + why)
toc = [x.strip() for x in source("Arcane.toc").splitlines() if x.strip().endswith(".lua") and not x.startswith("#")]
runtime = {p.relative_to(R).as_posix() for p in R.rglob("*.lua") if "tools" not in p.relative_to(R).parts}
test(len(toc)==len(set(toc)) and set(toc)==runtime, "TOC must load exactly all active runtime modules once")
code = "\n".join(source(p) for p in toc)
test(not (R/"Themes").exists(), "retired Controller renderer or art still present")
for old in ("PanelHybridArcane", "PanelDefaultMedallion", "PanelGlass", "PanelSigil", "C.ControllerUX", "C.UniversalUX", "Styles.Mode()", "barStyleButtons", "profileIndependent"):
    test(old not in code, "retired reference: "+old)
# Literal asset names plus the three known families selected dynamically.
classes=("Warrior","Paladin","Hunter","Rogue","Priest","Shaman","Mage","Warlock","Druid")
assets={p.stem for p in (R/"Art").glob("*.blp")}
dynamic={f"PanelEmblem{c}{d}" for c in classes for d in ("L","R")} | {f"PanelRail{c}{d}" for c in classes for d in ("T","B")} | {"PanelCorner"+d for d in ("TL","TR","BL","BR")} | {f"NumGilded{c}" for c in classes}
refs=set(re.findall(r'(?:C\.ART|AUI\.ART|ART)\s*\.\.\s*"([A-Za-z0-9_]+)"',code))
test(not (refs-assets-{"PanelEmblem","PanelRail","PanelCorner"}), "literal art missing: "+str(refs-assets-{"PanelEmblem","PanelRail","PanelCorner"}))
test(dynamic<=assets, "dynamic class or corner art missing")
unused={a for a in assets-dynamic if not re.search(r'(?<![A-Za-z0-9_])'+re.escape(a)+r'(?![A-Za-z0-9_])',code)}
test(not unused,"unreferenced texture: "+str(unused))
test({p.stem for p in (R/"Art").glob("*.tga")}=={"SkillEmpty","SkillRim"},"only the two live pet TGA source files should remain")
test(not re.search(r'function\s+[A-Za-z_.:]+\([^)]*\)\s*end',code),"empty named runtime function")
bar,level,pets,scales=(source(x) for x in ("SkillBar/Bar.lua","Frames/LevelUps.lua","Windows/Pets.lua","Core/ScaleOptions.lua"))
test(all(x in bar for x in ("NeckSlot","Finger0Slot","Finger1Slot","Trinket0Slot","Trinket1Slot")),"jewelry slot lost")
test(all(x in level for x in ('C.Panel(root, false)', 'AZS_OpenStoredLevels', 'NativeStoring()', 'root.count', 'root.gem')), "stored-level box lost")
test(all(x in pets for x in ("CircleTexture","CircleCooldown","SkillRim","SkillEmpty","TogglePetAutocast","CastPetAction","C.SetPartScale(root, db.scale)",'C.Movable(root, "pets", "Pet bar"','f:SetPoint("TOPLEFT", ArcanePlayer, "BOTTOMLEFT", 26, -8)','if g > 1 and col > 0 then NewRow() end','math.mod(row, 2)')),"pet geometry, movement or actions lost")
test('C.Panel(root, false)' not in pets and 'root.deco' not in pets,"pet strip must remain borderless")
test(all(x in scales for x in ('key = "hudSize"','key = "uiScale"','getScale = C.GetUIScale','setScale = C.SetUIScale','part.setScale(value)')),"independent scale controls missing")
test(all("C.WindowPal()" in source(x) for x in ("Windows/Stats.lua","Windows/Meter.lua","Windows/Luck.lua")),"utility class accents missing")
print(f"PASS: {len(toc)} active TOC modules, {len(assets)} referenced BLPs, no retired renderer, empty named functions or orphaned artwork; active gameplay and scale contracts retained")
