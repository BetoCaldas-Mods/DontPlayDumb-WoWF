local _, ns = ...

-- Round button on the minimap edge with the goblin. Click opens the history, right click the
-- memory and CPU tab, drag moves it
-- around the minimap. /dpd minimap hides or shows it.
local LOGO = "Interface\\AddOns\\!DontPlayDumb\\Media\\Logo"
local button

local function Settings() return DontPlayDumbDB.minimap end

local function Place()
	local angle = math.rad(Settings().angle or 200)
	local r = Minimap:GetWidth() / 2 + 5
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
end

local function OnDrag()
	local mx, my = Minimap:GetCenter()
	local px, py = GetCursorPosition()
	local scale = Minimap:GetEffectiveScale()
	Settings().angle = math.deg(math.atan2(py / scale - my, px / scale - mx)) % 360
	Place()
end

local function Tooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_LEFT")
	GameTooltip:SetText(ns.NAME, 1, 1, 1)
	local last = DontPlayDumbDB.history[#DontPlayDumbDB.history]
	if last then
		GameTooltip:AddLine(("Last: %s, %s = %s at %s"):format(last.addon or "someone unseen", last.cvar,
			last.value, date("%H:%M", last.last)), 1, 0.82, 0)
	else
		GameTooltip:AddLine("Nobody touched your settings yet.", 0.6, 0.6, 0.6)
	end
	GameTooltip:AddLine("Click: who changed what")
	GameTooltip:AddLine("Right click: who's heavy (memory and CPU)")
	GameTooltip:AddLine("Drag: move me")
	GameTooltip:Show()
end

local function Create()
	button = CreateFrame("Button", "DontPlayDumbMinimapButton", Minimap)
	button:SetSize(31, 31)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(8)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")
	button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

	local background = button:CreateTexture(nil, "BACKGROUND")
	background:SetSize(20, 20)
	background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	background:SetPoint("TOPLEFT", 7, -5)

	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetSize(19, 19)
	icon:SetTexture(LOGO)
	icon:SetPoint("TOPLEFT", 6, -5)

	local border = button:CreateTexture(nil, "OVERLAY")
	border:SetSize(53, 53)
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	border:SetPoint("TOPLEFT")

	button:SetScript("OnClick", function(_, mouse)
		if mouse == "RightButton" then ns.ToggleWeight() else ns.ToggleHistory() end
	end)
	button:SetScript("OnDragStart", function(self)
		self:LockHighlight()
		self:SetScript("OnUpdate", OnDrag)
		GameTooltip:Hide()
	end)
	button:SetScript("OnDragStop", function(self)
		self:UnlockHighlight()
		self:SetScript("OnUpdate", nil)
	end)
	button:SetScript("OnEnter", Tooltip)
	button:SetScript("OnLeave", GameTooltip_Hide)
	Place()
end

local function Update()
	if Settings().hide then
		if button then button:Hide() end
	else
		if not button then Create() end
		button:Show()
	end
end

function ns.ToggleMinimapButton()
	Settings().hide = not Settings().hide
	Update()
	ns.Say(Settings().hide and "Button's gone. /dpd minimap brings me back." or "Here I am, by the minimap.")
end

table.insert(ns.onLogin, function()
	if Minimap then Update() end
end)
