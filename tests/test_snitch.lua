local CVAR = "SoftTargetInteract"
local LUEUR = T.from("Lueur", "CVars.lua", 71)
local MENU = T.from("Blizzard_Settings", "Controls.lua", 9)

T.test("names the addon, file and line that changed a watched CVar", function()
	local game = T.game()
	game.set(LUEUR, CVAR, "0")
	T.eq(#game.chat, 1, "one line, though both SetCVar hooks fired")
	T.has(game.chat, "Lueur set SoftTargetInteract = 0 (CVars.lua:71)")
end)

T.test("the culprit is the first addon in the stack after this one", function()
	local game = T.game()
	local stack = T.from("!DontPlayDumb", "DontPlayDumb.lua", 40) .. T.from("Blizzard_SharedXML", "CVarUtil.lua", 3)
		.. T.from("Blackthornes_Farmer", "UI/OneKeyFishing.lua", 297)
	game.set(stack, CVAR, "3")
	T.has(game.chat, "Blackthornes_Farmer set SoftTargetInteract = 3 (UI/OneKeyFishing.lua:297)")
end)

T.test("a change from the game's own menus is blamed on the player", function()
	local game = T.game()
	game.set(MENU, CVAR, "3")
	T.has(game.chat, "came from the game's own menus. That one was you, pal.")
end)

T.test("a change no hook saw is still told, after a frame", function()
	local game = T.game()
	game.sneak(CVAR, "2")
	T.has(game.chat, "SoftTargetInteract just changed to 2 behind my back")
end)

T.test("no false 'behind my back' when a hook saw who did it", function()
	local game = T.game()
	game.set(LUEUR, CVAR, "0")
	game.advance(1)
	for _, line in ipairs(game.chat) do
		T.eq(line:find("behind my back", 1, true), nil, line)
	end
end)

T.test("unwatched CVars are ignored", function()
	local game = T.game()
	game.set(LUEUR, "autoLootDefault", "1")
	T.eq(#game.chat, 0)
end)

T.test("the same culprit flipping a CVar is told once, then summed up after a minute", function()
	local game = T.game()
	for i = 1, 6 do
		game.set(LUEUR, CVAR, i % 2 == 0 and "3" or "0")
		game.advance(5)
	end
	T.eq(#game.chat, 1, "one tip during the minute")
	game.advance(60)
	T.eq(#game.chat, 2, "then a summary, without waiting for another change")
	T.has(game.chat, "Lueur kept at it: SoftTargetInteract changed 5 more times this minute, last to 3")
end)

T.test("an addon undoing the player's change is told at once", function()
	local game = T.game()
	game.set(LUEUR, CVAR, "0")
	game.advance(5)
	game.set(MENU, CVAR, "3")
	game.advance(1)
	game.set(LUEUR, CVAR, "0")
	T.eq(#game.chat, 3)
	T.has(game.chat, "Lueur set SoftTargetInteract = 0")
end)

T.test("changes counted before an immediate tip are not summed up twice", function()
	local game = T.game()
	game.set(LUEUR, CVAR, "0")
	game.advance(5)
	game.set(LUEUR, CVAR, "3")   -- counted
	game.advance(5)
	game.set(MENU, CVAR, "0")
	game.advance(1)
	game.set(LUEUR, CVAR, "3")   -- told at once, with the one counted
	T.has(game.chat, "(+1 more since my last tip)")
	local before = #game.chat
	game.advance(120)
	T.eq(#game.chat, before, "no late summary of the same change")
end)

T.test("the notebook keeps every tip, without colours, plus login and logout values", function()
	local game = T.game()
	game.set(LUEUR, CVAR, "0")
	game.event("PLAYER_LOGOUT")
	local log = DontPlayDumbDB.log
	T.eq(log[1], "2026-12-06 12:00:00  --- session start ---")
	T.eq(log[2]:find("Psst! Lueur set SoftTargetInteract = 0", 1, true) ~= nil, true, log[2])
	T.eq(log[3], "2026-12-06 12:00:00  Logout: softtargetinteract is 0")
	T.eq(#game.chat, 1, "session and logout lines stay out of the chat")
end)

T.test("the notebook keeps the last 200 lines", function()
	local old = {}
	for i = 1, 200 do old[i] = "old " .. i end
	T.game({ watch = { softtargetinteract = true }, log = old })
	T.eq(#DontPlayDumbDB.log, 200)
	T.eq(DontPlayDumbDB.log[1], "old 2")
end)

T.test("setting a CVar to the value it already has is no news", function()
	local game = T.game()
	game.set(LUEUR, CVAR, "3")
	game.advance(120)
	local chat = #game.chat
	game.set(LUEUR, CVAR, "3")
	game.set(LUEUR, CVAR, 3)
	game.advance(120)
	T.eq(#game.chat, chat, "nothing more told")
	T.eq(#DontPlayDumbDB.history, 1, "nor kept")
	T.eq(DontPlayDumbDB.history[1].count, 1)
end)

T.test("the value it had at load counts as already known", function()
	local game = T.game()
	game.preset(CVAR, "3")
	game.event("ADDON_LOADED", "!DontPlayDumb")
	game.set(LUEUR, CVAR, "3")
	T.eq(#game.chat, 0)
	game.set(LUEUR, CVAR, "0")
	T.has(game.chat, "Lueur set SoftTargetInteract = 0")
end)

T.test("a sneaky set to the same value is not 'behind my back'", function()
	local game = T.game()
	game.set(LUEUR, CVAR, "3")
	local chat = #game.chat
	game.sneak(CVAR, "3")
	T.eq(#game.chat, chat)
end)
