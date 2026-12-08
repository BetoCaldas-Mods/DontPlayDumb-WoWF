local function names(list)
	local out = {}
	for _, a in ipairs(list) do out[#out + 1] = a.name end
	return table.concat(out, ",")
end

local function addons(game)
	game.addons = {
		{ name = "Lueur", loaded = true, mem = 2048, cpu = 0.40 },
		{ name = "!DontPlayDumb", loaded = true, mem = 90, cpu = 0.001 },
		{ name = "TradeSkillMaster", loaded = true, mem = 65000, cpu = 0.20 },
		{ name = "Disabled", loaded = false, mem = 0, cpu = 0 },
		{ name = "Quiet", loaded = true, mem = 90, cpu = nil },
	}
end

T.test("reads every loaded addon, this one included and marked", function()
	local game = T.game()
	addons(game)
	local list = game.ns.ReadWeights(true)
	T.eq(names(list), "Lueur,!DontPlayDumb,TradeSkillMaster,Quiet", "the disabled one is left out")
	T.eq(list[2].me, true)
	T.eq(list[1].me, false)
	T.eq(list[3].mem, 65000)
	T.eq(list[4].cpu, 0, "no number from the profiler counts as 0")
	T.eq(game.memoryUpdates, 1, "asked to measure, memory is measured before it is read")
end)

T.test("sorts by CPU, heaviest first, ties by name", function()
	local game = T.game()
	addons(game)
	local list = game.ns.SortWeights(game.ns.ReadWeights(), "cpu")
	T.eq(names(list), "Lueur,TradeSkillMaster,!DontPlayDumb,Quiet")
end)

T.test("sorts by memory, heaviest first, ties by name", function()
	local game = T.game()
	addons(game)
	local list = game.ns.SortWeights(game.ns.ReadWeights(), "mem")
	T.eq(names(list), "TradeSkillMaster,Lueur,!DontPlayDumb,Quiet")
end)

T.test("without the game's CPU meter, CPU is nil and sorting falls back to memory", function()
	local game = T.game()
	addons(game)
	C_AddOnProfiler = nil
	local list = game.ns.SortWeights(game.ns.ReadWeights(), "cpu")
	T.eq(list[1].cpu, nil)
	T.eq(names(list), "TradeSkillMaster,Lueur,!DontPlayDumb,Quiet")
	T.eq(game.ns.FormatCPU(nil), "n/a")
end)

T.test("memory reads in KB under 1 MB, MB above", function()
	local ns = T.game().ns
	T.eq(ns.FormatMemory(90.4), "90 KB")
	T.eq(ns.FormatMemory(2048), "2.0 MB")
	T.eq(ns.FormatMemory(65000), "63.5 MB")
end)

T.test("CPU reads in ms, and as a share of one frame", function()
	local ns = T.game().ns
	T.eq(ns.FormatCPU(0.4), "0.400 ms")
	T.eq(string.format("%.1f", ns.FramePercent(1, 60)), "6.0", "1 ms of a 16.7 ms frame")
	T.eq(ns.FramePercent(nil, 60), nil)
	T.eq(ns.FramePercent(1, 0), nil)
end)

T.test("/dpd lists the weight command", function()
	local game = T.game()
	game.slash("")
	T.has(game.chat, "/dpd weight")
end)

T.test("reading without measuring leaves memory alone (measuring freezes the game)", function()
	local game = T.game()
	addons(game)
	game.ns.ReadWeights()
	game.ns.ReadWeights(false)
	T.eq(game.memoryUpdates, nil)
end)

T.test("how long ago memory was measured", function()
	local ns = T.game().ns
	T.eq(ns.Ago(nil), "never")
	T.eq(ns.Ago(2), "just now")
	T.eq(ns.Ago(12), "12 s ago")
	T.eq(ns.Ago(190), "3 min ago")
end)
