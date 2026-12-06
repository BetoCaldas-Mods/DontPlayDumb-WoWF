local CVAR = "SoftTargetInteract"
local LUEUR = T.from("Lueur", "CVars.lua", 71)
local FARMER = T.from("Blackthornes_Farmer", "UI/OneKeyFishing.lua", 297)
local MENU = T.from("Blizzard_Settings", "Controls.lua", 9)

T.test("an addon's change goes into the history with file and line", function()
	local game = T.game()
	game.set(LUEUR, CVAR, "0")
	local e = DontPlayDumbDB.history[1]
	T.eq(#DontPlayDumbDB.history, 1, "once, though both hooks fired")
	T.eq(e.addon, "Lueur")
	T.eq(e.cvar, CVAR)
	T.eq(e.value, "0")
	T.eq(e.where, "CVars.lua:71")
	T.eq(e.count, 1)
end)

T.test("your own changes in the game's menus stay out of the history", function()
	local game = T.game()
	game.set(MENU, CVAR, "3")
	T.eq(#DontPlayDumbDB.history, 0)
end)

T.test("a change nobody can be blamed for is kept, without a name", function()
	local game = T.game()
	game.sneak(CVAR, "2")
	local e = DontPlayDumbDB.history[1]
	T.eq(e.addon, nil)
	T.eq(e.value, "2")
end)

T.test("an addon flipping a CVar grows one line: count, last value, first and last time", function()
	local game = T.game()
	game.set(LUEUR, CVAR, "0")
	game.advance(5)
	game.set(LUEUR, CVAR, "3")
	game.advance(5)
	game.set(MENU, CVAR, "3")   -- yours: not in the history, does not split the line
	game.set(LUEUR, CVAR, "0")
	T.eq(#DontPlayDumbDB.history, 1)
	local e = DontPlayDumbDB.history[1]
	T.eq(e.count, 3)
	T.eq(e.value, "0")
	T.eq(e.first, 100)
	T.eq(e.last, 110)
end)

T.test("every change is in the history, even when the chat keeps quiet about it", function()
	local game = T.game()
	for _ = 1, 5 do game.set(LUEUR, CVAR, "0") game.advance(2) game.set(LUEUR, CVAR, "3") game.advance(2) end
	T.eq(DontPlayDumbDB.history[1].count, 10)
end)

T.test("another addon, or a long pause, starts a new line", function()
	local game = T.game()
	game.set(LUEUR, CVAR, "0")
	game.set(FARMER, CVAR, "3")
	game.advance(601)
	game.set(FARMER, CVAR, "0")
	T.eq(#DontPlayDumbDB.history, 3)
	T.eq(DontPlayDumbDB.history[2].addon, "Blackthornes_Farmer")
end)

T.test("the history keeps the last 300 lines", function()
	local old = {}
	for i = 1, 300 do old[i] = { cvar = "x", value = "1", addon = "Old" .. i, first = 1, last = 1, count = 1 } end
	local game = T.game({ watch = { softtargetinteract = true }, log = {}, history = old })
	game.set(LUEUR, CVAR, "0")
	T.eq(#DontPlayDumbDB.history, 300)
	T.eq(DontPlayDumbDB.history[1].addon, "Old2")
	T.eq(DontPlayDumbDB.history[300].addon, "Lueur")
end)

T.test("the window text: newest first, with culprit, value, file and repeats", function()
	local game = T.game()
	game.set(LUEUR, CVAR, "0")
	game.advance(30)
	game.set(LUEUR, CVAR, "3")
	game.advance(30)
	game.set(FARMER, CVAR, "0")
	game.sneak(CVAR, "1")
	local text = game.ns.HistoryText(DontPlayDumbDB.history):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	T.eq(text, table.concat({
		"T160  someone unseen  SoftTargetInteract = 1",
		"T160  Blackthornes_Farmer  SoftTargetInteract = 0  (UI/OneKeyFishing.lua:297)",
		"T100  Lueur  SoftTargetInteract = 3  (CVars.lua:71)  x2, last at T130",
	}, "\n"))
end)

T.test("an empty history says so", function()
	local game = T.game()
	T.eq(game.ns.HistoryText({}):find("Clean so far", 1, true) ~= nil, true)
end)

T.test("/dpd lists the history and minimap commands", function()
	local game = T.game()
	game.slash("")
	T.has(game.chat, "/dpd history")
	T.has(game.chat, "/dpd minimap")
end)
