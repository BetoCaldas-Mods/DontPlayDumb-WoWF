local _, ns = ...

-- The History tab: every change other addons made to the watched settings, newest first.
-- /dpd history or a click on the minimap button opens it.
local text, content, count

-- One line of the tab for one history entry.
function ns.HistoryLine(e)
	local who = e.addon and ("|cffffd200" .. e.addon .. "|r") or "|cffff5555someone unseen|r"
	local line = ("|cff999999%s|r  %s  %s = |cffffffff%s|r"):format(date("%d/%m %H:%M", e.first), who, e.cvar, e.value)
	if e.where then line = line .. ("  |cff999999(%s)|r"):format(e.where) end
	if e.count > 1 then
		line = line .. ("  |cffff9933x%d, last at %s|r"):format(e.count, date("%H:%M", e.last))
	end
	return line
end

-- The whole tab text, newest first.
function ns.HistoryText(history)
	if #history == 0 then
		return "|cff999999Clean so far. Nobody touched your settings... yet.|r"
	end
	local lines = {}
	for i = #history, 1, -1 do lines[#lines + 1] = ns.HistoryLine(history[i]) end
	return table.concat(lines, "\n")
end

local function Refresh()
	if not text or not ns.TabShown("history") then return end
	local history = DontPlayDumbDB.history
	text:SetText(ns.HistoryText(history))
	content:SetHeight(text:GetStringHeight() + 8)
	local changes = 0
	for _, e in ipairs(history) do changes = changes + e.count end
	count:SetText(("%d changes by other addons"):format(changes))
end

local function Build(page)
	local width = ns.WINDOW_WIDTH - 24
	local scroll = CreateFrame("ScrollFrame", nil, page, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 4, 0)
	scroll:SetPoint("BOTTOMRIGHT", -22, 32)
	content = CreateFrame("Frame", nil, scroll)
	content:SetSize(width - 32, 1)
	scroll:SetScrollChild(content)
	text = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	text:SetPoint("TOPLEFT", 0, -4)
	text:SetWidth(width - 36)
	text:SetJustifyH("LEFT")
	text:SetJustifyV("TOP")
	text:SetSpacing(4)

	count = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	count:SetPoint("BOTTOMLEFT", 6, 8)

	local clear = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
	clear:SetSize(110, 22)
	clear:SetPoint("BOTTOMRIGHT", -2, 2)
	clear:SetText("Clear history")
	clear:SetScript("OnClick", function()
		wipe(DontPlayDumbDB.history)
		Refresh()
		ns.Say("Fresh page. My memory's short when you pay me to forget.")
	end)
end

ns.AddTab("history", "Who touched what", Build, Refresh)
table.insert(ns.onHistory, Refresh)
