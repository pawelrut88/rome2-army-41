-- paw_battle82.lua: up to 82 units of an army and its reinforcements on the battlefield at the same time in campaign battles, instead of 40, and a wider bar for the unit cards.
-- Asks paw_battle82.dll in the game folder. Single player only: a multiplayer campaign gets the game's own numbers back. Not saved with the campaign; set again each time one is loaded.
module(..., package.seeall)

local events = require "data.lua_scripts.events"
-- The campaign loads EpisodicScripting after this file; some campaigns store it under the lowercase name.
local function game()
	for _, name in ipairs({ "lua_scripts.EpisodicScripting", "lua_scripts.episodicscripting" }) do
		local m = package.loaded[name]
		if type(m) == "table" and m.game_interface then return m.game_interface end
	end
end
result, bar = "not asked", "not asked"   -- the last answers; read them with package.loaded["data.lua_scripts.paw_battle82"].result
local told, waiting, open, sent = false, false, false, 0

local function ask(name)
	local ok, f = pcall(package.loadlib, "paw_battle82.dll", name)
	if not ok or type(f) ~= "function" then return "no dll" end
	local ok2, answer = pcall(f)
	return ok2 and answer and tostring(answer) or "no answer (another game build?)"
end
local TELL = { ["no dll"] = true, ["not set"] = true, ["wrong game build"] = true, ["no answer (another game build?)"] = true }

events.WorldCreated[#events.WorldCreated + 1] = function()
	local ok, mp = pcall(function() return game():model():is_multiplayer() end)
	local on = ok and not mp   -- not readable: the game's own numbers too, in case an earlier campaign set ours
	result, bar = ask(on and "paw_battle" or "paw_battle_off"), ask(on and "paw_bar" or "paw_bar_off")
	local army = package.loaded["data.lua_scripts.paw_army41"]   -- it is asked first; if it failed too, it tells the player, with the same message
	waiting = on and TELL[result] and not (type(army) == "table" and TELL[army.result]) or false
end

-- Without the DLL the player gets a message at the first click (the game opens none while an intro runs), not over diplomacy, a movie or a dialogue box, not on the click on End Turn, three times at most.
local BUSY, busy = { diplomacy_dropdown = true, event_movie_panel = true, dialogue_box = true }, {}
if events.PanelOpenedCampaign and events.PanelClosedCampaign and events.ComponentLClickUp then
	events.PanelOpenedCampaign[#events.PanelOpenedCampaign + 1] = function(context) if context.string == "events" then open = true elseif BUSY[context.string] then busy[context.string] = true end end
	events.PanelClosedCampaign[#events.PanelClosedCampaign + 1] = function(context) if context.string == "events" then open = false end; busy[context.string] = nil end
	events.ComponentLClickUp[#events.ComponentLClickUp + 1] = function(context)
		if not waiting or told or open or sent >= 3 or next(busy) or context.string == "button_end_turn" then return end
		sent = sent + 1
		pcall(function() game():show_message_event("custom_event_57202", 0, 0) end)   -- PanelOpenedCampaign comes during this call
		told = open
	end
end
