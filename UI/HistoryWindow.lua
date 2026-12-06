local _, ns = ...

-- The history window: every change other addons made to the watched settings, newest first.
-- /dpd history or a click on the minimap button opens it; Escape closes it.
local LOGO = "Interface\\AddOns\\!DontPlayDumb\\Media\\Logo"
local WIDTH, HEIGHT = 620, 400
local frame, text, content, count

-- One line of the window for one history entry.
function ns.HistoryLine(e)
	local who = e.addon and ("|cffffd200" .. e.addon .. "|r") or "|cffff5555someone unseen|r"
	local line = ("|cff999999%s|r  %s  %s = |cffffffff%s|r"):format(date("%d/%m %H:%M", e.first), who, e.cvar, e.value)
	if e.where then line = line .. ("  |cff999999(%s)|r"):format(e.where) end
	if e.count > 1 then
		line = line .. ("  |cffff9933x%d, last at %s|r"):format(e.count, date("%H:%M", e.last))
	end
	return line
end

-- The whole window text, newest first.
function ns.HistoryText(history)
	if #history == 0 then
		return "|cff999999Clean so far. Nobody touched your settings... yet.|r"
	end
	local lines = {}
	for i = #history, 1, -1 do lines[#lines + 1] = ns.HistoryLine(history[i]) end
	return table.concat(lines, "\n")
end

local function Refresh()
	if not frame or not frame:IsShown() then return end
	local history = DontPlayDumbDB.history
	text:SetText(ns.HistoryText(history))
	content:SetHeight(text:GetStringHeight() + 8)
	local changes = 0
	for _, e in ipairs(history) do changes = changes + e.count end
	count:SetText(("%d changes by other addons"):format(changes))
end

local function Create()
	frame = CreateFrame("Frame", "DontPlayDumbHistory", UIParent, "BackdropTemplate")
	frame:SetSize(WIDTH, HEIGHT)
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
	frame:SetScript("OnShow", Refresh)
	tinsert(UISpecialFrames, "DontPlayDumbHistory")

	local logo = frame:CreateTexture(nil, "ARTWORK")
	logo:SetSize(20, 20)
	logo:SetPoint("TOPLEFT", 12, -9)
	logo:SetTexture(LOGO)
	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("LEFT", logo, "RIGHT", 6, 0)
	title:SetText(ns.NAME .. "  |cffffffff- who touched your settings|r")
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -2, -2)

	local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 16, -36)
	scroll:SetPoint("BOTTOMRIGHT", -34, 42)
	content = CreateFrame("Frame", nil, scroll)
	content:SetSize(WIDTH - 56, 1)
	scroll:SetScrollChild(content)
	text = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	text:SetPoint("TOPLEFT", 0, -4)
	text:SetWidth(WIDTH - 60)
	text:SetJustifyH("LEFT")
	text:SetJustifyV("TOP")
	text:SetSpacing(4)

	count = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	count:SetPoint("BOTTOMLEFT", 18, 18)

	local clear = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	clear:SetSize(110, 22)
	clear:SetPoint("BOTTOMRIGHT", -14, 12)
	clear:SetText("Clear history")
	clear:SetScript("OnClick", function()
		wipe(DontPlayDumbDB.history)
		Refresh()
		ns.Say("Fresh page. My memory's short when you pay me to forget.")
	end)
	frame:Hide()
end

function ns.ToggleHistory()
	if not frame then Create() end
	frame:SetShown(not frame:IsShown())
end

table.insert(ns.onHistory, Refresh)
