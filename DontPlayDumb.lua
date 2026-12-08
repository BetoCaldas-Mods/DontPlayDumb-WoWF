-- Don't Play Dumb: a goblin informant. Every time a watched CVar changes,
-- it names the addon (and the file and line) that changed it.
-- The "!" in the folder name makes it load before the other addons, so it
-- hooks SetCVar before they can keep their own copy of it.

local ADDON, ns = ...
ns = ns or {}
local ME = ADDON or "!DontPlayDumb"
local TAG = "|cff33cc33[Don't Play Dumb]|r "
local DEFAULT_WATCH = { softtargetinteract = true }

local MAX_LOG = 200
local MAX_HISTORY = 300
local MERGE = 600 -- seconds: the same culprit changing the same CVar again within this joins its last history line

ns.NAME, ns.TAG = "Don't Play Dumb", TAG
ns.onLogin = {}    -- functions run at PLAYER_LOGIN (the UI files add theirs)
ns.onHistory = {}  -- functions run when the history gets a change

-- Chat, plus a notebook in SavedVariables: changes made at logout never reach the chat.
-- quiet: the notebook only (session markers, login and logout values).
local function Say(msg, quiet)
    if not quiet then print(TAG .. msg) end
    if DontPlayDumbDB then
        local log = DontPlayDumbDB.log
        log[#log + 1] = date("%Y-%m-%d %H:%M:%S") .. "  " .. msg:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        while #log > MAX_LOG do table.remove(log, 1) end
    end
end

ns.Say = Say

-- The history the window shows: every change made by an addon, or by someone unseen
-- (addon nil). Your own changes in the game's menus are left out. A culprit that keeps
-- changing the same CVar grows its last line (count, last value, last time) instead of
-- filling the list.
local function Record(name, value, addon, where)
    local history = DontPlayDumbDB and DontPlayDumbDB.history
    if not history then return end
    local now = time()
    local last = history[#history]
    if last and last.addon == addon and last.cvar:lower() == name:lower() and now - last.last <= MERGE then
        last.count, last.value, last.last = last.count + 1, tostring(value), now
        last.where = where or last.where
    else
        history[#history + 1] = { cvar = name, value = tostring(value), addon = addon, where = where,
            first = now, last = now, count = 1 }
        while #history > MAX_HISTORY do table.remove(history, 1) end
    end
    for _, fn in ipairs(ns.onHistory) do fn() end
end
ns.Record = Record

local function Watched(name)
    return type(name) == "string" and DontPlayDumbDB and DontPlayDumbDB.watch[name:lower()]
end

-- The first addon in the call stack that is not this one, with file and line.
local function Culprit(stack)
    for line in stack:gmatch("[^\n]+") do
        local addon, file, num = line:match("AddOns[/\\]([^/\\]+)[/\\]([^\"%]]-)\"?%]:(%d+)")
        if addon and addon ~= ME and not addon:find("^Blizzard_") then
            return addon, file .. ":" .. num
        end
    end
    for line in stack:gmatch("[^\n]+") do
        if line:find("Blizzard_", 1, true) or line:find("FrameXML", 1, true) then
            return nil, "Blizzard"
        end
    end
end

local QUIET = 60 -- seconds: the same culprit on the same CVar is told once, then counted

local lastKey, lastTime -- both hooks can fire for one change: tell it once
local claimed = {}      -- [cvar] = a hook saw who changed it (CVAR_UPDATE fires before the hooks)
local tips = {}         -- [cvar@culprit] = { at = last told, more = changes since, value = last value }
local lastWho = {}      -- [cvar] = who changed it last
local known = {}        -- [cvar] = its value as last seen: setting it to that again is no news

-- SetCVar takes numbers and booleans too; the game keeps strings.
local function Norm(value)
    if value == true then return "1" elseif value == false then return "0" end
    return tostring(value)
end

local function Learn(name)
    known[name:lower()] = C_CVar and C_CVar.GetCVar and C_CVar.GetCVar(name) or nil
end

local function Snitch(name, value)
    if not Watched(name) then return end
    local lname = name:lower()
    claimed[lname] = true
    -- Some addons set a CVar to the value it already has, over and over (Lueur does, near
    -- every NPC). Nothing changed, so nothing to tell.
    if known[lname] ~= nil and known[lname] == Norm(value) then return end
    known[lname] = Norm(value)
    local addon, where = Culprit(debugstack(2, 20, 0) or "")
    local key = lname .. "=" .. tostring(value) .. "@" .. tostring(addon) .. tostring(where)
    local now = GetTime()
    if key == lastKey and now == lastTime then return end
    lastKey, lastTime = key, now
    if where ~= "Blizzard" then Record(name, value, addon, where) end

    -- Someone else touched it since this culprit's last tip (you, in the menu): the
    -- culprit undoing it is news, told at once. Otherwise repeats are counted and
    -- summed up when the quiet minute ends.
    local who = tostring(addon or where)
    local tipKey = lname .. "@" .. who
    local tip = tips[tipKey]
    if tip and now - tip.at < QUIET and lastWho[lname] == who then
        tip.more, tip.value = tip.more + 1, tostring(value)
        if not tip.pending then
            tip.pending = true
            C_Timer.After(tip.at + QUIET - now, function()
                tip.pending = nil
                if tip.more == 0 then return end
                Say(("|cffffd200%s|r kept at it: |cffffffff%s|r changed %d more times this minute, last to |cffffffff%s|r.")
                    :format(addon or "The game's menus", name, tip.more, tip.value))
                tip.at, tip.more = GetTime(), 0
            end)
        end
        return
    end
    lastWho[lname] = who
    local more = ""
    if tip and tip.more > 0 then
        more = (" |cff999999(+%d more since my last tip)|r"):format(tip.more)
        tip.more = 0 -- its pending summary, if any, has nothing left to say
    end
    tips[tipKey] = { at = now, more = 0 }

    if addon then
        Say(("Psst! |cffffd200%s|r set |cffffffff%s = %s|r (%s). Don't play dumb, I saw it.%s")
            :format(addon, name, tostring(value), where, more))
    elseif where == "Blizzard" then
        Say(("|cffffffff%s = %s|r came from the game's own menus. That one was you, pal.%s")
            :format(name, tostring(value), more))
    else
        Say(("|cffffffff%s = %s|r, but whoever did it covered their tracks.%s")
            :format(name, tostring(value), more))
    end
end

hooksecurefunc("SetCVar", Snitch)
if C_CVar and C_CVar.SetCVar then hooksecurefunc(C_CVar, "SetCVar", Snitch) end

-- Backup: catches changes that bypass both hooks (no culprit, but you know it happened).
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("CVAR_UPDATE")
f:SetScript("OnEvent", function(_, event, a1, a2)
    if event == "ADDON_LOADED" then
        if a1 ~= ME then return end
        DontPlayDumbDB = DontPlayDumbDB or {}
        DontPlayDumbDB.watch = DontPlayDumbDB.watch or CopyTable(DEFAULT_WATCH)
        DontPlayDumbDB.log = DontPlayDumbDB.log or {}
        DontPlayDumbDB.history = DontPlayDumbDB.history or {}
        DontPlayDumbDB.minimap = DontPlayDumbDB.minimap or { angle = 200 }
        for name in pairs(DontPlayDumbDB.watch) do Learn(name) end
        f:UnregisterEvent("ADDON_LOADED")
        f:RegisterEvent("PLAYER_LOGIN")
        f:RegisterEvent("PLAYER_LOGOUT")
        Say("--- session start ---", true)
    elseif event == "PLAYER_LOGIN" or event == "PLAYER_LOGOUT" then
        for name in pairs(DontPlayDumbDB.watch) do
            local now = C_CVar and C_CVar.GetCVar and C_CVar.GetCVar(name)
            Say(("%s: %s is %s"):format(event == "PLAYER_LOGIN" and "Login" or "Logout", name, tostring(now)), true)
        end
        if event == "PLAYER_LOGIN" then
            for _, fn in ipairs(ns.onLogin) do fn() end
        end
    elseif Watched(a1) then
        -- The event fires inside SetCVar, before the hooks: wait a frame to see if one claims it.
        local lname = a1:lower()
        claimed[lname] = nil
        C_Timer.After(0, function()
            if claimed[lname] then return end
            local now = C_CVar and C_CVar.GetCVar and C_CVar.GetCVar(a1) or a2
            if known[lname] ~= nil and known[lname] == Norm(now) then return end
            known[lname] = Norm(now)
            Record(a1, now, nil, nil)
            Say(("|cffffffff%s|r just changed to |cffffffff%s|r behind my back. Somebody's sneaky.")
                :format(a1, tostring(now)))
        end)
    end
end)

SLASH_DONTPLAYDUMB1 = "/dpd"
SlashCmdList.DONTPLAYDUMB = function(msg)
    local cmd, arg = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = cmd:lower()
    local watch = DontPlayDumbDB.watch
    if cmd == "watch" and arg ~= "" then
        watch[arg:lower()] = true
        Learn(arg)
        Say("Eyes on |cffffffff" .. arg .. "|r. Nobody touches it without me knowing.")
    elseif cmd == "history" and ns.ToggleHistory then
        ns.ToggleHistory()
    elseif cmd == "times" and ns.ToggleLocalTimes then
        ns.ToggleLocalTimes()
    elseif cmd == "weight" and ns.ToggleWeight then
        ns.ToggleWeight()
    elseif cmd == "minimap" and ns.ToggleMinimapButton then
        ns.ToggleMinimapButton()
    elseif cmd == "unwatch" and arg ~= "" then
        watch[arg:lower()] = nil
        Say("Fine, I'll look the other way on |cffffffff" .. arg .. "|r.")
    else
        local names = {}
        for name in pairs(watch) do names[#names + 1] = name end
        table.sort(names)
        Say("Watching: " .. (#names > 0 and table.concat(names, ", ") or "nothing"))
        Say("/dpd history  |  /dpd weight  |  /dpd times  |  /dpd watch <cvar>  |  /dpd unwatch <cvar>  |  /dpd minimap")
    end
end
