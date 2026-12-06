local _, ns = ...

-- The goblin's window: a frame with tabs along the top. Each tab file registers itself with
-- ns.AddTab(key, label, build, refresh); build(page) fills its page once, refresh() runs each
-- time the tab is shown. Escape closes the window.
local LOGO = "Interface\\AddOns\\!DontPlayDumb\\Media\\Logo"
ns.WINDOW_WIDTH, ns.WINDOW_HEIGHT = 620, 420

local tabs, order = {}, {}
local frame, current

function ns.AddTab(key, label, build, refresh)
	tabs[key] = { label = label, build = build, refresh = refresh }
	order[#order + 1] = key
end

local function Select(key)
	current = key
	for _, k in ipairs(order) do
		local tab = tabs[k]
		tab.page:SetShown(k == key)
		if k == key then tab.button:LockHighlight() else tab.button:UnlockHighlight() end
	end
	if tabs[key].refresh then tabs[key].refresh() end
end

local function Create()
	frame = CreateFrame("Frame", "DontPlayDumbWindow", UIParent, "BackdropTemplate")
	frame:SetSize(ns.WINDOW_WIDTH, ns.WINDOW_HEIGHT)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("HIGH")
	frame:SetToplevel(true)
	frame:SetBackdrop({
		bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
		edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
		tile = true, tileSize = 32, edgeSize = 24,
		insets = { left = 6, right = 6, top = 6, bottom = 6 },
	})
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:SetClampedToScreen(true)
	tinsert(UISpecialFrames, "DontPlayDumbWindow")

	local logo = frame:CreateTexture(nil, "ARTWORK")
	logo:SetSize(20, 20)
	logo:SetPoint("TOPLEFT", 12, -9)
	logo:SetTexture(LOGO)
	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("LEFT", logo, "RIGHT", 6, 0)
	title:SetText(ns.NAME)
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -2, -2)

	local previous
	for _, key in ipairs(order) do
		local tab = tabs[key]
		local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
		button:SetText(tab.label)
		button:SetSize(button:GetFontString():GetStringWidth() + 28, 22)
		if previous then
			button:SetPoint("LEFT", previous, "RIGHT", 4, 0)
		else
			button:SetPoint("LEFT", title, "RIGHT", 16, 0)
		end
		button:SetScript("OnClick", function() Select(key) end)
		previous = button
		tab.button = button

		tab.page = CreateFrame("Frame", nil, frame)
		tab.page:SetPoint("TOPLEFT", 12, -36)
		tab.page:SetPoint("BOTTOMRIGHT", -12, 10)
		tab.build(tab.page)
	end
	frame:Hide()
end

-- Opens the window on that tab, or closes it when that tab is already showing.
function ns.ToggleWindow(key)
	if not frame then Create() end
	if frame:IsShown() and current == key then
		frame:Hide()
	else
		frame:Show()
		Select(key)
	end
end

function ns.ToggleHistory() ns.ToggleWindow("history") end
function ns.ToggleWeight() ns.ToggleWindow("weight") end

-- True when the window shows that tab (the tabs refresh only then).
function ns.TabShown(key)
	return frame ~= nil and frame:IsShown() and current == key
end
