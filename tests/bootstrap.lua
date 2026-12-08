-- Minimal test helpers plus a fake WoW client: enough of the API for DontPlayDumb.lua to load and run.
T = { passed = 0, failed = 0, print = print } -- print: the real one, the fake client replaces it

local function show(v)
	if type(v) == "string" then return string.format("%q", v) end
	return tostring(v)
end

function T.eq(actual, expected, msg)
	if actual ~= expected then
		error((msg and (msg .. ": ") or "") .. "expected " .. show(expected) .. ", got " .. show(actual), 2)
	end
end

-- True when some chat line contains text (plain find).
function T.has(lines, text, msg)
	for _, line in ipairs(lines) do
		if line:find(text, 1, true) then return end
	end
	error((msg and (msg .. ": ") or "") .. "no line with " .. show(text) .. " in:\n  " .. table.concat(lines, "\n  "), 2)
end

function T.test(name, fn)
	local ok, err = pcall(fn)
	if ok then
		T.passed = T.passed + 1
	else
		T.failed = T.failed + 1
		T.print("FAIL  " .. name .. "\n      " .. tostring(err))
	end
end

-- A stack line the way debugstack shows a call from an addon file.
function T.from(addon, file, line)
	return ('[string "@Interface/AddOns/%s/%s"]:%d: in function <...>\n'):format(addon, file, line or 1)
end

-- Loads the addon into a fresh fake client. Returns the game:
--   game.chat        lines printed to chat, colour codes removed
--   game.set(stack, name, value)   a SetCVar call made from that stack (CVAR_UPDATE fires first, as in the client)
--   game.sneak(name, value)        a change no hook sees (CVAR_UPDATE only)
--   game.advance(seconds)          time passes; due timers run
--   game.event(name, ...)          fires an event at the addon's frame
--   game.slash(msg)                types /dpd msg
function T.game(savedDB)
	local game = { chat = {}, now = 100 }
	local hooks, timers, frame, stack = {}, {}, nil, ""
	local cvars = {}

	print = function(msg)
		game.chat[#game.chat + 1] = tostring(msg):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	end
	-- date(fmt, t) shows the time it was given as "T<t>", so history lines can be checked
	-- date("*t") is the computer's clock: game.clock; GetGameTime() the server's: game.server
	game.clock, game.server, game.locale = { hour = 15, min = 47 }, { 12, 48 }, "ptBR"
	date = function(fmt, t)
		if fmt == "*t" then return game.clock end
		return t and ("T" .. t) or "2026-12-06 12:00:00"
	end
	GetGameTime = function() return game.server[1], game.server[2] end
	GetLocale = function() return game.locale end
	time = function() return game.now end
	wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
	GetTime = function() return game.now end
	debugstack = function() return stack end
	-- the SetCVar hooks are kept apart from hooks on frames (game.textHooks[region] = fn)
	game.textHooks = {}
	hooksecurefunc = function(a, b, c)
		if not c or a == C_CVar then hooks[#hooks + 1] = c or b else game.textHooks[a] = c end
	end
	CopyTable = function(t) local r = {} for k, v in pairs(t) do r[k] = v end return r end
	C_Timer = { After = function(delay, fn) timers[#timers + 1] = { at = game.now + delay, fn = fn } end }
	C_CVar = {
		SetCVar = function() end,
		GetCVar = function(name) return cvars[name:lower()] end,
	}
	CreateFrame = function()
		frame = { RegisterEvent = function() end, UnregisterEvent = function() end }
		function frame:SetScript(_, fn) self.onEvent = fn end
		return frame
	end
	SlashCmdList = {}
	DontPlayDumbDB = savedDB

	-- the .toc's files, in order, sharing one namespace (the UI files only build frames at login,
	-- and the fake client has no Minimap, so none get built)
	game.ns = {}
	-- game.addons: { name, loaded, mem (KB), cpu (ms) } for the weight tab; game.profiler = false removes the CPU meter
	game.addons, game.profiler = {}, true
	local function find(name)
		for _, a in ipairs(game.addons) do if a.name == name then return a end end
	end
	C_AddOns = {
		GetNumAddOns = function() return #game.addons end,
		GetAddOnInfo = function(i) return game.addons[i].name end,
		IsAddOnLoaded = function(name) local a = find(name) return a ~= nil and a.loaded end,
	}
	UpdateAddOnMemoryUsage = function() game.memoryUpdates = (game.memoryUpdates or 0) + 1 end
	GetAddOnMemoryUsage = function(name) return find(name).mem end
	Enum = { AddOnProfilerMetric = { RecentAverageTime = 7 } }
	C_AddOnProfiler = { GetAddOnMetric = function(name, metric)
		if metric ~= 7 then error("wrong metric") end
		return find(name).cpu
	end }

	for _, file in ipairs({ "DontPlayDumb.lua", "LocalTime.lua", "UI/Window.lua", "UI/HistoryTab.lua", "UI/WeightTab.lua", "UI/MinimapButton.lua" }) do
		local chunk, err = loadfile(PROJECT_ROOT .. "/" .. file)
		if not chunk then error(err, 2) end
		chunk("!DontPlayDumb", game.ns)
	end

	function game.advance(seconds)
		game.now = game.now + (seconds or 0)
		local due, keep = {}, {}
		for _, t in ipairs(timers) do
			if t.at <= game.now then due[#due + 1] = t else keep[#keep + 1] = t end
		end
		timers = keep
		for _, t in ipairs(due) do t.fn() end
	end
	function game.event(name, ...) frame.onEvent(frame, name, ...) end
	function game.set(fromStack, name, value)
		stack = fromStack
		cvars[name:lower()] = tostring(value)
		game.event("CVAR_UPDATE", name, tostring(value))
		for _, hook in ipairs(hooks) do hook(name, value) end -- both SetCVar and C_CVar.SetCVar
		game.advance(0)
	end
	function game.sneak(name, value)
		cvars[name:lower()] = tostring(value)
		game.event("CVAR_UPDATE", name, tostring(value))
		game.advance(0)
	end
	function game.slash(msg) SlashCmdList.DONTPLAYDUMB(msg) end
	function game.preset(name, value) cvars[name:lower()] = tostring(value) end -- a value the client had before any addon ran

	game.event("ADDON_LOADED", "!DontPlayDumb")
	return game
end
