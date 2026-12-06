local _, ns = ...

-- Server times, told in your own time. Event texts ("Sunday from 14h to 16h") use the realm's
-- clock; the goblin adds what that is on your computer's clock (the one most minimaps show):
--   "Domingo de 14h às 16h" -> "Domingo de 14h às 16h (17h às 19h no seu horário)"
-- Only what reads like a clock time is converted: "14:00", "2 PM", a range ("14h às 16h",
-- "2-4 PM") or an "h" time after a word like "às", "at" or "from". Durations ("dura 2h",
-- "8 h listing") are left alone. The original text always stays.

local MARK = "|cff33cc33"          -- the goblin's green, also how converted text is recognized
local DAY = 24 * 60

local WORDS = {
	ptBR = { your = "no seu horário", nextDay = "do dia seguinte", prevDay = "do dia anterior" },
	enUS = { your = "your time", nextDay = "next day", prevDay = "previous day" },
}

-- Words before a lone "14h" that make it a clock time (lower case; accents as typed).
local BEFORE = { ["às"] = true, ["Às"] = true, ["as"] = true, ["das"] = true, ["até"] = true, ["ate"] = true,
	["at"] = true, ["from"] = true, ["until"] = true, ["till"] = true, ["by"] = true }
-- What sits between the two ends of a range.
local BETWEEN = { ["às"] = true, ["as"] = true, ["a"] = true, ["-"] = true, ["–"] = true, ["e"] = true,
	["até"] = true, ["ate"] = true, ["to"] = true, ["and"] = true, ["until"] = true, ["till"] = true }

-- Minutes your clock is ahead of the server's, to the nearest quarter hour (the two clocks
-- tick apart by up to a minute). Between -12 h and +12 h.
function ns.ServerOffset()
	local now = date("*t")
	local sh, sm = GetGameTime()
	local diff = (now.hour * 60 + now.min) - (sh * 60 + sm)
	diff = math.floor(diff / 15 + 0.5) * 15
	diff = diff % DAY
	if diff > DAY / 2 then diff = diff - DAY end
	return diff
end

-- Clock times in the text, in order: { s, e, minutes, style, ampm }. style "h" (14h, 14h30),
-- ":" (14:00) or "ampm" (2 PM, 2:30pm).
local function Scan(text)
	local found, i = {}, 1
	while true do
		local s = text:find("%d", i)
		if not s then break end
		local before = s > 1 and text:sub(s - 1, s - 1) or ""
		local token
		if not before:find("[%w%.,:]") then
			local _, e, h, m, ap = text:find("^(%d%d?):(%d%d)%s?([AaPp])%.?[Mm]%.?", s)
			if e then token = { s, e, h, m, "ampm", ap } end
			if not token then
				_, e, h, ap = text:find("^(%d%d?)%s?([AaPp])%.?[Mm]%.?", s)
				if e and not text:sub(e + 1, e + 1):find("%a") then token = { s, e, h, "0", "ampm", ap } end
			end
			if not token then
				_, e, h, m = text:find("^(%d%d?):(%d%d)", s)
				if e and not text:sub(e + 1, e + 1):find("[%d:]") then token = { s, e, h, m, ":" } end
			end
			if not token then
				_, e, h, m = text:find("^(%d%d?)h(%d%d)", s)
				if e and not text:sub(e + 1, e + 1):find("%d") then token = { s, e, h, m, "h" } end
			end
			if not token then
				_, e, h = text:find("^(%d%d?)%s?h", s)
				if e and not text:sub(e + 1, e + 1):find("[%a%d]") then token = { s, e, h, "0", "h" } end
			end
		end
		if token then
			local hour, min = tonumber(token[3]), tonumber(token[4])
			local ap = token[6] and token[6]:lower()
			if ap then
				if hour < 1 or hour > 12 then hour = nil
				elseif ap == "p" and hour < 12 then hour = hour + 12
				elseif ap == "a" and hour == 12 then hour = 0 end
			end
			if hour and hour <= 24 and min < 60 then
				found[#found + 1] = { s = token[1], e = token[2], minutes = (hour % 24) * 60 + min, style = token[5] }
			end
			i = token[2] + 1
		else
			i = s + 1
			while text:sub(i, i):find("%d") do i = i + 1 end
		end
	end
	return found
end

local function Words()
	return WORDS[GetLocale and GetLocale()] or (GetLocale and GetLocale() == "ptPT" and WORDS.ptBR) or WORDS.enUS
end

-- One time in the style it was written, moved by offset minutes, with a day note when it
-- crosses midnight.
local function Format(minutes, style, offset, words)
	local t = minutes + offset
	local day = ""
	if t >= DAY then day = " " .. words.nextDay elseif t < 0 then day = " " .. words.prevDay end
	t = t % DAY
	local h, m = math.floor(t / 60), t % 60
	if style == "ampm" then
		local h12 = h % 12 == 0 and 12 or h % 12
		local ap = h < 12 and "AM" or "PM"
		return (m == 0 and ("%d %s"):format(h12, ap) or ("%d:%02d %s"):format(h12, m, ap)) .. day
	elseif style == ":" then
		return ("%02d:%02d"):format(h, m) .. day
	end
	return (m == 0 and ("%dh"):format(h) or ("%dh%02d"):format(h, m)) .. day
end

local function Trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

-- The text with your own time added after every server clock time in it. offset: minutes
-- your clock is ahead (ns.ServerOffset()). Text already converted is returned as it is.
function ns.LocalTimes(text, offset)
	if type(text) ~= "string" or offset == 0 or text:find(MARK .. "(", 1, true) then return text end
	local words = Words()
	local tokens = Scan(text)
	local notes = {} -- { at = position to insert after, note }
	local k = 1
	while k <= #tokens do
		local a, b = tokens[k], tokens[k + 1]
		local between = b and Trim(text:sub(a.e + 1, b.s - 1)):lower()
		if b and BETWEEN[between] then
			local sep = Trim(text:sub(a.e + 1, b.s - 1))
			sep = (sep == "-" or sep == "–") and "-" or (" " .. sep .. " ")
			notes[#notes + 1] = { at = b.e, note = Format(a.minutes, a.style, offset, words) .. sep
				.. Format(b.minutes, b.style, offset, words) }
			k = k + 2
		else
			local word = text:sub(1, a.s - 1):match("([^%s%(]+)%s*$")
			if a.style ~= "h" or (word and BEFORE[word:lower()] or BEFORE[word or ""]) then
				notes[#notes + 1] = { at = a.e, note = Format(a.minutes, a.style, offset, words) }
			end
			k = k + 1
		end
	end
	for i = #notes, 1, -1 do
		local n = notes[i]
		text = text:sub(1, n.at) .. (" %s(%s %s)|r"):format(MARK, n.note, words.your) .. text:sub(n.at + 1)
	end
	return text
end

-- In game: the readable texts (books, letters, notices, event boards), the quest window
-- texts and the NPC lines in chat. /dpd times turns it off or on.
local function On() return DontPlayDumbDB.localTimes ~= false end

local function Convert(text)
	if not On() then return text end
	return ns.LocalTimes(text, ns.ServerOffset())
end
ns.ConvertTimes = Convert

local function HookText(region)
	if not region or not region.SetText then return end
	local busy = false
	hooksecurefunc(region, "SetText", function(self, text)
		if busy then return end
		local new = Convert(text)
		if new ~= text then
			busy = true
			self:SetText(new)
			busy = false
		end
	end)
end

local CHAT_EVENTS = { "CHAT_MSG_SYSTEM", "CHAT_MSG_MONSTER_SAY", "CHAT_MSG_MONSTER_YELL",
	"CHAT_MSG_MONSTER_EMOTE", "CHAT_MSG_RAID_BOSS_EMOTE" }

table.insert(ns.onLogin, function()
	if DontPlayDumbDB.localTimes == nil then DontPlayDumbDB.localTimes = true end
	HookText(_G.ItemTextPageText)
	for _, name in ipairs({ "QuestInfoDescriptionText", "QuestInfoObjectivesText", "QuestInfoRewardText",
		"QuestProgressText", "GreetingText" }) do
		HookText(_G[name])
	end
	if ChatFrame_AddMessageEventFilter then
		for _, event in ipairs(CHAT_EVENTS) do
			ChatFrame_AddMessageEventFilter(event, function(_, _, msg, ...)
				local new = Convert(msg)
				if new ~= msg then return false, new, ... end
			end)
		end
	end
end)

function ns.ToggleLocalTimes()
	DontPlayDumbDB.localTimes = not On()
	if On() then
		local offset = ns.ServerOffset()
		ns.Say(("Server times get your time next to them. Your clock is %s the server's.")
			:format(offset == 0 and "the same as" or (("%+gh from"):format(offset / 60))))
	else
		ns.Say("Server times left as they are. Do the math yourself, pal.")
	end
end
