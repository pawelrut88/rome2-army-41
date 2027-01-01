-- paw_army41.lua: up to 41 units in a land army instead of 20, in new campaigns and in saves that still have 20.
-- The one of the mod "82 v 82 battles": asks paw_battle82.dll in the game folder, or paw_army41.dll if that one is an old version without the army limit. Without them the limit stays 20 and the player gets a message. The game saves the limit with the campaign.
module(..., package.seeall)

local events = require "data.lua_scripts.events"
-- The campaign loads EpisodicScripting after this file. Caesar in Gaul, Hannibal at the Gates and Wrath of Sparta store it under the lowercase name (CA's core.Require).
local function game()
	for _, name in ipairs({ "lua_scripts.EpisodicScripting", "lua_scripts.episodicscripting" }) do
		local m = package.loaded[name]
		if type(m) == "table" and m.game_interface then return m.game_interface end
	end
end
result = "not asked"   -- the last answer; read it with package.loaded["data.lua_scripts.paw_army41"].result
reason = nil   -- what Windows said when no DLL could be loaded
local fn
TELL = { ["no dll"] = true, ["not set"] = true, ["wrong game build"] = true, ["no answer (another game build?)"] = true }   -- paw_battle82.lua reads result and TELL

local function ask()
	if not fn then
		for _, dll in ipairs({ "paw_battle82.dll", "paw_army41.dll" }) do
			local ok, f, why = pcall(package.loadlib, dll, "paw_army41")
			if ok and type(f) == "function" then fn, reason = f, nil; break end
			reason = tostring(why or f)   -- paw_army41.dll's counts
		end
		if not fn then result = "no dll"; return end
	end
	local ok, answer = pcall(fn)
	result = ok and answer and tostring(answer) or "no answer (another game build?)"
end

-- Single player: paw_battle82.lua tells the player. In multiplayer a message from one player's click would happen on that PC only, so there it is sent here, once, at a turn start from turn 2. If only one PC lacks the DLL, only that one sends it; their limits differ then anyway.
local multi, told = false, false
local function start()
	local ok, mp = pcall(function() return game():model():is_multiplayer() end)
	if not ok then result = "campaign not readable: left alone" else multi = mp and true or false; ask() end     -- multiplayer: both players need the DLL
end

events.WorldCreated[#events.WorldCreated + 1] = start
events.FactionTurnStart[#events.FactionTurnStart + 1] = function(context)
	if not context:faction():is_human() then return end
	if result ~= "no dll" then start() end   -- again every turn, in case the game set 20 after the first call
	if not multi or told or not TELL[result] then return end
	local ok, turn = pcall(function() return game():model():turn_number() end)
	if ok and turn == 1 then return end
	told = true; pcall(function() game():show_message_event("custom_event_57202", 0, 0) end)
end
