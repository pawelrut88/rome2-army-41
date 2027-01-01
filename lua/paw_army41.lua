-- paw_army41.lua: up to 41 units in a land army instead of 20, in new campaigns and in saves that still have 20.
-- Asks paw_army41.dll in the game folder. Without the DLL the limit stays 20 and the player gets a message. The game saves the limit with the campaign.
module(..., package.seeall)

local events = require "data.lua_scripts.events"
-- The campaign loads EpisodicScripting after this file. Caesar in Gaul, Hannibal at the Gates and Wrath of Sparta store it under the lowercase name (CA's core.Require).
local function game()
	for _, name in ipairs({ "lua_scripts.EpisodicScripting", "lua_scripts.episodicscripting" }) do
		local m = package.loaded[name]
		if type(m) == "table" and m.game_interface then return m.game_interface end
	end
end
reason = nil   -- what Windows said when the DLL could not be loaded
result = "not asked"   -- the last answer; read it with package.loaded["data.lua_scripts.paw_army41"].result
local fn
local TELL = { ["no dll"] = true, ["wrong game build"] = true, ["no answer (another game build?)"] = true }

local function ask()
	if not fn then
		local ok, f, why = pcall(package.loadlib, "paw_army41.dll", "paw_army41")
		if not ok or type(f) ~= "function" then result, reason = "no dll", tostring(why or f); return end
		fn = f
	end
	local ok, answer = pcall(fn)
	result = ok and answer and tostring(answer) or "no answer (another game build?)"
end

-- The reason goes to a small text file in the game folder, only when the limit could not be set.
local noted, LOG = false, "paw_army41_log.txt"
local function note()
	if not TELL[result] then pcall(os.remove, LOG); return end   -- solved: the old note goes
	if noted then return end
	noted = true
	pcall(function()
		local f = io.open(LOG, "w")
		if f then f:write("Armies of 41 units: the limit could not be set.\nResult: ", result, "\nWindows said: ", tostring(reason or "nothing"), "\n"); f:close() end
	end)
end

local single, told, open, ours, armed, sent, all, mine, TIMER = false, false, false, false, false, 0, 0, true, "paw_a41_message"   -- open: a message window shows. ours: it is this mod's. armed: the timer runs. sent: this turn. all: since the campaign was loaded. mine: not the AI's turn
local function start()
	local ok, mp = pcall(function() return game():model():is_multiplayer() end)
	if not ok then result = "campaign not readable: left alone" else single = not mp; ask(); note() end     -- multiplayer: both players need the DLL
end

local BUSY, busy = { diplomacy_dropdown = true, event_movie_panel = true, dialogue_box = true, popup_pre_battle = true, popup_battle_results = true }, {}

events.WorldCreated[#events.WorldCreated + 1] = start
events.FactionTurnStart[#events.FactionTurnStart + 1] = function(context)
	mine = context:faction():is_human()
	if not mine then return end
	sent, open, ours, armed = 0, false, false, false
	for k in pairs(busy) do busy[k] = nil end   -- none of these is open when a turn starts
	if result ~= "no dll" then start() end   -- again every turn, in case the game set 20 after the first call
	-- Multiplayer: a message from one player's click would happen on that PC only, so it is sent once, at a turn start from turn 2. If only one PC lacks the DLL, only that one sends it; their limits differ then anyway.
	if single or told or not TELL[result] then return end
	local ok, turn = pcall(function() return game():model():turn_number() end)
	if ok and turn == 1 then return end
	told = true; pcall(function() game():show_message_event("custom_event_57201", 0, 0) end)
end

if events.FactionTurnEnd then events.FactionTurnEnd[#events.FactionTurnEnd + 1] = function(context) if context:faction():is_human() then mine, armed = false, false end end end

-- If the limit could not be set, a single player gets one message, at the first click (the game opens no windows while an intro runs): one second after it,
-- because a click on a city opens the city's panel and that pushes the message away. Not over diplomacy, a movie or a dialogue box, not in the AI's turn. Three tries a turn and six in all until its window has opened and stayed.
local PUSH = { settlement_panel = true, units_panel = true }   -- these push a message window away without a PanelClosedCampaign
local function may() return single and mine and not told and not open and sent < 3 and all < 6 and not next(busy) and TELL[result] end
local function say()
	if not may() then return end
	sent, all = sent + 1, all + 1
	pcall(function() game():show_message_event("custom_event_57201", 0, 0) end)   -- PanelOpenedCampaign comes during this call
	told, ours = open, open
end
if events.PanelOpenedCampaign and events.PanelClosedCampaign and events.ComponentLClickUp and events.TimeTrigger then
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
