#!/usr/bin/env python3
"""Static guardrails for floating combat-text styling and untouched zone announcements."""

from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TOC = (ROOT / "Arcane.toc").read_text(encoding="utf-8")
THEME = (ROOT / "Frames" / "NativeText.lua").read_text(encoding="utf-8")
STOCK = (ROOT / "Frames" / "StockErrors.lua").read_text(encoding="utf-8")
BANNERS = (ROOT / "Frames" / "RunBanners.lua").read_text(encoding="utf-8")
BAR = (ROOT / "SkillBar" / "Bar.lua").read_text(encoding="utf-8")
README = (ROOT / "README.md").read_text(encoding="utf-8")
ARCH = README.split("## Architecture and module ownership", 1)[1].split(
    "## Attribution and project provenance", 1
)[0]

assert "Frames/StockErrors.lua\nFrames/NativeText.lua" in TOC

for token in (
    '"SPELL_CAST"',
    '"AURA_START"',
    '"AURA_END"',
    '"HEAL"',
    '"HEAL_CRIT"',
    '"PERIODIC_HEAL"',
    "COMBAT_TEXT_TYPE_INFO",
    "SetCombatColor(info, AURA_TYPES[i], pal.title)",
    "SetCombatColor(info, HEAL_TYPES[i], pal.mc)",
    "local pal = C.Pal()",
    "C.SetFace(fs, face, size, \"OUTLINE\")",
    'getglobal("CombatText" .. i)',
    'watch:RegisterEvent("ADDON_LOADED")',
):
    assert token in THEME, f"Floating combat-text theme is missing {token!r}"

# The location regions are read for layout clearance only. Neither their
# own appearance nor their native display/animation lifecycle is changed.
for token in (
    '"ZoneTextString"', '"PVPInfoTextString"', '"SubZoneTextString"',
    '"ZoneTextFrame"', '"SubZoneTextFrame"',
    'function C.ZoneAnnouncementDepth()',
    'owner = region:GetParent()',
    'region[edge](region)',
    'LineHeight(pvp) + LineHeight(sub)',
    'function C.NativeAnnouncementDepth()',
):
    assert token in THEME, f"Location clearance missing {token!r}"
for forbidden in (
    "SetZoneText",
    "ZoneFadeInDuration",
    "ZoneHoldDuration",
    "ZoneFadeOutDuration",
    "CreateFontString",
    "STROKE_OFFSETS",
    "FrameL",
    "FrameM",
    "FrameR",
    "CRIMSON_",
    "BANNER_HEIGHT",
    'region:Set', 'region:ClearAllPoints', 'region:Hide', 'region:Show',
    'line:Set', 'line:ClearAllPoints', 'line:Hide', 'line:Show',
    'zone:Set', 'pvp:Set', 'sub:Set', 'arena:Set',
):
    assert forbidden not in THEME, f"Zone announcement rendering must remain native: {forbidden!r}"

# Keep native floating message creation, event handling, filters and animation untouched.
for forbidden in (
    "CombatText_AddMessage =",
    "CombatText_OnEvent =",
    "COMBAT_TEXT_SCROLLSPEED =",
    "COMBAT_TEXT_FADEOUT_TIME =",
    "CombatText_OnUpdate =",
):
    assert forbidden not in THEME, f"Native combat-text behavior must not be replaced: {forbidden!r}"

# The known-good gameplay notification treatment from the user's reference ZIP stays active.
for token in (
    "local function ThemeFont(frame)",
    "ThemeFont(self)",
    "local title = C.Pal().title",
    "nativeAddMessage(self, message, title[1], title[2], title[3], alpha)",
):
    assert token in STOCK, f"Stock gameplay notification theme is missing {token!r}"

# Both original warning feeds remain fully game-controlled; only their anchors
# move below the complete native location splash, in independent lanes.
for token in (
    'local function PositionWarnings()',
    'getglobal("RaidWarningFrame")',
    'warning:SetPoint("TOP", UIParent, "TOP", 0, -y / RelativeScale(warning))',
    'getglobal("RaidBossEmoteFrame")',
    'emote:SetPoint("TOP", warning, "BOTTOM", 0, -12 / RelativeScale(emote))',
    "C.OnWorld(PositionWarnings)",
    'watch:RegisterEvent("ZONE_CHANGED_NEW_AREA")',
    'watch:RegisterEvent("ZONE_CHANGED")',
    'watch:RegisterEvent("ZONE_CHANGED_INDOORS")',
    "C.RefreshDefaultRunBannerPosition()",
):
    assert token in THEME, f"Native warning layout is missing {token!r}"
assert 'UnregisterEvent(' not in THEME
assert 'RaidWarningFrame:AddMessage(' not in THEME
assert 'RaidBossEmoteFrame:AddMessage(' not in THEME

assert "Zone and subzone announcements remain entirely native" in ARCH
assert "Frames/NativeText.lua\nFrames/RunBanners.lua" in TOC
for token in (
    'AZS_RegisterBannerHandler', 'AZS_UnregisterBannerHandler',
    'C.TakeHud("banners")', 'C.ReleaseHud("banners")',
    'CreateFrame("MessageFrame", "ArcaneRunBanners", UIParent)',
    'C.Pal().title', 'frame:SetFading(true)', 'frame:SetJustifyH("CENTER")',
    'C.Movable(frame, "runBanners", "Run announcements", DefaultPosition)',
    'C.SetPartScale(frame, db.scale, false, true)', 'C.ApplyPos(mover)',
    'key = "runBanners"', 'setScale = function(v)',
    'C.NativeAnnouncementDepth() + 16',
    'function C.RefreshDefaultRunBannerPosition()',
    'not C.unlocked and not (type(positions) == "table" and positions.runBanners)',
):
    assert token in BANNERS, f"Run banner integration missing {token!r}"
assert 'SetScript("OnUpdate"' not in BANNERS
assert 'AZS_BANNERS' not in BANNERS, "do not replay past banners"
assert 'xp.text:SetPoint("CENTER", xp.frame, "CENTER", 0, 0)' in BAR
assert 'xp.text:SetWidth(xp.w)' in BAR
print("PASS run announcements own only the documented banner feed; move/scale and native MessageFrame fade")
print("PASS XP caption anchors to the true trough center in both axes")

print("PASS positive aura/cast and heal text use the known-good Arcane palette mapping")
print("PASS Blizzard's floating message creation, filtering, movement and fade remain native")
print("PASS NativeText.lua leaves zone announcements untouched and reserves clearance beneath their FontStrings for native and Arcane warnings")
print("PASS stock gameplay notices retain the known-good Arcane font and color treatment")
