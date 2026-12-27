-- Arcane UI: the nine shared class palettes used by Full Class and the skill-bar skins.
-- Values are adapted from the synced Creed base; the class art keeps its original paint.
-- Universal emblem geometry: left/right {source center X, center Y, visible ring diameter}.
-- Measured from the original 512x256 BLPs, excluding class-specific ornaments.
Arcane.BarStyleData = {
	warrior = {
		key = "warrior", emblem = "Warrior",
		emblemBounds = { { 220, 128, 140 }, { 292, 131, 140 } },
		fill = { 0.55, 0.17, 0.11 }, metal = { 0.80, 0.64, 0.46 },
		title = { 0.92, 0.80, 0.64 }, rim = { 0.51, 0.41, 0.29 },
		gem = { 0.62, 0.17, 0.12 }, glow = { 0.62, 0.34, 0.22 },
		trough = { 0.08, 0.04, 0.03 }, mc = { 0.96, 0.82, 0.64 },
	},
	paladin = {
		key = "paladin", emblem = "Paladin",
		emblemBounds = { { 220, 130, 145 }, { 292, 130, 143 } },
		fill = { 0.62, 0.47, 0.23 }, metal = { 0.96, 0.62, 0.78 },
		title = { 1.00, 0.82, 0.90 }, rim = { 0.61, 0.40, 0.50 },
		gem = { 0.67, 0.57, 0.27 }, glow = { 0.62, 0.46, 0.55 },
		trough = { 0.07, 0.03, 0.05 }, mc = { 1.00, 0.86, 0.93 },
	},
	hunter = {
		key = "hunter", emblem = "Hunter",
		emblemBounds = { { 220, 128, 140 }, { 292, 128, 140 } },
		fill = { 0.22, 0.40, 0.17 }, metal = { 0.64, 0.82, 0.42 },
		title = { 0.82, 0.94, 0.62 }, rim = { 0.22, 0.38, 0.20 },
		gem = { 0.24, 0.44, 0.21 }, glow = { 0.22, 0.40, 0.21 },
		trough = { 0.03, 0.06, 0.02 }, mc = { 0.86, 0.97, 0.72 },
	},
	rogue = {
		key = "rogue", emblem = "Rogue",
		emblemBounds = { { 220, 128, 144 }, { 293, 130, 140 } },
		fill = { 0.48, 0.25, 0.58 }, metal = { 0.94, 0.88, 0.40 },
		title = { 1.00, 0.97, 0.62 }, rim = { 0.60, 0.56, 0.26 },
		gem = { 0.67, 0.63, 0.23 }, glow = { 0.62, 0.60, 0.35 },
		trough = { 0.06, 0.06, 0.02 }, mc = { 1.00, 0.98, 0.72 },
	},
	priest = {
		key = "priest", emblem = "Priest",
		emblemBounds = { { 212, 127, 145 }, { 291, 137, 130 } },
		fill = { 0.58, 0.56, 0.48 }, metal = { 0.84, 0.86, 0.92 },
		title = { 0.97, 0.97, 1.00 }, rim = { 0.54, 0.55, 0.59 },
		gem = { 0.60, 0.62, 0.67 }, glow = { 0.59, 0.60, 0.62 },
		trough = { 0.05, 0.05, 0.07 }, mc = { 1.00, 1.00, 1.00 },
	},
	shaman = {
		key = "shaman", emblem = "Shaman",
		emblemBounds = { { 221, 127, 140 }, { 293, 127, 140 } },
		fill = { 0.14, 0.35, 0.70 }, metal = { 0.30, 0.58, 0.95 },
		title = { 0.58, 0.82, 1.00 }, rim = { 0.19, 0.37, 0.61 },
		gem = { 0.21, 0.44, 0.67 }, glow = { 0.29, 0.47, 0.62 },
		trough = { 0.02, 0.04, 0.08 }, mc = { 0.66, 0.86, 1.00 },
	},
	mage = {
		key = "mage", emblem = "Mage",
		emblemBounds = { { 226, 123, 168 }, { 292, 129, 141 } },
		fill = { 0.20, 0.39, 0.74 }, metal = { 0.48, 0.82, 0.95 },
		title = { 0.72, 0.93, 1.00 }, rim = { 0.31, 0.52, 0.61 },
		gem = { 0.38, 0.59, 0.67 }, glow = { 0.41, 0.57, 0.62 },
		trough = { 0.02, 0.05, 0.07 }, mc = { 0.80, 0.95, 1.00 },
	},
	warlock = {
		key = "warlock", emblem = "Warlock",
		emblemBounds = { { 220, 128, 140 }, { 291, 125, 130 } },
		fill = { 0.48, 0.16, 0.58 }, metal = { 0.64, 0.55, 0.86 },
		title = { 0.84, 0.76, 1.00 }, rim = { 0.41, 0.35, 0.55 },
		gem = { 0.43, 0.28, 0.64 }, glow = { 0.47, 0.40, 0.62 },
		trough = { 0.04, 0.03, 0.07 }, mc = { 0.86, 0.80, 1.00 },
	},
	druid = {
		key = "druid", emblem = "Druid",
		emblemBounds = { { 220, 129, 142 }, { 292, 131, 140 } },
		fill = { 0.31, 0.51, 0.16 }, metal = { 1.00, 0.58, 0.16 },
		title = { 1.00, 0.76, 0.44 }, rim = { 0.64, 0.37, 0.10 },
		gem = { 0.67, 0.38, 0.07 }, glow = { 0.62, 0.42, 0.19 },
		trough = { 0.07, 0.04, 0.01 }, mc = { 1.00, 0.82, 0.52 },
	},
}
