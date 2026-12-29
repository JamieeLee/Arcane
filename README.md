# Arcane UI

**Current release: v0.8.8-beta.1**

A clean, smooth HUD for **Azeroth Survivors** ([wow.aethus.pl](https://wow.aethus.pl)), the World of Warcraft 1.12 roguelike. Everything is drawn in one look (dark glass, a gold rail, the timer's metal) and steps aside while you pick your cards.

## Preview

![Arcane UI running in Azeroth Survivors](docs/images/ArcaneUI.png)

## What's in it

- **Boss timer:** a themed countdown to each boss, with the run's time.
- **Arcane Nameplates:** Arcane's built-in replacement for the game's enemy plates, with 75%-size regular bars, Arcane's shared FRIZQT typography, one-line health values and a right-side enemy-level badge. Bosses and guardians keep their full-size styling and debuffs below. The game's **V** key controls plate visibility, and Arcane's replacement follows it. Its settings window is draggable like the other Arcane submenus. Regular enemies use the original red gradient and direct event-driven fill; boss and guardian world plates are also static by default and can optionally animate using an independent settings toggle.
- **Boss and mini-boss bars:** animated red bars with real health numbers and debuffs, using the same global scale baseline as the rest of Arcane. Guardians sit in compact pairs below full-width bosses, with the name above each bar and HP/percent on the bar. Very narrow layouts use single full-width guardians instead of squeezing the labels.
- **Skulls and cache markers:** a horned skull with red eyes floats over each boss, a plainer one over each awake guardian, and a glowing gold chest marks every cache waiting on the field. Markers scale with distance and fade when their target is gone; cache markers share the Boss skulls toggle.
- **Party shields:** detected absorbs show as a glass-and-stripe overlay on each party health bar.
- **Pet bar:** larger summon portraits, smooth bronze rings matching the player frame, compact ability icons and live hit values. Default party frames follow the pet group; custom positions remain independent.
- **Downed friends (co-op):** a warning and a sound when a friend goes down, a glowing mark with their class crest where you can revive them, and an arrow at the screen's edge with the distance while they're off it.
- **Unified UI:** one permanent class-themed HUD with bronze metal, all eighteen original class emblems at Hunter-calibrated visible ring sizes and shared anchors, class-engraved rails and class jewels. The level/XP caption is centered in the trough. Rogue jewels have a clearer metallic-gold accent. Skills, jewelry and XP use the same renderer for keyboard and controller.
- **Kills, gold and cache:** in the panel; hover for what each gives.
- **Loot pop-up:** each drop appears with its icon, name and rarity color; earned marks appear as their own notification. Up to three stack, and the game's own pop-up returns when Loot is turned off.
- **Stored level-ups:** Arcane's checkbox controls and mirrors the game's actual Store Level-Ups setting. When enabled, a glowing Level Up! button shows how many choices wait; its default position follows the actual top center jewel of the complete skill-bar rail, including the tally extension and emblem inset. The box uses metallic gold rails and the four corner diamonds use the same class gem palette as the action bar. The left side displays the live Open Level-Ups binding if one is assigned; the red gem retains the stored count.
- **Damage meter:** Damage Done, Healing Done, Boss Damage, Party DPS (with each member's best skill and optional click-to-view skill breakdown) and Damage Taken, with icons, per second and shares. Resizable from any edge.
- **Luck medallion:** your luck and the odds of a Rare, Epic or Legendary card.
- **Minimap:** a metal ring, your local time, the caches and the guardians' lairs (with the time until each empty lair fills); cache and lair pins fade when they overlap your arrow. The **A** button on its edge opens Arcane Options; use the **Luck** and **Damage meter** toggles in that menu to show or hide those windows. The unused stock **M** world-map shortcut is suppressed while Arcane is loaded, without overwriting saved or custom keybindings.
- **Character window:** gear slots lit in their rarity color and your run's stats grouped beside it (zeros dimmed, changes flashing); its Talents tab opens Arcane UI's talent window (your trees, points and learned talents with their ranks).
- **Standalone Stats window:** independently track the run's 29 stats in customizable groups; choose which values appear and see changes flash green or red.
- **Chat:** dressed to match, and kept clear of the skill bar's class ornaments.
- **Damage numbers:** calm and readable; a spell hitting a crowd adds up into one number a second, and a number that keeps stacking grows. Pick a **look** in their options (`/Arcane numbers`): **Custom** (your own font and critical-hit backdrop), **Elemental** (every spell school in its color, and each school's crit in its own letters, colors and burst), **Comic**, **Royal** or **Grim**. Royal is the default for new number profiles and Reset: the four plaque jewels follow the shared class palette. The Royal-only jewel toggle keeps the original gold diamonds available, and existing saved looks and custom picks are preserved. A look's crits shimmer between two colors and land in a flash of light.
- **FPS display:** an Arcane-owned readout inside the standard movable-frame system, with a larger grab target in Move frames mode. Toggle it from Arcane Options; Ctrl+R is disabled while Arcane is loaded.
- **Run announcements:** a movable and resizable Arcane-styled banner feed keeps gameplay announcements below the native zone-title lane while preserving native fallback.
- **Native game text:** positive buff/cast and healing feedback use Arcane's known-good text colors and font. Zone announcements such as “Tower of Azora” remain completely original; gameplay notices keep their existing Arcane theme.
- **Damage-number customization:** six optional custom typefaces and nine selectable critical-hit backdrops (Flame, Frost, Arcane, Holy, Shadow, Storm, Steel, Burst and Gilded); existing Custom settings remain unchanged.
- **Run summary:** when a run ends, your time, level, kills, bosses, damage dealt and taken, gold and caches appear on one panel. In co-op, the summary keeps its initial results while teammates continue fighting; closing it stays effective until a new outcome or run.

Every optional HUD part can be turned on or off, sized and moved. UI Scale adjusts the entire Arcane interface; 100% is calibrated to the familiar compact layout, and the HUD Size and individual part scales are independent of it and the game's UI Scale. Arcane Nameplates follows the game's native **V** visibility control instead of adding a second toggle.

**Languages:** English, French, German, Spanish, Portuguese, Chinese, Russian, Japanese, Korean, Polish and Turkish, picked from the options or with `/Arcane language`.

## Repository layout and packaging

The addon's load map, `Arcane.toc`, stays at the repository root. Lua modules are grouped by responsibility under `Core/`, `Timer/`, `Numbers/`, `SkillBar/`, `Frames/`, `Minimap/`, `Windows/`, `Nameplates/`, `Loot/` and `Locales/`. `Art/` and `Fonts/` also stay at the addon root so the game's existing asset paths remain unchanged. The repository itself is not the install folder. For a release ZIP, place the root files and all module and asset folders inside a top-level folder named `Arcane/`, then zip that folder. The ZIP must open to `Arcane/Arcane.toc` — never a branch-named folder such as `Arcane-main/`.

The installer asset for this version is named `ArcaneV0.8.8-beta.1.zip`. The complete release history and detailed version notes are embedded below in this README. The tag publisher extracts the matching version section from this document for each GitHub Release. GitHub Actions runs the architecture and regression audits, compiles every Lua chunk with Lua 5.1, runs the runtime regressions in upstream Lua 5.0, and builds an installable test ZIP for pull requests and supported branch pushes. Merging a change into `main` only runs the audits and builds a test installer, without creating a tag or a release page. **Releases require your manual approval after in-game testing:** open GitHub Actions, choose **Arcane QA and Manual Release**, select **Run workflow** on `main`, and click **Run workflow**. That one approval runs the full checks again and, only if they pass, creates the matching version tag, publishes the release notes from this README, and attaches the verified ZIP. A tag already belonging to an older commit cannot be moved; bump the version for the next release. Rerunning the approved workflow can repair a release for the exact same tagged commit. These automated checks do not replace a live test in the client's Lua 5.0 runtime.

## Install

1. Download the latest stable version from [Releases](../../releases). To try a development build, use the matching CI test artifact instead.
2. Unzip it into your game's `Interface/AddOns` folder. You should end up with `Interface/AddOns/Arcane/Arcane.toc`.
3. The folder must stay named `Arcane`: the game loads it by that name, and your settings are kept under it.

## Commands

| Command | What it does |
| --- | --- |
| `/Arcane` | Opens the options (or click the **A** on the minimap's edge) |
| `/Arcane move`, `/Arcane lock` | Frees the frames to drag them, then locks them |
| `/Arcane reset` | Puts every frame back in its place |
| `/Arcane language <code>` | Picks the language (`auto` follows the game) |
| `/Arcane timer ...`, `/Arcane numbers ...` | The boss timer's and damage numbers' own settings |
| `/Arcane <part> on/off` | Turns a part on or off |
| `/Arcane talents` | Opens the talent window |
| `/Arcane stutter` | Start/stop a session-only frame-gap and callback timing sample |
| `/Arcane probe` | Prints what the game gives addons, for reporting what's missing |

## Project workflow, QA and collaboration

### Product direction and UX consolidation

- Maintain one coherent, class-themed default UX with independent global and per-part sizing. Retire unused renderers and assets after their shared feature dependencies are migrated; preserve active settings and keep history in Git.
- Do not let minor polish or theoretical edge cases indefinitely displace finishing the UX.

### Bug-priority buckets

Every audit finding, bug report and proposed cleanup should receive a severity and a short reason. Severity is based on real impact, frequency, reproducibility, scope and fix cost—not merely whether a defect is technically possible.

| Priority | Meaning | Typical examples |
| --- | --- | --- |
| **P0 — Critical** | Fix immediately. | Crashes, corrupted saved settings, broken core behavior, serious co-op failures, or an issue that makes the addon/gameplay unusable. |
| **P1 — High** | Fix before the next release. | Common feature failures, major visual/layout breakage, native UI not being restored, or meaningful performance/regression problems. |
| **P2 — Normal** | Schedule and fix as part of normal development. | Less frequent functional bugs, a feature behaving incorrectly in a specific class/zone/state, or recoverable usability problems. |
| **P3 — Edge case / polish** | Backlog unless cheap and safe to resolve. | Extremely rare combinations, harmless cosmetic imperfections, theoretical lifecycle concerns, and low-impact refinements. |

A rare issue is still worth fixing when the correction is cheap, safe and well understood. A speculative issue that requires a multi-day investigation but has negligible impact stays in P3 until evidence justifies the effort. Do not spend days chasing a one-in-a-billion scenario while higher-priority work remains.

### Manual release approval

1. Merge reviewed code to `main` after CI passes. The Actions run produces a **test ZIP artifact**, not a public GitHub Release.
2. Download the `Arcane-vVERSION-test-COMMIT` artifact from the successful **Arcane QA and Manual Release** run and install the `ArcaneVVERSION.zip` inside it. Test the changes in-game before publishing.
3. When you approve the build, open **Actions → Arcane QA and Manual Release → Run workflow**, select the **main** branch, and click **Run workflow**. This is the publish button.
4. The approval run repeats the audits, Lua syntax checks and ZIP verification. Only a successful run can create the new `vVERSION` tag, GitHub Release page and `ArcaneVVERSION.zip` release asset. If the version was already tagged to different code, the job fails instead of replacing the tag.

**Never release automatically on merge or by pushing a tag.** Without an explicit button click, Actions only builds and tests.

### Test proportionally to risk

- Prefer behavioral checks that exercise real outcomes: lifecycle transitions, saved settings, missing APIs, error responses, restoration, repeated runs and edge conditions.
- Static audits are useful for enforcing architecture, compatibility and explicit contracts, but they should not be mistaken for proof that runtime behavior works.
- A narrowly scoped trigger fix does not automatically require retesting every unrelated feature. Use the existing behavior, the code path changed, and visible evidence to decide how much additional testing is warranted.
- When a change rewrites a process, alters shared infrastructure, changes saved data, or affects native ownership, expand the test scope accordingly.
- Ask for an in-game test only when CI, mocks or code-level evidence cannot establish the behavior. Keep manual test requests focused and manageable.
- Code audits and after-action reports are part of normal QA. Record what changed, what was checked, what passed, what remains uncertain, and any follow-up findings.

### Development and review workflow

1. Inspect the current repository state, load order and owning module before changing code.
2. Agree on the behavior being changed and keep the patch scoped to that behavior.
3. Review the complete diff critically. No contributor's code—including AI-generated code—is gospel.
4. Run relevant audits, compilation, packaging and CI. Distinguish static/syntax validation from actual Lua 5.0 runtime testing.
5. Review the results and produce a short after-action report with severity-ranked follow-ups.
6. Work through pull requests. Do not push changes directly to `main`, merge a PR, create a release tag or publish a release unless explicitly asked.
7. Preserve project history and contributor attribution. Do not rewrite or strip authorship metadata without an explicit decision.

### Working together

- The developer may describe intended behavior informally or use approximate technical wording. Focus on the intended result; do not mistake wording or spelling for lack of technical understanding.
- Translate an unclear request into a concrete technical interpretation and state the assumption before making a consequential change. Ask one targeted question only when ambiguity changes the implementation.
- Explain findings plainly and directly. Identify what failed, where it failed, why it matters and what the proposed fix changes.
- Treat AI tools as tools. Judge the resulting code, architecture, review and tests—not the name of the model used to produce it.
- Keep the process sustainable. Prefer one well-scoped task at a time, automated checks that reduce repeated manual work, and clear evidence over large ceremonial test checklists.

### Technical contracts

- `Arcane.toc` is the authoritative load list and load order.
- The addon targets Azeroth Survivors 1.12.1 and the client's Lua 5.0 runtime.
- CI includes Lua 5.1 syntax/chunk checks and executes runtime regressions and production syntax checks in a pinned, genuine Lua 5.0 interpreter. The mocked client APIs still require live testing.
- Preserve existing saved-variable keys and user settings. A new default anchor must not overwrite a user's saved position.
- Do not call `SaveBindings` or otherwise persist temporary key-binding changes. Only change the exact stock action the feature intends to suppress; leave custom user bindings alone.
- Keep shared lifecycle behavior in the existing shared helpers and feature-specific behavior with its owning module. Avoid rebuilding a monolith or adding abstractions without a real shared contract.
- Validate both the patch and the resulting install package. Retain artwork, fonts and their original license notices.

### Documentation rule — one Markdown file

**`README.md` is the only Markdown document in this repository and the single source of truth for project documentation.**

- Put product overview, install instructions, architecture, attribution/provenance, release history, roadmap, QA standards and project handoff information in this file.
- For a new release, update the version in `Core.lua`, `Arcane.toc`, and the README's current version and installer name, then add the dated changelog entry at the top of the embedded release-history section. CI builds a test ZIP on the release-ready PR and again when merged to `main`. Test that artifact in-game; **do not create a public release until you manually select Actions → Arcane QA and Manual Release → Run workflow on `main`**. That single approval reruns the checks and publishes the tag, installer ZIP and release page. Do not create another Markdown file.
- Update the architecture and working-agreement sections in place when they change. Keep one current description rather than creating another handoff, audit summary or architecture document.
- Do not add other Markdown files. CI enforces this rule.
- Required third-party license notices remain separate plain-text files where the license requires them. The packaged attribution summary is `ATTRIBUTION.txt`, not another Markdown document.

## Architecture and module ownership

This document describes the source layout and the runtime rules behind it. The addon targets the Azeroth Survivors 1.12.1 client and its Lua 5.0 runtime.

### Runtime entry point

- `Arcane.toc` is the authoritative file list and load order. Do not rely on folder enumeration or alphabetical ordering.
- `Core.lua` creates the global `Arcane` namespace and the stable asset/font paths.
- Files under `Core/` add shared services. `Core/Startup.lua` is deliberately last among Core modules so the card-screen handler and all registered services exist before startup callbacks run.
- Localized dictionaries load after Core localization, before feature modules use them.
- Feature modules register their initialization callbacks while their files load. The client dispatches initialization after the addon files have loaded.

### Folder ownership

| Folder | Responsibility |
| --- | --- |
| `Core/` | Shared math, drawing, language/font handling, saved settings, stock-HUD handoff, bars, sizing, panels, safe calls, movement, options, commands, cards and shared unit-frame helpers. |
| `Locales/` | English source strings and translated dictionaries. |
| `Timer/` | Boss timer data and its renderer/controller. |
| `Numbers/` | Damage-number configuration, looks, combat intake, icons, labels, world anchors, layout, culling, placement, animation, lifecycle, options and commands. |
| `SkillBar/` | Class/style data, visual style controller and the skill-slot/XP renderer. |
| `Frames/` | Bosses, skulls, the player frame, party, downed-player and stored-level-up frames, native FPS readout, stock notifications and native text styling. |
| `Minimap/` | Minimap presentation, edge button, cache pins and lair pins. |
| `Windows/` | Tally, meter, damage/healing, pets, luck, summary, character, stats, talents and chat windows. |
| `Nameplates/` | Arcane Nameplates replacement and its options. |
| `Loot/` | Loot-set data and loot notifications. |

### Shared components

Shared behavior belongs to one owner under `Core/`; feature modules should call it rather than copy it. For example, the player and party frames use `Core/UnitFrames.lua` for health-number formatting, unit-event routing and the mana/rage/focus/energy palettes.

Use a shared helper when the behavior and its contract are genuinely the same. Do not merge controls that only look similar but have different interaction, lifecycle or visual requirements. Keep feature-specific tuning close to the feature that owns it.

### Load-order and compatibility rules

- Keep `Art/` and `Fonts/` at the addon root. `Arcane.ART` and existing game texture paths depend on those locations; this refactor does not move or rename assets.
- Use paths relative to the addon folder in `Arcane.toc`. Add each Lua file explicitly and in dependency order.
- Target Lua 5.0: use `table.getn`, `string.find` captures and `math.mod` where needed. Do not introduce newer syntax or APIs.
- Keep each loaded Lua chunk below the 200 file-scope-local limit.
- Keep game-facing frame names, saved-variable keys, slash commands, asset paths and public `Arcane.*` integration points stable unless a behavior change is intentional.
- When extracting code, preserve the original statements and lexical locals first. Move one responsibility at a time; do not mix a structural move with a visual redesign.
- Run the repository architecture audits, Lua 5.1 compilation and native Lua 5.0 runtime regressions. Test actual widget and API integration in the live client.

### Next candidates for smaller modules

The largest remaining feature files are candidates for later, isolated extractions: `Timer/Timer.lua`, `Windows/Meter.lua` and `Windows/Character.lua`. Each owns a coherent feature but may still contain internal responsibilities worth separating when the boundaries are clear. Split those by data intake, presentation, interaction and lifecycle only when the boundaries can be kept explicit and the live client can verify the result.

### Arcane Nameplates

Arcane Nameplates is split by responsibility rather than by individual helper:
- `Nameplates/State.lua` owns native plate discovery, child-state snapshots and safe visibility restoration.
- `Nameplates/SpecialTargets.lua` owns boss/guardian identity and debuff presentation.
- `Nameplates/Visuals.lua` owns replacement bars, labels and plate styling.
- `Nameplates/ArcaneNameplates.lua` owns cached pool registration, same-update reuse styling, native-region suppression and addon lifecycle.
- `Nameplates/ArcaneNameplatesOptions.lua` owns the settings UI and saved option access.

The controller delegates to these modules in TOC order. The Nameplates settings window is a movable child of the Arcane Options hub: drag its open background with the left mouse button to reposition it, and it stays clamped to the screen while still following the hub's show/hide lifecycle. This matches the movement behavior of the Timer and Damage Numbers settings subwindows. Arcane Nameplates is Arcane's default enemy-plate renderer. The development diagnostic `/arcane platecompare` temporarily hands rendering back to the game, without changing saved settings or V. The game's native `V` command owns enemy-plate visibility. Azeroth Survivors creates anonymous `Button` children under `WorldFrame`, hides retired plates, and reuses free pool slots. The Arcane replacement bar is parented to the same button, so it follows the game's show/hide state without binding or overriding `V`. The registry is therefore bounded by the game's high-water plate pool; no guessed cleanup timer is needed. There is no second hide checkbox. If replacement styling, projected geometry or health updates fail, the native health bar and current level remain available while Arcane retries, without intercepting V.

Arcane-owned code uses the `C.Nameplates` namespace and `arcaneNameplates*` frame state. The existing `ArcaneDB.nameplates` saved-settings key is intentionally retained so upgrades keep custom colors and display preferences. `AZSUNITS`, `AZS_UNITS` and the other `AZS_*` names belong to Azeroth Survivors and must remain unchanged; they are integration contracts, not Arcane branding.


Arcane Nameplates does not own the `WorldFrame` plate root's dimensions, scale or projected position. Azeroth Survivors updates the root anchor as units move; Arcane Nameplates anchors its overlay to the live native health bar, leaves that bar shown with its game-owned alpha and disables the native draw layers only after the replacement has resolved a nearby drawable position. The nameplate renderer resizes its own dimensions and text in native-relative units instead of changing the scale of projected frames; at Arcane UI Scale 100%, it preserves the original plate proportions. The level badge uses natural FontString dimensions to avoid clipped digits, and a changed native level updates the badge on the same identity scan rather than waiting for the health poll. A newly visible plate with temporarily unavailable health or projection gets a few immediate retries before backing off, while actual Lua errors retain the slower fallback. Boss debuff labels resize with their icons, without adding the calibrated HUD multiplier to world-space plates.

### Native text styling

`Frames/NativeText.lua` styles only the game's existing floating combat-text categories for positive spell/aura messages and healing. It uses the same `C.Pal()` title/accent mapping as the known-good reference build. Blizzard still creates each message, applies its own visibility flags and filters, chooses the message type, moves the text, and runs the original animation/fade. Arcane does not replace `CombatText_AddMessage`, `CombatText_OnEvent` or the client's update function.

**Zone and subzone announcements remain entirely native.** The announcement layout reads the actual zone, territory and subzone FontString bounds and their owner's effective scale, reserving the full three-line splash even before it appears. Arcane does not change or hook `ZoneTextString`, `SubZoneTextString`, `ZoneTextFrame`, `SubZoneTextFrame` or `SetZoneText`. The game owns their original wording, font, exact size, contextual fill color, position and fade. No outline, banner, trim, background or other Arcane decoration is added.

`Frames/StockErrors.lua` retains the known-good treatment for the game's separate `UIErrorsFrame` gameplay-notification feed: Arcane typography and the active `C.Pal().title` color. Lua script errors are separate from this gameplay-notification feed. Live-client testing remains necessary in Azeroth Survivors 1.12.1 / Lua 5.0.


`Frames/RunBanners.lua` handles the separate, native Azeroth Survivors run-banner feed (including large red boss events) via the public `AZS_RegisterBannerHandler` / `AZS_UnregisterBannerHandler` and `AZS_SetHudShown("banners", ...)` API. The localized text goes into Arcane's native MessageFrame with the common gold text palette and outline, below the cream raid/boss warnings and native location text by default. Native wrapping, stacking and fade run in the client; no Lua animation driver, reconstructed messages or history replay. The **Run announcements** option has an independent scale and a saved Move frames position; it also follows UI Scale. Turning the option off restores stock banners. The native HUD is hidden only after successful subscription and usable font setup, with native fallback on unavailable APIs or renderer failure. The legacy cream warnings retain their original wording, timing and color, and are positioned underneath the entire reserved location splash. The gold run feed follows their lower edge. The layout refreshes on location and display changes, and never overrides a saved run-banner position. No new per-frame layout work or message replay.

Source contract: [Azeroth Survivors addon API — banners](https://github.com/HejAsh/azeroth-survivors-addon-skill/blob/main/azeroth-survivors-addon/references/api.md); independent documentation of the two native display paths: [SurvivorsDragonUi run banners](https://github.com/migwynkriid13/SurvivorsDragonUi/blob/main/docs/RUN-BANNERS.md). No third-party code copied. The XP caption is horizontally and vertically centered on the actual XP trough, with its width following the trough.

### Nameplate sizing and level badge

Regular Arcane Nameplates replacement bars use 75% of the native health-bar width and height (the previous regular scale was 50%). The health FontString is constrained to the bar's inner width so current/maximum health stays inside the bar rather than spilling past its edges.

World-space health bars use a compact renderer with the same metal rim, three-stop fill, gloss, dimensions and native-relative anchors. Only recognized boss/guardian plates optionally allocate three lazy regions for the damage trail, moving sheen and spark; regular plates stay direct and settled plates perform no animation writes. Visible name and level changes still take effect on the same UI update. An event-maintained active list avoids visiting the hidden high-water pool every frame, with a 100 ms **visibility-only** reconciliation. Health changes now enter an experimental FIFO queue through the native StatusBar `OnValueChanged` callback, preserving existing native hooks. A pending plate is sampled only once even if it receives multiple hits, with a burst cap of 48 and sustained budget of 1,200 samples per second. No periodic health polling or missed-event recovery is enabled in this strict development test; initial styling, reuse and actual geometry changes still read current native health. Geometry and palette maintenance are independent (250 ms in small fights, staggered at approximately 3 Hz per plate in crowds); animation remains active-only and crowd-budgeted. Boss debuff metadata retains its own 250 ms poll. Use `/arcane plateevents` for live callback and sample counts, and `/arcane platecompare` to manually compare native rendering.

The Lua 5.1 swarm regression models 150 active enemies (names, health and levels enabled), 500 hidden pool entries, and 120 UI updates/second. Compared with the prior v0.8.1 candidate, it creates 300 rather than 900 replacement frames and 1,350 rather than 2,250 textures. Stationary health reads fall from 3,000 to 1,500 per simulated second, flowing texture-coordinate writes from 1,500 to zero, and the rapid reuse scenario makes four rather than 120 boss API calls. This measures Lua/client API operations under a controlled mock, not live engine FPS; compare live FPS in Onyxia's Lair for the actual performance impact.

The native 1.12 nameplate exposes its level as a numeric root FontString, separate from the name. `Nameplates/State.lua` reads and caches that value before the native labels are hidden, refreshing it as pooled plates are reused. `Nameplates/Visuals.lua` displays it in a compact square glass-and-metal badge attached to the right side of the replacement bar. The badge uses the shared Arcane `rim`, `trough` and `title` palette and is parented to the replacement overlay, so it follows the game's native V visibility and pooled-frame lifecycle. If the native plate has no numeric level, the badge stays hidden.

The WorldFrame plate's root size, scale, projected position and anchor remain game-owned; Arcane only enlarges its child replacement visual.


### Nameplate lifecycle and hover tooltip

The native Azeroth Survivors plate is recognized by its actual 1.12 structure: an anonymous `Button` under `WorldFrame`, six root regions in the game's creation order (border Texture, glow Texture, name FontString, level FontString, skull Texture, raid Texture), and one direct horizontal health `StatusBar`. `Nameplates/State.lua` validates that signature once and caches the native region and StatusBar references. It does not recursively search arbitrary descendants for a name and a wide StatusBar. Frames that do not match the native signature are ignored.

The native pool is dynamic. Arcane registers hidden pool entries before first use, chains their existing `OnShow` and `OnHide` handlers without discarding them, and refreshes cached frame identities during the plate driver. On reuse, it restores the three native draw-layer bits and the hover glow, invalidates the old identity, reapplies the new plate style, and masks the native artwork using the validated draw layers. A temporary geometry failure restores unmodified native presentation until the same renderer is ready. A rejected native layer signature or API is explicitly reported and the plate remains unstyled, with no legacy masking or repeated attempts. The WorldFrame root's size, scale, position and visibility remain game-owned. The controller no longer waits half a second to recognize a new plate.

The replacement bar is centered on the cached native health StatusBar rather than converting a bottom-left anchor into a center offset. Its dimensions are bounded to the native StatusBar's expected range. Health text has no whitespace break around its separator and is measured/fitted against the bar's inner width, preventing current/maximum values from wrapping into two rows. The regular-bar scale and right-side enemy-level badge behavior remain unchanged.

`Frames/WorldTooltip.lua` is a standalone guard for the persistent default-anchored world-hover `GameTooltip`. It chains the existing `OnTooltipSetDefaultAnchor` and `OnShow` scripts, then hides the tooltip only when the native `GameTooltip.default` flag is set. Ordinary control tooltips use their normal non-default anchors and remain available. The guard does not depend on Arcane's startup table and does not run a per-frame polling script.


### Skill-bar center ornaments

The top and bottom center diamonds are anchored to their respective panel rail textures (root.deco.railT and root.deco.railB), with small opposite vertical offsets to compensate for transparent art padding and align the diamond centers to the visible gold stripes. This calibrated placement applies to all nine classes in the unified HUD. Because the rails span the outer panel, both diamonds remain horizontally centered on the complete visible bar as the kills/gold/cache tally dock expands or contracts.

## Attribution and project provenance

Arcane is an independent continuation and rework initialized from the CreedUI for Azeroth Survivors codebase in JamieeLee's fork:

- Upstream project: https://github.com/CreedASui/CreedUI-for-AS-
- Working source fork used as the starting point: https://github.com/JamieeLee/CreedUI-for-AS-

The repository was copied into a separate project rather than created as another GitHub fork. Existing source code, artwork and assets were retained as the starting foundation and have been rebranded and modified. Original authorship and any applicable terms for upstream material remain with their respective rights holders. This note records provenance; it does not grant or change any license.

The bundled font files are modified versions of Lora and Noto Sans CJK. Their detailed copyright and SIL Open Font License notices are retained in [Fonts/LICENSE.txt](Fonts/LICENSE.txt).

### Nameplate integration

The Arcane Nameplates feature adapts the MIT-licensed nameplate implementation by Valorless from [Valorless/ASTinyPlates](https://github.com/Valorless/ASTinyPlates). Its runtime code, settings, frame identifiers and saved-variable keys have been integrated into Arcane's own namespace and options system. The original MIT notice is retained in [ArcaneNameplates-LICENSE.txt](ArcaneNameplates-LICENSE.txt). This credit records source provenance; it does not imply that the upstream project is part of or endorses Arcane.

### Class skill-bar artwork

The nine-class skill-bar treatment reuses the class emblems, crests and rail textures from the synced `JamieeLee/CreedUI-for-AS-` working base. Those assets retain the same project provenance and original rights notices described above; Arcane keeps its own panel branding, slot renderer and settings namespace.

The retired Classic, Hybrid and Controller artwork remains in Git history, not in the active package. The original paired class emblems and rails and the circular pet backing remain in use. Pets reuse the smooth bronze player portrait ring.

### Damage-number fonts and critical-hit artwork

The optional damage-number font choices include six bundled fonts adapted from the corresponding open font releases. Their original copyright notices and SIL Open Font License terms are retained in [Fonts/NumberFonts-LICENSE.txt](Fonts/NumberFonts-LICENSE.txt); the font files are not relicensed by Arcane.

The optional critical-hit backdrops reuse six effect textures from the synced Creed working base. Three more (Steel, Burst and Gilded) are original artwork drawn for Arcane by `tools/build_crit_backdrops.py`. They are only used behind critical damage numbers when selected; they do not recolor Arcane's panels, bars, medallions, or overall bronze/gold theme. Royal also has nine pre-rendered Gilded variants generated from the existing shared class jewel palette in `SkillBar/StylesData.lua`. Only the four jewel faces differ; the original Gilded art, backdrop alpha and dimensions, gold frame, glow, font and animation are unchanged. The renderer chooses the class texture when the shared palette stamp changes and reuses the same pooled backdrop region, without adding any per-crit textures or polling.

## Consolidated release history

For every new beta or release, increment the version beyond the last stable tag; use `-beta.N` for test builds, and do not reuse a published tag. Add each new release as a dated section at the top of this embedded history. GitHub Actions extracts the matching versioned section from this README when publishing a tag.

<!-- RELEASE_HISTORY_BEGIN -->

### v0.8.8-beta.1 — December 29, 2026

**Experimental transition-stutter diagnostic (development only)**

- Preserves the v0.8.7 nameplate renderer, event lifecycle and gameplay behavior.
- `/arcane stutter` starts and stops a session-only timing sample: adaptive frame-gap counts, worst gaps and exclusive per-driver / shared-poll-job timings using the native profiler clock.
- No active sampling, per-frame timers, logging, or driver wrappers while inactive. The experiment does not alter settings, poll cadence, or garbage collection.
- Reports only observed synchronous callbacks; native per-plate handlers, engine / GPU work and time outside those callbacks are not attributed. Adjacent sample windows are correlation, not proof of cause.
- Avoid loading screens or screenshots while testing. Test similar combat with Arcane plates and with stock plates separately using the existing `/arcane platecompare` command.

### v0.8.7 — December 29, 2026

**Same Arcane. Less redundant work.**

This release brings together the v0.8.7 development builds, including the native-only nameplate implementation validated in beta.4. Its emphasis is correct native data, efficient updates and preserving the existing appearance rather than chasing FPS at the expense of accuracy.

- **Native nameplate rendering integration:** use the game's draw layers to suppress stock artwork once during the plate lifecycle, while preserving its native health source, position, visibility and Arcane's existing gradient, typography, levels and boss styling. The V key still controls enemy plates. No alternate legacy Arcane masking path. An unsupported native plate remains unstyled and is explicitly reported.
- **Less crowd overhead:** constant-time active and animating plate-list lengths eliminate repeated Lua 5.0 list traversal. Identity and styling are handled in one active scan; native health callbacks still coalesce hits and sample only changed plates. Hidden pooled slots do not enter the active health/animation loops.
- **Lighter shared updates:** the scheduler checks its earliest due job instead of walking the poll list on every frame. Run phase and stored level-ups consume the game's published values where available.
- **Smarter pet and totem updates:** native membership and action updates drive the relevant changes, countdowns use the run clock, and unchanged layouts and displayed values are not rebuilt.
- **Run summary and tally:** consume native run-end publications and avoid repeating settled formatting; keep co-op behavior and authoritative values.
- **No visual redesign:** preserve the existing HUD, settings, art, class styling, animations and native data contracts. The manual diagnostic `/arcane platemask` reports native-layer coverage and rejected plates without switching modes.

Local gameplay testing reported correct-looking nameplates without the earlier visual glitches. The regression suite tests the production modules under Lua 5.0 and 5.1 with modeled game APIs. This is not a universal FPS claim; dense nameplate rendering still has a cost. Intermittent brief stutters reported during some transitions remain under investigation. Community feedback across classes, builds, encounters and co-op is welcome; include the game area, class, relevant settings and a screenshot or reproducible steps when reporting an issue.

### v0.8.7-beta.4 — December 29, 2026

**Native draw layers only — strict validation**

- Keep beta.3's native draw-layer presentation and exact Arcane renderer, geometry, native health callbacks and immediate pooled identity handling. Remove the manual legacy switch and the automatic beta.2 masking branch entirely. Native alpha and visibility are no longer restored from a blanket snapshot; only the three draw-layer bits and the dynamic hover glow are restored.
- If the actual client rejects the layer signature/API, roll back any partial draw-layer changes, leave the affected stock plate unstyled, report the reason, and do not retry or attach an alternate renderer. Native comparison remains available through `/arcane platecompare`. Transient invalid geometry restores native ownership until the same native-layer renderer can resolve it.
- `/arcane platemask` now reports the actual native-layer, rejected and pending plate counts without taking an argument or switching anything. Rejected plates produce a visible chat warning and a reason. There is no legacy masking mode in this build.
- No micro-freeze investigation, layout redesign or extra hot-path polling is included. The beta.3 mock tests showed reduced mask API operations, not live FPS. In-game coverage and visual checks are required before merging.

### v0.8.7-beta.3 — December 29, 2026

**Isolated nameplate lab — native draw-layer suppression**

- Keep the exact beta.2 renderer, native-relative projection, HP callbacks, identity reads, and native V handling. Try one-shot native `DisableDrawLayer` on the recognized root ARTWORK and OVERLAY and native health bar ARTWORK. These methods are present in the supplied executable; the [public Benilla renderer](https://github.com/benilla-dev/benilla/blob/main/crates/benilla-ui/src/script/extract.rs) uses per-owner draw-layer bits, leaving all regions' shown state, data, geometry and child-frame artwork intact.
- Require the exact native layer layout and supported methods; fall back to beta.2 on mismatch or failure. Keep the same-frame hover glow guard because HIGHLIGHT can be toggled by the native Button. Re-enable the three bits on fallback, reuse, native comparison, mode switch and logout. No texture paths, alpha, native text, geometry or health-source properties are modified by the experimental mask.
- `/arcane platemask` switches between experimental (default) and unmodified beta.2 masking in the same session; `/arcane platemask status` reports how many active plates actually use draw layers. `/arcane platecompare` still switches to full native V rendering. `/arcane hitch` labels the three modes. None of these switches writes saved settings.
- At 250 active plates, 500 hidden slots and 90 simulated updates/sec, the stationary native-mask reads fall by 112,500 shown checks and 22,500 alpha reads per second. Layer writes are zero when settled; HP reads, visual geometry writes, and Arcane frame/texture counts remain identical. These are mock operation counts, not measured FPS.
- Actual Azeroth Survivors render and transition testing is required: the public Benilla source is not guaranteed to exactly match the shipped client. Do not merge before the live visual and performance comparison. Beta.2 remains the rollback build.

### v0.8.7-beta.2 — December 29, 2026

**Local combined validation build — eliminate quadratic plate-list maintenance**

- Includes the live-tested beta.1 native-publication optimizations. The saved beta.1 and stable release remain unchanged.
- Maintain explicit dense-list lengths for active and animating world plates. Lua 5.0 and the public Benilla interpreter count an uncached list to its first nil; doing that in every active-loop iteration made the list maintenance quadratic. The count now changes only when a plate enters or leaves a list. Merge identity/style/mask work into one active scan and skip redundant active visibility reads in the hidden-pool reconciliation.
- Keep the existing renderer, red gradient, frame sizes, level badges, assets, native anchors, health callbacks, animation option, update budget and native mask checks. The game still owns V, visibility, root projection, pooling and exact health. Preserve immediate identity/reuse checks, including late native levels and all native pixel reassertions.
- At 250 simulated active plates, 500 hidden slots and 90 updates/second in upstream Lua 5.0, the untouched beta.1 makes 22,884 length calls to the hot lists during the stationary second; its uncached lengths imply 5,716,884 prefix-entry checks. Beta.2 makes zero of those calls. Health reads, anchors, native mask checks, drawing and region counts are unchanged; visibility calls drop from 53,250 to 51,000. These are deterministic mocked operation counts, not live FPS.
- Compare the public [Benilla nameplate pipeline](https://github.com/benilla-dev/benilla/blob/main/crates/benilla-ui/src/script/nameplate.rs), [Lua 5.0 length implementation](https://github.com/benilla-dev/benilla/blob/a21d9fa82dda2d4e2e55161e664bb08953eb0d68/crates/benilla-lua/src/lib_base.rs), [prefix scan](https://github.com/benilla-dev/benilla/blob/a21d9fa82dda2d4e2e55161e664bb08953eb0d68/crates/benilla-lua/src/table.rs), the supplied client binary's native V verbs and 1.12-compatible [pfUI](https://github.com/shagu/pfUI), [Saiket's _Nameplates](https://github.com/Road-block/wow-saiket/tree/_Nameplates) and [CustomNameplates](https://github.com/Road-block/CustomNameplates), plus [ASTinyPlates](https://github.com/Valorless/ASTinyPlates), [KeijinUI](https://github.com/KeijinDE/KeijinUI_modern-as-ui) and [BlackwellUI](https://github.com/Blackwellcode/BlackwellUI). Native restyling can save rendering work, but would require changing the approved geometry or replacing Arcane's multi-stop gradient and risking native reassertion glitches. Do not adopt that path on speculation. Public Benilla source is upstream evidence, not a guarantee that every behavior matches the shipped Azeroth Survivors fork.
- Add regressions for native re-show/alpha writes, silent hide/reuse, dense count invariants, steady-state zero hot list-length calls and the 90 Hz swarm case. Live testing remains necessary. Use `/arcane platecompare` with V on in both modes to isolate Arcane's additional rendering cost; `/arcane hitch` compares frame intervals without changing saved preferences.

### v0.8.7-beta.1 — December 29, 2026

**Development test — native snapshots, dirty updates, and idle work reduction**

- Read the documented published run phase and stored-level count directly; retain the protected getter fallback for older clients. Stored levels react immediately to a changed published count, without a 30 Hz native getter.
- The shared polling scheduler checks its earliest deadline before traversing jobs. Repeated event kicks coalesce, and callbacks can still safely remove, replace or schedule jobs.
- Use AZSPETS and native pet publications for summon membership. Derive countdowns from the pause-aware run clock; update damage labels independently of layout and rebuild only when membership, skill availability or measured width changes. Pet action metadata and cooldown events are separate, with a bounded one-second reconciliation for native clients that omit stock pet events. Legacy summon clients retain their original bounded fallback.
- Cache AZSTOTEMS counts by native snapshot and event; preserve cast expiry and exact native cooldown sampling. Format cooldown text and tally values only when their displayed value changes.
- Consume the AZSEND run-summary publication, retain older-client fallback, and stop count-up formatting once settled. Preserve the existing repeated-outcome and co-op result behavior.
- Add runtime tests for idle scheduler scans, native stored counts, coalesced summon/totem events, countdowns during pauses, action repair/cooldown isolation and summary lifecycle. Exercise the actual Lua 5.0 and Lua 5.1 interpreters with mocked client APIs, including existing dense nameplate and animation regressions.
- Preserve appearance, configuration, native health events, necessary smooth animations, immediate plate identity checks and world-space projection. The supplied client executable was inspected statically; no in-game FPS or frame-time claim is made. Live stress testing remains necessary before release.

### v0.8.6 — December 29, 2026

**Less polling. More playing.**

Arcane now relies more heavily on Azeroth Survivors' own update events. Your HUD stays responsive without repeatedly asking the game for information that hasn't changed.

- **Lighter player and party frames:** Health, resources, auras and identity update for the affected unit, not the entire party on every render.
- **Smoother encounter handling:** Boss and guardian bars respond to the game's native encounter updates, including guardian wake-ups and boss transitions. The run timer consumes the published roster instead of rebuilding its own boss list. Existing animated health bars, full names, enrage indicators and fade/slide transitions remain intact.
- **More efficient XP and combat feedback:** XP, level changes and incoming damage/healing use native events or changed snapshots. The combat-text boss classification no longer performs a separate periodic name scan.
- **Less work in busy fights:** Special nameplates share cached publication data; regular enemy health continues to update on native status-bar changes with its static red gradient. Stats refresh on changed snapshots, and skill icons and jewelry identity update on supported slot, spell and inventory notifications.
- **Minimap improvements:** Cache and lair updates now use the published lists, current-world positions, and the pause-aware run clock.
- **Same Arcane look:** No artwork, animations, settings or customization options removed. All previous v0.8.5 improvements are included.

Boss and guardian appearance and transitions were confirmed in live testing. This release prioritizes reliable native events and reduced redundant work, rather than claiming a universal FPS improvement. Normal frame rendering, visibility, camera projection and necessary native snapshots still have a cost.


### v0.8.6-dev.5 — December 29, 2026

**Development test — native publication cleanup and real Lua 5.0 regression coverage**

- Live testing of dev.4 confirmed both Naxxramas guardian rows and scheduled boss rows appear, update and transition as intended. Keep the validated boss renderer and its animations unchanged.
- The run timer now consumes the game's published unit roster instead of independently rebuilding a native boss list with debuffs. Read boss health and enrage state from the documented named fields; refresh on the relevant run, unit, schedule and zone publications.
- Combat-text boss classification now rebuilds its cached name set only when the published roster or run phase changes, including same-stamp unit publications. Remove the separate one-second boss-name scan and update classification before processing incoming hits.
- Run the regression suite under the original upstream Lua 5.0 interpreter (pinned source revision `762c7370376dbd13cd8aeb4d8c8da0bb153269c3`) in addition to Lua 5.1. Exercise the exact Naxxramas roster, native table-size semantics, five boss layout widths, publication-driven combat text, timer, player/party health and resource, XP, pet and skill bars, minimap, scaling, and dense nameplate lifecycle. The harness retains mock client APIs; actual client integration still needs in-game testing.
- No new artwork, appearance changes, hidden health polling or fallback behavior. Retain animation/projection work and bounded authoritative snapshots (for example summon data, cooldowns, stored level count and meters) where no equivalent documented change notification exists. These are distinct from repeatedly querying every unit's health.


### v0.8.6-dev.4 — December 29, 2026

**Development test — confirmed boss-row renderer compatibility fix**

- The live Naxxramas diagnostic confirmed a healthy encounter feed, one awake guardian, one allocated row and a renderer error at the row sort. Lua 5.0 retains the size recorded by `table.insert`, even after entries are assigned nil. Repeatedly clearing and reusing the row-order, fading-row and collision lists without updating the recorded size left nil entries in the sort. Clear the lists with tail removals so both contents and size stay synchronized. Preserve the event-driven encounter updates and every visual transition.
- Correct the same legacy list-size issue in deferred polling-job compaction and ability cast-history resets. No per-frame health polling or new fallback.
- Model Lua 5.0 remembered table sizes in the Lua 5.1 regression harness, and exercise the exact four-guardian Naxxramas snapshot, repeated render frames, changes in health, and a guardian transition. The pre-fix renderer fails the new legacy-style tests. Full live-client confirmation is still required.


### v0.8.6-dev.3 — December 29, 2026

**Development test — native event contract and missing encounter bars**

- Remove the inherited run-start unit-list latch: boss and mini-boss rows can appear immediately in an active run, even when no separate unit publication has arrived. Respond to the native run, boss schedule, unit, lair, debuff and zone publications; native boss and guardian accessors own encounter identity, health and awake state. A run-state publication is a server snapshot (up to 5 Hz), not a render timer or the interpolated run clock. The timer invalidates its boss snapshot on the same relevant publications.
- Preserve all boss-row fade/slide animations, long names, sizing, gold rails, health animations and debuff timers. Add an opt-in one-shot `/arcane bossprobe` diagnostic reporting the native roster, relevant publication counts and rendered row count. It stores no data and creates no network traffic.
- Read action-slot textures/ranks and jewelry identity on action, spell, inventory and lifecycle changes instead of on each cooldown sample. Native cooldowns continue to animate; the richer loadout rank lookup retains its bounded retry until a supported loadout-change event is established.
- Consume the published lair and cache lists, including same-stamp updates. Use the current-world position API without reusing old-world coordinates while unavailable, and derive lair countdowns from the pause-aware run clock rather than clamped render delta. No visual changes.

#### Native contract review

The October 15 developer API reference (archived in the SurvivorsDragonUi repository) specifies named `CHAT_MSG_ADDON` publications, phase gating, raw run snapshots and native boss/guardian accessors. Upstream Benilla's legacy UI source documents unit-field, action-slot and inventory events; it is not the exact Azeroth Survivors client fork. Where a supported change notification could be established, use it; do not assume undocumented events or add a hidden periodic health fallback.

| Area | Update model / decision |
| --- | --- |
| Player and party | Unit-specific health, resource, aura, identity and roster notifications; run snapshots for run-specific fields. |
| Tiny plates and special world targets | Native plate status-bar value changes, cached published unit/debuff data, identity lifecycle; static gradient. Per-camera projection/visibility remains separate from health. |
| Bosses/guardians and run timer | Native roster on published changes, smooth rendering independently. No extra roster polling timer. |
| XP, run statistics, loot, level-ups, tally, luck | Native XP/level and changed run/stat snapshots where exposed; retained bounded stored-level/rate reads where the native getter is the current authoritative value. |
| Ability and pet bars | Identity on supported action/spell/inventory events for skills; native snapshot/cooldown cadence for live cooldowns and summon data without a verified equivalent publication. |
| Minimap, skulls, downed indicators | Published encounter/cache data; live camera/coordinate projection and real clock for moving markers/timers. |
| Combat text, announcements, meters, summary, panels | Combat/native messages and changed cumulative snapshots; retain bounded native meter/summary queries, animation, UI layout and configuration. |

Mock regressions exercise independent run/lair/schedule publications, native awake state, phase transitions, no idle roster reads, per-slot changes, cooldown-only events, chest/lair same-stamp updates and the boss probe. Live Naxxramas encounter discovery and the precise client API contract still require in-game verification; upstream code and mocked fixtures cannot establish the behavior of every fork-specific API.


### v0.8.6-dev.2 — December 29, 2026

**Development test — guardian lifecycle fix and event-driven follow-up**

- Boss and mini-boss health bars now listen for the dedicated guardian lair publication as well as unit and debuff changes. A guardian waking up or returning to its lair can change the roster without another unit publication. The new run's first already-published unit snapshot is preserved across the ready-to-playing transition. Existing fade/slide, paired rows, debuff countdowns and name fitting are unchanged.
- Special world nameplates index the published unit and debuff tables only when they change, rather than periodically calling the derived boss/guardian/debuff APIs. Timed debuffs share a single run-clock read per refresh. Regular nameplates retain their red gradient, event-driven health, immediate identity/level tracking and scale.
- The Stats window reads changed stat snapshots instead of re-reading and formatting identical numbers at 4 Hz. Color flashes still animate independently; countdown-only lair publications do not rebuild the boss roster.
- Added regression coverage for a guardian that wakes with a stale native awake flag and no unit publication, a snapshot arriving before play begins, same-timestamp publications, no idle health/stat reads, and continued boss-row transitions. The in-game guardian event contract requires confirmation in Naxxramas; no health-polling workaround was added.

### v0.8.6-dev.1 — December 29, 2026

**Development test — event-driven HUD and full performance/maintenance review.**

- Player and party health, resources, identity and party aura reads now react to the legacy client's unit-specific field events. A health change on one friend no longer causes the other friends' health or power to be reread. Run shields and class resources follow the run-state publication; party shields remain the existing tooltip-based estimates, refreshed on aura/status changes.
- Boss and guardian bars now read changed unit/debuff publications instead of rebuilding the native lists at 10 Hz. The timer reuses its boss snapshot. Debuff countdowns follow the run clock, including pause. Departing rows retain their own record while sliding/fading; names, gold rails, colors and all visual transitions remain in place.
- Native XP data is read on XP/level/world changes rather than every render. The run XP bar, pace text, level-up fill, flash and echo remain intact.
- Incoming damage/healing text processes changed cumulative lists instead of allocating new lists per rendered frame. The run summary checks immediately on a phase change and samples the native result at 5 Hz between changes.
- Special nameplate debuff matching reuses the health renderer's sampled values; a unique name needs no extra health read. Regular plates retain immediate level/identity tracking and their static red gradient. Existing flow animations, themes, art, toggles, movement, and user-saved settings are unchanged.
- Preserve the opt-in hitch diagnostic; no periodic health polling was added as a substitute for missing events.

#### Audit disposition

| Area | Finding / disposition |
| --- | --- |
| P1 — Unit frames and XP | Fixed per-render native field reads; added unit-isolation, aura, roster, shield, XP and visibility tests. |
| P1 — Boss bars and timer | Fixed repeated native boss list construction and fading row snapshot aliasing; checked layout and transitions across five widths. |
| P1 — Incoming combat text | Fixed per-frame cumulative table rebuilding and repeated max-health reads. Existing damage/healing animations remain. |
| P2 — Run summary and special plates | Reduced redundant native summary and special-name health reads; retain end-state tracking. |
| P2 — Other polling | Pet/action cooldowns, meter, stats, inventory, minimap projection, skulls/downed markers, chat and loot reviewed. Retain bounded sampling where the exposed API is a current snapshot rather than a documented change event, and real-time projection/animation where position/time changes independently of combat events. |
| P3 — Core, settings, locales, art and build | Checked TOC ownership, shared memoized drawing, Lua compatibility, settings/movers/native restoration, active assets, translations, licenses and release packaging. No visual redesign or speculative asset removal. |

The open Benilla source's field-event mapping and Azeroth Survivors addon API describe unit-token field notifications and the AZS run/unit/debuff change publications. Treat that as the event contract to test, not proof that every notification is delivered by the deployed game build. Native nameplates still inspect their pooled frame's name and level every frame because those may arrive late; ordinary health remains event-only. Game-owned visibility, positioning, overlay suppression and existing error restoration are not removed. The mocked client verifies unchanged unit frames make no native health/power/aura calls across 120 render updates, while changed units refresh independently. Live FPS, client event delivery, co-op shields, and end-of-run hitch behavior must still be verified in game.

### v0.8.5 — December 28, 2026

**A smoother, lighter Arcane**

This release concentrates on performance and reducing unnecessary work during busy runs without sacrificing the look and feel of the HUD.

- **Pet bar:** At 60 FPS, pet data reads are reduced by approximately 83%. Cooldown motion, portraits, abilities, damage values and party alignment are preserved.
- **Nameplates:** Reduced redundant work when large groups of enemies appear. Recycled plates retain their existing anchors, and boss classification is refreshed only when relevant names change.
- **Less overhead:** Cut unnecessary Lua allocations and repeated UI operations while keeping immediate level and identity updates, event-driven health, and existing visual settings.
- **No visual compromises:** Class themes, animations, customization and the polish introduced in v0.8.4 remain intact.

Tested across two independent live runs. Performance and frame-time consistency can vary with encounter, effects and hardware; this is an optimization release, not a guarantee that all game-side hitches are eliminated.

### v0.8.5-dev.1 — December 28, 2026

**Frame-time investigation and targeted performance cleanup**

- Pet data is refreshed at 10 Hz instead of render FPS. Pet portraits, abilities, hit values, party alignment and cooldown visuals are retained; cached cooldowns and card fading still animate each frame.
- First-time nameplate styling avoids redundant native snapshots/restores. Reused plates keep their unchanged anchors; special classification is invalidated only when special names actually change. Regular and special plates retain their existing visual options, immediate identity/level updates and event-only health.
- Added a session-only, opt-in frame-gap diagnostic for internal support testing.
- Experimental dev build only; v0.8.4 remains stable. No claim that the reported occasional freeze has been fixed until live testing confirms it.

### v0.8.4 — December 28, 2026

**A little more Arcane polish**

- **Royal damage numbers:** Critical-hit plaques now feature class-colored jewels that match the HUD, with the same gold frame, glow and animation. Royal is the default for new damage-number profiles and settings resets. Prefer the original all-gold design? Turn off **Royal class-colored jewels** under Damage Numbers → Appearance, or choose another look. Existing choices are preserved.
- **Pet bar:** Larger summon portraits and smoother bronze rings make pet portraits and abilities easier to distinguish. Ability icon sizes, staggered layout, damage values and cooldowns stay the same. Default party frames move with the pet group's height; saved custom positions are untouched.
- **Boss and guardian names:** Long names fit their bars without being cut off, while short names keep their normal size. Paired guardian layouts and their transitions remain intact.
- **Cleaner announcements:** Gameplay warnings and run announcements leave room for native zone and subzone titles, reducing overlapping text when entering a new area or starting a run.

All class art, existing customization and the performance improvements from v0.8.3 are retained.


### v0.8.4-dev.4 — December 28, 2026

**Polished pet portraits and ability icons**

- The pet bar shares the smooth bronze ring used by the player portrait. Summon portraits are slightly larger (34 instead of 30 logical units); skill icons stay at 22 and controllable pet action buttons stay at 30.
- Keep the staggered rows, independent pet-bar scale, saved positions, damage values, tooltips and cooldown/autocast behavior. The default party stack follows the actual pet group height and returns to its compact reservation when the pet group disappears. Custom party positions stay untouched.
- Includes all dev.1–dev.3 changes. Main remains on stable v0.8.3 pending in-game testing.

### v0.8.4-dev.3 — December 28, 2026

**Royal damage numbers with class jewels**

- Royal's four plaque diamonds follow the same nine class palettes as the HUD, including Hunter's dark green, Warlock's violet, and Rogue's metallic gold. The gold trim, dark glass, crit text, glow and animation remain unchanged.
- Royal starts as the default on new damage-number profiles and Reset. Existing saved looks and custom settings remain intact. A Royal-only checkbox switches between class-colored and original gold jewels.
- Each class uses a pre-rendered variant of the original plaque, selected through the shared class palette and drawn with the existing pooled backdrop. No additional per-crit render layers or class polling are introduced.
- Includes the earlier boss-name fitting and announcement-spacing changes. Stable v0.8.3 is unchanged.

### v0.8.4-dev.2 — December 28, 2026

**More breathing room for zone and run announcements**

- The original zone name, territory and subzone splash stays in its original place. Native cream gameplay warnings now sit below the entire location block, including the first-entry three-line announcement.
- Arcane's gold run announcements use the next clear lane down. Existing fonts, colors, fades, wording, optional stock notices and custom run-banner positions remain unchanged.
- Regression coverage checks text regions extending outside their parent frames, owner scaling, event ordering, fade-out and saved positions. Stable v0.8.3 remains unchanged.

### v0.8.4-dev.1 — December 28, 2026

**Read the whole boss and guardian name**

- Long enemy names in the boss HUD shrink only enough to fit their own text lane, including the enrage label. Short names retain their original font size; paired guardian bars, health values, debuffs, and fade-slide animations keep their existing layout.
- Name fitting uses native unwrapped font measurements and is cached until the text, layout, font language, or UI scale changes. No additional continuous health polling or per-frame text measurement for settled names.
- Regression coverage exercises the long Scholomance guardian name, short names, enrage, font/scale changes, and row reuse across narrow and paired layouts. Stable v0.8.3 remains untouched.


### v0.8.3 — December 28, 2026

**A lighter HUD, cleaner enemy plates and organized settings**

- Enemy nameplates now respond to native health changes rather than repeatedly reading every nearby enemy's health. Duplicate hits are coalesced, and large swarms use a bounded update budget. Regular enemy plates retain the red gradient, metal rim, name, health and level badge without a moving sheen or delayed damage trail.
- World-space boss and guardian plates use the same clean style by default, with optional animation for special enemies. Native nameplate visibility and individual settings are retained.
- Player and party health and power, XP, boss HUD bars and the zone timer keep their original animations while reducing redundant texture, geometry, text and shield-region work. XP and stored-level-up text also avoid unnecessary refreshes.
- The reorganized settings hub keeps all existing toggles and size controls visible. UI Scale and HUD Size sit together at the top, with Combat, Player & Party, Minimap and Windows & Tools groups below.
- A new Spell effects slider offers Off, Low, Medium and High through the game's native graphics settings. The timer, damage-number, nameplate, language, stats and talents dialogs can be dragged without unlocking the HUD.
- Updated runtime regression tests cover swarm health events, plate reuse, HUD animation, scaling, settings coverage, drag behavior and graphics-setting synchronization.

**Performance notes:** Enemy health updates rely on the client's native callbacks; there is no automatic health-polling fallback. Actual FPS gains vary with the run, effects and hardware. Use `/arcane plateevents` to inspect callback activity and `/arcane platecompare` to compare the native plates and restore Arcane's renderer manually.


### v0.8.3-dev.6 — December 28, 2026

**One organized settings hub**

- UI Scale and HUD Size are together at the top; combat, player and party, minimap, and window controls are grouped below. All existing toggles and independent sizes remain directly accessible, with no extra navigation.
- Added a four-position Spell effects slider: Off, Low, Medium and High. It reads and writes the game's native graphics settings only when needed, preserving the selected detail when effects are turned off. Arcane does not overwrite the game's saved settings at startup.
- Timer, damage-number, nameplate and language dialogs are independently movable without unlocking the HUD. The stats picker and talents window can also be dragged. Nameplate and language dialogs reopen at their last position during the session.
- Existing HUD and nameplate visuals, event-driven health updates and performance changes are unchanged. Updated runtime tests check every registered control, independent drag and scale behavior, graphics-setting synchronization and rejected writes.


### v0.8.3-dev.5 — December 28, 2026

**Consistent enemy health plates**

- Regular enemy plates retain their shaded red gradient, metal rim, HP text and level badge. Their fill follows native health events directly, without the delayed damage trail, traveling light or spark.
- World-space boss, final-boss and guardian plates use the same static gradient by default. The optional nameplate settings switch enables their animations only, identified by the existing special-target index.
- The player, party, power, XP, zone timer and separate boss HUD bars are untouched. The strict event-only experiment and manual comparison commands remain unchanged; stable v0.8.2 is untouched.
- Runtime checks cover static swarms, special-only animation, a pooled boss becoming a regular mob, scale changes and reuse. In-game performance still needs testing.


### v0.8.3-dev.4 — December 28, 2026

**Experimental event-driven enemy health**

- Enemy nameplates now listen for native health-bar changes instead of querying every visible enemy on a timer. Multiple hits before a plate is drawn are combined into one read of its latest health.
- Retains the original compact renderer, animated damage trail, sheen and glow, name, level, scale, class art and native V visibility. Boss and guardian world plates use the same health-event path; the separate HUD boss bars are unchanged.
- Separates health events from geometry and metadata checks, preserving immediate initialization/reuse and late levels. A bounded FIFO spreads large simultaneous hits across frames; the 48-per-frame burst cap and 1,200/second sustained sample budget prevent unbounded work.
- **Strict dev experiment:** no automatic health-polling fallback. If the shipped game fails to deliver a native callback, health may appear stale until another callback or plate reinitialization. Use `/arcane plateevents` to report session hook acceptance, callbacks, samples, changes and pending work. `/arcane platecompare` still restores native rendering manually and detaches Arcane's owned health callbacks.
- Regression coverage models missing callbacks, maximum-only updates, preserved handlers, repeated hits, hidden/reused pool entries and sparse versus dense swarms. No live game FPS or client callback guarantee is claimed; stable remains v0.8.2 and dev.3 is the rollback build.


### v0.8.3-dev.3 — December 28, 2026

**Swarm performance and runtime cleanup**

- Enemy plates keep their original artwork, health effects, names, levels and visibility. Active plates now have their own lifecycle-managed list rather than scanning every hidden pooled slot every frame.
- Large swarms spread regular health and animation updates across render frames with a bounded work budget. New and reused plates still draw immediately; late enemy levels update on the same frame. Boss and guardian health cadence is unchanged.
- Repeated health-label fitting, settled counter easing, damage-meter label keys and boss value formatting avoid redundant work. Removed unused legacy nameplate visual references and write-only fields, without deleting options or artwork.
- For in-game comparisons, `/arcane platecompare` temporarily restores native enemy plates without changing V or saved preferences. Run it again to restore Arcane. The existing animation checkbox remains available.
- Added runtime checks for 150 enemies at 120 simulated frames/second and 250 at 30/40, including per-frame work budgets, pooled reuse, missed visibility callbacks and restoration of native plates. Game FPS remains to be measured with a live test. Stable v0.8.2 is unchanged.


### v0.8.3-dev.2 — December 28, 2026

**Lighter animated HUD**

- Player and party health, mana, rage and energy, the XP bar, and boss/guardian health now share a cheaper animation path. The original spring movement, damage echo, low-health pulse, glowing edge, shield stripes and boss death drain remain. Bars that never receive shield data no longer allocate unused shield regions.
- Continuous flowing light remains on the full HUD. Only its decorative scrolling texture coordinates are sampled at up to 60 Hz when the fill is stationary; the fill and combat response continue to update every frame.
- The zone timer retains both flowing-light layers, its glow, periodic sheen, gems and every zone particle motif. Stable geometry and unchanged clock text avoid redundant updates; moving timer fill geometry is drawn to the nearest 1/16 UI unit while its underlying timing remains exact.
- The XP caption and pace avoid unnecessary formatting and run-clock reads. Level-up wrap and flash are preserved. Stored level-up count is read at up to 30 Hz while the glow and pop continue to animate every frame.
- The tiny enemy plates retain the dev.1 experimental renderer. No artwork or user-facing options are removed.
- New runtime tests exercise the original HUD motion, absorb changes, XP level transitions, timer themes and pause/resume, count refresh, Calm mode and boss layout. Mock-renderer counts indicate less work; in-game FPS and visual fidelity still require testing. Stable v0.8.2 is unchanged.


### v0.8.3-dev.1 — December 27, 2026

**Experimental lightweight enemy health animation**

- Restores smooth health movement, a pale damage trail, the moving sheen and glowing edge on regular enemy plates using a single frame and three lazily allocated effect regions.
- Animates only changing plates at 20 Hz in smaller fights and 10 Hz in crowded fights (40 or more active animations). Settled plates do not scroll or animate. The existing Calm mode still suppresses flowing light.
- Turn **Animate regular health bars** off in Arcane Nameplate Settings to compare against the v0.8.2 static renderer without a reload. Names, levels, health numbers, class theme, native visibility, scale, and the world boss/guardian and HUD boss bars retain their existing behavior.
- Development test only. In-game FPS and visual fidelity need confirmation; no new stable release is published.

### v0.8.2 — December 27, 2026

**Smoother boss bars and lighter enemy nameplates**

This update focuses on performance in crowded fights and makes the boss interface behave more consistently with the rest of Arcane.

- **Enemy nameplates:** Reduced unnecessary graphical updates and repeated health checks, especially in encounters with large groups of enemies. The metal borders, health numbers, level badges, names and custom colors are still there. Regular enemy health bars now update directly without the heavier continuous animation effects.
- **Boss and mini-boss sizing:** The animated health bars now follow Arcane's UI Scale correctly. You can still adjust their size independently, and their spacing below the boss timer adjusts too.
- **Smooth guardian transitions:** When another guardian appears, the existing bar slides aside and the new one fades into place. When a guardian disappears, the remaining bar smoothly recenters rather than jumping or overlapping.
- **Cleaner combat information:** Debuffs make room before they appear, and boss names and health values have separate space so they don't crowd one another. The original animated boss health fills, gem effects, shields and death-drain animations are preserved.

If you play swarm-heavy encounters such as Onyxia's Lair, this update is intended to reduce UI overhead. Actual FPS gains will vary by system and encounter.

### v0.8.1 — December 27, 2026

**Unified UX and release cleanup.**

- One class-themed action bar with consistent medallion sizes, anchors and backing, gold rails on the stored-level box and matching class-colored diamonds including the refined Rogue gold.
- Restore the original stored-level box, centered above the top HUD ornament, with the assigned key binding and pending count. Center the XP caption and give run announcements their own themed, movable and resizable lane.
- Calibrate the compact defaults and provide an independent universal UI scale with individual part sizes. Retain the original round, staggered pet group presentation.
- Repair nameplate visibility, native health anchors and fast level resolution; retain boss/regular color controls, native fallback and performance improvements from the DEV branch.
- Remove disabled renderers, unused texture assets and obsolete generators; keep all original class artwork, active pet textures, credits and working settings. Strengthen the CI runtime, artwork and scale regression audits on all branches.
- Publication remains manual after in-game testing.

### v0.8.1-dev.6 — November 23, 2026

**UNRELEASED DEV CHECKPOINT — no merge, beta, tag or release.**

- Generate **nine class-specific leather-and-bronze level-up book textures** from the existing neutral book. Each uses its class's canonical gem palette for the central compass jewel and a restrained dyed bookmark inset.
- Automatically select the matching book for **Warrior, Paladin, Hunter, Rogue, Priest, Shaman, Mage, Warlock and Druid** using the existing Full Class class resolver. Update the book texture on palette/class changes, not every frame.
- Package both **TGA and BLP2** variants for standalone and browser clients; the DEV CI verifies the nine BLP assets exist and that source-to-variant generation is repeatable.
- Keep the original blue Controller Tome, the neutral TomeNatural, the glow/halo/particles, original game controls and all former UX implementations unchanged.
- Retain the Arcane A Left / Right / Off option and the borderless, movable pet group as in dev.5.

### v0.8.1-dev.5 — November 23, 2026

**UNRELEASED DEV CHECKPOINT — no merge, beta, tag or release.**

- Recolor the existing Controller spellbook's blue leather and cyan gemstone into weathered brown leather and antique amber/gold. Preserve the exact book silhouette, metal engraving, gold edging, transparency and familiar animation.
- Use a **separate generated TomeNatural texture** in the unified stored-level display. The original blue Controller Tome artwork is unchanged in the repository for later reference or restoration.
- The gold halo, class-colored magic behind the book, sparkles and motes are intentionally unchanged for now.
- Generate the warm variant as both TGA and pixel-exact BLP2 for standalone and browser clients during CI packaging. Require both assets in the DEV installer.
- The existing **Arcane A: Left / Right / Off** control and borderless pet group remain unchanged. No gameplay adjustments.

### v0.8.1-dev.4 — November 23, 2026

**UNRELEASED DEV CHECKPOINT — no merge, beta, tag or release.**

- Extend the unified skill HUD's saved **Arcane A** placement control to cycle **Left → Right → Off**.
- **Off** removes the Arcane A medallion and displays the original Full Class class ornament at both ends, while keeping the unified Hybrid bronze palette and class-engraved rails.
- Switching back to Left or Right restores one readable Arcane medallion and the opposite-side class emblem, without duplicating or mirroring the A.
- Keep one shared preference for now; per-class presets remain deferred. No gameplay, pet, book, movement or other UX behavior changes.

### v0.8.1-dev.3 — November 23, 2026

**UNRELEASED DEV CHECKPOINT — no merge, beta, tag or release.**

- Added **Arcane A: Left / Right** toggle to the Universal UX options. The medallion swaps with the class-specific Full Class emblem; exactly one of each remains on the HUD.
- Default is Arcane A on the left; preserve its orientation/readability when placed on the right.
- The side choice is **one shared saved preference for now**. Per-class placement preferences may follow after the design is finalized.
- Keep the existing Hybrid bronze and class-specific ornate Full Class rails, without extending class-color styling across the other windows.
- No changes to pet, spellbook, gameplay, saved HUD positions, or any legacy UX implementations.

### v0.8.1-dev.2 — November 23, 2026

**UNRELEASED DEV CHECKPOINT — no merge, beta, tag or release.**

- Remove the pet strip's always-visible rectangular panel, gold rails, corner diamonds and dark fill.
- Keep only the existing round pet/summon and skill icons, damage labels, and their gameplay behavior.
- Preserve the exact current pet anchor, saved positions, group scale control and normal Move Frames gold-outline drag handle. Do not recenter the strip until its in-game borderless layout is reviewed.
- Add a DEV regression check that requires no permanent pet panel but keeps the standard mover and anchor.

### v0.8.1-dev.1 — November 23, 2026

**UNRELEASED DEVELOPMENT CHECKPOINT — not a beta or stable release.**

#### Universal UX prototype

- One active HUD style across keyboard and controller; Classic, Hybrid, Full Class and Controller implementations remain intact in the repository, but their selector is hidden in this DEV build. Previous theme preferences remain saved for reverting to released versions.
- The main skill HUD preserves the working skills, racial slot, five jewelry slots, XP and resource counters. It combines Hybrid's warm Arcane bronze, Arcane A medallion and class highlights with Full Class's class-engraved rail artwork. This is a first layout prototype, **not yet the final book-shaped action-bar artwork**.
- Player/party bars keep their bronze treatment; the player's level medallion receives the active class-gem color.
- The stored Level Up control reuses the Controller UX's animated spellbook and class-colored magical glow, retains its native stored-level behavior and count, and shows no Y prompt. The final neutral leather/silver cover art is still to be developed.
- The Pet bar uses Controller-derived round icon and cooldown geometry (no square black icon corners), with the original pet actions, autocast, summons, tooltips, and independent Move Frames settings preserved.
- Stats, Damage Meter and Luck share an Arcane gold/class-accent appearance toggle, without creating separate window implementations.
- Old UI modules, artwork, configurations, and stable releases are preserved. No feature work is merged or published from this dev branch.

#### DEV smoke checks needed

- Check no unexpected Controller HUD appears; old selected themes stay saved if returning to a release build.
- Check normal skills, jewelry rarity borders, XP, spellbook click/count, pet summon/action/cooldown and tooltips.
- Check class accent option, player level badge, UI move/scale persistence and browser-client artwork.

### v0.8.1-beta.2 — November 22, 2026

**Public beta candidate — minimap movement, HUD sizing and Stats menu improvements.**

Builds on beta.1's optional Controller UX and browser-compatible BLP artwork. Stable remains v0.8.0.

#### Changes since beta.1

- **Stats picker:** the **Pick the stats to show** menu prefers opening to the right but flips left when it reaches the screen edge; also clamps to available screen space.
- **Movable and resizable minimap:** use **Move frames** to relocate the real minimap, and use the Minimap **− / 100% / +** controls to scale it. The game map, Arcane ring, icons, chest/lair markers, clock, zone label and minimap buttons stay together. Turning off the Arcane minimap restores the game's native placement and scale.
- **Circular minimap mover:** shading stays inside the existing gold ring, with a centered **Minimap** drag label; no square overlay blocking the ring or Arcane buttons.
- **Shared HUD Size control:** replaces the Controller HUD checkbox. Arcane, Hybrid and Full Class share keyboard/mouse HUD size and position; Controller remembers its own. Minimap size and position remain shared across all styles.
- Existing X close buttons and manual UI-style selection are unchanged.

#### QA notes

- The circular minimap mover was visually confirmed in-game. Beta.1's BLP artwork and character-portrait restoration were verified on the standalone and browser clients.
- Wider testing remains welcome for the Stats popup near screen edges, minimap scaling/restoration and saved keyboard/controller layout sizes.
- This is an optional **pre-release**, not a stable update. Please report the client, selected UX style and reproduction steps for any issue.

### v0.8.1-beta.1 — November 20, 2026

**Controller UX development checkpoint — not a stable release.**

#### Controller theme

- Adds Controller as a fourth style under Arcane's normal UI menu, isolated in `Themes/Controller/` with its own artwork.
- Reuses Arcane's mover and saved-layout systems; no automatic gamepad detection or separate controller-addon dependency.
- Keeps the animated gold book halo, blue magical accents, skill cradles, and pet bridges self-contained inside Controller.
- Centers the book halo, aura and animated sparks relative to the book artwork rather than the taller interactive frame.
- Restores the original character portrait when leaving Controller; respects the existing **Your frame** on/off preference.
- Builds pixel-identical BLP2 mirrors for all 25 TGA artwork assets (Controller, Classic, and Hybrid), using extensionless runtime texture paths with original TGAs retained. The CI installer now includes the Controller art folder. Initial browser rendering test passed; broader four-style regression remains pending.

#### QA and release boundary

- Book halo alignment visually confirmed in-game; broader regression checks across all four styles and saved HUD layouts are still required.
- Development checkpoint only. Do not merge into `main`, tag, publish, or replace the stable v0.8.0 installer until explicitly approved.

### v0.8.0 — November 17, 2026

**Stable release — damage-number looks, Nameplates controls and UI polish.**

#### New and improved

- **Five damage-number looks:** Custom, Elemental, Comic, Royal and Grim, with coordinated fonts, colors, critical-hit effects and backdrops. Custom remains the default and preserves existing manual picks.
- **Damage Numbers settings:** Behavior and Appearance are separate tabs with shared Preview and Reset. The wider window contains long checkbox labels without clipping.
- **Optional nameplate level badges:** toggle the enemy level squares under Regular plates. Levels stay enabled by default.
- **Crit backdrops:** Steel, Burst and Gilded were added alongside the existing choices, with original asset attribution preserved.

#### Fixes

- **FPS mover:** matches Arcane's standard glass-and-gold move boxes, with no live FPS readout overlapping the move label.
- **Arcane menu:** the button now reads **Arcane Nameplate Settings**; its submenu remains unchanged.
- **Center-screen text:** native raid warnings and boss emotes use independent upper-screen anchors instead of overlapping red zone text. Native zone titles and warning lifecycles remain intact.
- **Stock error messages:** OFF by default for new profiles; existing On/Off selections are retained and the toggle remains available.
- **Combat-number presentation:** improved crit backdrop sizing, reverse navigation and translations. Damage calculations are unchanged.

#### Testing and thanks

- In-game QA confirmed damage-number behavior and the latest report found no recurrence of the overlapping announcements. Automated CI covers Lua compilation, module architecture, packaged assets and regression checks.
- Broader live multiplayer coverage and exhaustive visual tests of all crit/look combinations remain outstanding; player feedback is welcome.
- Thanks to Creed for the damage-number looks contribution and to the testers who helped polish this release.

### v0.8.0-beta.3 — November 17, 2026

**QA follow-up beta — keep native location announcements and warning messages legible.**

#### Fixed

- **Center-screen announcement collisions:** the game's native Raid Warning and Boss Emote frames previously inherited their positions from UIErrorsFrame. Anchor them in a separate lane below the top HUD, away from the red zone/subzone titles. Preserve the game's messages, colors, animations and timing.
- **World transitions:** reapply these warning anchors on world entry without any per-frame updates or new rendering paths.
- **Stock errors:** the optional Stock error messages switch stays OFF by default from beta.2. No change to existing saved preferences.

#### In-game QA

- Trigger zone/subzone discovery at the same time as raid or boss warnings (e.g., entering Jasperlode Mine while the swarm warning appears). Verify readable, separated lines and adequate clearance from the boss timer; also verify that the unchanged red zone text still fades normally.

### v0.8.0-beta.2 — November 17, 2026

**QA follow-up beta — native gameplay notification overlap.**

#### Fixed

- **Stock error messages are now off by default.** In-game testing showed that disabling this optional native message feed reduces overlapping center-screen announcements; separate raid warnings can still overlap zone text. It remains available as an opt-in checkbox in Arcane Options.
- **Preserve player preferences:** users who already enabled or disabled Stock error messages keep their saved choice; only fresh or unset settings receive the new default.
- **Combat numbers and announcements:** leave damage-number rendering and the game's other native announcement systems unchanged.

### v0.8.0-beta.1 — November 17, 2026

**QA beta — not a published stable release.** Gives the damage numbers looks: fonts, colors and critical-hit backdrops that go together, with crits that shimmer and land in a flash.

#### New

- **Optional nameplate levels:** a **Show level badges** checkbox in Arcane Nameplates (under Regular plates) shows or hides the level squares attached to health bars. ON by default to preserve the existing design. Turning it off leaves the bar unchanged and avoids allocating level-badge visuals for new mobs.
- **Focused number settings:** the Damage Numbers window has **Behavior** (density, motion, grouping, switches) and **Appearance** (looks, fonts, size, critical-hit backdrops) tabs. Both reuse the same settings, Preview, and Reset controls; Custom remains the default.
- **Number looks:** pick one in the damage-number options (`/Arcane numbers`) with the new **Look** row, or type `/Arcane numbers custom | elemental | comic | royal | grim`.
  - **Custom:** your own font, critical-hit backdrop and switches, exactly as before. It is the default, so nothing changes until a look is picked. Picking a font or a backdrop by hand also goes back to Custom.
  - **Elemental:** every hit in its spell school's color. Each school's crit has its own letters, colors and backdrop: Black Ops One on Steel for physical, Cinzel on Holy, Bangers on Flame for fire, Creepster on green lightning for nature, Cinzel on Frost, Pirata One on Shadow, Uncial Antiqua on Arcane.
  - **Comic:** Bangers letters; a hit glows hotter the harder it lands against the usual hits; crits burst on a comic-book star.
  - **Royal:** Cinzel letters in ivory; crits shimmer in gold on a dark plaque in a gold rim.
  - **Grim:** Pirata One letters, bone pale; crits drip in Creepster, green and violet, over the shadow void.
- **Dynamic crits:** in a look, a crit lands white-hot in a flash of light, then shimmers between its two colors, drawn a little larger. A number that turns crit as its crits come to outweigh the rest gets its letters, backdrop and flash at that moment.
- **Three new critical-hit backdrops:** Steel (crossing blade slashes), Burst (a comic star) and Gilded (a plaque). Original art, drawn by `tools/build_crit_backdrops.py`; Custom can pick them too.

#### Fixed

- **FPS mover consistency:** restore the standard Arcane move-mode glass, gold border and centered "FPS display" label. Hide the running FPS readout only while moving so the two labels do not overlap.
- **Damage Numbers settings:** widen the two-tab window and constrain checkbox text to its available width; leave extra room for longer translated merge descriptions, preserving option wording and saved settings.
- **Arcane menu:** rename the navigation button to "Arcane Nameplate Settings" without changing the Nameplates submenu.
- **Version consistency:** the next prerelease uses v0.8.0-beta.1 rather than reusing the published v0.7.9 version.
- **Critical-hit backdrop size:** the backdrop now spans the icon and number it sits behind. It never knew their width before (`w.block` was never set), so every backdrop had the same size.
- **Stepping back through the backdrops:** `<` on None now goes round to the last backdrop. Lua 5.0's `math.mod` keeps a negative remainder, so the step went nowhere.
- **Untranslated words:** the motions, their notes, the backdrop names, "Critical hit backdrop", "Motion" and the motion slash help had no translations. All are now in the 11 languages, with the looks' words.
- **Words in their language's letters:** a Miss or Immune keeps the face its language draws with; a number's digits keep the look's face in every language.

#### Validation

- `tools/audit_number_looks.py` (in CI) checks that every font and backdrop a look names exists, that the backdrop art is a valid texture, that every word is translated, and that Custom keeps the player's picks. It fails on v0.7.8. All 14 audits pass, and all 75 Lua chunks compile under Lua 5.0.
- In a stand-in client running Arcane's load order, 53 behaviour checks pass here; 38 of them fail on v0.7.8. They cover:
  - Custom unchanged;
  - each look's letters, colors and backdrop for hits and for each school's crits;
  - the shimmer, flash and white-hot landing;
  - Comic's heat;
  - a number turning crit;
  - Russian and its words;
  - the backdrop fitting its number;
  - the options window, the slash commands, Reset and an unknown saved look;
  - Preview in every look and motion.
- A sweep of the options in all 11 languages finds no word running out of its place (495 places).
- Not yet seen in the game: the fonts switching per crit and the added flash.

### v0.7.9 — November 16, 2026

**Stable release — consolidated co-op meter improvements and a comprehensive performance audit.**

#### Co-op meter

- **Comparable DPS:** Party DPS and Damage Done use the same 10-second recent-rate window. Party totals and damage shares remain accumulated since the start of the run or the meter's Reset checkpoint.
- **Player breakdowns:** Select a party member to inspect their individual damage sources, talents, pets and summons. Keep player ownership tied to the game's run-scoped owner IDs, including when party membership changes.
- **Clearer skill names:** Handle temporarily unresolved remote ability names without displaying misleading values such as `Nil`; retain valid names from the native party feed where available.
- **Accurate fallbacks:** Clearly label legacy party averages as `avg dps` rather than presenting them as recent DPS.
- Preserve existing Damage Done, Healing Done, Reset behavior and the intentionally removed selected-target pane.

#### Performance and reliability

- **Shared polling:** Consolidate low-frequency HUD and nameplate data refreshes into one lightweight scheduler while keeping real-time animations and nameplate reuse immediate.
- **Nameplate efficiency:** Cache the native plate registry, avoid repeated WorldFrame child enumeration when unchanged, cache stable name/level strings and handle partially constructed or reused plates safely.
- **Combat bursts:** Bound cosmetic combat-text reads to 256 events per frame, keep recent hit history in a fixed 200-entry ring and expire stale DoT/crowd-tracking identities. The game's authoritative damage accounting is unchanged.
- Improve polling scheduler behavior when jobs unregister one another during an update.

#### Validation and feedback

- Repository architecture, Lua 5.1 compilation, co-op snapshot/Reset handling, combat-stream integration, nameplate lifecycle, performance regressions and installation ZIP integrity passed automated checks.
- **Multiplayer testing note:** Co-op improvements have been reviewed and covered by automated regression tests, but have **not yet received comprehensive live multiplayer validation** across different party sizes and late-wave conditions. Wider player feedback will help identify edge cases the current testing environment cannot reproduce.
- When reporting an issue, please include the class, party size, relevant game situation, steps to reproduce, the expected and observed behavior, and screenshots or error messages if available.

Thanks to Creed for the original co-op contribution and to everyone who reported multiplayer and performance issues.

### v0.7.9-beta.5 — November 16, 2026

**Consolidated co-op and performance test build.** This beta combines the reviewed multiplayer meter changes and the full beta.4 performance audit on one branch, without merging into stable `main`.

#### Co-op meter

- Party DPS and Damage Done headings use matching **10-second recent DPS** windows; party-member DPS uses that window too.
- Click a party member to inspect their skill damage. The native fallback is marked **avg dps** when the game cannot supply recent rates.
- Reject unresolved remote skill names such as `Nil`, preserve valid names from the current-run legacy feed, and guard against duplicate character names.
- Keep local Reset checkpoint totals and run/party transitions separated; damage amounts and percentages remain accumulated from run start or Reset.
- Preserve original meter UI, row animation, existing Damage Done and Healing Done behavior, and the intentionally removed selected-target pane.

#### Performance

- Use the single low-frequency `Core/Poll.lua` bus for nameplate metadata, number housekeeping, FPS text, native text theming, cards, stored-level preferences, and Talents.
- Keep combat callbacks, reactive plate reuse, and visual animations immediate; do **not** move them onto slow polling.
- Avoid repeated WorldFrame child allocations when the native plate pool is unchanged; cache unchanged native name/level text. Retry incomplete native plate construction and clear stale names on pooled-frame reuse.
- Limit **cosmetic** combat-event processing to two batches of 128 per frame, keep tooltip hit history in a bounded 200-sample ring, and expire stale DoT/crowd identities.
- The game's authoritative damage ledger is untouched. Combat-text work can be bounded without changing total damage accounting.

#### QA and release policy

- Validate full repository architecture, Lua 5.1 compilation, owner/skill attribution, checkpoint Reset, single-README metadata, performance behavior, and the install ZIP.
- Multiplayer volunteers are still needed to test two-player and larger parties, owner drill-downs, remote skill names, joined/left players, Reset and FPS in late waves.
- Compare FPS and frametimes during heavy Magma Totem / Deep Wounds builds with and without Arcane. Report repeatable differences rather than assuming the game is free of its own bottlenecks.
- **Testing only:** keep this beta off `main`. No stable merge or automated stable release without the owner's separate approval.

Thanks to Creed for the original co-op contribution, and to the multiplayer testers and performance reporters for the findings.

### v0.7.9-beta.4 — November 16, 2026

Performance audit test build, prompted by late-game hitching reports involving Magma Totem and Deep Wounds.

#### Improvements

- **One polling bus:** nameplate health/debuff refreshes, damage-number housekeeping, FPS text, native text theming, stored-level preference syncing, talents reads, and the cards' layer-order check share a small keyed scheduler. Genuine frame-critical nameplate reuse and animations remain immediate.
- **Nameplate scanning:** avoid constructing a fresh WorldFrame child array every frame when the native pool has not changed; cache unchanged native name/level strings.
- **Combat bursts:** bound cosmetic combat-event reads to two 128-event batches per frame, preventing one burst from monopolizing a UI frame.
- **Damage history:** replace front-of-array shifting for the 200 most recent direct hits with a fixed-size ring; preserve skill aliases and 10-second tooltip hit-rate behavior.
- **DoT crowds:** expire old spell/target tracking and recompute each event's merge identity only when necessary.
- **Regression coverage:** verify scheduler cadence, missed-frame coalescing, API batch limits, hit-ring semantics, and crowd-reset behavior.

#### Validation

- Static and Lua 5.1 behavior tests plus complete installer packaging are required.
- In-game late-wave FPS and multiplayer comparisons are needed before any merge or stable release. This build does not claim that all engine-side frame drops are fixed.

### v0.7.9-beta.3 — November 15, 2026

Co-op test follow-up: make the Party DPS rate comparable to Damage Done.

#### Fixed

- **Matching DPS windows:** Party DPS and Damage Done now request the same 10-second recent rate for their overview headings. Party member DPS rows also display the 10-second rate.
- **Unchanged totals:** accumulated damage, per-player damage shares, and Reset checkpoint totals still cover the run or the interval since Reset.
- **No misleading fallback:** if recent party history is unavailable, the legacy Party DPS feed remains available and its average is explicitly marked **avg dps** rather than silently presented as recent DPS.
- **Co-op efficiency:** the separate best-skill breakdown continues to use run/checkpoint totals and no longer requests an unnecessary recent-rate window.

#### Validation

- Lua regression checks cover Party DPS and Damage Done query alignment, party row rates, unavailable recent history, and Reset checkpoint semantics.
- Multiplayer testing is still required before stable release.

Thanks to the multiplayer tester who identified the rate-window mismatch.

### v0.7.9-beta.2 — November 14, 2026

Co-op beta follow-up: fix unresolved remote spell labels reported by multiplayer testing.

#### Fixed

- **Party best-skill names:** do not display textual "Nil" as a spell; accept valid names as remote metadata becomes available.
- **Native skill-name fallback:** use current-run native party spell names for labels even when the native damage totals are older than the latest ledger answer. Damage totals retain their stricter freshness rule.
- **Individual player details:** unresolved remote spell names no longer appear as "Nil" when opening a player's own skills.
- **Run safety:** reject native party feeds from previous runs and ambiguous duplicate-name matches.

#### Validation

- Lua-executed regression cases cover unresolved and later-resolved skill names, native versus ledger freshness, owner identity, Reset and focused views.
- Multiplayer verification remains required before stable release.

Initial co-op feature proposal: Creed.

### v0.7.9-beta.1 — November 14, 2026

Beta test build for co-op damage-meter improvements. Stable v0.7.8 remains available; the beta needs multiplayer verification before any stable release.

#### Improvements

- **Party DPS:** use newer native party updates when the detailed co-op ledger temporarily reports that it is not ready; preserve the ledger's owner-ID identity and its checkpoint-based Reset behavior.
- **Party member details:** click a player in Party DPS to view their individual skills, proc damage and combined summon damage using the existing skill-row renderer. Click the player title to return.
- **Best skill:** retain descriptive skill labels in the party overview, including top skills from the native party feed when the detailed ledger has no resolved name.
- **Refresh:** respond promptly to party updates, while maintaining the existing reading cadence for detailed skill snapshots.
- **Lifecycle:** prevent old run/party identities and old rows from leaking into a newly selected player.

#### Validation

- Automated syntax, packaging, localization and meter-contract checks are required.
- Multiplayer testing is still required for party transitions, skill ownership, Reset, latency and frame-rate behavior.

Initial co-op feature contribution and design reference: Creed.

### v0.7.8 — November 12, 2026

Improves the readability and spacing of guardian health bars while preserving the compact two-column layout.

#### Improved

- **Guardian names:** use most of the available bar width, independently of the HP label, so longer names remain readable.
- **Health labels:** show HP and percent together on the guardian's own health bar, where they have a separate line. Full-width boss health text stays in its original location.
- **Spacing:** slightly increase guardian row height and bar thickness to avoid crowding, while retaining two compact guardian columns below full-width bosses.
- **Narrow widths:** automatically switch to one readable guardian per row if the custom boss-bar width is below 340 rather than squeezing two tiny bars together. Debuffs stay bounded by the actual bar width.

#### Preserved behavior

- The selected-target pane stays intentionally removed.
- Existing boss and guardian health data, debuff behavior, animations, saved positions, scales, native HUD restoration, and the manually approved release gate remain unchanged.

#### Validation

- Guardian layout checks cover the supported width range, paired and single layouts, and four-guardian placement.
- Lua compilation, architecture audits and package integrity checks passed. In-game testing confirmed readable names and health labels with four guardians.

### v0.7.7 — November 12, 2026

Arcane v0.7.7 improves co-op meter readability, fixes skill-rank badges, and makes multiple guardian fights less cluttered. The selected-target pane remains intentionally removed.

#### Fixed and improved

- **Party DPS best skill:** a party member's leading skill is named rather than displayed as missing or "nil". Skill damage is read by actor and source, and totals are combined separately for each player.
- **Skill-rank badges:** a badge first uses the rank recorded for that slot and icon; if the icon is missing, it falls back to the slot rank, then the highest matching icon rank. Duplicate or stale ability entries no longer override the appropriate rank.
- **Guardian bars:** guardians appear in two compact columns below full-width boss bars. A single unmatched guardian stays centered. Name and health text use bounded widths, and debuff icons stay within their own bar's space.

#### Preserved behavior

- There is deliberately no click-to-target pane. The game still handles target selection, while nameplates and boss/guardian bars provide health information.
- Existing saved frame positions, addon settings, player frame, and established gameplay behavior are preserved.
- Install ZIPs retain third-party attribution and required font and nameplate license notices.

#### Validation

- Release publishing requires passing the architecture audits, regression checks, Lua compilation, and install-package validation.
- In-game verification remains recommended for multiplayer best-skill attribution, skill-rank updates and crowded guardian encounters. Static CI does not emulate the game's Lua 5.0 runtime.

### v0.7.6 — November 10, 2026

Arcane v0.7.6 brings a multiplayer run-summary fix, clearer cache markers, a properly connected Stored Level-Ups setting, and a little less unused game UI.

#### What's changed

- **Co-op run summary:** when you fall while your teammates continue the run, the game's end-of-run statistics can keep changing. Arcane now keeps the original summary snapshot instead of reopening and replaying its count-up animation on every update. Closing the summary stays effective while the run continues, and a genuinely new outcome or the next run can show a new summary.
- **Gold cache markers:** caches waiting on the field now have a floating gold chest marker with a matching glow. It scales with distance and fades after the cache is collected. The feature is part of **Boss skulls** and follows the same Options toggle.
- **Stored Level-Ups setting:** Arcane's Stored level-ups checkbox now reads and changes the game's actual Store Level-Ups preference. The Arcane menu and the game's native Options page stay synchronized, and the custom Level Up button is used when the game setting is enabled.
- **Stored Level-Ups placement:** raised the default button position so it clears the skill bar and XP display. Existing saved positions are preserved; the new anchor applies to fresh layouts or after resetting positions.
- **Remove unused world-map shortcut:** Arcane suppresses the stock **M** binding only when M is assigned to `TOGGLEWORLDMAP`. Custom M bindings are left alone, and the player's saved key configuration is not overwritten.

#### Preserved behavior

- Existing saved frame positions and per-part settings, except that fresh/reset Stored Level-Ups placement uses the higher default.
- The minimap, its ring, clock, chest and lair pins, and the Arcane A options button. Only the unused stock M world-map shortcut is suppressed.
- The player's saved keybinding file and any custom M binding.
- Existing Store Level-Ups gameplay behavior and native game Options control.
- Boss skulls, guardian markers and the existing minimap chest markers.

#### Compatibility and validation

- Targets Azeroth Survivors 1.12.1 and its Lua 5.0 runtime.
- Repository architecture and regression audits passed.
- All Lua chunks compiled with Lua 5.1 as a syntax check.
- The install ZIP was validated for archive integrity, the `Arcane/` folder layout, required artwork, multilingual fonts and license notices.

Lua 5.1 compilation and static audits do not replace a live test in the client's Lua 5.0 runtime. In particular, the co-op summary behavior should be verified in a multiplayer run.

### v0.7.5 — November 10, 2026

Arcane v0.7.5 is a focused usability and reliability update. It brings the FPS readout into Arcane's normal movable-frame system, improves the default placement of the boss bars, and fixes an error at the end of slash-command handling.

#### What's changed

- **FPS display and mover:** the FPS text now lives inside Arcane's own movable frame and moves with its gold grab outline. The larger move target makes it easier to pick up in Move frames mode. Toggle the display from Arcane Options; Ctrl+R is unbound while Arcane is loaded.
- **Boss and mini-boss bar placement:** the default/reset position remains horizontally centered beneath the boss timer, with the mover outline lowered below the timer's drag hint to prevent overlap.
- **Slash command reliability:** fix the command router's final Options refresh to call `C.RefreshHub()` through Arcane's namespace. This removes the Lua error raised after commands such as `/Arcane reset`, while keeping the existing commands and aliases.

#### Preserved behavior

- Existing saved frame positions and per-part settings.
- The FPS display's Options checkbox and Arcane's standard `C.Movable` drag/lock/reset behavior.
- The player's saved keybinding file; Ctrl+R suppression is runtime-only.
- Existing slash commands, aliases, part toggles and language commands.
- Boss-bar health, debuff display, sizing and gameplay behavior.

#### Compatibility and validation

- Targets Azeroth Survivors 1.12.1 and its Lua 5.0 runtime.
- Repository architecture and regression audits passed.
- All Lua chunks compiled with Lua 5.1 as a syntax check.
- The install ZIP was validated for archive integrity, the `Arcane/` folder layout, required artwork, multilingual fonts and license notices.

Lua 5.1 compilation is not a substitute for testing in the client's Lua 5.0 runtime.

### v0.7.4 — November 10, 2026

Arcane v0.7.4 is a focused visual-polish update for the skill bar's experience display.

#### What's changed

- **XP level text alignment:** move the level and experience label up by 2 UI pixels so the visible text sits more naturally centered inside the gold progress capsule.
- **Visual consistency:** preserve the existing font, size, color treatment, and horizontal centering.

#### Preserved behavior

- XP tracking and calculations.
- Level progression and level-up animation.
- Progress-bar fill and animation.
- Skill slots, abilities, and jewelry layout.
- Existing saved settings and customization options.

#### Compatibility and validation

- Targets Azeroth Survivors 1.12.1 and its Lua 5.0 runtime.
- Automated architecture and regression audits passed.
- Lua 5.1 compilation passed as a syntax check.
- The install ZIP is validated for archive integrity, expected folder layout, required artwork, multilingual fonts, and license notices.

Lua 5.1 compilation is not a substitute for a live in-game test with the client's Lua 5.0 runtime.

### v0.7.3 — November 9, 2026

Arcane v0.7.3 packages the current mainline HUD as a consistent, verified install. It carries forward the v0.7.2 skill-bar alignment correction and the existing Arcane feature set; this is a packaging and release-process update, not a new gameplay or UI behavior release.

#### Included

- The current Arcane HUD, including the center-diamond alignment to the visible gold rails.
- Existing Classic Arcane, Hybrid and Full Class styling.
- Arcane Nameplates, damage numbers, boss and party frames, minimap, loot, Stats, Damage meter, Luck, Character and run-summary panels.
- Existing language support, artwork, bundled fonts and their license notices.

#### Install package

- **Download:** `ArcaneV0.7.3.zip`
- **Archive layout:** the ZIP opens directly to `Arcane/Arcane.toc`.
- **Assets:** includes the complete `Art/` and `Fonts/` folders, multilingual font files, and attribution/license notices.
- **Upgrade:** extract into `Interface/AddOns`; keep the installed folder named `Arcane`. Existing `ArcaneDB` saved settings are retained.

#### Validation

The release-tag workflow runs the repository architecture and regression audits, compiles every Lua chunk with Lua 5.1 as a syntax check, creates the install ZIP, verifies archive integrity and required assets, and publishes the GitHub Release only after those steps pass.

The target remains Azeroth Survivors 1.12.1 and its Lua 5.0 runtime. Lua 5.1 compilation does not establish live Lua 5.0 compatibility; an in-game smoke test is still required.

### v0.7.2 — November 9, 2026

Arcane v0.7.2 is a focused visual-alignment patch.

#### Skill bar

- Correct the top and bottom center diamond anchors so each diamond sits on the visible gold stripe of its corresponding rail, compensating for transparent artwork padding.
- Both diamonds remain centered horizontally on the full outer panel as the kills, gold and cache dock expands or contracts.
- Preserve the existing diamond artwork, dimensions, palette behavior and vertical placement.

#### Compatibility and validation

- Targets Azeroth Survivors 1.12.1 and its Lua 5.0 runtime.
- Existing skill slots, XP display, jewelry, tally dock, saved settings, languages, artwork and fonts are unchanged.
- Automated audits and Lua compilation run in GitHub Actions; the Lua 5.1 compiler is a syntax check only and does not replace live testing in the game's Lua 5.0 client.
- The full CI install package retains all existing Art and Fonts assets and license notices.

### v0.7.1 — November 9, 2026

Arcane v0.7.1 is a focused usability patch release.

#### Arcane Nameplates settings

- The Arcane Nameplates settings panel can now be dragged with the left mouse button using its open background, just like the Timer and Damage Numbers settings windows.
- The panel is clamped to the screen so it cannot be dragged completely off-screen.
- It remains a child of the main Arcane Options hub, preserving the existing behavior where hiding the hub also hides the Nameplates settings panel.
- The existing controls, color presets, saved settings and native nameplate behavior are unchanged.

#### Compatibility and validation

- Targets Azeroth Survivors 1.12.1 and its Lua 5.0 runtime.
- The automated workflow compiles Lua chunks with Lua 5.1 as a syntax check; this does not replace live testing in the game's Lua 5.0 client.
- Existing font files, language support, artwork and license notices remain part of the full CI-generated install package.

### v0.7 — November 9, 2026

Arcane v0.7 is a substantial polish and reliability release. It builds on the v0.6 architecture refactor and focuses on the parts of the HUD that matter most during a run: readable enemy plates, correct native-frame lifecycle handling, consistent text and palette behavior, dependable run summaries, and a cleaner layout.

#### Enemy nameplates — bigger, clearer, and more reliable

- **Arcane Nameplates identity and upgrade path.** The former Tiny Plates subsystem is now consistently named and namespaced as Arcane Nameplates. Azeroth Survivors' `AZS_*` integration identifiers remain untouched, and the existing `ArcaneDB.nameplates` settings bucket is retained so saved colors and display preferences survive the upgrade.

- **Regular enemy bars are larger.** The standard replacement bar now uses 75% of the native health-bar dimensions instead of 50%, giving health values more room without changing the game's projected nameplate position.
- **Health values stay on one line.** Current and maximum health are rendered without breakable spacing around the separator. The text measures itself and fits to the usable inner width of the bar, including larger health totals.
- **Enemy level is visible at a glance.** A compact square badge sits on the right side of the health bar, using Arcane's dark glass fill, metallic rim, and active title color.
- **The bar is aligned to the actual health bar.** The replacement is centered directly on the native StatusBar rather than reusing an offset calculated from a different anchor point.
- **Native plate discovery is exact and cached.** Arcane recognizes the Azeroth Survivors 1.12 plate structure instead of recursively searching unrelated UI descendants for something that merely resembles a nameplate.
- **Pooled plates update immediately.** Azeroth Survivors reuses native plate buttons. Arcane tracks those known frames, responds to their show/hide lifecycle, refreshes the enemy identity, and reapplies the correct presentation without the old half-second discovery delay.
- **Native visual leftovers stay hidden.** The game can update its own name, level, border, glow, skull, raid marker, and health-bar regions after a plate is created or reused. Arcane suppresses those specific native layers after the game's update so they do not flash through or stack with the replacement.
- **The game's plate ownership stays intact.** Arcane does not reposition, resize, or rescale the WorldFrame root plate. The native `V` key remains the only visibility control, and the replacement follows the same pooled plate.
- **Bosses and guardians keep their full-size treatment.** The regular-enemy size change does not shrink the special-target presentation or remove its debuff handling.
- **World-hover information can stay out of the way.** The persistent default-anchored world tooltip for hovered units, corpses, and world objects is suppressed. Normal tooltips owned by actual UI controls remain available.

#### Text and notification theming

- **Buff and aura feedback uses Arcane's palette.** Positive spell/aura messages—including gained and fading effects—use the active Arcane title color treatment.
- **Healing feedback follows the healing palette.** Healing and critical/periodic healing messages use the established Arcane healing accent.
- **The native gameplay notification feed is themed.** Stock gameplay messages use Arcane typography and the active UX palette in Arcane, Hybrid, and Full Class modes.
- **The notification feed stays transparent and borderless.** It can be repositioned with Move frames and controlled from Arcane Options without replacing the game's message queue or event routing.
- **Real Lua script errors remain separate.** The gameplay notification feed is not confused with the client's actual script-error window.
- **Zone announcements remain original.** Names such as “Tower of Azora” keep Blizzard's original wording, font, size, contextual color, position, and fade. No Arcane banner, outline, trim, or overlay is applied to zone or subzone text.

#### UI styles and palette consistency

- **Full Class now reaches the wider Arcane UI.** The active class palette is applied across shared panels and consumers, including player and party frames, minimap, Stats, Damage meter, Luck, Character, pet and stored-level-up panels.
- **Classic Arcane remains bronze.** Its established bronze/gold treatment is preserved.
- **Hybrid keeps its intended split.** The skill bar receives its class treatment while the rest of the shared UI retains the bronze Arcane look.
- **The boss timer keeps its own zone palette.** Its contextual treatment is not overwritten by the global Full Class palette.
- **The selector is now named for its real scope.** The Options label describes the overall UI style rather than implying that it only affects the skill bar.

#### Layout, movement, and native UI cleanup

- **Move frames is the deliberate positioning mode.** Ordinary clicks no longer drag Stats, Luck, and Damage meter windows by accident. Use the mover overlay to reposition them; the established saved-position and resize behavior remains.
- **Stats has a cleaner default position.** It resets directly above the Damage meter, aligned to the meter's right edge. Damage meter and Luck retain their right-side defaults.
- **Party frames sit below the player frame.** The default party stack is aligned with the player frame instead of occupying a disconnected position.
- **The redundant target pane is removed.** Arcane keeps its player frame and the enemy/boss presentation without adding a separate selected-target portrait and health window. Native target selection is unchanged.
- **Unused bag access is removed safely.** The B key is cleared only when it is currently assigned to a bag-opening action. Other B bindings and the player's saved key map are not overwritten.
- **The unused Honor tab stays hidden.** This remains true even when Arcane's custom Character panel is disabled.
- **The duplicate Luck stat row is gone.** Luck remains available in its own dedicated window; it no longer appears a second time in the Stats plate.

#### Run summary lifecycle

- **The summary survives the transition screen.** It remains visible during “Move to begin” after a run ends.
- **It dismisses when the next run actually starts.** The summary closes on the transition into active play rather than disappearing too early.
- **Repeated outcomes work correctly.** A second run that ends with the same result as the first still receives its own summary.
- **The summary uses a stable end-of-run snapshot.** It compares the full run result and statistics so stale data from the previous run cannot reopen an old summary during the next run.
- **Close and endless-victory behavior are preserved.** The stored summary remains available after the live API clears its end data, and the close control continues to work.

#### Compatibility and upgrade notes

- Arcane remains targeted at **Azeroth Survivors 1.12.1 and its Lua 5.0 runtime**.
- Azeroth Survivors integration names such as `AZSUNITS`, `AZS_UNITS`, and other `AZS_*` APIs remain game-owned and unchanged.
- Existing saved-variable contracts—including `ArcaneDB.nameplates`—are preserved. This release does not require wiping Arcane settings.
- The native enemy-plate `V` key remains in charge of plate visibility.
- Install by replacing the existing `Arcane/` addon folder with the v0.7 package. Keep the folder named exactly `Arcane`.

#### Validation

- Repository architecture and regression audits passed.
- Lua source chunks compiled and the local-variable limits passed.
- The installable addon ZIP passed archive validation.
- The CI compiler uses Lua 5.1 as a syntax and chunk-limit check; it does not emulate the game's Lua 5.0 client. Live-client checks remain the authority for in-game behavior.

**Thank you for playing with Arcane!**

---

### v0.6 — November 8, 2026

- **Arcane Nameplates identity:** move the integrated enemy-plate renderer into Arcane-owned modules, namespace and frame-state names. Preserve the game's `AZS_*` integration and the existing `ArcaneDB.nameplates` saved settings for upgrades.
- **Arcane Nameplates refactor:** reorganize the built-in enemy-plate replacement into state, special-target, visual and controller modules. Keep its health bars on Arcane's shared bar renderer.
- **Native visibility ownership:** the game's `V` command remains the only enemy-plate visibility control. Arcane's replacement is attached to the same pooled native plate buttons, with no second enable/hide switch or stock-renderer fallback.
- **Safer native restoration:** capture and restore only native child visibility and alpha; leave the game's projected plate position and geometry untouched. Avoid blanket show-all recovery when the original state is unknown.
- **Pooled-frame and update fixes:** identify only the game's native plate buttons, refresh reused pool slots without stale state, retry incomplete styling, cache special-target/debuff lookups, and isolate errors to the affected plate.
- **Regression coverage:** add a dedicated Arcane Nameplates audit to the repository's CI checks.

### v0.5 — November 8, 2026

- **Classic skill bar medallions:** use the supplied high-resolution gold dragon/A artwork on both default endcaps, mirrored on the right and aligned against Hybrid's lower ornamental tails. The bar rails, slots, spacing and other styles remain unchanged.
- **README preview:** replace the older preview image with a current in-game screenshot showing the v0.5 HUD.

### v0.4 — November 8, 2026

- **Standalone Stats window:** a movable, resizable tracker for 29 run stats, grouped by Offense, Survival, Area and DoTs, and Run. Choose the stats to show; increases and decreases briefly flash green and red.
- **Party shields:** party health bars now show detected absorb shields using Arcane's existing animated glass-and-stripe overlay.
- **Target portrait rings:** bosses and final bosses receive the original gold elite dragon ring; guardians receive the silver rare ring. The corrected segmented texture keeps the full ring intact.
- **Damage-number choices:** six optional custom fonts join the four built-in faces; six optional critical-hit backdrops add Flame, Frost, Arcane, Holy, Shadow and Storm treatments. The default backdrop remains None.
- **Minimap readability:** cache and lair markers fade near the player's arrow and return to full strength with distance.
- **Loot rarity correction:** Tier 0.5 set armor is identified as Epic (purple), while exact named Tier 0.5 weapons retain their Legendary rarity.

### v0.3

- **Three selectable skill-bar styles:** Classic Arcane remains the unchanged default for existing installs; Hybrid combines the gold Arcane A medallion on the left with the active class crest on the right; Full Class uses class-specific paired emblems, rails and tinted glass.
- **Nine class palettes:** Warrior, Paladin, Hunter, Rogue, Priest, Shaman, Mage, Warlock and Druid receive dedicated skill-bar styling. The selected style persists in `ArcaneDB.bar.style`.
- **Hybrid medallion treatments:** class-colored enamel variants are supplied for Warrior, Paladin, Rogue, Priest, Shaman, Mage and Warlock. Hunter and Druid retain the approved original green Arcane medallion; the gold dragon/A artwork is preserved.
- **Hybrid panel edge:** retain the complete right-hand panel endcap beneath the class crest so the bar does not appear cut off.

### v0.2

This release consolidates the current Arcane UI feature set and the previously recorded improvements below. Earlier internal development version labels are intentionally grouped into this release.

- **Skill bar branding:** replace both dragon endcaps with transparent gold-and-black Arcane A medallions; preserve the existing panel rails, slots, and spacing, and keep chat glass clear of the full medallion.
- **Loot pop-up:** Arcane shows item drops with their icon, name and rarity color, plus collection status; marks appear as separate notifications. Up to three stack and fade away. The game's own loot pop-up is restored when the Loot part is turned off.
- **Boss bars:** boss and mini-boss bars are 20% larger; the existing size setting still scales them on top.
- **Boss skulls:** boss skulls are 20% larger, with increased minimum and maximum sizes. Guardian skulls retain their previous apparent size.

- **Lua 5.0 compatibility:** the addon source targets the client's Lua 5.0 runtime.
- **Repository layout:** addon source modules and assets live at the repository root; release packages place them inside the required `Arcane/` install folder.
- **Arcane Nameplates:** regular nameplates now use Arcane's shared FRIZQT face, hostile-name color and layered enemy-red bars; bosses and guardians use the same bar style at full size. The health numbers inside the bars have their own Show health numbers toggle, independent of bar visibility. The game's health values, V visibility toggle and captured native child visibility and alpha are restored during pooled-frame reuse and logout.
- **Bronze gold everywhere:** every frame's metal (your frame, your target and party, the boss bars, the minimap ring, the meter, the luck window and the rest) is the skill bar's bronze gold in every zone, instead of taking the zone's colors. The boss timer keeps its own.
- **Dragons:** both face out now, perched on the bar's ends with the end rail behind them.
- **The skill bar keeps one size:** it no longer grows when a run starts and the kills, gold and cache show up, or as their numbers get longer.

- **New skill bar look**, from your own bar picture: a painted golden dragon sits on each end of the bar, facing in, wings raised, with room so it never covers a slot; gold diamonds mark the middle of the top and bottom rails.
- **One gold everywhere:** the panels' metal, the titles and tooltip headings, the borders and the rank boxes all take the same golds as that picture.

- **Dragons:** the body is one smooth piece now (neck, chest, haunch and thigh flow into each other instead of reading as separate shapes), with a band of domed belly plates down its front. The second wing is folded over the neck instead of sticking up behind it, and the front legs are a pair.

- **Dragons:** the skill bar's dragons are redrawn rearing up: jaws open, forelegs raised with claws curled, crouched on a hind leg, wings spread high, and the tail sweeping along the ground to a tip of flame. Their scales are now raised plates with depth: each one domed, overlapping the next with a step of shadow.

- **Talent window:** the Talents tab (or `/Arcane talents`) opens Arcane UI's own talent window: your trees side by side with their names and points, every talent you learned as its icon with its rank (point at one for its name), and the total. Tree names are in your language, by the game's own words.
- **Damage numbers:** a number that keeps adding hits (a DoT ticking on, a spell's crowd total) grows as it stacks, up to about a third bigger after a second and a half. Every number is a touch smaller to make room.
- **Dragons:** the skill bar dragons' front legs bend naturally at the elbow and grip the ground with clawed hands, the hind feet have toes and claws, and the tail ends in a barb instead of an anchor.
- **Downed friends:** the mark and its class crest are more solid (still see-through).

- **Damage numbers and the level-up cards:** picking a card no longer sends black icons flashing across the screen. The numbers step aside while the cards are up, the ones from before are dropped as the cards close, and new hits show as the fight resumes.

Fixes from playtesting:
- **Talents:** the Talents tab opens the game's own Talents window, with Azeroth Survivors' real trees, milestones and points (Arcane UI's page showed the wrong talents).
- **Level-up cards:** behind the cards, the character window now goes as dark as the rest of the game instead of showing through half lit.
- **Addon list:** Arcane UI's description in Options → AddOns is one short line instead of a wall of text.
- **Party frames:** the health bars' class colors are richer and brighter, so every class reads at a glance.
- **Run summary:** the numbers stay still once it opens (in co-op the run goes on after you fall, and they kept flickering).
- **Guardian bars:** narrower, thinner and closer together, so several guardians don't crowd the screen; bosses keep their full bars.
- **Skulls:** guardians get a skull too (in an amber glow), and bosses a fiercer horned skull with smouldering red eyes. Also fixes the skulls switching themselves off with an error after a few bosses had come and gone.
- **Downed friends:** their class crest shows inside the revive mark, as see-through as the mark.
- `/Arcane probe` also lists the game's AZS tables.

- **Downed friends (co-op):** when a friend goes down, a banner says so with the raid warning sound. A glowing mark shows where they lie (stand on it to bring them back), with their name in their class color and the distance; while you revive them it turns green and counts up. While they're off the screen, a gold arrow at its edge points the way, with the distance.
- **Stored level-ups:** with the game's Store Level-Ups on, a glowing Level Up! button over the skill bar shows how many wait; click it to pick their cards. It pulses when one more comes.
- **Run summary:** when a run ends, a panel shows your time, level, kills, elites, guardians and bosses slain, damage dealt (and a second) and taken, gold earned and caches opened, counting up. Close it with its x; it moves with Move frames.
- **Damage Taken:** a new view in the damage meter: what hit you, the most first, per second.
- The options window has room for the three new parts.

- Each ability on the skill bar shows its rank in a little gold-rimmed box on its bottom right corner. When a card ranks one up, the box and the ability flash gold as you come back from the cards.
- `/Arcane probe` also shows the game's spells, their ranks and the rank each slot found.

- A skull floats over each boss, wherever it is on the screen, without a target or a nameplate: large when the boss is near, small when it's far, glowing gold over the final boss. It fades away when the boss falls. Mini-bosses have none. Turn it off or size it in the options (Boss skulls).
- The options window has two columns now, so it fits on any screen.
- `/Arcane probe` also shows what the game says about the bosses' places and downed friends.

- The Talents page now looks like the game's talent window: each tree in its own framed panel with its background painting, the full grid of talents, and branches with arrows from each talent to the ones it opens. Talents with points are lit with their rank, ones you could take are in color, locked ones are greyed.

- The Skills tab becomes a Talents page with your three talent trees side by side.
- The Honor tab is gone (no PvP).

- The talents strip under the model is removed for now.

- Character window in Arcane UI's look: gear slots lit in their rarity color, the run's stats grouped in a panel beside it (zeros dimmed, changes flashing), the portrait in a ring.
- `/Arcane probe` prints what the game gives addons.

- New heavier dragons on the skill bar, wrapped in their wings and sitting flush against the frame.
- Over an edge that sizes a window, the cursor becomes the resize arrow.

- The meter's and luck window's gems become crossed swords and a clover on the minimap's edge, draggable around it, dimmed while their window is hidden.

- The A button on the minimap's edge opens the options; right-click frees or locks the frames.
- Tooltips show Chinese, Japanese, Korean, Russian, Polish and Turkish letters.
- Damage numbers keep a proc's hits (like Shadow Weaving) apart from the spell it borrows, with its own icon.

- Bundled fonts so every language shows its letters.

---

### Developer reference

This section records the project's runtime constraints and observed Azeroth Survivors addon API. It is a maintainer reference, not a list of release changes. API observations should be checked against the live client before depending on them.

#### Runtime and coding constraints

- Arcane targets the Azeroth Survivors 1.12.1 client and its **Lua 5.0** runtime. Do not assume modern WoW widget methods or newer Lua features are available.
- Keep chunk-level local declarations below Lua 5.0's 200-local limit. Group related state and constants under a table instead of continually adding file-scope locals.
- Use Lua 5.0-compatible idioms: use `table.getn` for arrays, `string.find` with captures instead of `string.match`, and `math.mod` where appropriate. Avoid the length operator, hex literals, `goto`, and Lua 5.1+ vararg patterns.
- Pass game APIs only the arguments they require; avoid stray `nil` arguments. Use the shared protected-call helper where appropriate.
- Remove array entries with `table.remove`. Do not create holes in arrays that are read with `table.getn`.
- Core's memo writers (`C.SetText`, `C.Size`, `C.Width`, `C.Place`, `C.Vis`, `C.Alpha`, `C.Color`, `C.TextColor`, `C.TextWidth`) skip unchanged writes. Do not mix them with direct writes to the same region.
- Route player-facing strings through `C.L`, `C.F` or `C.LText`; keep all 11 addon languages aligned with the English keys.
- Register each UI part through `C.RegisterPart`, expose its enabled state, and restore the game's own UI when Arcane's replacement is disabled. Guard frame-update work against errors.
- Preserve Arcane's existing visual identity and artwork. Comments should explain what the player sees in plain English.

#### Testing

The repository's GitHub workflow performs static architecture checks, compiles Lua chunks with Lua 5.1, runs runtime regressions and production syntax checks under genuine upstream Lua 5.0, and checks the generated ZIP. The runtime regression tests use a mock legacy frame and API implementation, not the actual game client or a complete in-game API fixture. These checks exercise actual Lua 5.0 language semantics on covered paths, but do **not** prove widget-method availability, live API return shapes, or correct restoration of the game's UI.

Load changes in the actual client and check the affected behavior, especially frame methods, event data, visibility restoration, saved positions and cross-system interactions. Use `/Arcane probe` to collect live values when an API shape is uncertain. Never report a live test as passed unless it was actually run.

#### Recorded Azeroth Survivors API observations

These are recorded observations, not a substitute for checking the current client. Some tables are only partially mapped.

- **Run state:** `AZS_RUN` includes fields such as `lvl`, `xp`, `xpn`, `gold`, `kills`, `chest`, `rr`, `rrc`, `px` and `py`. `AZS_STATS` includes `luck` and `gluck`; its complete field list is not known. Related functions include `AZS_GetPhase`, `AZS_GetRunTime` (stops during cards and pause), `AZS_GetRunLength` and `AZS_GetLocalTime`.
- **Minimap data:** `AZS_LAIRS` and `AZS_LAIRS_UPDATED` expose lair state (including asleep, awake and empty), `left`, `x`, `y` and `flag`. Chests are exposed through `AZS_CHESTS`.
- **Game HUD:** `AZS_SetHudShown` and `AZS_IsHudShown` control or report HUD pieces such as `flag` and `localClock`. `AZS_SetOnTopOfScreens` manages frames that must remain above game screens.
- **Combat text:** `AZS_GetCombatTextCapabilities`, `AZS_GetCombatTextEvents(cursor, max)`, `AZS_ProjectCombatTextAnchors` and `AZS_RegisterCombatTextFrameHandler`. Events include `meterSource`, `meterSourceKey` and distance from the hero.
- **Meter API v1:** `AZS_GetMeterContext`, `AZS_GetMeterSnapshot(query)` and checkpoints. Snapshot sources carry names and icons. Related getters cover summons, totems, bosses and guardians. `AZS_GetMeterLoadout({ apiVersion = 1, runId [, ownerId] })` accepts only those query keys and returns abilities (`sourceKey`, `rank`, `slotId`, `learned`, `passive`), equipment, talents, run jewelry, and source icons. Skill-bar rank boxes match abilities to slots by icon, falling back to `slotId` when needed.
- **Spells:** `AZS_SPELLS` and `AZS_SPELLS_UPDATED`; entries have `key`, `spell`, `rank`, `cd` and `cdmax`, with no slot field.
- **Run summary:** `AZS_GetRunSummary()` is nil while a run is ongoing; at its end, `AZS_END` has been observed with `result` (victory, defeat or left), `t`, `lvl`, `kills`, `elites`, `guardians`, `bosses`, `dmg`, `taken`, `gold`, `chests`, `magnets`, `endl` and `hero`.
- **Damage taken:** `AZS_TAKEN` and `AZS_TAKEN_UPDATED` expose entries with `source` and `dmg`. The meter API itself has only damage and healing metrics.
- **Stored level-ups:** `AZS_GetStoredLevels()` (also reflected by `AZS_RUN.sl`), `AZS_IsStoringLevels()`, `AZS_OpenStoredLevels()` and `AZS_SetStoringLevels(on)`. The game's button is the `levels` HUD part.
- **Downed players and revives:** `AZS_DOWNED` entries have been observed with `id`, `name`, `x`, `y`, `z`, `ep` and `state`. `AZS_GetRevive()` / `AZS_REVIVE` expose `down`, `share`, `by`, `reviving` and `rshare`. `PlaySound(kit)` can play game sounds such as `RaidWarning`.
- **World anchors (API 0.139.2 observation):**
  - `AZS_GetWorldAnchorCapabilities()` reports kinds `enemy`, `elite`, `guardian`, `boss`, `finalBoss`, `cache`, `guardianLair` and `downedPartyMember`; attachments are `position` and `overhead`, with up to 256 results per call.
  - `AZS_GetWorldAnchors(query, cursor, limit)` accepts nil or a query containing only `kinds` and `states`; cursor is nil or a string, and limit is 1–256. The response includes `apiVersion`, `catalogId`, `entries`, `hasMore`, `nextCursor` and `overflowed`. Entries include `anchorId`, `kind`, `state`, `attachments`, `positionAvailable`, coordinates and relevant ids. Observed errors include `NOT_READY`, `CATALOG_CHANGED` (restart the read from the beginning) and `INVALID_ARGUMENT`.
  - `AZS_ProjectWorldAnchors(requests)` accepts requests containing `anchorId`, `attachment` (`position` or `overhead`) and an optional yard-based `offset` with `x`, `y` and `z`. The response includes `cameraSampleId`, `frameCurrent` and entries with projection states such as `onScreen`, `offscreen`, `behindCamera`, `clipped`, `notReady`, `expired`, `unknownAnchor`, `worldChanged` and `unsupportedAttachment`, plus coordinates, camera depth, UI units per yard and player distance.
  - `AZS_RegisterWorldAnchorFrameHandler(fn)` runs each frame after the camera, like the combat-text frame handler.
  - `AZS_GetDownedPartyMembers()` has been observed to return entries with `id`, `name`, `positionAvailable`, `anchorStatus`, `anchorId`, coordinates, `mapId`, `runId` and `spaceId`. Before the run's lines exist, it may return nil and an error.
  - The exact nesting of some API responses has not been confirmed; use `/Arcane probe` in the live client before depending on it.
- The game's own localized words (for example, `end.victory`) are JSON embedded in the client and have been observed in 14 languages. When extracting non-ASCII text, read the client bytes as UTF-8; ordinary `strings` output drops those characters.
- The game's Lua API definitions and comments have been located in the client at `https://wow.aethus.pl/wenilla_bg.wasm`. Searching its extracted strings for `function AZS_` can help investigate API behavior; native-side field names and errors are also present there.
<!-- RELEASE_HISTORY_END -->