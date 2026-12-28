-- Shared Arcane metal panel, rail, endcap and medallion construction.
local C = Arcane

-- Preserve the approved panel width and the prior chat clearance without allocating hidden artwork.
local P_RAIL, P_CORNER = 8, 16
C.PANEL_RAIL, C.PANEL_CORNER, C.PANEL_ROOM = P_RAIL, P_CORNER, 79
C.PANEL_CHAT_X, C.PANEL_CHAT_Y = 109.50141762644971, 82.46787371134018
local GOLD = { 0.95, 0.79, 0.44 }
function C.Panel(frame, classBar)
	local p = { frame = frame, metal = {} }
	p.fill = C.Tex(frame, "BACKGROUND", C.ART .. "PanelFill")
	p.fill:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -2)
	p.fill:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
	local function Rail(art, a1, x1, y1, a2, x2, y2)
		local t = C.Tex(frame, "BORDER", C.ART .. art)
		t:SetPoint(a1, frame, a1, x1, y1)
		t:SetPoint(a2, frame, a2, x2, y2)
		table.insert(p.metal, t)
		return t
	end
	p.railT = Rail("PanelRailT", "TOPLEFT", P_CORNER, 0, "TOPRIGHT", -P_CORNER, 0)
	p.railT:SetHeight(P_RAIL)
	p.railB = Rail("PanelRailB", "BOTTOMLEFT", P_CORNER, 0, "BOTTOMRIGHT", -P_CORNER, 0)
	p.railB:SetHeight(P_RAIL)
	if classBar then return p end
	local railL = Rail("PanelRailL", "TOPLEFT", 0, -P_CORNER, "BOTTOMLEFT", 0, P_CORNER)
	local railR = Rail("PanelRailR", "TOPRIGHT", 0, -P_CORNER, "BOTTOMRIGHT", 0, P_CORNER)
	railL:SetWidth(P_RAIL)
	railR:SetWidth(P_RAIL)

	for _, c in ipairs({ { "TOPLEFT", "TL", 1, -1 }, { "TOPRIGHT", "TR", -1, -1 }, { "BOTTOMLEFT", "BL", 1, 1 }, { "BOTTOMRIGHT", "BR", -1, 1 } }) do
		local t = C.Tex(frame, "BORDER", C.ART .. "PanelCorner" .. c[2])
		t:SetWidth(P_CORNER)
		t:SetHeight(P_CORNER)
		t:SetPoint(c[1], frame, c[1], 0, 0)
		table.insert(p.metal, t)

		local d = C.Tex(frame, "ARTWORK", C.ART .. "Diamond")
		d:SetWidth(13)
		d:SetHeight(13)
		d:SetPoint("CENTER", frame, c[1], c[3] * 2, c[4] * 2)
		table.insert(p.metal, d)

	end
	return p
end

function C.PanelMetal(pal)
	return GOLD[1], GOLD[2], GOLD[3]
end

function C.PanelTheme(p, pal)
	local tr = pal.trough
	local mr, mg, mb = C.PanelMetal(pal)
	for i = 1, table.getn(p.metal) do p.metal[i]:SetVertexColor(mr, mg, mb) end
	p.fill:SetVertexColor(0.5 + tr[1] * 0.3, 0.47 + tr[2] * 0.3, 0.44 + tr[3] * 0.3, 0.95)
end
