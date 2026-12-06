-- The server is 3 hours behind the computer's clock in these tests unless said otherwise.
local function plain(s) return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function convert(game, text, offset) return plain(game.ns.LocalTimes(text, offset or 180)) end

T.test("the offset is the computer's clock minus the server's, to the quarter hour", function()
	local game = T.game()
	T.eq(game.ns.ServerOffset(), 180, "15:47 here, 12:48 on the server")
	game.clock, game.server = { hour = 1, min = 10 }, { 23, 10 }
	T.eq(game.ns.ServerOffset(), 120, "across midnight")
	game.clock, game.server = { hour = 22, min = 0 }, { 1, 0 }
	T.eq(game.ns.ServerOffset(), -180, "behind the server")
	game.clock, game.server = { hour = 12, min = 0 }, { 12, 1 }
	T.eq(game.ns.ServerOffset(), 0)
end)

T.test("the fishing championship text", function()
	local game = T.game()
	T.eq(convert(game, "Campeonato de Pesca da Selva do Espinhaço! Domingo de 14h às 16h."),
		"Campeonato de Pesca da Selva do Espinhaço! Domingo de 14h às 16h (17h às 19h no seu horário).")
end)

T.test("ranges in other shapes", function()
	local game = T.game()
	T.eq(convert(game, "das 14h30 às 16h"), "das 14h30 às 16h (17h30 às 19h no seu horário)")
	T.eq(convert(game, "14:00 - 16:00"), "14:00 - 16:00 (17:00-19:00 no seu horário)")
	T.eq(convert(game, "entre 9h e 11h"), "entre 9h e 11h (12h e 14h no seu horário)")
	game.locale = "enUS"
	T.eq(convert(game, "from 2 PM to 4 PM"), "from 2 PM to 4 PM (5 PM to 7 PM your time)")
	T.eq(convert(game, "2pm-4pm"), "2pm-4pm (5 PM-7 PM your time)")
end)

T.test("single clock times", function()
	local game = T.game()
	T.eq(convert(game, "Começa às 20h."), "Começa às 20h (23h no seu horário).")
	T.eq(convert(game, "Abre 14:30"), "Abre 14:30 (17:30 no seu horário)")
	game.locale = "enUS"
	T.eq(convert(game, "Starts at 8 PM"), "Starts at 8 PM (11 PM your time)")
	T.eq(convert(game, "at 12 AM"), "at 12 AM (3 AM your time)")
end)

T.test("crossing midnight says which day", function()
	local game = T.game()
	T.eq(convert(game, "às 22h"), "às 22h (1h do dia seguinte no seu horário)")
	T.eq(convert(game, "às 2h", -180), "às 2h (23h do dia anterior no seu horário)")
end)

T.test("durations and other numbers are left alone", function()
	local game = T.game()
	local texts = {
		"O evento dura 2h.",
		"Leilão de 8 h",
		"Recompensa: 40 peixes e 12 moedas",
		"Nível 14h",            -- glued to a word before: not a time
		"|cff1eff00|Hitem:6533:0|h[Isca]|h|r",
		"<HTML><BODY><H1 align=\"center\">Aviso</H1><P>Sem horário</P></BODY></HTML>",
		"Versão 1.60.1",
	}
	for _, text in ipairs(texts) do T.eq(game.ns.LocalTimes(text, 180), text) end
end)

T.test("no offset, or a text already converted: unchanged", function()
	local game = T.game()
	T.eq(convert(game, "às 20h", 0), "às 20h")
	local once = game.ns.LocalTimes("às 20h", 180)
	T.eq(game.ns.LocalTimes(once, 180), once)
end)

T.test("html around the text survives", function()
	local game = T.game()
	T.eq(convert(game, "<HTML><BODY><P>Domingo de 14h às 16h.</P></BODY></HTML>"),
		"<HTML><BODY><P>Domingo de 14h às 16h (17h às 19h no seu horário).</P></BODY></HTML>")
end)

T.test("in game: the book window text gets converted once, and /dpd times turns it off", function()
	local game = T.game()
	local shown
	_G.ItemTextPageText = { SetText = function(self, text)
		shown = text
		if game.textHooks[self] then game.textHooks[self](self, text) end
	end }
	game.event("PLAYER_LOGIN")
	ItemTextPageText:SetText("Domingo de 14h às 16h.")
	T.eq(plain(shown), "Domingo de 14h às 16h (17h às 19h no seu horário).")
	game.slash("times")
	T.has(game.chat, "Server times left as they are")
	ItemTextPageText:SetText("Domingo de 14h às 16h.")
	T.eq(shown, "Domingo de 14h às 16h.")
	game.slash("times")
	T.has(game.chat, "Your clock is +3h from the server's")
	_G.ItemTextPageText = nil
end)
