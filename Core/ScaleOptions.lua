-- HUD-local and global layout scales are independent.
local C = Arcane
C.RegisterPart({
	key = "hudSize", name = "HUD Size", scaleOnly = true,
	note = "Resize the skill bar independently of the rest of Arcane UI.",
	getScale = function() return C.DB("bar", {scale = 1}).scale or 1 end,
	setScale = function(value)
		value = C.Clamp(tonumber(value) or 1, .5, 1.8)
		for _, part in pairs(C.parts) do
			if part.key == "bar" and type(part.setScale) == "function" then
				part.setScale(value)
				break
			end
		end
	end,
})
C.RegisterPart({
	key = "uiScale", name = "UI Scale", scaleOnly = true,
	note = "Scale all of Arcane UI together. Individual part sizes remain independent. Does not change the game's UI Scale.",
	getScale = C.GetUIScale,
	setScale = C.SetUIScale,
})
