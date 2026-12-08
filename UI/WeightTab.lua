local ADDON, ns = ...

-- The "Who's heavy" tab: memory and CPU of every loaded addon, this one included. CPU is
-- the game's own addon profiler (C_AddOnProfiler), the average time per frame over the last
-- few seconds, in milliseconds, refreshed every few seconds while the tab shows (cheap).
-- Memory is Lua memory (GetAddOnMemoryUsage, in KB). Measuring it (UpdateAddOnMemoryUsage)
-- walks all of Lua's memory and freezes the game for a moment with many addons, so it is
-- measured only when the tab opens and when you click "Measure memory".
-- Click Memory or CPU to sort by it.
local REFRESH = 3      -- seconds between CPU updates while the tab shows
local ROW_HEIGHT = 16
local HEAVY_MS, BUSY_MS = 1, 0.3  -- red at or above HEAVY_MS per frame, orange at or above BUSY_MS
local BIG_MB = 50                 -- orange memory from here

local sortKey = "cpu"
local page, content, rows, header, footer = nil, nil, {}, {}, nil
local measuredAt -- GetTime() of the last memory measure

local function CPUMetric()
	return C_AddOnProfiler and C_AddOnProfiler.GetAddOnMetric and Enum and Enum.AddOnProfilerMetric
		and Enum.AddOnProfilerMetric.RecentAverageTime
end

-- Every loaded addon: { name, mem (KB), cpu (ms per frame, nil without a profiler), me }.
-- measure: take a fresh memory reading first (slow); otherwise memory is the last one taken.
function ns.ReadWeights(measure)
	if measure then UpdateAddOnMemoryUsage() end
	local metric = CPUMetric()
	local list = {}
	for i = 1, C_AddOns.GetNumAddOns() do
		local name = C_AddOns.GetAddOnInfo(i)
		if name and C_AddOns.IsAddOnLoaded(name) then
			list[#list + 1] = {
				name = name,
				mem = GetAddOnMemoryUsage(name) or 0,
				cpu = metric and (C_AddOnProfiler.GetAddOnMetric(name, metric) or 0) or nil,
				me = name == ADDON,
			}
		end
	end
	return list
end

-- Heaviest first by "cpu" or "mem"; ties by name. Without CPU numbers, "cpu" sorts by memory.
function ns.SortWeights(list, key)
	if key == "cpu" and list[1] and list[1].cpu == nil then key = "mem" end
	table.sort(list, function(a, b)
		local x, y = a[key] or 0, b[key] or 0
		if x ~= y then return x > y end
		return a.name:lower() < b.name:lower()
	end)
	return list
end

function ns.FormatMemory(kb)
	if kb >= 1024 then return ("%.1f MB"):format(kb / 1024) end
	return ("%d KB"):format(math.floor(kb + 0.5))
end

function ns.FormatCPU(ms)
	if ms == nil then return "n/a" end
	return ("%.3f ms"):format(ms)
end

-- Share of one frame's time at this frame rate (16.7 ms at 60 FPS).
function ns.FramePercent(ms, fps)
	if not ms or not fps or fps <= 0 then return nil end
	return ms / (1000 / fps) * 100
end

local function CPUColor(ms)
	if not ms then return 0.6, 0.6, 0.6 end
	if ms >= HEAVY_MS then return 1, 0.3, 0.3 end
	if ms >= BUSY_MS then return 1, 0.6, 0.2 end
	return 1, 1, 1
end

local function Row(i)
	local row = rows[i]
	if row then return row end
	row = CreateFrame("Frame", nil, content)
	row:SetSize(ns.WINDOW_WIDTH - 60, ROW_HEIGHT)
	row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_HEIGHT)
	row.bg = row:CreateTexture(nil, "BACKGROUND")
	row.bg:SetAllPoints()
	row.bg:SetColorTexture(1, 1, 1, i % 2 == 0 and 0.04 or 0)
	local function Cell(x, w, justify)
		local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		fs:SetPoint("LEFT", x, 0)
		fs:SetWidth(w)
		fs:SetJustifyH(justify)
		fs:SetWordWrap(false)
		return fs
	end
	row.rank = Cell(0, 24, "RIGHT")
	row.name = Cell(32, 260, "LEFT")
	row.mem = Cell(300, 80, "RIGHT")
	row.cpu = Cell(390, 90, "RIGHT")
	row.pct = Cell(490, 60, "RIGHT")
	rows[i] = row
	return row
end

local function Refresh(measure)
	if not page or not ns.TabShown("weight") then return end
	if measure then measuredAt = GetTime() end
	local list = ns.SortWeights(ns.ReadWeights(measure), sortKey)
	local fps = GetFramerate()
	local totalMem, totalCPU = 0, 0
	for i, a in ipairs(list) do
		local row = Row(i)
		row.rank:SetText(i)
		row.name:SetText(a.me and ("|cff33cc33" .. a.name .. " (me)|r") or a.name)
		row.mem:SetText(ns.FormatMemory(a.mem))
		if a.mem >= BIG_MB * 1024 then row.mem:SetTextColor(1, 0.6, 0.2) else row.mem:SetTextColor(1, 1, 1) end
		row.cpu:SetText(ns.FormatCPU(a.cpu))
		row.cpu:SetTextColor(CPUColor(a.cpu))
		local pct = ns.FramePercent(a.cpu, fps)
		row.pct:SetText(pct and ("%.1f%%"):format(pct) or "")
		row:Show()
		totalMem = totalMem + a.mem
		totalCPU = totalCPU + (a.cpu or 0)
	end
	for i = #list + 1, #rows do rows[i]:Hide() end
	content:SetHeight(math.max(1, #list * ROW_HEIGHT))

	local cpuOn = list[1] and list[1].cpu ~= nil
	header.mem:SetText(sortKey == "mem" and "Memory v" or "Memory")
	header.cpu:SetText((sortKey == "cpu" and cpuOn) and "CPU / frame v" or "CPU / frame")
	if cpuOn then
		footer:SetText(("%d addons: %s, %s per frame (%.1f%% of a frame at %d FPS). Memory measured %s.")
			:format(#list, ns.FormatMemory(totalMem), ns.FormatCPU(totalCPU), ns.FramePercent(totalCPU, fps) or 0,
				math.floor(fps + 0.5), ns.Ago(measuredAt and GetTime() - measuredAt)))
	else
		footer:SetText(("%d addons: %s. This client has no CPU meter for addons. Memory measured %s.")
			:format(#list, ns.FormatMemory(totalMem), ns.Ago(measuredAt and GetTime() - measuredAt)))
	end
end

-- "just now", "12 s ago", "3 min ago"; "never" for nil.
function ns.Ago(seconds)
	if not seconds then return "never" end
	if seconds < 5 then return "just now" end
	if seconds < 60 then return ("%d s ago"):format(math.floor(seconds)) end
	return ("%d min ago"):format(math.floor(seconds / 60))
end

local function Build(p)
	page = p
	local function Head(text, x, w, justify, key)
		local b = CreateFrame("Button", nil, page)
		b:SetSize(w, 18)
		b:SetPoint("TOPLEFT", x + 6, -2)
		local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		fs:SetAllPoints()
		fs:SetJustifyH(justify)
		fs:SetText(text)
		b.SetText = function(_, t) fs:SetText(t) end
		if key then
			b:SetScript("OnClick", function() sortKey = key Refresh(false) end)
			b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
		end
		return b
	end
	Head("#", 0, 24, "RIGHT")
	Head("Addon", 32, 260, "LEFT")
	header.mem = Head("Memory", 300, 80, "RIGHT", "mem")
	header.cpu = Head("CPU / frame", 390, 90, "RIGHT", "cpu")
	Head("% frame", 490, 60, "RIGHT")

	local scroll = CreateFrame("ScrollFrame", nil, page, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", 6, -22)
	scroll:SetPoint("BOTTOMRIGHT", -22, 28)
	content = CreateFrame("Frame", nil, scroll)
	content:SetSize(ns.WINDOW_WIDTH - 60, 1)
	scroll:SetScrollChild(content)

	footer = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	footer:SetPoint("BOTTOMLEFT", 6, 8)
	footer:SetPoint("BOTTOMRIGHT", -130, 8)

	local measure = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
	measure:SetSize(120, 22)
	measure:SetPoint("BOTTOMRIGHT", -4, 3)
	measure:SetText("Measure memory")
	measure:SetScript("OnClick", function() Refresh(true) end)
	footer:SetJustifyH("LEFT")

	local elapsed = 0
	page:SetScript("OnUpdate", function(_, dt)
		elapsed = elapsed + dt
		if elapsed >= REFRESH then
			elapsed = 0
			Refresh(false)
		end
	end)
end

-- Opening the tab measures memory once; the timer after that only reads CPU.
ns.AddTab("weight", "Who's heavy", Build, function() Refresh(true) end)
