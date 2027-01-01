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

local reason   -- what Windows said when the DLL could not be loaded
local function ask(name)
	local ok, f, why = pcall(package.loadlib, "paw_battle82.dll", name)
	if not ok or type(f) ~= "function" then reason = tostring(why or f); return "no dll" end
	local ok2, answer = pcall(f)
	return ok2 and answer and tostring(answer) or "no answer (another game build?)"
end
local TELL = { ["no dll"] = true, ["not set"] = true, ["wrong game build"] = true, ["no answer (another game build?)"] = true }

local single = false
local function failed()   -- one of the two limits could not be set. In multiplayer battles keep 40, so only the army counts
	local army = package.loaded["data.lua_scripts.paw_army41"]
	return single and TELL[result] or type(army) == "table" and army.TELL and army.TELL[army.result]
end

-- The reason goes to a small text file in the game folder, only when a limit could not be set. Solved: the old one goes.
local LOG = "paw_battle82_log.txt"
local function note()
	if not failed() then pcall(os.remove, LOG); return end
	pcall(function()
		local army = package.loaded["data.lua_scripts.paw_army41"]; army = type(army) == "table" and army or {}
		local f = io.open(LOG, "w")
		if f then
			f:write("82 v 82 battles + Armies of 41: a limit could not be set.\n41 units in an army (paw_army41.dll): ", tostring(army.result), "\nWindows said: ", tostring(army.reason or "nothing"),
				"\n82 units in a battle (paw_battle82.dll): ", tostring(result), ", card bar: ", tostring(bar), "\nWindows said: ", tostring(reason or "nothing"), "\n"); f:close()
		end
	end)
end

local BUSY, busy = { diplomacy_dropdown = true, event_movie_panel = true, dialogue_box = true, popup_pre_battle = true, popup_battle_results = true }, {}
local told, open, ours, armed, sent, all, mine, TIMER = false, false, false, false, 0, 0, true, "paw_b82_message"   -- open: a message window shows. ours: it is this mod's. armed: the timer runs. sent: this turn. all: since the campaign was loaded. mine: not the AI's turn
events.WorldCreated[#events.WorldCreated + 1] = function()
	local ok, mp = pcall(function() return game():model():is_multiplayer() end)
	local on = ok and not mp   -- not readable: the game's own numbers too, in case an earlier campaign set ours
	single = on; result, bar = ask(on and "paw_battle" or "paw_battle_off"), ask(on and "paw_bar" or "paw_bar_off"); note()   -- paw_army41.lua has asked before this (it is loaded first)
end

-- If a limit could not be set, a single player gets one message for both, at the first click (the game opens no windows while an intro runs): one second after it,
-- because a click on a city opens the city's panel and that pushes the message away. Not over diplomacy, a movie or a dialogue box, not in the AI's turn. Three tries a turn and six in all until its window has opened and stayed.
local PUSH = { settlement_panel = true, units_panel = true }   -- these push a message window away without a PanelClosedCampaign
local function may() return single and mine and not told and not open and sent < 3 and all < 6 and not next(busy) and failed() end
local function say()
	if not may() then return end
	sent, all = sent + 1, all + 1
	pcall(function() game():show_message_event("custom_event_57202", 0, 0) end)   -- PanelOpenedCampaign comes during this call
	told, ours = open, open
end
if events.PanelOpenedCampaign and events.PanelClosedCampaign and events.ComponentLClickUp and events.TimeTrigger and events.FactionTurnStart then
	events.FactionTurnStart[#events.FactionTurnStart + 1] = function(context)
		mine = context:faction():is_human()
		if not mine then return end
		note()   -- paw_army41.lua has just asked again
		sent, open, ours, armed = 0, false, false, false
		for k in pairs(busy) do busy[k] = nil end   -- none of these is open when a turn starts
	end
	if events.FactionTurnEnd then events.FactionTurnEnd[#events.FactionTurnEnd + 1] = function(context) if context:faction():is_human() then mine, armed = false, false end end end
	events.PanelOpenedCampaign[#events.PanelOpenedCampaign + 1] = function(context)
		if context.string == "events" then open = true elseif PUSH[context.string] then
			if ours then told = false end   -- ours pushed away unread: again at the next click
			open, ours = false, false
		elseif BUSY[context.string] then
			busy[context.string] = true
			if context.string == "popup_battle_results" then mine = false end   -- a battle starts the scripts again, also in the AI's turn: the message waits for our next turn
		end
	end
	events.PanelClosedCampaign[#events.PanelClosedCampaign + 1] = function(context) if context.string == "events" then open, ours = false, false end; busy[context.string] = nil end
	events.ComponentLClickUp[#events.ComponentLClickUp + 1] = function(context)
		if context.string == "button_end_turn" then armed = false; return end   -- a message that waits is dropped
		if armed or not may() then return end
		armed = true
		if not pcall(function() game():add_time_trigger(TIMER, 1) end) then armed = false; say() end
	end
	events.TimeTrigger[#events.TimeTrigger + 1] = function(context) if context.string == TIMER and armed then armed = false; say() end end
end
