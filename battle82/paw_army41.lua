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
local fn
local TELL, told = { ["no dll"] = true, ["not set"] = true, ["wrong game build"] = true, ["no answer (another game build?)"] = true }, false   -- the player is told once each time a campaign is loaded

local function ask()
	if not fn then
		for _, dll in ipairs({ "paw_battle82.dll", "paw_army41.dll" }) do
			local ok, f = pcall(package.loadlib, dll, "paw_army41")
			if ok and type(f) == "function" then fn = f; break end
		end
		if not fn then result = "no dll"; return end
	end
	local ok, answer = pcall(fn)
	result = ok and answer and tostring(answer) or "no answer (another game build?)"
end

-- The game opens no message windows while a campaign's intro runs (override_ui "disable_event_panel_auto_open"): a message sent then only lands in the events list.
-- So it is sent at the player's first click, or else at the next turn start, and again until its window has opened (or it waits behind another open one).
-- In multiplayer a message from one player's click would happen on that PC only, so there it is sent once, at a turn start from turn 2 (both PCs run that).
local waiting, open, multi = false, false, false     -- open: an event window shows
local function tell()
	waiting = false
	if told then return end
	pcall(function() game():show_message_event("custom_event_57202", 0, 0) end)   -- PanelOpenedCampaign comes during this call
	told = open or multi
end

local function start()
	local ok, mp = pcall(function() return game():model():is_multiplayer() end)
	if not ok then result = "campaign not readable: left alone" else multi = mp and true or false; ask() end     -- multiplayer: both players need the DLL
end

events.WorldCreated[#events.WorldCreated + 1] = function() start(); waiting = TELL[result] and not multi or false end
events.FactionTurnStart[#events.FactionTurnStart + 1] = function(context)
	if not context:faction():is_human() then return end
	if result ~= "no dll" then start() end   -- again every turn, in case the game set 20 after the first call
	if TELL[result] then
		local ok, turn = pcall(function() return game():model():turn_number() end)
		if ok and turn == 1 then waiting = not told and not multi else tell() end
	end
end
if events.PanelOpenedCampaign and events.PanelClosedCampaign and events.ComponentLClickUp then
	local BUSY, busy = { diplomacy_dropdown = true, event_movie_panel = true, dialogue_box = true }, {}   -- no message over these, and not on the click on End Turn
	events.PanelOpenedCampaign[#events.PanelOpenedCampaign + 1] = function(context) if context.string == "events" then open = true elseif BUSY[context.string] then busy[context.string] = true end end
	events.PanelClosedCampaign[#events.PanelClosedCampaign + 1] = function(context) if context.string == "events" then open = false end; busy[context.string] = nil end
	events.ComponentLClickUp[#events.ComponentLClickUp + 1] = function(context) if waiting and not open and TELL[result] and not next(busy) and context.string ~= "button_end_turn" then tell() end end
end
