-- Saved-variable access and lifecycle callback registration.
local C = Arcane

------------------------------------------------------------------------ saved settings
C.inits, C.worlds, C.logouts = {}, {}, {}
function C.OnInit(fn) table.insert(C.inits, fn) end
function C.OnWorld(fn) table.insert(C.worlds, fn) end
function C.OnLogout(fn) table.insert(C.logouts, fn) end

function C.Root()
	if type(ArcaneDB) ~= "table" then ArcaneDB = {} end
	return ArcaneDB
end

-- a part's own table inside ArcaneDB, with its defaults filled in
function C.DB(name, defaults)
	local root = C.Root()
	root.drops = nil -- the drops window is gone: forget what it kept
	if type(root[name]) ~= "table" then root[name] = {} end
	local db = root[name]
	if defaults then
		for k, v in pairs(defaults) do
			if db[k] == nil then db[k] = v end
		end
	end
	return db
end

------------------------------------------------------------------------ Arcane-wide UI scale
-- 100% is calibrated to the approved compact UI. Never modify UIParent, WorldFrame
-- or the game's CVar. Each part retains its own local scaling preference.
local UI_BASE_SCALE = 0.8
local scaledFrames = setmetatable({}, { __mode = "k" })
local nativeScales = setmetatable({}, { __mode = "k" })
local scaleListeners = {}

function C.GetUIScale()
	local cfg = type(ArcaneDB) == "table" and ArcaneDB.uiScale
	return C.Clamp(type(cfg) == "table" and tonumber(cfg.scale) or 1, 0.5, 1.8)
end

function C.UIScaleFactor()
	return UI_BASE_SCALE * C.GetUIScale()
end

local function AncestorScaled(frame)
	local parent = frame.GetParent and frame:GetParent()
	while parent do
		if scaledFrames[parent] then return true end
		parent = parent.GetParent and parent:GetParent()
	end
	return false
end

local function ApplyScale(frame, entry)
	local scale = entry.base
	if not entry.inherit or not AncestorScaled(frame) then
		scale = scale * C.UIScaleFactor()
	end
	-- At large settings keep the controls reachable on small screens.
	if entry.dialog and UIParent and frame.GetWidth and frame.GetHeight then
		local w, h = frame:GetWidth(), frame:GetHeight()
		local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
		if w and h and sw and sh and w > 0 and h > 0 and sw > 0 and sh > 0 then
			scale = math.min(scale, (sw - 12) / w, (sh - 12) / h)
		end
	end
	if math.abs((frame:GetScale() or 1) - scale) > 0.00001 then frame:SetScale(scale) end
	return scale
end

function C.SetPartScale(frame, base, inherit, dialog)
	if not frame then return 1 end
	local entry = scaledFrames[frame] or {}
	entry.base, entry.inherit, entry.dialog = tonumber(base) or 1, inherit, dialog
	scaledFrames[frame] = entry
	return ApplyScale(frame, entry)
end

function C.PartBaseScale(frame)
	local entry = scaledFrames[frame]
	return entry and entry.base or (frame:GetScale() or 1)
end

function C.UnscalePart(frame, restore)
	if not frame then return end
	local entry = scaledFrames[frame]
	scaledFrames[frame] = nil
	if entry or restore then frame:SetScale(restore or entry.base) end
end

-- Stock widgets participate only while Arcane is actually dressing them.
function C.ScaleNativePart(frame, enabled, localScale)
	if not frame or not frame.GetScale or not frame.SetScale then return end
	if enabled then
		if not nativeScales[frame] then nativeScales[frame] = frame:GetScale() or 1 end
		C.SetPartScale(frame, nativeScales[frame] * (AncestorScaled(frame) and 1 or (tonumber(localScale) or 1)), true)
	elseif nativeScales[frame] then
		C.UnscalePart(frame, nativeScales[frame])
		nativeScales[frame] = nil
	end
end

function C.RefreshScaleFrames()
	for frame, entry in pairs(scaledFrames) do ApplyScale(frame, entry) end
end

function C.OnUIScale(fn)
	table.insert(scaleListeners, fn)
end

function C.SetUIScale(value)
	C.DB("uiScale", { scale = 1 }).scale = C.Clamp(tonumber(value) or 1, 0.5, 1.8)
	C.RefreshScaleFrames()
	for i = 1, table.getn(scaleListeners) do scaleListeners[i]() end
	-- Reapply saved and linked anchors only after every root has its new scale.
	if C.movers and C.ApplyPos then
		for pass = 1, 2 do
			for i = 1, table.getn(C.movers) do C.ApplyPos(C.movers[i]) end
		end
	end
end

C.OnLogout(function()
	for frame, base in pairs(nativeScales) do C.UnscalePart(frame, base) end
end)
