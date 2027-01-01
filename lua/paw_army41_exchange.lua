-- paw_army41_exchange.lua: the window for exchanging units between two armies shows the unit cards of an army with more than 20 in two rows. Smaller armies look as the game has them.
-- The game sizes the cards each time the window opens: 64 wide, or narrower if the row is too short for that, and then it locks their width. So ui/campaign ui/unit_exchange in this pack has
-- longer rows (1722 instead of 640). This script makes the row short again, puts the cards in two rows if there are more than 20, and fits the window around them: it grows upwards, and to both
-- sides if it has to. Any error switches this script off for the session.
module(..., package.seeall)

local events = require "data.lua_scripts.events"
ONE, GAP, CARD, INNER, WIDE = 20, 2, 64, 640, 1722    -- ONE: the most cards in one row; CARD: the game's widest card; INNER: the width of the row in the game's own window; WIDE: in this pack (41 x 42)
off, count = nil, 0             -- off: the error that switched it off; count: times the window was changed (for tests)
root = nil                      -- set at UICreated
local UIC, running, beat = nil, nil, 0   -- beat: when the timer last came
local laid = {}                          -- how many cards each half had when they were last put in place
local base, last, tries, waits = nil, nil, 0, 0   -- base: how the game had the window before this script touched it; waits: looks at a window that is not in its place yet
local held, back, since = nil, nil, 0    -- held: the window while it is open. Only for the events below, in which it is still there: later the game may have deleted it; back: looks to wait after another window (the game menu) covered it, since: and from when
local STEP, TICK = 0.1, "paw_a41_exchange_"
local serial, live = math.floor(os.clock() * 20), nil     -- every timer has a name of its own: the game saves a waiting timer with the campaign, and two with one name should not run side by side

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

-- one half of the window, its cards in the order on the screen
local function half(p, id)
	local m = child(p, id); local u = child(m, "units"); if not u or not m:Visible() then return end
	local c, left = {}, id == "main_units_panel_1"
	for i = 0, u:ChildCount() - 1 do local k = U(u:Find(i)); if k:Visible() then table.insert(c, left and #c + 1 or 1, k) end end     -- the game's own order: the lower army from the left, the upper one from the right
	local t = { id = id, m = m, u = u, c = c, left = left, head = child(m, "header") }; t.x, t.y = m:Position(); t.w, t.h = m:Dimensions(); t.uw, t.uh = u:Dimensions()
	t.per = #c > ONE and math.ceil(#c / 2) or #c; t.rows = #c > ONE and 2 or 1
	return t
end
local function put(c, x, y) local a, b = c:Position(); if math.abs(a - x) >= 1 or math.abs(b - y) >= 1 then c:MoveTo(x, y); return 1 end return 0 end
local function size(c, w, h) local a, b = c:Dimensions(); if math.abs(a - w) >= 1 or math.abs(b - h) >= 1 then c:Resize(w, h, false); return 1 end return 0 end     -- false: what is inside is not stretched
-- the widths: in one row the game's own, in two rows as wide as they get. A card the game has locked, or one dragged over from the other army, keeps what it has
local function widths(t)
	local n = #t.c; if laid[t.id] ~= n then
		local w = math.min(CARD, math.floor((n > ONE and WIDE or INNER) / math.max(1, n) + 0.5))
		for _, k in ipairs(t.c) do local a, h = k:Dimensions(); if math.abs(a - w) >= 1 then
			k:Resize(w, h); local arrow = child(k, "exchange_arrow")                                      -- the game puts the arrow back in the middle when it narrows a card
			if arrow then local x = k:Position(); local _, ay = arrow:Position(); arrow:MoveTo(x + math.floor(((k:Dimensions()) - (arrow:Dimensions())) / 2), ay) end
		end end
	end
	t.kw, t.sum = {}, { [0] = 0, [1] = 0 }; for i, k in ipairs(t.c) do local r = i > t.per and 1 or 0; t.kw[i] = (k:Dimensions()); t.sum[r] = t.sum[r] + t.kw[i] end
	return math.max(t.sum[0], t.sum[1])
end
-- b: the half as the game had it; low: where its lower edge goes; inner: the width of the row; add: how much higher than the game's own
local function place(t, b, low, mid, inner, add)
	local w = inner + b.w - INNER; local did = size(t.m, w, b.h + add) + put(t.m, mid - math.floor(w / 2), low - b.h - add) + size(t.u, inner, b.uh + add); if t.head then did = did + size(t.head, w, b.head) end
	local ux, uy = t.u:Position(); local todo, at, relaid = {}, { [0] = 0, [1] = 0 }, false
	for i, k in ipairs(t.c) do
		local r = i > t.per and 1 or 0; local x0 = t.left and ux or ux + inner - t.sum[r]     -- the upper army stands from the right, as the game has it
		local x, y = x0 + at[r], uy + r * add; at[r] = at[r] + t.kw[i]; local kx, ky = k:Position()
		if math.abs(kx - x) >= 1 or math.abs(ky - y) >= 1 then todo[#todo + 1] = { k, x, y }; if r == 1 and math.abs(ky - uy) < 1 then relaid = true end end
	end
	if did == 0 and not relaid and laid[t.id] == #t.c then return 0 end                            -- the player is dragging cards. (When the game lays them out again, those of the second row stand in the first)
	laid[t.id] = #t.c; for _, q in ipairs(todo) do q[1]:MoveTo(q[2], q[3]) end
	return did + #todo
end
-- the window is closed: back to the game's sizes, with the long rows for the next time. The game takes the window out of the tree and may use the same one at the next opening
local function reset(p)
	for id, b in pairs({ main_units_panel_1 = base.B, main_units_panel_2 = base.T }) do
		local m = child(p, id); local u = child(m, "units")
		if u then m:Resize(b.w, b.h, false); local x, y = p:Position(); m:MoveTo(x + b.dx, y + b.dy); u:Resize(WIDE, b.uh, false); local d = child(m, "header"); if d then d:Resize(b.w, b.head, false) end end
	end
end
-- true as long as it should keep looking
local function work(now_too)
	local p = child(root, "unit_exchange"); if not p or not p:Visible() then if p and base then reset(p) end held = nil; base = nil; last = nil; laid = {}; waits = 0; tries = tries - 1; return tries > 0 end
	tries = 20; held = p
	if back then back = back - 1; if back > 0 or os.clock() - since < 0.3 then return true end; back = nil end
	local B, T = half(p, "main_units_panel_1"), half(p, "main_units_panel_2"); if not B or not T then return true end
	local _, rh = root:Dimensions(); local px, py = p:Position(); local now = table.concat({ #B.c, #T.c, B.y, T.y, py, rh }, " ")
	if now ~= last and not now_too then last = now; return true end                                   -- just drawn or sliding: wait until it stands still
	if not base then
		if waits < 20 and (B.y + B.h > py or B.y + B.h < py - 30 or math.abs(B.y - T.y - T.h) > 30) then waits = waits + 1; return true end     -- still on its way in
		local function own(t) return { w = t.w, h = t.h, uh = t.uh, dx = t.x - px, dy = t.y - py, head = t.head and select(2, t.head:Dimensions()) } end
		base = { py = py, mid = B.x + math.floor(B.w / 2), low = B.y + B.h - py, gap = B.y - T.y - T.h, B = own(B), T = own(T) }
	end
	local inner = math.max(widths(B), widths(T)); if inner <= INNER + 10 then inner = INNER end     -- the game's rounded widths may add up to a little more than its row
	local low = py + base.low; local free = low - base.B.h - base.gap - base.T.h; local n = B.rows + T.rows - 2
	local function add(t, b) return t.rows == 2 and math.max(0, math.min(b.uh + GAP, math.floor(free / n))) or 0 end      -- if there were too little room above, the rows would overlap
	local ab, at = add(B, base.B), add(T, base.T)
	local did = place(B, base.B, low, base.mid, inner, ab) + place(T, base.T, low - base.B.h - ab - base.gap, base.mid, inner, at)
	if did > 0 then count = count + 1; last = nil end
	return true
end
local function safe(now_too)
	if off or not root then return false end
	local ok, r = pcall(work, now_too); if not ok then off = tostring(r); return false end
	return r
end
local function arm() local g = game(); if g then serial = serial + 1; live = TICK .. serial; beat = os.clock(); running = pcall(function() g:add_time_trigger(live, STEP) end) end end
function wake(n) if off then return end tries = math.max(tries, n); if not running or os.clock() - beat > 2 then arm() end end

events.UICreated[#events.UICreated + 1] = function(context) pcall(function() root = U(context.component); held = nil; back = nil; base = nil; last = nil; laid = {}; waits = 0; running = false end) end
events.TimeTrigger[#events.TimeTrigger + 1] = function(context) if running and context.string == live then running = false; if safe() then arm() end end end
-- the window leaves the screen: the long rows back at once, because the game sizes the cards before the script hears of the next opening. It can't be found from the root any more when these
-- events come, but it is still there: the game sends them before it deletes anything
local function gone()
	local p, b = held, base; held = nil; if p and b and not off then local ok, e = pcall(reset, p); if not ok then off = tostring(e) end end; base = nil; last = nil; laid = {}; waits = 0
end
if events.PanelOpenedCampaign then events.PanelOpenedCampaign[#events.PanelOpenedCampaign + 1] = function(context)
	if context.string == "unit_exchange" then
		if back then back = 4; since = os.clock() else safe(true) end; wake(20)     -- back from under the game menu it is opened twice, 0.1 s apart, and the cards are sized both times: so the rows stay long until then
	elseif held and root and not off then
		local ok, there = pcall(function() return root:Find("unit_exchange") end); if ok and not there then gone(); back = 4 end      -- the game menu takes this window away without PanelClosedCampaign
	end
end end
if events.PanelClosedCampaign then events.PanelClosedCampaign[#events.PanelClosedCampaign + 1] = function(context) if context.string == "unit_exchange" then gone(); back = nil end end end
