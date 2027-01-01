-- paw_army41_battle.lua: the panels before and after a battle on the campaign map show all unit cards of an army with more than 20 (the game's own panel ends after three rows).
-- The side's panel is moved up and the frame behind the cards made higher; nothing else. Smaller armies are left as the game has them. Any error switches this script off for the session.
module(..., package.seeall)

local events = require "data.lua_scripts.events"
MANY, FLAG, AFTER = 20, 54, 20  -- FLAG: height of the flag on top of the panel if it can not be read; AFTER: looks after a window has closed (2 s): the results may come a little later
off, count = nil, 0             -- off: the error that switched it off; count: times a panel was changed (for tests)
root = nil                      -- set at UICreated
local UIC, running
local last, tries = {}, 0       -- last: what each side looked like at the last look; tries: how many more times to look for a panel that isn't shown yet
local STEP, TICK = 0.1, "paw_a41_battle_"
local serial, live = math.floor(os.clock() * 20), nil     -- every timer has a name of its own: the game saves a waiting timer with the campaign, and two with one name must never run side by side

local function game()
	for _, name in ipairs({ "lua_scripts.EpisodicScripting", "lua_scripts.episodicscripting" }) do
		local m = package.loaded[name]
		if type(m) == "table" and m.game_interface then return m.game_interface end
	end
end
local function U(a)              -- an address from Find -> a component (way of finding UIComponent: paw_fs_switch.lua)
	if type(a) == "userdata" and tostring(a):sub(1, 12) == "UIComponent " then return a end
	if not UIC then
		UIC = _G.UIComponent
		if not UIC then for _, v in pairs(debug.getregistry()) do
			local ok, env = pcall(debug.getfenv, v)
			if ok and type(env) == "table" and env.UIComponent ~= nil then UIC = env.UIComponent; break end
		end end
	end
	return UIC(a)
end
local function child(c, id) local x = c and c:Find(id); return x and U(x) end
local function put(c, x, y) local a, b = c:Position(); if a ~= x or b ~= y then c:MoveTo(x, y); return 1 end return 0 end

local function side(key, p)
	local army = child(p, "army"); local u = child(army, "units_window"); local m = child(army, "unit_card_marker")
	if not u or not m or not p:Visible() then last[key] = nil; return end
	local c, icons = {}, nil
	for i = 0, u:ChildCount() - 1 do local k = U(u:Find(i)); local id = k:Id()
		if id:sub(1, 5) == "unit_" then if k:Visible() then c[#c + 1] = k end elseif id == "subpanel_effect_bundles" then icons = k end
	end
	if #c == 0 then last[key] = nil; return end
	local x, y = p:Position(); local _, h = p:Dimensions(); local _, rh = root:Dimensions(); local rest = rh - h     -- rest: the game's own place, on the screen's lower edge
	local now = table.concat({ #c, y, rh }, " "); if now ~= last[key] then last[key] = now; return end              -- just drawn or sliding: wait until it stands still
	if y > rest then return end
	local uw, uh = u:Dimensions(); local mw, mh = m:Dimensions(); local cw, ch = c[1]:Dimensions(); local per = math.max(1, math.floor(uw / cw))
	local up, rows, step = 0, 0, ch; local f = child(p, "flag_frame"); local flag = FLAG; if f then local _, fy = f:Position(); flag = math.max(0, y - fy) end
	if #c > MANY then
		rows = math.ceil((#c + (icons and 1 or 0)) / per)                                        -- one more place for the small icons, which the game puts on card 21
		up = math.max(0, math.min(rows * ch - uh, rest - flag - 4))
		if rows > 1 then step = math.min(ch, math.floor((uh + up - ch) / (rows - 1))) end        -- a low screen: the rows overlap
	elseif y == rest and mh == uh then return end
	local did = put(p, x, rest - up)
	if mh ~= uh + up then m:Resize(mw, uh + up); did = did + 1 end
	if rows > 0 then
		local ux, uy = u:Position()
		if step < ch then for i, k in ipairs(c) do did = did + put(k, (k:Position()), uy + math.floor((i - 1) / per) * step) end end
		if icons then did = did + put(icons, ux + (per - 1) * cw, uy + (rows - 1) * step + 4) end
	end
	if did > 0 then count = count + 1; last[key] = table.concat({ #c, rest - up, rh }, " ") end
end
-- true as long as it should keep looking
local function work()
	local open = false
	for _, name in ipairs({ "popup_pre_battle", "popup_battle_results" }) do
		local p = child(root, name)
		if p and p:Visible() then open = true
			for _, s in ipairs({ "allies_combatants_panel", "enemy_combatants_panel" }) do local q = child(p, s); if q then side(name .. s, q) end end
		end
	end
	if open then tries = AFTER else last = {}; tries = tries - 1 end
	return open or tries > 0
end
local function safe()
	if off or not root then return false end
	local ok, r = pcall(work); if not ok then off = tostring(r); return false end
	return r
end
local function arm() local g = game(); if g then serial = serial + 1; live = TICK .. serial; running = pcall(function() g:add_time_trigger(live, STEP) end) end end
function wake(n) if off then return end tries = math.max(tries, n); if not running then arm() end end

events.UICreated[#events.UICreated + 1] = function(context) pcall(function() root = U(context.component); last = {}; running = false end) end
events.TimeTrigger[#events.TimeTrigger + 1] = function(context) if running and context.string == live then running = false; if safe() then arm() end end end
-- the panel before a battle, and the one after an autoresolved battle, open on the map; after a fought battle the map is loaded again with the results already there
if events.PanelOpenedCampaign then events.PanelOpenedCampaign[#events.PanelOpenedCampaign + 1] = function() wake(20) end end
if events.FirstTickAfterWorldCreated then events.FirstTickAfterWorldCreated[#events.FirstTickAfterWorldCreated + 1] = function() wake(100) end end
