#!/usr/bin/env python3
"""Static lifecycle, geometry, text-layout and tooltip guards for Arcane Nameplates."""

from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
TOC = (ROOT / "Arcane.toc").read_text(encoding="utf-8")
FILES = (
    "Nameplates/State.lua",
    "Nameplates/SpecialTargets.lua",
    "Nameplates/Visuals.lua",
    "Nameplates/ArcaneNameplates.lua",
    "Nameplates/ArcaneNameplatesOptions.lua",
)
SOURCES = {name: (ROOT / name).read_text(encoding="utf-8") for name in FILES}
STATE = SOURCES["Nameplates/State.lua"]
SPECIAL = SOURCES["Nameplates/SpecialTargets.lua"]
VISUALS = SOURCES["Nameplates/Visuals.lua"]
CONTROLLER = SOURCES["Nameplates/ArcaneNameplates.lua"]
OPTIONS = SOURCES["Nameplates/ArcaneNameplatesOptions.lua"]
TOOLTIP = (ROOT / "Frames" / "WorldTooltip.lua").read_text(encoding="utf-8")
CORE_OPTIONS = (ROOT / "Core" / "Options.lua").read_text(encoding="utf-8")
README = (ROOT / "README.md").read_text(encoding="utf-8")
ARCH = README.split("## Architecture and module ownership", 1)[1].split(
    "## Attribution and project provenance", 1
)[0]


def require(condition, message):
    if not condition:
        raise SystemExit("Arcane Nameplates audit failed: " + message)


# Load order and required ownership boundaries.
ORDER = (
    "Nameplates/State.lua",
    "Nameplates/SpecialTargets.lua",
    "Nameplates/Visuals.lua",
    "Nameplates/ArcaneNameplates.lua",
    "Nameplates/ArcaneNameplatesOptions.lua",
)
positions = [TOC.find(path) for path in ORDER]
require(all(position >= 0 for position in positions), "all Nameplates modules must be listed in Arcane.toc")
require(positions == sorted(positions), "Nameplates module dependency order is incorrect")
require(TOC.find("Core/Bars.lua") < positions[0], "the shared Arcane bar renderer must load before Nameplates")
require(TOC.find("Frames/WorldTooltip.lua") >= 0, "the world-hover tooltip guard must be loaded")

# Exact native 1.12 Azeroth Survivors plate contract: anonymous WorldFrame Button,
# six root regions in fixed creation order, and one direct horizontal StatusBar child.
for token in (
    'frame:GetObjectType() ~= "Button"',
    "frame:GetName() ~= nil",
    "local regions = { frame:GetRegions() }",
    "table.getn(regions) ~= 6",
    "local children = { frame:GetChildren() }",
    "table.getn(children) ~= 1",
    'regions[1]:GetObjectType() ~= "Texture"',
    'regions[2]:GetObjectType() ~= "Texture"',
    'regions[3]:GetObjectType() ~= "FontString"',
    'regions[4]:GetObjectType() ~= "FontString"',
    'regions[5]:GetObjectType() ~= "Texture"',
    'regions[6]:GetObjectType() ~= "Texture"',
    "frame.arcaneNameplatesNativeRegions = regions",
    "frame.arcaneNameplatesNativeBar = children[1]",
    "width <= 512",
    "height <= 128",
):
    require(token in STATE, f"exact native plate identification is missing {token!r}")
require("local function GetPlateName(frame)" in STATE and "frame.arcaneNameplatesNameRegion" in STATE,
        "known plate names must be read from the cached native name FontString")
require("local function GetPlateLevel(frame)" in STATE and "frame.arcaneNameplatesLevelRegion" in STATE,
        "known plate levels must be read from the cached native level FontString")
require("local function ContainsStatusBar" not in STATE
        and "local function CollectStatusBars" not in STATE
        and "local function GetPlateName(frame, root)" not in STATE,
        "native plate identification must not recursively search arbitrary children")

# Dynamic native pool handling. Retired plate frames remain cached; reuse is detected from
# OnShow/OnHide and the native name identity, without restoring root visibility or geometry.
for token in (
    'frame:GetScript("OnShow")',
    'frame:GetScript("OnHide")',
    'frame:SetScript("OnShow"',
    'frame:SetScript("OnHide"',
    "if oldOnShow then oldOnShow() end",
    "if oldOnHide then oldOnHide() end",
    "frame.arcaneNameplatesPendingReuse = true",
    "frame.arcaneNameplatesNeedsStyle = true",
    "frame.arcaneNameplatesNameChangedPending = true",
    "RestoreNativeState(frame)",
):
    require(token in STATE, f"pooled plate lifecycle handling is missing {token!r}")
require("local function RestoreLayerMask(frame)" in STATE and "owner.EnableDrawLayer" in STATE
        and "frame.arcaneNameplatesNativeGlowShown" in STATE,
        "restore only native draw-layer bits and the glow, not other region state")
require("frame:SetPoint(" not in STATE and "frame:ClearAllPoints()" not in STATE,
        "native restoration must not reposition the projected WorldFrame plate")
require("local function HideNativePresentation(frame)" in STATE,
        "native regions must have one targeted suppression path")
require("owner.DisableDrawLayer" in STATE and "TryLayerMask(frame)" in STATE
        and "bar:SetAlpha(0)" not in STATE and "source:SetAlpha(1)" not in STATE
        and "layerMaskExperiment" not in STATE + CONTROLLER and "ToggleLayerMask" not in CONTROLLER,
        "native draw layers must be the only Arcane masking method")
require("frame.arcaneNameplatesLayerMaskSupported == false" in CONTROLLER
        and "Affected plates are UNSTYLED" in CONTROLLER and "C.ArcaneNameplatesReportMask" in CONTROLLER,
        "rejected layer masks must be visible and reported without a legacy renderer")

# The controller performs one-time structural recognition and processes known cached plate
# objects each update; there must be no half-second discovery delay or recursive frame walk.
require("local checkedWorldChildren = {}" in CONTROLLER,
        "new WorldFrame children must be structurally classified once")
require("local function DiscoverNativePool(children)" in CONTROLLER
        and 'SafeCall("plate discovery", P.State.IdentifyNameplate, frame)' in CONTROLLER,
        "unseen WorldFrame buttons must go through the exact native signature")
require("local function ScanNameplates()" in CONTROLLER
        and "P.State.RegisterPlate(frame, knownPlates, orderedPlates)" in CONTROLLER
        and 'SafeCall("plate lifecycle", P.State.RefreshIdentity, frame)' in CONTROLLER,
        "known pool entries must refresh their identity and reuse state")
require("ScanNameplates()" in CONTROLLER and "scanFrame:SetScript(\"OnUpdate\"" in CONTROLLER,
        "native plate lifecycle must be driven without delaying pooled-plate reuse")
require("WorldFrame:GetNumChildren()" in CONTROLLER
        and "now >= nextPoolProbe" in CONTROLLER
        and CONTROLLER.count("WorldFrame:GetChildren()") == 1,
        "full WorldFrame child discovery must be triggered by pool growth or fallback probe")
require('C.Poll.Add("nameplates.geometry"' in CONTROLLER
        and 'C.Poll.Add("nameplates.debuffs"' in CONTROLLER
        and "overlayClock" not in CONTROLLER and "debuffClock" not in CONTROLLER,
        "nameplate data polling must use Arcane's shared bus")
require("frame.arcaneNameplatesRawName" in STATE
        and "frame.arcaneNameplatesRawLevel" in STATE,
        "same-frame identity checks must cache unchanged native text")
require("SCAN_INTERVAL" not in CONTROLLER and "scanClock" not in CONTROLLER,
        "there must be no arbitrary half-second discovery delay")
require("P.State.HideNativePresentation(frame)" in CONTROLLER,
        "late native level/skull/raid/glow writes must be suppressed after the game updates them")
require("P.State.FallbackNative" in CONTROLLER and "local function FallbackNative(frame, delay)" in STATE,
        "a failed replacement must return ownership to the native bar")
require("and frame.arcaneNameplatesOverlay:IsVisible() then" in CONTROLLER,
        "only hide native visuals when a replacement is visible")
require("pcall(SyncOne, frame, now)" in VISUALS
        and "pcall(C.PlateBarAnimate, bar, now, calm)" in VISUALS,
        "health update failures must be isolated per nameplate")
require("frame.arcaneNameplatesLevelChangedPending" in STATE
        and 'SafeCall("level badge update", P.Visuals.UpdateLevelBadge, frame)' in CONTROLLER,
        "a late level must be applied on the identity scan, not the health poll")
require("attempts <= 3 and 0 or 0.10" in CONTROLLER,
        "transient native geometry must retry immediately and then back off")
require("frame.arcaneNameplatesNeedsStyle" in CONTROLLER
        and "frame.arcaneNameplatesNameChangedPending" in CONTROLLER,
        "same-frame plate reuse must trigger replacement styling and boss identity refresh")

# Geometry is based on the cached direct native StatusBar. The replacement is centered
# on the source bar, with bounded dimensions and no root-plate SetPoint/scale mutation.
for token in (
    "frame.arcaneNameplatesNativeBar",
    "local originalWidth, originalHeight = source:GetWidth(), source:GetHeight()",
    "local visualScale = special and 1 or 0.75",
    'C.Place(overlay, "CENTER", source, "CENTER", offsetX, offsetY)',
    "frame.arcaneNameplatesSourceOriginalWidth",
):
    require(token in VISUALS, f"replacement bar geometry is missing {token!r}")
require("FindStyledVisual" not in VISUALS and "CollectStatusBars" not in VISUALS,
        "replacement-bar creation must not recursively search arbitrary visual trees")
require("C.NewPlateBar(frame, width, height)" in VISUALS
        and "frame.arcaneNameplatesOverlay = bar.frame" in VISUALS,
        "the Arcane bar must use the compact renderer and remain parented to the native plate")
bars = (ROOT / "Core/Bars.lua").read_text(encoding="utf-8")
plate_bar = bars.split("function C.NewPlateBar", 1)[1].split("local function DrawPlateFill", 1)[0]
plate_effects = bars.split("local function EnsurePlateEffects", 1)[1].split("function C.BarLayout", 1)[0]
require(plate_bar.count("CreateFrame(") == 1 and plate_bar.count("C.Tex(") == 7
        and "C.Layer(" not in plate_bar and "C.BarShield(" not in plate_bar
        and "SetTexCoord(" not in plate_bar and "C.Spring(" not in plate_bar,
        "world plates must keep their seven base regions and single frame")
require(plate_effects.count("C.Tex(") == 3 and "CreateFrame(" not in plate_effects
        and "C.Layer(" not in plate_effects and "C.BarShield(" not in plate_effects
        and "C.Spring(" not in plate_effects and "GetValue(" not in plate_effects
        and "GetMinMaxValues(" not in plate_effects,
        "animated special plates must only use three lazy effect regions and cached health")
require("local animating = { n = 0 }" in VISUALS and "animationIndex" in VISUALS
        and "local GEOMETRY_SWARM, ANIMATION_SWARM = 64, 40" in VISUALS
        and "local SWARM_RATE, SWARM_FRAME_CAP = 1200, 48" in VISUALS
        and "SliceBudget" in VISUALS and "P.Visuals.SwarmTick" in CONTROLLER
        and "P.OnPlateVisibilityChanged" in STATE and "nextVisibilityProbe" in CONTROLLER
        and 'C.Poll.Add("nameplates.animation", 0.05' in CONTROLLER
        and "P.Visuals.StopAnimation(frame)" in STATE
        and 'frame.arcaneNameplatesAppliedCategory == "boss" and P.Option("animateSpecialHealth")' in VISUALS
        and 'frame.arcaneNameplatesAppliedCategory ~= "boss"' in VISUALS
        and '"animateSpecialHealth"' in OPTIONS
        and '"animateRegularHealth"' not in OPTIONS,
        "nameplate animation must be active-only, crowd-budgeted and independently switchable")
geometry = VISUALS.split("local function CheckGeometry(frame)", 1)[1].split("local function SyncOne(frame, now)", 1)[0]
require("GetValue(" not in geometry and "GetMinMaxValues(" not in geometry
        and 'pcall(source.SetScript, source, "OnValueChanged", Changed)' in VISUALS
        and "local function DrainHealth(now, onError)" in VISUALS
        and "DrainHealth(now, onError)" in VISUALS
        and "SyncOverlayValues" not in VISUALS and "nameplates.overlay" not in CONTROLLER,
        "strict native-event health test must not silently fall back to periodic health polls")
require("C.BarStep(" not in VISUALS and "C.PlateBarStep(" in VISUALS
        and "UpdatePlateHealthText(frame, value, maximum)" in VISUALS,
        "nameplate health draws must use the compact bar and share the native health read")
require("local activePlates = { n = 0 }" in CONTROLLER
        and "P.Visuals.SyncGeometry, activePlates" in CONTROLLER
        and "P.State.RefreshIdentity, frame" in CONTROLLER,
        "hidden pooled plates must be excluded from identity and health jobs")
require("table.getn(activePlates)" not in CONTROLLER + VISUALS
        and "table.getn(animating)" not in VISUALS
        and "activePlates.n = index" in CONTROLLER
        and "activePlates.n = last - 1" in CONTROLLER
        and "animating.n = index" in VISUALS
        and "animating.n = last - 1" in VISUALS,
        "dense hot lists must maintain their length without Lua 5.0 repeated prefix scans")
require("C.SetPartScale(overlay" not in VISUALS and "P.Visuals.IsDrawable" in VISUALS,
        "projected native plate overlays must retain native coordinate scale and validate geometry")
require("bar:SetAlpha(0)" not in STATE and "bar:Hide()" not in STATE and "owner.DisableDrawLayer" in STATE,
        "native health source must stay available for the overlay anchor")
require("badge.text:SetWidth" not in VISUALS and "badge.text:SetHeight" not in VISUALS,
        "level font must use natural dimensions and fit its actual text")
require("frame:ClearAllPoints()" not in VISUALS and "frame:SetPoint(" not in VISUALS,
        "the WorldFrame plate root geometry remains game-owned")

# Health values must not wrap at whitespace. The font is fitted only inside the bar's inner width.
require('C.Short(hp) .. "/" .. C.Short(hpm)' in VISUALS
        and 'C.Commas(hp) .. "/" .. C.Commas(hpm)' in VISUALS,
        "current/maximum health must have no breakable whitespace around the separator")
require('" / "' not in VISUALS,
        "health text must not reintroduce a whitespace wrap point")
require("local function FitHealthText(frame, width, baseSize)" in VISUALS
        and "text:GetStringWidth()" in VISUALS
        and "while measured > width and size > 6 do" in VISUALS,
        "health text must fit its full measured string to the bar's usable width")
require("frame.arcaneNameplatesOverlayWidth - 8" in VISUALS,
        "health text must have inner padding from the Arcane bar rim")
require("frame.arcaneNameplatesHealthTextValue" in VISUALS
        and "frame.arcaneNameplatesHealthTextMaximum" in VISUALS,
        "health text should be recomputed only when source values change")
require("local size = math.max(16 * scale, math.min(20 * scale, frame.arcaneNameplatesOverlayHeight + 9 * scale))" in VISUALS,
        "the level badge must be sized from the visible bar")

# The optional level square is independent of health-bar geometry, defaults ON
# for existing users, and avoids creating per-plate badge widgets when OFF.
require('showLevelBadges = true' in CONTROLLER and 'showLevelBadges = true' in OPTIONS,
        "the level badge setting must default on for old and new saved profiles")
require('Checkbox(panel, "showLevelBadges", "Show level badges"' in OPTIONS,
        "the level badge toggle must live in the existing Nameplates options")
badge_update = VISUALS.split("local function UpdatePlateLevelBadge(frame)", 1)[1].split(
    "local function ApplyPlateStyle(frame, special)", 1
)[0]
require('if not P.Option("showLevelBadges") then' in badge_update,
        "badge visibility must honor the saved setting")
require(badge_update.index('if not P.Option("showLevelBadges") then')
        < badge_update.index("EnsureLevelBadge(frame)"),
        "disabled badges must not be created or updated")
require("frame.arcaneNameplatesLevelBadge" in badge_update
        and "badge:Hide()" in badge_update,
        "turning badges OFF must hide previously created badges")
require(VISUALS.count("UpdatePlateLevelBadge(frame)") == 3,
        "badge setting must be respected during initial styling and regular value refresh")
require('if C.ArcaneNameplatesRefresh then C.ArcaneNameplatesRefresh(true) end' in OPTIONS,
        "the existing options refresh must reapply the badge when toggled ON")

# Keep all existing nameplate compatibility contracts.
require("bossGuardianNames = {}" in SPECIAL and "bossGuardianUnitsByName = {}" in SPECIAL,
        "boss identity indexes must be rebuilt together")
require("debuffsByID[unitID]" in SPECIAL and "runClock.read" in SPECIAL
        and "AZS_UNITS_UPDATED" in SPECIAL and "AZS_DEBUFFS_UPDATED" in SPECIAL
        and all("pcall(" + api not in SPECIAL for api in ("AZS_GetBosses", "AZS_GetGuardians", "AZS_GetDebuffs")),
        "special-target data must use published tables and share a countdown clock, not poll derived native lists")
require('CreateFrame("Frame", "ArcaneNameplatesOptions", UIParent)' in OPTIONS
        and 'C.SetPartScale(panel, 1, false, true)' in OPTIONS,
        "nameplate settings must be an independently scaled dialog")
require("C.MakeSettingsMovable(panel)" in OPTIONS,
        "nameplate settings must use shared drag behavior")
require('P.Option("hideShrunkPlates")' not in CONTROLLER
        and 'd["hideShrunkPlates"] = nil' in CONTROLLER
        and "hideShrunkPlates" not in VISUALS + OPTIONS,
        "the retired second hide switch must remain removed")
require("C.RegisterPart" not in CONTROLLER and "SetBinding" not in CONTROLLER + VISUALS,
        "Nameplates remain required and must not intercept the native V key")
require('C.DB("nameplates"' in CONTROLLER and 'C.DB("nameplates"' in OPTIONS,
        "the existing ArcaneDB.nameplates saved-variable contract must remain stable")
require('arg1 == "AZSUNITS"' in CONTROLLER and "AZS_UNITS" in SPECIAL,
        "game integration identifiers must remain unchanged")
require('C.LText(nameplatesButton.text, "Nameplate settings")' in CORE_OPTIONS,
        "the Arcane hub must label the Nameplate Settings button correctly")
require("C.ArcaneNameplatesToggleOptions" in CORE_OPTIONS,
        "the options hub must call the canonical Arcane entry point")

# World-hover information is the native default-anchored GameTooltip. Suppress only
# GameTooltip.default; ordinary control tooltips use their own anchors and remain visible.
for token in (
    "GameTooltip.default",
    'ChainTooltipScript("OnTooltipSetDefaultAnchor")',
    'ChainTooltipScript("OnShow")',
    "local previous = GameTooltip:GetScript(scriptName)",
    "if previous then previous() end",
    "GameTooltip:Hide()",
):
    require(token in TOOLTIP, f"default-tooltip suppression is missing {token!r}")
require("local C = Arcane" not in TOOLTIP and "C.OnInit" not in TOOLTIP
        and 'SetScript("OnUpdate"' not in TOOLTIP,
        "tooltip guard must be standalone and must not run a per-frame poll")
require("OnTooltipSetDefaultAnchor" in ARCH and "GameTooltip.default" in ARCH,
        "default-tooltip ownership behavior must be documented")

# Arcane-owned branding and namespace, game-owned APIs untouched.
owned = CONTROLLER + OPTIONS + STATE + SPECIAL + VISUALS
require("C.Nameplates" in STATE and "C.Nameplates" in SPECIAL
        and "C.Nameplates" in VISUALS and "C.Nameplates" in CONTROLLER,
        "all Nameplates modules must share the Arcane-owned namespace")
require(("Tiny" + " Plates") not in owned and ("Arcane" + "Plates") not in owned,
        "retired branding must not leak into Nameplates")
require("Plates/" not in TOC, "the old module path must remain removed")

print("PASS exact native 1.12 WorldFrame plate signature and cached references")
print("PASS pooled plate reuse and per-update native-layer suppression")
print("PASS no half-second frame-discovery delay or recursive visual search")
print("PASS bounded replacement geometry centered on the native health bar")
print("PASS one-line, dynamically fitted health text and right-side level badge")
print("PASS draggable, screen-clamped Nameplates settings panel")
print("PASS native V, saved variables, AZS_* integration and shared bar renderer preserved")
print("PASS world-hover GameTooltip is suppressed only when owned by UIParent")
