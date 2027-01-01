-- paw_army41_cards.lua: the army panel on the campaign map shows the unit cards in two rows when they no longer fit readably in one (more than 24).
-- Only moves and sizes what the game has drawn. Armies with fewer cards are put back exactly as the game has them. Any error switches this script off for the session.
module(..., package.seeall)

local events = require "data.lua_scripts.events"
MANY, GAP, CARD = 24, 2, 64     -- CARD: the width of the game's own card
off, count = nil, 0             -- off: the error that switched it off; count: times two rows were made (for tests)
root = nil                      -- set at UICreated
local UIC, base, running, last
local STEP, TICK = 0.1, "paw_a41_cards_"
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

-- true while the panel is open
local function work()
	local p = child(root, "units_panel"); if not p or not p:Visible() then return false end
	local m = child(p, "main_units_panel"); local u = m and child(m, "units"); if not u or not m:Visible() then return false end
	local n, all = 0, u:ChildCount(); local c = {}
	for i = 0, all - 1 do local k = U(u:Find(i)); if k:Visible() then n = n + 1; c[n] = k end end
	if n == 0 then return true end
	local x, y = m:Position(); local w, h = m:Dimensions(); local ux, uy = u:Position(); local uw, uh = u:Dimensions()
	local rw, rh = root:Dimensions(); local now = table.concat({ n, y, h, rw, rh }, " ")
	if now ~= last then last = now; return true end       -- the panel is sliding or was just drawn: wait until it stands still
	if not base then
		if y + h > rh + h / 2 then return true end        -- hidden below the screen's edge
		base = { h = h, uh = uh, h2 = h + uh + GAP, foot = rh - y - h }
	elseif h == base.h and rh - y - h > base.foot then base.foot = rh - y - h end     -- foot: from the panel's lower edge to the screen's, at rest (the highest place seen); the same on every screen size
	local rest, rows, px = rh - base.foot - base.h, 1, {}
	for i = 1, n do local kx, ky = c[i]:Position(); px[c[i]] = kx; if i == 1 then rows = ky elseif rows and ky ~= rows then rows = nil end end
	local two = not rows                                     -- any card in another row. The first and the last one don't tell: agents come first in the list and are drawn last
	if not two then table.sort(c, function(a, b) return px[a] < px[b] end) end     -- the order on the screen
	if n > MANY then
		if two then return true end
		m:Resize(w, base.h2); m:MoveTo(x, rest - (base.h2 - base.h)); u:Resize(uw, 2 * base.uh + GAP)
		ux, uy = u:Position(); local per = math.ceil(n / 2); local step = math.min(math.floor(uw / per), CARD + 2); local cw = step - 2
		for i = 1, n do local r = i > per and 1 or 0; c[i]:Resize(cw, base.uh); c[i]:MoveTo(ux + (i - 1 - r * per) * step, uy + r * (base.uh + GAP)) end
		count = count + 1
	elseif h == base.h2 then
		m:Resize(w, base.h); m:MoveTo(x, rest); u:Resize(uw, base.uh); ux, uy = u:Position()
		local kw = math.min(CARD, math.floor(uw / n)); for i = 1, n do c[i]:Resize(kw, base.uh); c[i]:MoveTo(ux + (i - 1) * kw, uy) end
	end
	return true
end
local function safe()
	if off or not root then return false end
	local ok, r = pcall(work); if not ok then off = tostring(r); return false end
	return r
end
local function arm() local g = game(); if g then serial = serial + 1; live = TICK .. serial; running = pcall(function() g:add_time_trigger(live, STEP) end) end end
function wake() if not off and not running then arm() end end

events.UICreated[#events.UICreated + 1] = function(context) pcall(function() root = U(context.component); base = nil; last = nil; running = false end) end
events.TimeTrigger[#events.TimeTrigger + 1] = function(context) if running and context.string == live then running = false; if safe() then arm() end end end
for _, e in ipairs({ "CharacterSelected", "SettlementSelected", "PanelOpenedCampaign" }) do
	if events[e] then events[e][#events[e] + 1] = function() wake() end end
end
