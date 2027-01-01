-- Provider packages (notum.ndgui-*) under the mock host: each stock callback contract.
-- Run: lua tests/test_providers.lua
local here = ((arg[0] or ""):gsub("\\", "/"):match("^(.*)/tests/[^/]+$") or ".")
package.path = here .. "/tests/?.lua;" .. package.path
local Mock = require("mock_host")
local addons = here .. "/.."
local core = here .. "/../../Packages/Core"
local W, Hh = 2000, 1334
local fail = 0
local function check(cond, msg) print((cond and "PASS " or "FAIL ") .. msg); if not cond then fail = fail + 1 end end
local function load_pkg(folder)
  local H = Mock.new(addons, core, { width = W, height = Hh })
  local ok, err = pcall(H.load_package, folder)
  check(ok, folder .. " loads" .. (ok and "" or (": " .. tostring(err))))
  return ok and H or nil
end
local function role(H, r) return H and H.manifest:find('<Provides role="' .. r .. '"', 1, true) ~= nil end

-- Status bars: one VM per kind.
local placed = {}
for _, case in ipairs({
  { "health", { current = 129, maximum = 129, fraction = 1 }, "129 / 129" },
  { "nano", { current = 90, maximum = 90, fraction = 1 }, "90 / 90" },
  { "experience", { current = 1396, maximum = 4500, fraction = 1396 / 4500 }, "XP  1,396 / 4,500" },
  { "alien", { current = nil, maximum = 1000, fraction = 0 }, "AXP  -- / 1,000" },
}) do
  local H = load_pkg("ndgui-status-bars")
  if H then
    check(role(H, "prk.status-bars"), "status bars declare prk.status-bars")
    H.env.status_bar_initialize(case[1])
    H.env.status_bar_apply(case[2], false)
    local cap = H.find(H.root, "status_caption")
    check(cap and cap.text == case[3], case[1] .. " caption = " .. tostring(cap and cap.text))
    if case[1] == "health" or case[1] == "nano" then
      local shade = H.find(H.root, "status_caption_shadow")
      check(shade and shade.text == case[3], case[1] .. " caption has a drop shadow")
      local mv = H.moves[#H.moves]
      local o = mv.options
      local edit = H.find(H.root, "status_edit")
      check(edit and edit.visible == false, case[1] .. " edit strip hidden until double-click")
      check(o.enabled(10, 10) == true, case[1] .. " drags while unlocked")
      local function click() o.enabled(10, 10); o.finished(true, 10, 10); H.now = H.now + 150 end
      click(); click()
      edit = H.find(H.root, "status_edit")
      check(edit.visible == true, case[1] .. " double-click shows the Lock / Flat strip")
      local bar = H.find(H.root, "status_bar")
      check(bar.tooltip and bar.tooltip:find("Double%-click"), case[1] .. " tooltip explains the double-click")
      H.find(H.root, "status_lock").on_click()
      local home_x, home_y = H.root.x, H.root.y
      H.root.x, H.root.y = 300, 400
      o.enabled(10, 10)
      H.root.x, H.root.y = 520, 610  -- core.move drags it...
      o.changed(520, 610)          -- ...and the lock snaps it back
      o.finished(true, 230, 220)
      check(H.root.x == 300 and H.root.y == 400 and H.state[mv.view].NdguiLocked == "true" and H.find(H.root, "status_lock").selected == true,
        case[1] .. " Lock: drag snaps back, saved, button lit (" .. H.root.x .. "," .. H.root.y .. ")")
      H.now = H.now + 1000
      H.find(H.root, "status_flat").on_click()
      local flat_bar = H.find(H.root, "status_bar")
      local cap = H.find(H.root, "status_caption")
      check(H.state[mv.view].NdguiFlat == "true" and flat_bar.w == nil or flat_bar ~= bar, case[1] .. " Flat rebuilds the bar")
      check(H.find(flat_bar, "status_caption") == cap and cap.text == case[3], case[1] .. " flat: number sits inside the bar (" .. tostring(cap.text) .. ")")
      check(H.root.w == 160, case[1] .. " flat bar is 160 wide (" .. tostring(H.root.w) .. ")")
      H.env.status_bar_apply({ current = 1, maximum = 2, fraction = 0.5 }, false)
      local fill = H.find(H.root, "status_fill")
      check(fill.w == 80 and fill.h == 18, case[1] .. " flat fill grows sideways (" .. tostring(fill.w) .. "x" .. tostring(fill.h) .. ")")
      check(H.find(H.root, "status_edit").visible == true and H.find(H.root, "status_flat").selected == true, case[1] .. " strip stays open, Flat lit")
      check(H.find(H.root, "status_size").text == "Size M", case[1] .. " Size starts at M")
      H.find(H.root, "status_size").on_click()
      H.env.status_bar_apply({ current = 1, maximum = 2, fraction = 0.5 }, false)
      fill = H.find(H.root, "status_fill")
      check(H.state[mv.view].NdguiSize == "L" and H.find(H.root, "status_size").text == "Size L", case[1] .. " Size cycles to L, saved")
      check(H.root.w == 220 and H.find(H.root, "status_bar").max_w == 220 and fill.w == 110 and fill.h == 24,
        case[1] .. " flat L: 220x24 bar, fill " .. tostring(fill.w) .. "x" .. tostring(fill.h))
      check(H.find(H.root, "status_caption").font == 13, case[1] .. " flat L: bigger number")
      click(); click()
      check(H.find(H.root, "status_edit").visible == false, case[1] .. " double-click again hides the strip")
      H.find(H.root, "status_flat").on_click()  -- back to vertical for the fill checks below
      H.env.status_bar_apply(case[2], false)
      check(H.state[mv.view].NdguiFlat == "false" and H.find(H.root, "status_caption_plate") ~= nil, case[1] .. " Flat off restores the vertical bar")
      local vbar = H.find(H.root, "status_bar")
      check(H.root.w == 112 and vbar.max_w == 18 and vbar.max_h == 190 and H.root.h == 190 + 2 + 20,
        case[1] .. " upright L: 18x190 bar, root " .. tostring(H.root.w) .. "x" .. tostring(H.root.h))
      H.env.status_bar_apply({ current = 1, maximum = 2, fraction = 0.5 }, false)
      check(H.find(H.root, "status_fill").h == 95, case[1] .. " upright L fill grows upward")
      for _ = 1, 3 do H.find(H.root, "status_size").on_click() end  -- XL, S, M
      check(H.state[mv.view].NdguiSize == "M" and H.root.w == 96 and H.root.h == 160, case[1] .. " back to M = the classic 96x160")
      H.env.status_bar_apply(case[2], false)
      H.root.x, H.root.y = home_x, home_y
      -- saved settings only become readable at the native "restore" phase, not at load
      H.state[mv.view].NdguiFlat = "true"
      check(H.state_handlers[mv.view] ~= nil, case[1] .. " listens for the restore phase")
      H.state_handlers[mv.view]("restore")
      check(H.find(H.root, "status_caption").parent == nil and H.find(H.find(H.root, "status_bar"), "status_caption") ~= nil,
        case[1] .. " restore applies the saved Flat setting")
      check((H.placements[#H.placements].restored or 0) >= 1, case[1] .. " restore still restores the position")
      H.state[mv.view].NdguiSize = "XL"
      H.state_handlers[mv.view]("restore")
      check(H.root.w == 300 and H.find(H.root, "status_bar").max_h == 30, case[1] .. " restore applies the saved size (" .. tostring(H.root.w) .. ")")
      H.state[mv.view].NdguiFlat = "false"
      H.state[mv.view].NdguiSize = "M"
      H.state_handlers[mv.view]("restore")
    end
    local fill = H.find(H.root, "status_fill")
    local vertical = case[1] == "health" or case[1] == "nano"
    local length = vertical and fill.h or fill.w
    local full = vertical and 140 or H.root.w
    if case[2].fraction > 0 then
      check(fill.visible ~= false and length == math.floor(full * case[2].fraction + 0.5),
        case[1] .. " fill " .. tostring(length) .. " of " .. tostring(full))
    else
      check(fill.visible == false, case[1] .. " empty fill hidden")
    end
    check(fill.image and fill.image:match("^library://notum%.ndgui%-lib/bars/"), case[1] .. " uses ndGUI art")
    local r = H.root
    if case[1] == "health" or case[1] == "nano" then
      check(r.x >= 0 and r.x + r.w <= W and r.y + r.h <= Hh - 30, case[1] .. " above the strip at " .. r.x .. "," .. r.y)
    else
      check(r.y >= Hh - 30 and r.y + r.h <= Hh and r.x >= 440 and r.x + r.w <= W - 470,
        case[1] .. " docked in the strip between the icon clusters at " .. r.x .. "," .. r.y .. " w=" .. r.w)
    end
    placed[case[1]] = H.root
    if case[1] == "experience" then
      H.env.status_bar_apply(case[2], true)
      check(cap.text == "SK  1,396 / 4,500", "shadowknowledge relabels XP as SK")
    end
  end
end
if placed.health and placed.nano then
  check(placed.health.x + placed.health.w < W / 2 and placed.nano.x > W / 2, "HP left of centre, NP right of centre")
end
if placed.experience and placed.alien then
  check(placed.experience.x + placed.experience.w <= placed.alien.x, "XP and AXP do not overlap")
end

-- Compass: outlined band. Skin present -> atlas sprites. No skin -> the same pixels as band.png.
-- The plate stays hidden; the black outline in the art is the border (Original.png).
local C = load_pkg("ndgui-compass")
if C then
  check(role(C, "prk.compass"), "compass declares prk.compass")
  C.env.compass_place(W)
  check(math.abs((C.root.x + C.root.w / 2) - W / 2) <= 1 and C.root.y == 4, "compass centred on the top edge")
  local function aim(heading, with_waypoint)
    C.env.compass_apply({ has_heading = true, heading = heading, has_waypoint = with_waypoint, has_position = true,
      waypoint_playfield = 1, playfield = 1, x = 0, z = 0, waypoint_x = 10, waypoint_z = 10 })
  end
  aim(1.0, true)
  check((C.calls["compass.sprite"] or 0) > 0, "installed skin draws the outlined atlas band")
  check(C.root.w == 320, "compass is 320 wide")
  check(C.find(C.root, "ndgui_compass_frame").visible == false and C.find(C.root, "ndgui_compass_back").visible == false,
    "outlined band hides the plate and frame")
  check(C.find(C.root, "compass_pkg").visible == false, "atlas path does not also show the png strip")
  check(C.find(C.root, "compass_distance").text == "14 m", "compass shows the waypoint distance: " .. tostring(C.find(C.root, "compass_distance").text))
  local src = io.open(addons .. "/ndgui-compass/main.lua", "rb"):read("a")
  check(not src:find('"GFX_GUI_NDGUI_', 1, true) and not src:find('"GFX_NDGUI_', 1, true),
    "compass does not quote a custom atlas id")
  local sprites, tinted_true = 0, 0
  for call in src:gmatch("ui%.compass%.sprite%([^%)]*%)") do
    sprites = sprites + 1
    local tinted = call:match(", ([tf][a-z]+)%)$")
    check(tinted == "true" or tinted == "false", "compass sprite passes a boolean tint: " .. call)
    if tinted == "true" then tinted_true = tinted_true + 1 end
  end
  check(sprites == 7 and tinted_true == 2, "compass tint is false on ndGUI art and true on the two stock bands")
end
-- No skin: swap a 320px frame of band.png. graphic_width 0 selects that path.
local C2 = load_pkg("ndgui-compass")
if C2 then
  C2.env.ui.compass.graphic_width = function() return 0 end
  C2.env.compass_place(W)
  local function aim(heading, with_waypoint)
    C2.env.compass_apply({ has_heading = true, heading = heading, has_waypoint = with_waypoint, has_position = true,
      waypoint_playfield = 1, playfield = 1, x = 0, z = 0, waypoint_x = 10, waypoint_z = 10 })
  end
  aim(1.0, true)
  check((C2.calls["compass.sprite"] or 0) == 0, "marketplace compass does not use atlas sprites")
  local clip = C2.find(C2.root, "pkg_clip")
  local band = C2.find(C2.root, "pkg_band")
  check(clip.w == 320 and clip.h == 34, "band window is 320x34")
  aim(math.pi / 2, false)
  check(band.image == "library://notum.ndgui-lib/compass/frame/0920.png" and band.w == 320 and band.h == 34 and band.x == 0,
    "north frame is the full strip, unscaled: " .. tostring(band.image))
  aim(0, false)
  check(band.image == "library://notum.ndgui-lib/compass/frame/0110.png" and band.w == 320,
    "east frame is the full strip, unscaled: " .. tostring(band.image))
  aim(1.0, true)
  check(C2.find(C2.root, "compass_distance").text == "14 m", "png compass shows the waypoint distance")
  check(C2.root.w == 320, "png compass is 320 wide")
  check(C2.find(C2.root, "ndgui_compass_back").visible == false and C2.find(C2.root, "ndgui_compass_frame").visible == false
    and C2.find(C2.root, "compass_pkg").visible == true, "png compass shows the outlined strip, not the plate")
  check(C2.find(C2.root, "compass_box") and C2.find(C2.root, "compass_band"),
    "stock compass fallback widgets remain in the tree")
end

-- Target panels: fixed-size unit frames fed by the native slot plus game.character facts.
local rects = {}
for _, hostile in ipairs({ false, true }) do
  local T = load_pkg("ndgui-target-panels")
  if T then
    local tag = hostile and "hostile" or "friendly"
    check(role(T, "prk.target-panels"), "target panels declare prk.target-panels")
    local frame1, frame2 = T.root.kids[1], T.root.kids[2]
    local function v(frame, name) return T.find(frame, name) end
    check(#T.subs == 3, tag .. " subscribes to target, fight and self (" .. #T.subs .. ")")
    -- subs in order: target, fight, self
    T.subs[3]({ reset = true }, { name = "Ninnai", is_self = true, is_npc = false, x = 0, y = 0, z = 0, profession = 10, level = 42,
      health = 900, max_health = 1000, nano = 300, max_nano = 600, side = 2 })
    T.subs[1]({ reset = true }, { name = "Surf Lizard", is_npc = true, level = 12, health = 400, max_health = 1000, x = 30, y = 0, z = 40 })
    T.env.target_panel_place(W, hostile)
    local slot = { name = "Surf Lizard", has_bar = true, length = 0.5, fraction = 0.4, bar_color = 0xd24b4b,
      in_reach = true, header = "Lizard", name_color = 0xffffff }
    T.env.target_panel_apply(slot, { name = "" }, W)
    local w = T.root.w
    check(w == 300, tag .. " frame is a fixed 300 wide at size M (" .. tostring(w) .. ")")
    check(v(frame1, "name").text == "Surf Lizard", tag .. " shows target name")
    check(v(frame2, "frame").visible == false, tag .. " empty lower slot hides")
    local inner = v(frame1, "hp").w
    check(v(frame1, "hp_fill").w == math.floor(inner * 0.4 + 0.5) and v(frame1, "hp_fill").tint == "#d24b4b", tag .. " fill 40% in con colour")
    check(v(frame1, "hp_text").text == "400 / 1,000 (40%)", tag .. " exact HP inside the bar: " .. tostring(v(frame1, "hp_text").text))
    check(v(frame1, "portrait_level").text == "12" and v(frame1, "portrait_icon").visible == false, tag .. " NPC portrait shows level")
    check(v(frame1, "distance").text == "50 m" and v(frame1, "reach").fill == "#6fd46f", tag .. " distance 50 m, reach lit")
    check(v(frame1, "info").text == "NPC" and v(frame1, "np").visible == false, tag .. " NPC info, no nano bar")
    check(v(frame1, "accent").fill == "#d24b4b", tag .. " accent stripe in con colour")
    -- damage: ghost holds the old 40%, then drains; under 25% the fill pulses
    local updates = #T.updates
    T.subs[1]({}, { name = "Surf Lizard", is_npc = true, level = 12, health = 200, max_health = 1000, x = 30, y = 0, z = 40 })
    T.env.target_panel_apply({ name = "Surf Lizard", has_bar = true, fraction = 0.2, bar_color = 0xd24b4b, in_reach = false, name_color = 0xffffff }, { name = "" }, W)
    check(v(frame1, "hp_ghost").visible ~= false and v(frame1, "hp_ghost").w == math.floor(inner * 0.4 + 0.5), tag .. " ghost marks the lost 20%")
    check(#T.updates > updates, tag .. " animation starts")
    local tick = T.updates[#T.updates]
    local t0 = T.now
    tick(t0 + 100); check(v(frame1, "hp_ghost").w == math.floor(inner * 0.4 + 0.5), tag .. " ghost holds briefly")
    tick(t0 + 550)
    local mid = v(frame1, "hp_ghost").w
    check(mid < math.floor(inner * 0.4 + 0.5) and mid > math.floor(inner * 0.2 + 0.5), tag .. " ghost drains (" .. tostring(mid) .. ")")
    tick(t0 + 1200)
    check(v(frame1, "hp_ghost").visible == false, tag .. " ghost gone once drained")
    check(v(frame1, "hp_fill").opacity ~= nil and v(frame1, "reach").fill == "#33424f", tag .. " low HP pulses; reach dims")
    -- a player (you) in the lower slot: profession portrait, level, nano, side
    T.env.target_panel_apply(slot, { name = "Ninnai", has_bar = true, fraction = 0.9, bar_color = 0xe0d040, name_color = 0xffffff }, W)
    check(v(frame2, "portrait_icon").image == "gfx://GFX_GUI_ICON_PROFESSION_LARGE_10" and v(frame2, "level").text == "Lv 42",
      tag .. " player portrait = profession icon, Lv 42")
    check(v(frame2, "np").visible == true and v(frame2, "np_fill").w == math.floor(inner * 0.5 + 0.5), tag .. " nano bar at 50%")
    check(v(frame2, "info").text == "Doctor · Omni" and v(frame2, "distance").text == "", tag .. " info: Doctor · Omni, no distance to self")
    -- contrast: black HP text on a bright (yellow) bar, white on red
    check(v(frame2, "hp_text").color == "#000000" and v(frame2, "hp_shadow").color == "#FFFFFF", tag .. " black HP text on yellow")
    check(v(frame1, "hp_text").color == "#FFFFFF", tag .. " white HP text on red")
    -- a name wider than its box scrolls
    T.env.ui.text_width = function(view) return #(view.text or "") * 9 end
    local long = "Deathless Legionnaire of the Northern Reach"
    T.env.target_panel_apply({ name = long, has_bar = true, fraction = 0.9, bar_color = 0x40d020, name_color = 0xffffff }, { name = "" }, W)
    local shown = v(frame1, "name").text
    check(#shown < #long and long:sub(1, #shown) == shown and #shown * 9 <= v(frame1, "name").w,
      tag .. " long name is cut to its box: " .. shown)
    check(v(frame1, "hp_text").color == "#000000", tag .. " black HP text on green")
    local tk = T.updates[#T.updates]
    tk(T.now + 1600)
    check(v(frame1, "name").text == long:sub(2, #shown + 1), tag .. " name scrolls after a pause: " .. v(frame1, "name").text)
    tk(T.now + 60000); tk(T.now + 61600); tk(T.now + 63300)
    T.env.target_panel_apply({ name = "Surf Lizard", has_bar = true, fraction = 0.9, bar_color = 0x40d020, name_color = 0xffffff }, { name = "" }, W)
    check(v(frame1, "name").text == "Surf Lizard", tag .. " short name shows whole again")
    T.env.ui.text_width = nil
    rects[tag] = { x = T.root.x, w = T.root.w }
    -- saved Size comes back at the restore phase
    local view = T.moves[#T.moves].view
    T.state[view] = T.state[view] or {}
    T.state[view].NdguiSize = "S"
    T.state_handlers[view]("restore")
    check(T.root.w == 250, tag .. " restore applies saved Size S (" .. tostring(T.root.w) .. ")")
    T.state[view].NdguiSize = "M"
    T.state_handlers[view]("restore")
    -- options: double-click -> Size cycles M -> L, Compact hides portrait and info
    local mv = T.moves[#T.moves].options
    mv.enabled(5, 5); mv.finished(true, 5, 5); T.now = T.now + 100; mv.enabled(5, 5); mv.finished(true, 5, 5); T.now = T.now + 1000
    check(T.find(T.root, "target_edit").visible == true, tag .. " double-click opens Lock / Size / Compact")
    T.find(T.root, "target_size").on_click()
    check(T.root.w == 363 and T.find(T.root, "target_size").text == "Size L", tag .. " Size L = 363 wide (" .. tostring(T.root.w) .. ")")
    T.find(T.root, "target_compact").on_click()
    check(v(frame1, "portrait").visible == false and v(frame1, "row_info").visible == false and v(frame1, "level").text == "Lv 12",
      tag .. " compact: name + bar (+ level)")
  end
end
if rects.friendly and rects.hostile then
  local f, h = rects.friendly, rects.hostile
  check(f.x + f.w <= W / 2 - 160 and h.x >= W / 2 + 160, "panels clear the 320px compass")
  check(f.x >= 0 and h.x + h.w <= W, "panels stay on screen")
end

-- Team window: one unit frame per member, click-to-target kept, floating numbers from game.combat.
do
  local H = Mock.new(addons, core, { width = W, height = Hh, loose = true })
  local team_cb, binds = nil, {}
  local game = H.env.game
  game.team = setmetatable({ subscribe = function(cb) team_cb = cb end, prepare_leave = function() return 1 end,
    prepare_invite = function() return 2 end, prepare_kick = function() return 3 end, prepare_leader = function() return 4 end },
    { __index = function() return function() end end })
  game.targeting = { subscribe = function() end, prepare_select = function(ref) return "select:" .. ref end }
  local unsubscribed = 0
  game.character.unsubscribe = function() unsubscribed = unsubscribed + 1 end
  H.env.ui.actions = setmetatable({ bind = function(v, action) binds[v] = action end }, { __index = function() return function() end end })
  local ok, err = pcall(H.load_package, "ndgui-team")
  check(ok, "ndgui-team loads" .. (ok and "" or (": " .. tostring(err))))
  if ok then
    check(role(H, "prk.team"), "team declares prk.team")
    check(type(team_cb) == "function", "team subscribes to the roster")
    local function member(ref, name, prof, hp, max, leader, present, is_self)
      return { own_team = true, leader = leader, character = { reference = ref, id = #ref, name = name, is_self = is_self,
        present = present, is_npc = false, profession = prof, level = 50, health = hp, max_health = max, nano = 100, max_nano = 200, side = 1 } }
    end
    team_cb({ data = { in_team = true, can_invite = true, side = 1, context = 1, members = {
      member("me", "Ninnai", 10, 900, 1000, true, true, true), member("r2", "Bob", 1, 250, 1000, false, true),
      member("r33", "Gone", 4, 0, 800, false, false) } } })
    local host = H.find(H.root, "team_rows")
    local rows = host.kids
    local function u(i, name) return H.find(rows[i], name) end
    check(rows[1].visible == true and rows[3].visible == true and rows[4].visible == false, "three members shown, empty rows hidden")
    check(u(1, "name").text == "Ninnai" and u(1, "name").color == "#11EEAA" and u(1, "accent").fill == "#11EEAA", "leader: green name and stripe")
    check(u(2, "hp_text").text == "250 / 1,000 (25%)" and u(2, "portrait_icon").image == "gfx://GFX_GUI_ICON_PROFESSION_LARGE_1",
      "member: exact HP and profession portrait")
    check(u(2, "info").text == "Soldier · Clan" and u(2, "np").visible == true, "member: info row and nano bar")
    check(u(3, "name").color == "#888888" and u(3, "body").opacity == 0.55, "absent member greyed")
    check(binds[rows[2]] == "select:r2" and binds[u(2, "hp_text")] == "select:r2", "left-click on any part targets the member")
    -- distance: the member's own Character subscription plus self
    local subs = #H.subs
    check(subs >= 3, "member positions + self subscribed (" .. subs .. ")")
    -- subscribed in order: self (at load), then Bob and Gone (roster)
    H.subs[1]({}, { name = "Ninnai", is_self = true, x = 0, y = 0, z = 0 })
    H.subs[2]({}, { name = "Bob", x = 3, y = 0, z = 4 })
    check(u(2, "distance").text == "5.0 m", "member distance " .. tostring(u(2, "distance").text))
    -- combat numbers float over the member that took them
    H.combat({ { kind = "damage", amount = 120, target = 0, target_name = "Bob", source = 0, source_name = "Mob", critical = false },
      { kind = "healing", amount = 40, target = 0, target_name = "Ninnai", target_is_self = true } })
    check(u(2, "float_1").visible == true and u(2, "float_1_text").text == "-120", "damage floats over Bob")
    check(u(1, "float_1_text").text == "+40", "healing floats over you")
    -- Compact: name, level and health bar only
    local tall = u(2, "accent").h
    H.find(H.root, "compact_toggle").on_click()
    check(H.find(H.root, "compact_toggle").selected == true and u(2, "portrait").visible == false and u(2, "row_info").visible == false
      and u(2, "np").visible == false and u(2, "hp_text").text == "250 / 1,000 (25%)" and u(2, "level").text == "Lv 50", "Compact: name, level, HP bar")
    check(u(2, "accent").h < tall, "Compact rows are shorter (" .. tostring(u(2, "accent").h) .. " < " .. tostring(tall) .. ")")
    H.find(H.root, "compact_toggle").on_click()
    check(u(2, "portrait").visible == true and u(2, "row_info").visible == true, "Compact off: full frames again")
    -- a member leaves: their subscription is dropped
    team_cb({ data = { in_team = true, can_invite = true, side = 1, context = 2, members = {
      member("me", "Ninnai", 10, 900, 1000, true, true, true) } } })
    check(rows[2].visible == false and unsubscribed >= 1, "leaving member hidden and unwatched")
    -- docked in the right-side column: fits 190 px, buttons narrowed, height follows the content
    check(H.dock_callbacks and H.dock_callbacks[1], "team registers with the docking column")
    if H.dock_callbacks and H.dock_callbacks[1] then
      local ok_dock, err_dock = xpcall(H.dock_callbacks[1], debug.traceback, "dock", 0, 0, 190, 0)
      check(ok_dock, "team docks" .. (ok_dock and "" or (": " .. tostring(err_dock))))
      ok_dock, err_dock = pcall(function() H.find(H.root, "ncu_toggle").on_click() end) -- re-lays out the docked page
      check(ok_dock, "docked team lays out" .. (ok_dock and "" or (": " .. tostring(err_dock))))
      local compact_b, invite_b = H.find(H.root, "compact_toggle"), H.find(H.root, "invite_button")
      check(compact_b.max_w == 56, "docked: Compact narrowed (" .. tostring(compact_b.max_w) .. ")")
      check(invite_b.w and invite_b.w >= 40 and 6 + 56 + 40 + 9 + invite_b.w + (H.find(H.root, "leave_button").w or 0) <= 190,
        "docked: the button row fits 190 px (Recruit " .. tostring(invite_b.w) .. ")")
      H.find(H.root, "ncu_toggle").on_click()
    end
  end
end

-- Unit frame combat matching: names first, ids once they prove to agree; floats rise and fade.
do
  local T = load_pkg("ndgui-target-panels")
  if T then
    T.subs[1]({}, { id = 77, name = "Scalecoil", is_npc = true, level = 2, health = 173, max_health = 190 })
    T.env.target_panel_place(W, true)
    T.env.target_panel_apply({ name = "Scalecoil", has_bar = true, fraction = 0.91, bar_color = 0xd24b4b, in_reach = true, name_color = 0xffffff }, { name = "" }, W)
    local f1 = T.root.kids[1]
    check(#T.combat_subs == 1, "target panels watch game.combat once")
    T.combat({ { kind = "damage", amount = 17, critical = true, target = 77, target_name = "Scalecoil", source_is_self = true, source_name = "Ninnai" } })
    check(T.find(f1, "float_1_text").text == "-17!" and T.find(f1, "float_1_text").font == math.floor(15 * 1.2), "crit floats big: -17!")
    -- same name, different id: ignored now that ids proved to agree
    T.combat({ { kind = "damage", amount = 5, target = 78, target_name = "Scalecoil" } })
    check(T.find(f1, "float_2").visible ~= true, "another mob with the same name does not float here")
    -- an attack is not who they are fighting; that name arrives on target_panel_apply
    T.combat({ { kind = "attack_started", source = 77, source_name = "Scalecoil", target_is_self = true, target_name = "Ninnai" } })
    check(T.find(f1, "tot").visible == false and T.find(f1, "tot_name").visible == false, "an attack does not invent who they are fighting")
    local tick = T.updates[#T.updates]
    tick(T.now + 500)
    local b = T.find(f1, "float_1").borders
    check(b and b[2] < 4 + math.floor(18 * 1.2) + 2, "float rises")
    tick(T.now + 1200)
    check(T.find(f1, "float_1").visible == false, "float gone after its life")
  end
end

-- Target's target: the client's 4th argument, drawn on the selection's frame.
do
  local settings = { ["show-targets-target"] = true }
  local T = Mock.new(addons, core, { width = W, height = Hh, settings = settings })
  T.env.ui.settings.declare(io.open(addons .. "/ndgui-target-panels/package.xml"):read("a"))
  local ok, err = pcall(T.load_package, "ndgui-target-panels")
  check(ok, "target panels load with the targeting option" .. (ok and "" or (": " .. tostring(err))))
  if ok then
    local slot = { name = "Surf Lizard", has_bar = true, fraction = 0.4, bar_color = 0xd24b4b, name_color = 0xffffff }
    local you = { name = "Ninnai", has_bar = true, fraction = 0.9, bar_color = 0xe0d040, name_color = 0xffffff }
    local empty = { name = "" }
    local f1, f2 = T.root.kids[1], T.root.kids[2]
    local tot, name_chip = T.find(f1, "tot"), T.find(f1, "tot_name")
    check(tot.visible == false and name_chip.visible == false, "target's target starts hidden")
    T.env.target_panel_apply(slot, empty, W, { name = "Ninnai", character = 1 })
    check(tot.visible == true and tot.text == "» Ninnai" and tot.color == "#c5d7e6" and tot.bound == 1,
      "before self is known, your name is just a name on the info row")
    check(T.find(f2, "tot").visible == false, "the empty slot has no chip")
    T.subs[3]({}, { name = "Ninnai", is_self = true })
    check(tot.text == "» You" and tot.color == "#ffa040" and tot.tooltip == "Ninnai\nClick to select" and tot.bound == 1,
      "your own name reads » You in orange")
    T.env.target_panel_apply(slot, empty, W, { name = "Bob", character = 8 })
    check(tot.visible == true and tot.text == "» Bob" and tot.color == "#c5d7e6", "the info row names Bob")
    check(tot.bound == 8 and tot.action_command == "game.target_panels.select_targets_target"
      and tot.action_ref == 8 and tot.action_button == "left", "left click on the info row selects Bob")
    check(name_chip.bound == 8 and name_chip.action_ref == 8, "the compact name is bound to the same character")
    check(tot.font == math.floor(10.5 * 1.2) and tot.w == #tot.text * 7 and tot.w < 120, "the chip is as wide as the text")
    check(tot.tooltip == "Bob\nClick to select", "tooltip is the full name and click to select")
    T.subs[1]({}, { name = "Surf Lizard", is_npc = true, level = 12, health = 400, max_health = 1000 })
    check(T.find(f1, "info").text == "NPC" and tot.text == "» Bob", "the profession line stays beside the chip")
    T.env.target_panel_apply(empty, you, W, { name = "Bob", character = 8 })
    check(T.find(f1, "tot").visible == false and T.find(f2, "tot").visible == true and T.find(f2, "tot").text == "» Bob",
      "a lone lower slot carries the chip")
    T.env.target_panel_apply(you, slot, W, { name = "Ninnai", character = 1 })
    check(T.find(f1, "tot").visible == false and T.find(f2, "tot").text == "» You" and T.find(f2, "tot").color == "#ffa040",
      "the chip sits on the frame that is not the fight target")
    T.env.target_panel_apply(slot, you, W, { name = "Bob", character = 8 })
    check(T.find(f1, "tot").text == "» Bob" and T.find(f2, "tot").visible == false, "two other names: the upper frame")
    T.env.target_panel_apply(slot, empty, W, { name = "" })
    check(tot.visible == false and name_chip.visible == false, "an empty name hides the chip")
    T.env.target_panel_apply(slot, empty, W)
    check(tot.visible == false, "a missing 4th argument is not a target")
    T.env.target_panel_apply(slot, empty, W, { name = "Bob", character = 8 })
    T.find(T.root, "target_compact").on_click()
    check(T.find(f1, "row_info").visible == false and tot.visible == false and name_chip.visible == true
      and name_chip.text == "» Bob" and name_chip.w == #name_chip.text * 7, "compact puts the name on the name row")
    T.env.ui.in_combat = function() return true end
    T.env.target_panel_apply(slot, empty, W, { name = "Alice", character = 9 })
    check(name_chip.text == "» Alice" and name_chip.bound == 8, "combat updates the name and leaves the bind")
    T.env.ui.in_combat = function() return false end
    T.lockdown(false)
    check(name_chip.bound == 9 and name_chip.action_ref == 9 and tot.bound == 9, "leaving combat binds the name shown during combat")
    settings["show-targets-target"] = false
    T.settings_changed()
    check(tot.visible == false and name_chip.visible == false, "the option off hides the chip")
    settings["show-targets-target"] = true
    T.settings_changed()
    check(name_chip.visible == true and name_chip.text == "» Alice" and tot.visible == false, "the option on shows it on the name row")
  end
end

-- Damage meter: standalone window (Control Center > Actions > Addons) over game.combat.
do
  local H = Mock.new(addons, core, { width = W, height = Hh, loose = true })
  local registered, roster
  H.env.ui.register_view = function(v, id) registered = id end
  H.env.game.team = { subscribe = function(cb) roster = cb end }
  local ok, err = pcall(H.load_package, "ndgui-meter")
  check(ok, "ndgui-meter loads" .. (ok and "" or (": " .. tostring(err))))
  if ok then
    local function f(name) return H.find(H.root, name) end
    check(H.manifest:find('<View id="meter"', 1, true) ~= nil and registered == "meter", "meter is a registered addon window")
    check(#H.combat_subs == 1, "meter watches game.combat")
    local function ev(t, kind, amount, src, tgt, extra)
      local e = { elapsed = t, kind = kind, amount = amount, source = src.id or 0, source_name = src.name or "", target = tgt.id or 0,
        target_name = tgt.name or "", origin = "weapon", ability = 0, damage_type = 0, critical = false }
      for k, val in pairs(src) do if k ~= "id" and k ~= "name" then e["source_" .. k] = val end end
      for k, val in pairs(tgt) do if k ~= "id" and k ~= "name" then e["target_" .. k] = val end end
      for k, val in pairs(extra or {}) do e[k] = val end
      return e
    end
    local me, bob, pet, mob = { id = 1, name = "Ninnai", is_self = true }, { id = 2, name = "Bob", is_player = true },
      { id = 3, name = "Fido", is_my_pet = true }, { id = 9, name = "Snake" }
    H.combat({ ev(0, "damage", 300, me, mob, { critical = true }), ev(1, "damage", 100, bob, mob), ev(2, "damage", 200, pet, mob),
      ev(3, "damage", 50, mob, me), ev(4, "healing", 80, bob, me), ev(5, "miss", 0, me, mob),
      ev(9, "damage", 350, me, mob, { origin = "special", ability = 777 }),
      ev(9, "damage", 1, me, { id = 11, name = "Gnat" }, { origin = "special", ability = 150 }), ev(9, "damage", 1, me, { id = 11, name = "Gnat" }, { damage_type = 90 }) })
    local rows = f("meter_rows").kids
    local function r(i, name) return H.find(rows[i], name) end
    local function click_row(i) H.find(rows[i], "row_hit").on_click() end
    -- default: Me with pets folded into you (800 = 600 + pet 200)
    check(f("meter_filter").text == "Me" and r(1, "row_name").text == "1. You" and rows[2].visible == false, "default: Me, pets count as you")
    check(r(1, "row_value").text == "852  94.7/s  100%", "you: amount, per second, share: " .. tostring(r(1, "row_value").text))
    check(f("meter_summary").text:find("Snake", 1, true) and f("meter_summary").text:find("0:09", 1, true), "fight named after the enemy, 9 s: " .. f("meter_summary").text)
    check(f("meter_stats").text:find("crit 20%", 1, true) and f("meter_stats").text:find("miss 17%", 1, true) and f("meter_stats").text:find("max 350", 1, true),
      "stat strip: crit, miss, max: " .. f("meter_stats").text)
    local graph_cols = f("meter_columns").kids
    check(graph_cols[1].visible == true and graph_cols[10].visible == true and graph_cols[11].visible == false, "graph: one column per second")
    -- click you: abilities incl. the pet's
    click_row(1)
    check(f("meter_detail").visible == true and r(1, "row_name").text == "Special 777" and r(2, "row_name").text == "Weapon" and r(3, "row_name").text == "Fido: Weapon"
      and r(4, "row_name").text:find("Fling Shot", 1, true) and (r(5, "row_name").text == "Weapon · Projectile" or r(4, "row_name").text == "Weapon · Projectile"),
      "drill-down: your abilities and the pet's")
    f("meter_back").on_click()
    check(f("meter_detail").visible == false, "back to the list")
    -- pets split
    f("meter_pets").on_click()
    check(r(1, "row_name").text == "1. You" and r(2, "row_name").text == "2. Fido (pet)" and r(1, "row_fill").tint == "#4fb3e8" and r(2, "row_fill").tint == "#5fb8a8",
      "pets split: you blue, pet teal")
    -- Team (Bob, a Doctor) / Raid / All
    roster({ data = { members = { { own_team = true, character = { name = "Ninnai" } }, { own_team = true, character = { name = "Bob", profession = 10 } },
      { own_team = false, character = { name = "Carl" } } } } })
    H.combat({ ev(9, "damage", 50, { id = 4, name = "Carl", is_player = true }, mob), ev(9, "damage", 20, { id = 5, name = "Dave", is_player = true }, mob) })
    f("meter_filter").on_click()
    check(f("meter_filter").text == "Team" and r(3, "row_name").text == "3. Bob" and r(3, "row_fill").tint == "#58b08c" and rows[4].visible == false, "Team adds Bob in Doctor colours")
    f("meter_filter").on_click(); f("meter_filter").on_click()
    check(f("meter_filter").text == "All" and r(5, "row_name").text == "5. Dave", "All adds strangers")
    -- Targets: Snake took everything; click for who hit it
    f("meter_targets").on_click()
    check(r(1, "row_name").text == "1. Snake" and r(1, "row_value").text:find("^1,020") ~= nil and r(2, "row_name").text == "2. Gnat" and rows[3].visible == false, "targets: Snake took 1,020")
    click_row(1)
    check(r(1, "row_name").text == "1. You" and r(4, "row_name").text == "4. Carl", "who hit Snake")
    f("meter_back").on_click()
    -- Healing / Taken
    f("meter_healing").on_click()
    check(r(1, "row_name").text == "1. Bob", "healing: Bob")
    f("meter_taken").on_click()
    check(r(1, "row_name").text == "1. You" and r(1, "row_value").text:find("^50") ~= nil, "taken: you took 50")
    -- death: the hits before it are replayed
    H.combat({ ev(10, "damage", 70, mob, me, { origin = "special", ability = 777, critical = true }), ev(11, "death", 0, mob, me, { origin = "death" }) })
    f("meter_deaths").on_click()
    check(r(1, "row_name").text == "You  0:11" and r(1, "row_value").text == "by Snake  70", "deaths: you, by Snake: " .. tostring(r(1, "row_value").text))
    click_row(1)
    check(r(1, "row_name").text == "-8.0s  Snake" and r(2, "row_name").text == "-1.0s  Snake" and r(2, "row_value").text == "Special 777  70!", "death recap replays the hits")
    f("meter_back").on_click()
    -- a pause starts fight 2; < goes back to fight 1; Overall keeps both
    f("meter_damage").on_click()
    H.combat({ ev(40, "damage", 40, bob, { id = 10, name = "Rat" }) })
    check(f("meter_summary").text:find("Rat", 1, true) and f("meter_fight").text:find("2/2", 1, true), "new fight after a pause: " .. f("meter_fight").text)
    f("meter_prev").on_click()
    check(f("meter_summary").text:find("Snake", 1, true) and f("meter_fight").text == "Fight 1/2", "< shows the earlier fight")
    f("meter_overall").on_click()
    check(f("meter_fight").text == "All fights" and f("meter_peak").text:find("one bar per fight", 1, true) ~= nil
      and f("meter_columns").kids[2].visible == true and f("meter_columns").kids[3].visible == false, "overall graph: one bar per fight")
    f("meter_reset").on_click()
    check(rows[1].visible == false and f("meter_summary").text == "No combat yet", "reset clears")
    H.combat({ ev(100, "damage", 50, me, mob), ev(101, "damage", 5000, me, { id = 0, name = "" }) })
    check(f("meter_overall").on_click() == nil and f("meter_summary").text:find("^Snake") ~= nil, "unnamed enemies never name the fight: " .. f("meter_summary").text)
  end
end

-- Nameplates: drawn on the native canvas; stock tags kept, framed bar in consider colours, corner ticks.
do
  local H = Mock.new(addons, core, { width = W, height = Hh })
  local draws, size = {}, nil
  H.env.ui.nameplates = {
    measure = function(text, sz, field) if field == "width" then return #text * sz * 0.5 elseif field == "ascent" then return sz * 0.8 else return sz * 0.2 end end,
    layout = function(w, h) size = { w, h } end,
    project = function() return 1 end, font_limit = function() return 200 end,
    place = function() return true end,
    graphic = function() return 0 end, image = function() draws[#draws + 1] = { "image" } end,
    backdrop = function(x, y, w, h, c) draws[#draws + 1] = { "backdrop", x, y, w, h, c } end,
    rectangle = function(x, y, w, h, c) assert(w >= 0 and h >= 0, "negative rectangle"); draws[#draws + 1] = { "rect", x, y, w, h, c } end,
    text = function(t, x, b, sz, c, o) draws[#draws + 1] = { "text", t, x, b, sz, c, o } end,
  }
  local target_cb
  H.env.game = H.env.game or {}
  H.env.game.character = { subscribe = function(subject, _, cb) if subject == "target" then target_cb = cb end; return {} end }
  local ok, err = pcall(H.load_package, "ndgui-nameplates")
  check(ok, "ndgui-nameplates loads" .. (ok and "" or (": " .. tostring(err))))
  if ok then
    check(role(H, "prk.nameplates"), "nameplates declare prk.nameplates")
    local plate = { name = "Bob", organization = "Neutral Zone", health = 0.5, has_bar = true, bar_rgb = 0xff0000,
      has_name_color = false, name_rgba = 0, brackets = "selected", has_character = true, npc = false, green_name = false,
      blue_name = false, pvp_flagged = true, roleplay_tag = false, has_consider = true, consider = 0.5 }
    H.env.nameplate_draw(plate, { world = false, backing = true, distance = 10, cos_half_fov = 0.8, near = 0.1, mirror_y = false })
    local texts, rects, backdrops = {}, {}, 0
    for _, d in ipairs(draws) do
      if d[1] == "text" then texts[#texts + 1] = d elseif d[1] == "rect" then rects[#rects + 1] = d elseif d[1] == "backdrop" then backdrops = backdrops + 1 end
    end
    check(texts[1][2] == "** Bob **" and texts[2][2] == "Neutral Zone", "PvP tag and organization drawn")
    check(backdrops == 1, "one backing panel")
    local amber = 0
    for _, r in ipairs(rects) do if r[6] == 0xE0C040FF then amber = amber + 1 end end
    check(amber == 1, "even-level bar is amber")
    local blue = 0
    for _, r in ipairs(rects) do if r[6] == 0x4FB3E8FF then blue = blue + 1 end end
    check(blue == 8, "selected: four blue corner ticks (" .. blue .. " rects)")
    for _, r in ipairs(rects) do
      if r[2] < 0 or r[3] < 0 or r[2] + r[4] > size[1] + 0.01 or r[3] + r[5] > size[2] + 0.01 then
        check(false, "rectangle inside the measured plate"); break
      end
    end
    check(texts[2][4] > 16 + 5, "organization sits under the bar")
    -- a selected mob that is also attacking: the client only says "attacking"; both sets of ticks drawn
    local function colours(p)
      draws = {}
      H.env.nameplate_draw(p, { world = false, backing = false, distance = 10, cos_half_fov = 0.8, near = 0.1, mirror_y = false })
      local b, r = 0, 0
      for _, d in ipairs(draws) do
        if d[1] == "rect" and d[6] == 0x4FB3E8FF then b = b + 1 elseif d[1] == "rect" and d[6] == 0xE0503CFF then r = r + 1 end
        if d[1] == "rect" and (d[2] < 0 or d[3] < 0 or d[2] + d[4] > size[1] + 0.01 or d[3] + d[5] > size[2] + 0.01) then
          check(false, "ticks stay inside the measured plate")
        end
      end
      return b, r
    end
    local pet = { name = "Discarded Pet", organization = "", health = 0.6, has_bar = true, bar_rgb = 0, has_name_color = false,
      name_rgba = 0, brackets = "attacking", has_character = true, npc = true, green_name = false, blue_name = false,
      pvp_flagged = false, roleplay_tag = false, has_consider = true, consider = 0.3 }
    local b0, r0 = colours(pet)
    check(target_cb ~= nil and b0 == 0 and r0 == 8, "attacking, not selected: red ticks only (" .. b0 .. "/" .. r0 .. ")")
    target_cb(nil, { name = "Discarded Pet", health = 61, max_health = 100 })
    local b1, r1 = colours(pet)
    check(b1 == 8 and r1 == 8, "attacking and selected: blue and red ticks (" .. b1 .. "/" .. r1 .. ")")
    local other = setmetatable({ health = 0.2 }, { __index = pet })
    local b2 = colours(other)
    check(b2 == 0, "a same-named mob at other health is not the selected one")
    local twin = setmetatable({ brackets = "none" }, { __index = pet })
    check(select(1, colours(twin)) == 0, "a same-named mob at the same health that is not attacking is not marked")
    target_cb(nil, nil)
    check(select(1, colours(pet)) == 0, "no target: no blue ticks")
  end
end

-- Hotbar.
local B = load_pkg("ndgui-hotbar")
if B then
  check(role(B, "prk.hotbar"), "hotbar declares prk.hotbar")
  check(B.manifest:find('<InteractionScript src="interaction.lua"', 1, true) ~= nil, "hotbar keeps its interaction script")
  local entries = {}
  for i = 1, 10 do entries[i] = { token = i, icon = 0, content = "", tooltip = "", badge = "", faded = false, graphic = "", caption = "", corner = "", countdown = "" } end
  B.env.hotbar_apply({ activate = 1, previous = 2, next = 3, spinner = 4, vertical = false, active = true, row = 3 }, entries)
  check(B.find(B.root, "shortcut_bar_row").text == "3", "hotbar shows its row number")
  local slot_views = 0
  local function count(v) if v.tag == "ItemSlotView" and v.name == "shortcut_slot" then slot_views = slot_views + 1 end for _, k in ipairs(v.kids) do count(k) end end
  count(B.root)
  check(slot_views == 10, "hotbar has 10 native slots inside ndGUI cells (" .. slot_views .. ")")
  check((B.calls.icon or 0) >= 10 and (B.calls.action or 0) >= 10, "slots receive icon and use action")
  check(B.root.w == 398 and B.root.h == 44, "horizontal hotbar is the 398x44 framed plate (" .. tostring(B.root.w) .. "x" .. tostring(B.root.h) .. ")")
  local teal = 0
  local function tiles(v) if v.tag == "ItemSlotView" and v.name == "shortcut_slot" and v.slot_gfx ~= "" then teal = teal + 1 end for _, k in ipairs(v.kids) do tiles(k) end end
  tiles(B.root)
  check(teal == 0, "hotbar slots disable the native teal tile (slot_gfx=\"\")")
  local labels = {}
  local function keyl(v) if v.name == "shortcut_key" then labels[#labels + 1] = v.text end for _, k in ipairs(v.kids) do keyl(k) end end
  keyl(B.root)
  check(#labels == 0, "no guessed key labels on the hotbar (the client doesn't expose bindings)")
  entries[1].corner = "2m"
  entries[2].corner = "12"
  entries[3].countdown = "4m"
  entries[4].corner = "1:20"
  entries[5].badge = "1m"
  entries[6].badge = "3"
  B.env.hotbar_apply({ activate = 1, previous = 2, next = 3, spinner = 4, vertical = false, active = true, row = 3 }, entries)
  local s = {}
  local function slots_of(v) if v.tag == "ItemSlotView" and v.name == "shortcut_slot" then s[#s + 1] = v end for _, k in ipairs(v.kids) do slots_of(k) end end
  slots_of(B.root)
  check(s[1].corner == "" and s[1].center == "2m", "perk timer in the corner moves to the centre, like item cooldowns")
  check(s[2].corner == "12" and s[2].center == "", "a stack count stays in the corner")
  check(s[3].corner == "" and s[3].center == "4m", "item cooldown in the centre is unchanged")
  check(s[4].corner == "" and s[4].center == "1:20", "m:ss timers move too")
  check(s[5].badge == "" and s[5].center == "1m", "perk timer in the badge moves to the centre")
  check(s[6].badge == "3" and s[6].center == "", "a badge count stays")
  -- Client 0.3.13: HotbarSlot has no badge, and unready is the cooldown shade.
  local bare = {}
  for i = 1, 10 do bare[i] = { token = i, icon = 0, content = "", tooltip = "", faded = false, graphic = "", caption = "" } end
  bare[1].unready = 0.4
  bare[2].corner = "2m"
  bare[3].countdown = "4m"
  local ok_bare, err_bare = pcall(B.env.hotbar_apply, { activate = 1, previous = 2, next = 3, spinner = 4, vertical = false, active = true, row = 3 }, bare)
  check(ok_bare, "hotbar accepts a 0.3.13 slot with no badge" .. (ok_bare and "" or (": " .. tostring(err_bare))))
  slots_of(B.root)
  check(s[11].unready == 0.4 and s[12].center == "2m" and s[13].center == "4m",
    "unready shade and corner timers still land (" .. tostring(s[11] and s[11].unready) .. ")")
end

-- Control Center on client 0.3.5+: Options come from ui.settings and this package's own <Options>.
do
  local settings = { minibar = false, rollup = false, ["rollup-opacity"] = 0, ["advanced-aggdef"] = false }
  local S = Mock.new(addons, core, { width = W, height = Hh, grant_destinations = true, settings = settings })
  S.env.ui.settings.declare(io.open(addons .. "/ndgui-control-center/package.xml"):read("a"))
  local ok, err = pcall(S.load_package, "ndgui-control-center")
  check(ok, "control center loads with ui.settings" .. (ok and "" or (": " .. tostring(err))))
  if ok then
    local function sf(name) return S.find(S.root, name) end
    local state = { in_play = true, used_ncu = 0, max_ncu = 8, credits = 5, aggdef = 25, fighting = false, has_pets = false, perks_available = false }
    S.env.control_center_configure({ select_self = 1, toggle_attack = 2, friendly_previous = 3, friendly_next = 4, hostile_previous = 5, hostile_next = 6 }, {}, {})
    local ok_apply, err_apply = pcall(S.env.control_center_apply, state, {}, {})
    check(ok_apply, "control_center_apply takes the 0.3.5 state (no Options fields)" .. (ok_apply and "" or (": " .. tostring(err_apply))))
    check(sf("minibar").visible ~= true and sf("rollup_panel").visible ~= true and sf("aggdef_info").visible ~= true,
      "settings off: no minibar, column or Agg/Def i button")
    settings.minibar, settings.rollup, settings["rollup-opacity"], settings["advanced-aggdef"] = true, true, 40, true
    S.settings_changed()
    S.env.control_center_apply(state, {}, {})
    check(sf("minibar").visible == true and sf("rollup_panel").visible == true and sf("aggdef_info").visible == true,
      "Options changes show the minibar, the column and the Agg/Def i button")
    check(sf("rollup_background").opacity == 0.4, "column backdrop follows the opacity slider (" .. tostring(sf("rollup_background").opacity) .. ")")
  end
end

-- Control Center: slim bottom strip, stock contract.
local CC = Mock.new(addons, core, { width = W, height = Hh, grant_destinations = true })
local ok_cc, err_cc = pcall(CC.load_package, "ndgui-control-center")
check(ok_cc, "control center loads" .. (ok_cc and "" or (": " .. tostring(err_cc))))
if ok_cc then
  check(role(CC, "prk.control-center"), "control center declares prk.control-center")
  local actions = { select_self = 1, toggle_attack = 2, friendly_previous = 3, friendly_next = 4, hostile_previous = 5, hostile_next = 6 }
  CC.env.control_center_configure(actions, { { key = "sit", reference = 9 } }, { { key = "example.meter/meter", label = "Meter" } })
  CC.env.control_center_apply({ used_ncu = 0, max_ncu = 8, credits = 27691802, aggdef_advanced = false, aggdef = 25, fighting = false, has_pets = false, perks_available = false }, {})
  -- client may omit aggdef_advanced; visible() requires a real boolean
  local ok_nil_aggdef = pcall(CC.env.control_center_apply, { used_ncu = 0, max_ncu = 8, credits = 0, aggdef = 25, fighting = false, has_pets = false, perks_available = false }, {})
  check(ok_nil_aggdef, "control center tolerates a missing aggdef_advanced")
  -- minibar and docking column follow the Options toggles (Nov 2026 client)
  local function cc_find(name) return CC.find(CC.root, name) end
  check(#CC.rollup_hosts == 1 and CC.rollup_hosts[1].width == 190, "control center offers one 190 px docking column")
  check(cc_find("minibar").visible == false and cc_find("rollup_panel").visible == false, "minibar and column hidden by default")
  CC.env.control_center_apply({ used_ncu = 0, max_ncu = 8, credits = 27691802, aggdef_advanced = false, aggdef = 25, fighting = false,
    has_pets = false, perks_available = false, minibar_shown = true, rollup_shown = true, rollup_background_opacity = 0.5 }, {})
  check(cc_find("minibar").visible == true and cc_find("rollup_panel").visible == true, "Options toggles show the minibar and the column")
  check(cc_find("rollup_background").opacity == 0.5, "column backdrop follows the opacity slider")
  -- client 0.3: Attack Actions is a live list (third argument), rebuilt only when it changes
  local icons_before = CC.calls["menu.action_icon"] or 0
  local state = { used_ncu = 0, max_ncu = 8, credits = 27691802, aggdef_advanced = false, aggdef = 25, fighting = false, has_pets = false, perks_available = false }
  local attacks = { { key = "fling", label = "Fling Shot", reference = 11, icon = 3 }, { key = "burst", label = "Burst", reference = 12, icon = 4 } }
  CC.env.control_center_apply(state, {}, attacks)
  check((CC.calls["menu.action_icon"] or 0) - icons_before == 2, "Attack Actions lists the attacks")
  CC.env.control_center_apply(state, {}, attacks)
  check((CC.calls["menu.action_icon"] or 0) - icons_before == 2, "an unchanged list is not rebuilt")
  check(cc_find("rollup_panel").w == 190 + 12, "column = 190 px of pages + a scroll-bar lane (" .. tostring(cc_find("rollup_panel").w) .. ")")
  -- live titles reach the docked page too (Core writes rollup_title only once)
  local Title = CC.env.ui.require("notum.ndgui-lib/title")
  local page = CC.env.ui.load("library://notum.ndgui-lib/window.xml")
  local compact = CC.env.ui.load("library://notum.ndgui-lib/rollup.xml")
  CC.env.ui.add(page, compact)
  Title.set(page, "NCU (2/10)")
  check(CC.find(page, "window_title").text == "NCU (2/10)" and CC.find(page, "rollup_title").text == "NCU (2/10)",
    "a title change reaches both the floating and the docked title")
  local plain = CC.env.ui.load("library://notum.ndgui-lib/window.xml")
  check(pcall(Title.set, plain, "Skills"), "windows without a docked page still take a title")
  local minibar_buttons = 0
  for _, name in ipairs({ "wear", "actions", "knowledge", "missions", "team", "playfield_map", "friends", "programs", "stats", "ncu" }) do
    if cc_find("minibar_" .. name).bound then minibar_buttons = minibar_buttons + 1 end
  end
  check(minibar_buttons == 10, "all ten minibar buttons open their window (" .. minibar_buttons .. ")")
  CC.env.control_center_refresh()
  check(CC.find(CC.root, "ncu").text == "NCU 0/8", "NCU readout")
  check(CC.find(CC.root, "credits").text == "CRED 27,691,802", "credits grouped")
  check(math.abs(CC.find(CC.root, "aggdef").progress - 0.625) < 1e-9, "AGG/DEF slider at +25")
  local strip = CC.find(CC.root, "ndgui_strip")
  check(strip.w == W and strip.h == 30, "strip spans the viewport, 30px tall")
  check((CC.calls["menu.submenu"] or 0) > 0 and (CC.calls["menu.destination"] or 0) > 0, "menus populated")
  local achievements_row = false
  for _, item in ipairs(CC.menu_destinations or {}) do
    if item.label == "Achievements" and item.window and item.window.key == "prk.achievements" then
      achievements_row = true
    end
  end
  check(achievements_row, "Actions menu lists Achievements")
  local research_row = false
  for _, item in ipairs(CC.menu_destinations or {}) do
    if item.label == "Research" and item.window and item.window.key == "prk.research" then
      research_row = true
    end
  end
  check(research_row, "Character menu lists Research")
  local organization_row = false
  for _, item in ipairs(CC.menu_destinations or {}) do
    if item.label == "Organisation" and item.window and item.window.key == "prk.organization" then
      organization_row = true
    end
  end
  check(organization_row, "Actions menu lists Organisation")
  local vehicles_row = false
  for _, item in ipairs(CC.menu_destinations or {}) do
    if item.label == "Vehicles" and item.window and item.window.key == "prk.vehicles" then
      vehicles_row = true
    end
  end
  check(vehicles_row, "Character menu lists Vehicles")
end

-- Dragged pieces keep their spot: once moved, defaults stop re-placing them.
local M2 = Mock.new(addons, core, { width = W, height = Hh })
M2.load_package("ndgui-compass")
M2.placements[1].moved = true
M2.root.x, M2.root.y = 77, 500
M2.env.compass_place(W)
check(M2.root.x == 77 and M2.root.y == 500, "moved compass is not snapped back")
check(M2.placements[1].field == "NdguiFrame", "providers save poses under NdguiFrame")

-- Every package XML must be strictly well-formed (the client parser rejects stray tokens).
local function strict_xml(path)
  local f = io.open(path, "rb"); if not f then return true end
  local src = f:read("a"); f:close()
  local stack = {}
  for tag in src:gmatch("<([^>]*)>") do
    if not tag:match("^[?!]") then
      local closing, name = tag:match("^(/?)([%w_]+)")
      if not name then return false, "bad tag <" .. tag .. ">" end
      if closing == "/" then
        if stack[#stack] ~= name then return false, "mismatched </" .. name .. ">" end
        stack[#stack] = nil
      else
        local rest = tag:sub(#name + 1)
        local selfclose = rest:match("/%s*$") ~= nil
        rest = rest:gsub("/%s*$", "")
        rest = rest:gsub('%s+[%w_:%-]+="[^"]*"', "")
        if rest:match("%S") then return false, "stray token in <" .. name .. ">: " .. rest end
        if not selfclose then stack[#stack + 1] = name end
      end
    end
  end
  if #stack > 0 then return false, "unclosed <" .. stack[#stack] .. ">" end
  return true
end
local p = io.popen('ls -d "' .. addons .. '"/ndgui*/*.xml')
local xml_ok, xml_count = true, 0
for path in p:lines() do
  xml_count = xml_count + 1
  local ok, why = strict_xml(path)
  if not ok then xml_ok = false; print("  " .. path .. ": " .. why) end
end
p:close()
check(xml_ok and xml_count > 10, "all " .. xml_count .. " package XML files are well-formed")

-- Every library:// image referenced by any package exists on disk.
local missing = {}
local p2 = io.popen('ls -d "' .. addons .. '"/ndgui*/*.xml')
for path in p2:lines() do
  local src = io.open(path, "rb"):read("a")
  for rel in src:gmatch('library://notum%.ndgui%-lib/([^"]+)') do
    if not io.open(addons .. "/ndgui-lib/assets/" .. rel, "rb") then missing[#missing + 1] = rel end
  end
end
p2:close()
check(#missing == 0, "all library images exist" .. (#missing > 0 and (": " .. table.concat(missing, ", ")) or ""))

-- The ndGUI window frame keeps every widget name core.window and ChatFrame look up.
local frame_src = io.open(addons .. "/ndgui-lib/window.xml", "rb"):read("a")
local names_ok = true
for _, n in ipairs({ "window_titlebar", "window_icon", "window_title_tab", "window_title", "window_pin",
  "window_close", "window_content", "window_outer", "window_inner", "window_tabs" }) do
  if not frame_src:find('name="' .. n .. '"', 1, true) then names_ok = false; print("  missing " .. n) end
end
check(names_ok, "window frame template keeps the stock widget names")

-- Library tokens must match the overlay's dovvetech theme.
local theme = dofile(here .. "/theme.lua").get("darktech")
local libsrc = assert(io.open(addons .. "/ndgui-lib/lua/dovvetech.lua")):read("a")
local lib = load(libsrc, "=lib", "t", { math = math })()
local same = true
for k, v in pairs(lib.color) do if theme.color[k] ~= v then same = false; print("  mismatch " .. k) end end
check(same, "library colors match theme.lua darktech")

-- fork_hud.py packages: each loads under the mock host and declares its role.
for _, case in ipairs({
  { "ndgui-ncu", "prk.ncu" }, { "ndgui-target-ncu", "prk.target-ncu" }, { "ndgui-faction", "prk.faction" },
  { "ndgui-intel", "prk.chat" }, { "ndgui-chat-config", "prk.chat-config" }, { "ndgui-raid-bar", "prk.raid-bars" },
  { "ndgui-timer-bars", "prk.timer-bars" }, { "ndgui-team-invite", "prk.team-invite" },
  { "ndgui-sneak-indicator", "prk.sneak-indicator" }, { "ndgui-logout-progress", "prk.logout-progress" },
  { "ndgui-loot-roll", "prk.loot-roll" }, { "ndgui-telegraph", "prk.telegraph" },
}) do
  local H = Mock.new(addons, core, { width = W, height = Hh, loose = true })
  local ok, err = pcall(H.load_package, case[1])
  check(ok, case[1] .. " loads (loose host)" .. (ok and "" or (": " .. tostring(err))))
  if ok then check(role(H, case[2]), case[1] .. " declares " .. case[2]) end
  if ok and case[1] == "ndgui-loot-roll" then
    local applied, apply_err = pcall(H.env.loot_roll_apply, { {
      id = 1, roll = 1, item = 2, name = "Ring", name_color = "", ql = 50, icon = 3,
      glow_color = "", choice = "", waiting = 0, result = "", won = false,
      duration_ms = 30000, ends_ms = 30000,
    } })
    check(applied, "loot_roll_apply draws a Need card" .. (applied and "" or (": " .. tostring(apply_err))))
  end
  if ok and case[1] == "ndgui-telegraph" then
    local applied, apply_err = pcall(H.env.telegraph_apply, {
      arrived = true, text = "Welcome", duration_ms = 4000, now_ms = 0,
      width = 1920, height = 1080, alpha = 255, red = 255, green = 255, blue = 255,
    })
    check(applied, "telegraph_apply shows an announcement" .. (applied and "" or (": " .. tostring(apply_err))))
  end
end
-- Hideable columns: every table window loads with the ndgui-lib table, and toggling works.
for _, case in ipairs({ "ndgui-nano-programs", "ndgui-inventory", "ndgui-friends", "ndgui-trade",
  "ndgui-actions", "ndgui-market", "ndgui-team-search" }) do
  local H = Mock.new(addons, core, { width = W, height = Hh, loose = true })
  local ok, err = pcall(H.load_package, case)
  check(ok, case .. " loads with the ndgui-lib table" .. (ok and "" or (": " .. tostring(err))))
end
do
  local xml = io.open(addons .. "/ndgui-market/content.xml", "rb")
  check(xml ~= nil, "ndgui-market ships content.xml")
  if xml then
    local body = xml:read("a"); xml:close()
    check(not body:find("<TabButton", 1, true), "market tabs are Buttons, not engine TabButtons")
    check(body:find('name="tab_browse"', 1, true) and body:find("btn22_raised_left.png", 1, true),
      "market Buy tab uses ndGUI button chrome")
    check(not body:find("GFX_GUI_TAB_BORDER", 1, true), "market tab frame does not use the stock tab border")
    check(not body:find('layout_borders="Rect(0,0,-6,0)"', 1, true), "market tabs do not overlap")
    check(body:find('layout_borders="Rect(0,0,4,0)"', 1, true), "market tabs keep a gap between buttons")
  end
  local inset = 0
  for _, name in ipairs({
    "browse.xml", "sell.xml", "orders.xml", "workorders.xml", "history.xml",
    "carried.xml", "filters.xml", "content.xml", "order_progress.xml",
  }) do
    local file = io.open(addons .. "/ndgui-market/" .. name, "rb")
    check(file ~= nil, "ndgui-market ships " .. name)
    if file then
      local xml = file:read("a"); file:close()
      if xml:find("GFX_GUI_INSET", 1, true) then inset = inset + 1 end
      check(not xml:find("GFX_GUI_INSET", 1, true), name .. " has no stock inset frame")
      check(not xml:find("<PowerBar", 1, true), name .. " has no stock PowerBar")
      check(not xml:find('button_style="select"', 1, true), name .. " has no stock select button")
      check(not xml:find('color="FFFFFF"', 1, true), name .. " does not use stock white text")
      check(not xml:find('color="B4C4C8"', 1, true), name .. " does not use stock grey text")
    end
  end
  local browse = io.open(addons .. "/ndgui-market/browse.xml", "rb")
  if browse then
    local xml = browse:read("a"); browse:close()
    check(xml:find('fill_color="0xFF3D6F9A"', 1, true), "market panels use the ndGUI frame")
    check(not xml:find("chrome/plate.png", 1, true), "market panels do not stretch the plate bitmap")
    check(xml:find('name="ndgui_input"', 1, true), "market search fields use the ndGUI input plate")
    check(xml:find('name="tree"', 1, true) and xml:find('layout_borders="Rect(4,4,4,4)"', 1, true),
      "market table hosts sit inside the frame")
  end
  local filters = io.open(addons .. "/ndgui-market/filters.xml", "rb")
  if filters then
    local xml = filters:read("a"); filters:close()
    check(xml:find("btn26_raised_left.png", 1, true), "market filter dropdowns use ndGUI button chrome")
  end
  local main = io.open(addons .. "/ndgui-market/main.lua", "rb")
  if main then
    local lua = main:read("a"); main:close()
    check(lua:find("tabs_width, bar_controls, status_lines, line_fill = 504", 1, true),
      "market tab row budgets the padded tab widths")
    check(lua:find("ui.visible(cell.well, not day)", 1, true),
      "market history date rows hide the item well")
  end
  local history = io.open(addons .. "/ndgui-market/history.xml", "rb")
  if history then
    local xml = history:read("a"); history:close()
    check(xml:find('name="history_table"', 1, true) and xml:find('layout_borders="Rect(4,4,4,4)"', 1, true),
      "market history table sits inside the frame")
    check(not xml:find("chrome/plate.png", 1, true), "market history does not stretch the plate bitmap")
  end
end
do
  local xml = io.open(addons .. "/ndgui-perks/content.xml", "rb")
  check(xml ~= nil, "ndgui-perks ships content.xml")
  if xml then
    local body = xml:read("a"); xml:close()
    check(not body:find("<TabButton", 1, true), "perk tabs are Buttons, not engine TabButtons")
    check(body:find('name="perk_tab_profession"', 1, true) and body:find("btn19_raised_left.png", 1, true),
      "perk Profession tab uses ndGUI button chrome")
    check(not body:find('layout_borders="Rect(0,0,-6,0)"', 1, true), "perk tabs do not overlap")
    check(body:find('layout_borders="Rect(0,0,4,0)"', 1, true), "perk tabs keep a gap between buttons")
  end
  local main = io.open(addons .. "/ndgui-perks/main.lua", "rb")
  check(main ~= nil, "ndgui-perks ships main.lua")
  if main then
    local lua = main:read("a"); main:close()
    check(lua:find("ui.add(tab_host, wrap)", 1, true), "perk tabs reparent the button wrap onto the title bar")
    check(lua:find("ui.size(tab, tab_widths[index], 19)", 1, true), "perk tabs use the 19 px ndGUI button height")
  end
  local H = Mock.new(addons, core, { width = W, height = Hh, loose = true })
  local ok, err = pcall(H.load_package, "ndgui-perks")
  check(ok, "ndgui-perks loads" .. (ok and "" or (": " .. tostring(err))))
  if ok then
    check(role(H, "prk.perks"), "ndgui-perks declares prk.perks")
    local profession = H.find(H.root, "perk_tab_profession")
    check(profession ~= nil, "perk tabs sit on the title bar with their chrome")
    local points = { visible = true, hidden = false, available = 1, used = 0 }
    local applied, apply_err = pcall(H.env.perks_apply, {
      control = 1, tab = 1, header = "Perk", remove_tooltip = "", cooldown_tooltip = "",
      can_remove = false, cooldown = 0, cooldown_text = "--:--:--",
    }, {}, {}, points, points)
    check(applied, "perks_apply selects a wrapped tab" .. (applied and "" or (": " .. tostring(apply_err))))
    local group = H.find(H.root, "perk_tab_group")
    check(group and group.selected == true, "the Group tab is selected after perks_apply")
  end
end
do
  local H = Mock.new(addons, core, { width = W, height = Hh, loose = true })
  local ok, err = pcall(H.load_package, "ndgui-knowledge")
  check(ok, "ndgui-knowledge loads" .. (ok and "" or (": " .. tostring(err))))
  if ok then
    check(role(H, "prk.knowledge"), "ndgui-knowledge declares prk.knowledge")
    local applied, apply_err = pcall(H.env.knowledge_apply, {}, 9)
    check(applied, "knowledge_apply runs" .. (applied and "" or (": " .. tostring(apply_err))))
  end
end
do
  local xml = io.open(addons .. "/ndgui-research/content.xml", "rb")
  check(xml ~= nil, "ndgui-research ships content.xml")
  if xml then
    local body = xml:read("a"); xml:close()
    check(not body:find("<TabButton", 1, true), "research tabs are Buttons, not engine TabButtons")
    check(body:find('name="research_tab_allocate"', 1, true) and body:find("btn19_raised_left.png", 1, true),
      "research Allocate tab uses ndGUI button chrome")
    check(body:find('layout_borders="Rect(0,0,4,0)"', 1, true), "research tabs keep a gap between buttons")
    check(not body:find("GFX_GUI_INSET", 1, true), "research content has no stock inset frame")
    check(body:find('fill_color="0xFF3D6F9A"', 1, true), "research panels use the ndGUI frame")
  end
  local level = io.open(addons .. "/ndgui-research/level_row.xml", "rb")
  if level then
    local body = level:read("a"); level:close()
    check(not body:find("<PowerBar", 1, true), "research level rows have no stock PowerBar")
    check(body:find('name="research_level_bar"', 1, true), "research level fill keeps the stock bar name")
  end
  local main = io.open(addons .. "/ndgui-research/main.lua", "rb")
  if main then
    local lua = main:read("a"); main:close()
    check(lua:find("ui.add(tab_host, wrap)", 1, true), "research tabs reparent the button wrap onto the title bar")
    check(lua:find("fill_bar(row.bar, level.progress)", 1, true), "research sizes the ndGUI bar fills")
  end
  local H = Mock.new(addons, core, { width = W, height = Hh, loose = true })
  local ok, err = pcall(H.load_package, "ndgui-research")
  check(ok, "ndgui-research loads" .. (ok and "" or (": " .. tostring(err))))
  if ok then
    check(role(H, "prk.research"), "ndgui-research declares prk.research")
    local allocate = H.find(H.root, "research_tab_allocate")
    check(allocate ~= nil, "research tabs sit on the title bar with their chrome")
  end
end
do
  local xml = io.open(addons .. "/ndgui-organization/content.xml", "rb")
  check(xml ~= nil, "ndgui-organization ships content.xml")
  if xml then
    local body = xml:read("a"); xml:close()
    check(not body:find("GFX_GUI_INSET", 1, true), "organisation content has no stock inset frame")
    check(not body:find("<PowerBar", 1, true), "organisation content has no stock PowerBar")
    check(body:find('name="tax_bar"', 1, true) and body:find('name="rent_bar"', 1, true),
      "organisation tax and rent fills keep the stock bar names")
    check(body:find("btn22_raised_left.png", 1, true), "organisation buttons use ndGUI chrome")
    check(body:find('fill_color="0xFF3D6F9A"', 1, true), "organisation panels use the ndGUI frame")
  end
  local main = io.open(addons .. "/ndgui-organization/main.lua", "rb")
  if main then
    local lua = main:read("a"); main:close()
    check(lua:find("fill_bar(tax_bar, state.tax_progress)", 1, true), "organisation sizes the tax bar fill")
    check(lua:find('organization_apply', 1, true) or lua:find("function organization_apply", 1, true),
      "organisation keeps organization_apply")
  end
  local H = Mock.new(addons, core, { width = W, height = Hh, loose = true })
  local ok, err = pcall(H.load_package, "ndgui-organization")
  check(ok, "ndgui-organization loads" .. (ok and "" or (": " .. tostring(err))))
  if ok then
    check(role(H, "prk.organization"), "ndgui-organization declares prk.organization")
    local applied, apply_err = pcall(H.env.organization_apply, {
      notice = "", reference = 1,
      name = "Test Org", message = "", information = "", credits = "0", tax = "0",
      tax_due = "", rent = "", rent_due = "", tower = "", quality = "",
      vote_question = "", vote_status = "", debt = "0", online = "1 / 1",
      tax_progress = 0, rent_progress = 0, owes = false, side = "clan",
      can_create = false, can_edit = false, leads = false, can_invite = false,
      manages_alts = false, can_start_vote = false, can_stop_vote = false, can_vote = false,
    }, {})
    check(applied, "organization_apply draws a roster window" .. (applied and "" or (": " .. tostring(apply_err))))
    local rostered, roster_err = pcall(H.env.organization_roster, {})
    check(rostered, "organization_roster runs" .. (rostered and "" or (": " .. tostring(roster_err))))
  end
end
do
  local xml = io.open(addons .. "/ndgui-vehicles/content.xml", "rb")
  check(xml ~= nil, "ndgui-vehicles ships content.xml")
  if xml then
    local body = xml:read("a"); xml:close()
    check(not body:find("GFX_GUI_INSET", 1, true), "vehicles content has no stock inset frame")
    check(body:find('name="close"', 1, true) and body:find("btn22_raised_left.png", 1, true),
      "vehicles Close keeps its name and uses ndGUI chrome")
    check(body:find('fill_color="0xFF3D6F9A"', 1, true), "vehicles panels use the ndGUI frame")
  end
  local row = io.open(addons .. "/ndgui-vehicles/row.xml", "rb")
  if row then
    local body = row:read("a"); row:close()
    check(body:find('name="vehicle"', 1, true) and body:find("ndgui_btnwrap", 1, true),
      "vehicle rows are wrapped ndGUI buttons")
  end
  local main = io.open(addons .. "/ndgui-vehicles/main.lua", "rb")
  if main then
    local lua = main:read("a"); main:close()
    check(lua:find('ui.find(root, "vehicle")', 1, true), "vehicles rows bind the inner button")
  end
  local H = Mock.new(addons, core, { width = W, height = Hh, loose = true })
  local ok, err = pcall(H.load_package, "ndgui-vehicles")
  check(ok, "ndgui-vehicles loads" .. (ok and "" or (": " .. tostring(err))))
  if ok then
    check(role(H, "prk.vehicles"), "ndgui-vehicles declares prk.vehicles")
    local applied, apply_err = pcall(H.env.vehicles_apply, {
      riding = false, notice = "", can_order = true, ride = 0,
    }, { { reference = 1, name = "Yalm", description = "A Yalm.", allowed = true } })
    check(applied, "vehicles_apply lists a vehicle" .. (applied and "" or (": " .. tostring(apply_err))))
  end
end
do
  local manifest = io.open(addons .. "/ndgui-nano-programs/package.xml")
  if manifest then
    manifest:close()
    local H = Mock.new(addons, core, { width = W, height = Hh, loose = true })
    local ok, err = pcall(H.load_package, "ndgui-nano-programs")
    if ok then
      check(type(H.env.nano_programs_tab) == "function" and type(H.env.nano_programs_show_tab) == "function",
        "nano programs exports the 0.3.13 tab callbacks")
      local ok_tab, err_tab = pcall(H.env.nano_programs_tab, 0, 11)
      check(ok_tab, "nano_programs_tab binds a tab drop" .. (ok_tab and "" or (": " .. tostring(err_tab))))
      local ok_show, err_show = pcall(H.env.nano_programs_show_tab, 1)
      check(ok_show, "nano_programs_show_tab opens a school" .. (ok_show and "" or (": " .. tostring(err_show))))
      local ok_apply, err_apply = pcall(H.env.nano_programs_apply, {}, 21, 22)
      check(ok_apply, "nano_programs_apply takes the space and slot drops" .. (ok_apply and "" or (": " .. tostring(err_apply))))
    end
  end
end
do
  local H = Mock.new(addons, core, { width = W, height = Hh, loose = true })
  local ok, err = pcall(H.load_package, "ndgui-ncu")
  if ok then
    local env = H.env
    -- text prefs and native arrays live apart; reading a key saved as text through the array reader fails
    -- (stands in for the client refusing an old ndGUI ",id," value), which the lib table must survive
    local prefs, arrays = {}, {}
    env.ui.preference = { read = function(k) return prefs[k] or "" end, write = function(k, v) prefs[k] = v; arrays[k] = nil end,
      read_array_encoded = function(k)
        if arrays[k] then return arrays[k] end
        if prefs[k] and prefs[k] ~= "" then error("not an array preference: " .. k) end
        return ""
      end,
      write_array_encoded = function(k, v) arrays[k] = v; prefs[k] = nil end }
    local Table
    ok, err = pcall(function() Table = env.ui.require("notum.ndgui-lib/table") end)
    check(ok and Table and Table.create, "notum.ndgui-lib/table resolves" .. (ok and "" or (": " .. tostring(err))))
    if ok then
      local host = env.ui.load("library://notum.ndgui-lib/rollup.xml")
      local cols = { { id = "name", title = "Name", width = 100, value = function(e) return e end, text = function(e) return e end },
        { id = "cost", title = "Cost", width = 50, value = function(e) return e end, text = function(e) return "c" .. e end } }
      local t
      ok, err = pcall(function() t = Table.create({ host = host, columns = cols, binding = function(e) return 1 end, preference = "t" }) end)
      check(ok, "lib table creates" .. (ok and "" or (": " .. tostring(err))))
      if ok then
        check(t.options.column_menu == true and t.menu_items[2] ~= nil, "every table gets Core's column menu")
        t:show({ "a", "b" })
        t:toggle_column(2)
        check(arrays["t.col_hidden"] == "4:cost" and t.headers[2].root.visible == false and t.rows[1].cells[2].root.visible == false,
          "hiding a column hides header + cells and saves it (" .. tostring(arrays["t.col_hidden"]) .. ")")
        t:toggle_column(1)
        check(t:shown(1), "the last visible column cannot be hidden")
        t:toggle_column(2)
        check(arrays["t.col_hidden"] == "" and t.rows[2].cells[2].root.visible == true, "showing it again restores it")
        arrays["t.col_hidden"] = "4:cost"
        local t2 = Table.create({ host = host, columns = cols, binding = function(e) return 1 end, preference = "t" })
        check(not t2:shown(2), "hidden columns are remembered")
        -- a value saved by older ndGUI (",cost," text) still hides the column and is rewritten as an array
        arrays["t.col_hidden"] = nil
        prefs["t.col_hidden"] = ",cost,"
        local old = Table.create({ host = host, columns = cols, binding = function(e) return 1 end, preference = "t" })
        check(not old:shown(2) and arrays["t.col_hidden"] == "4:cost", "old ndGUI hidden columns migrate (" .. tostring(arrays["t.col_hidden"]) .. ")")
        arrays["t.col_hidden"] = ""
        -- Core moves columns (Move Left / Right, or drag a header); the order is saved in col_id
        local t3 = Table.create({ host = host, columns = cols, binding = function(e) return 1 end, preference = "t" })
        t3:show({ "a", "b" })
        check(t3:move_column(2, -1) == true and t3.column_order[1] == 2, "Move Left puts Cost first")
        local t4 = Table.create({ host = host, columns = cols, binding = function(e) return 1 end, preference = "t" })
        check(t4.column_order[1] == 2 and t4.column_order[2] == 1, "column order is remembered")
        -- an order saved by ndGUI 0.2.x (",cost,name," text) carries over once
        arrays["t.col_id"], arrays["t.col_width"] = nil, nil
        prefs["t.col_order"] = ",cost,name,"
        local t5 = Table.create({ host = host, columns = cols, binding = function(e) return 1 end, preference = "t" })
        check(t5.column_order[1] == 2 and t5.column_order[2] == 1 and (prefs["t.col_order"] or "") == "",
          "old ndGUI column order migrates (" .. tostring(t5.column_order[1]) .. "," .. tostring(t5.column_order[2]) .. ")")
        -- Slot and Profession: off until this window's saved columns name them, then the toggle sticks
        local quiet_cols = {
          { id = "name", title = "Name", width = 100, text = function(e) return e end, value = function(e) return e end },
          { id = "slot", title = "Slot", width = 40, starts_hidden = true, text = function(e) return e end,
            value = function(e) return e end },
        }
        local q = Table.create({ host = host, columns = quiet_cols, binding = function(e) return 1 end, preference = "q" })
        check(q:shown(1) and not q:shown(2), "a starts_hidden column is off on a new window")
        check(arrays["q.col_hidden"] == "4:slot" and arrays["q.col_id"] == "4:slot",
          "the first open records the hide and the id (" .. tostring(arrays["q.col_hidden"]) .. ", " .. tostring(arrays["q.col_id"]) .. ")")
        q:toggle_column(2)
        check(q:shown(2) and (arrays["q.col_hidden"] or "") == "", "showing the column clears the hide")
        local q2 = Table.create({ host = host, columns = quiet_cols, binding = function(e) return 1 end, preference = "q" })
        check(q2:shown(2), "a window that showed the column keeps it")
        arrays["q.col_id"] = "4:name4:slot"
        arrays["q.col_width"] = "3:1002:40"
        arrays["q.col_hidden"] = ""
        local q3 = Table.create({ host = host, columns = quiet_cols, binding = function(e) return 1 end, preference = "q" })
        check(q3:shown(2) and arrays["q.col_hidden"] == "", "a saved column stays shown")
        arrays["q.col_id"] = "4:name"
        arrays["q.col_width"] = "3:100"
        arrays["q.col_hidden"] = ""
        local q4 = Table.create({ host = host, columns = quiet_cols, binding = function(e) return 1 end, preference = "q" })
        check(not q4:shown(2) and arrays["q.col_hidden"] == "4:slot" and arrays["q.col_id"] == "4:name4:slot",
          "an older layout hides the new column once (" .. tostring(arrays["q.col_id"]) .. ")")
        arrays["q.col_id"] = "4:name4:slot"
        arrays["q.col_width"] = "3:1002:48"
        arrays["q.col_hidden"] = "4:slot"
        local wide_cols = {
          { id = "name", title = "Name", width = 100, text = function(e) return e end, value = function(e) return e end },
          { id = "slot", title = "Slot", width = 140, minimum = 72, starts_hidden = true, text = function(e) return e end,
            value = function(e) return e end },
        }
        local q5 = Table.create({ host = host, columns = wide_cols, binding = function(e) return 1 end, preference = "q" })
        check(q5.widths[2] == 140 and arrays["q.col_width"] == "3:1003:140",
          "a saved Slot width of 48 widens for the slot name (" .. tostring(q5.widths[2]) .. ", " .. tostring(arrays["q.col_width"]) .. ")")
      end
    end
  end
end

-- Local Map: hand-made provider runs the native callbacks end to end in the loose host.
do
  local drawn = {}
  local map_surface = { attach = function() end, pan = function() end, zoom = function() end,
    read = function(f) return ({ width = 400, height = 400, screen_width = 2000, screen_height = 1334 })[f] or 0 end,
    markers_begin = function() for i = #drawn, 1, -1 do drawn[i] = nil end end, markers_end = function() end,
    sprite = function(g) drawn[#drawn + 1] = g end, fan = function() drawn[#drawn + 1] = "fan" end }
  local H = Mock.new(addons, core, { width = W, height = Hh, loose = true, map_surface = map_surface })
  local ok, err = pcall(H.load_package, "ndgui-playfield-map")
  check(ok, "ndgui-playfield-map loads (loose host)" .. (ok and "" or (": " .. tostring(err))))
  if ok then
    check(role(H, "prk.playfield-map"), "local map declares prk.playfield-map")
    local env = H.env
    local calls = { pcall(env.playfield_map_configure, true, "Areas", "b", "w") }
    check(calls[1], "playfield_map_configure runs" .. (calls[1] and "" or (": " .. tostring(calls[2]))))
    calls = { pcall(env.playfield_map_visibility, true) }
    check(calls[1], "playfield_map_visibility runs" .. (calls[1] and "" or (": " .. tostring(calls[2]))))
    local facts = { changed = true, accessible = true, land_control = false, has_areas = false, has_character = true, x = 100, y = 120, width = 800, height = 800 }
    calls = { pcall(env.playfield_map_update, facts) }
    check(calls[1], "playfield_map_update runs" .. (calls[1] and "" or (": " .. tostring(calls[2]))))
    -- zoning: the new map arrives before your position, then the position follows
    local zoned = { pcall(env.playfield_map_update, { changed = true, accessible = true, land_control = false, has_areas = false,
      has_character = false, x = 0, y = 0, width = 600, height = 600 }) }
    local placed = zoned[1] and { pcall(env.playfield_map_update, { changed = false, accessible = true, land_control = false, has_areas = false,
      has_character = true, x = 300, y = 200, width = 600, height = 600 }) } or zoned
    check(zoned[1] and placed[1], "zoning: map first, position later runs" .. (placed[1] and "" or (": " .. tostring(placed[2]))))
    calls = { pcall(env.playfield_map_markers, {
      { kind = "player", x = 100, y = 120, facing = 1, radius = 0, half_angle = 0 },
      { kind = "monster", x = 130, y = 140, facing = 0, radius = 0, half_angle = 0 },
      { kind = "wedge", x = 130, y = 140, facing = 0, radius = 20, half_angle = .5 },
      { kind = "shop", x = 90, y = 90, facing = 0, radius = 0, half_angle = 0 } }) }
    check(calls[1], "playfield_map_markers runs" .. (calls[1] and "" or (": " .. tostring(calls[2]))))
    check(drawn[#drawn] == "GFX_GUI_NDGUI_MAP_PLAYER", "player arrow draws last (on top)")
    local has = {}
    for _, g in ipairs(drawn) do has[g] = true end
    check(has["GFX_GUI_NDGUI_MAP_MONSTER"] and has["GFX_GUI_NDGUI_MAP_SHOP"] and has.fan, "monster, shop and vision cone draw")
    check(env.MapOverlay.counts.monster == 1 and env.MapOverlay.counts.shop == 1, "legend counts markers")
    env.MapOverlay.shown.monster = false
    env.MapOverlay.compose()
    has = {}
    for _, g in ipairs(drawn) do has[g] = true end
    check(not has["GFX_GUI_NDGUI_MAP_MONSTER"] and has["GFX_GUI_NDGUI_MAP_SHOP"], "monster filter hides monsters only")
    calls = { pcall(env.playfield_map_wheel, 1, 500, 500) }
    check(calls[1], "playfield_map_wheel runs" .. (calls[1] and "" or (": " .. tostring(calls[2]))))
    calls = { pcall(env.playfield_map_context, 500, 500) }
    check(calls[1], "playfield_map_context runs" .. (calls[1] and "" or (": " .. tostring(calls[2]))))
    -- calibration: walk 50 m on X and Z; map content x = 2*X + 10, y = -2*Z + 900
    local before = H.calls["menu.action"] or 0
    local function step(X, Z)
      for _, cb in ipairs(H.subs) do cb({}, { x = X, z = Z, playfield = 655 }, {}, {}) end
      env.playfield_map_update({ changed = false, accessible = true, land_control = false, has_areas = false,
        has_character = true, x = 2 * X + 10, y = -2 * Z + 900, width = 800, height = 800 })
    end
    calls = { pcall(function() step(100, 300); step(150, 250) end) }
    check(calls[1], "calibration walk runs" .. (calls[1] and "" or (": " .. tostring(calls[2]))))
    calls = { pcall(env.playfield_map_context, 500, 500) }
    check(calls[1] and (H.calls["menu.action"] or 0) == before, "context menu offers no (parked) waypoint actions")
    env.MapOverlay.shown.monster = true
    for k in pairs(env.MapSpriteRejected) do env.MapSpriteRejected[k] = nil end
    -- sprite records every id it is given, including a missing one. Width 0 must skip that call.
    local real_width = env.ui.compass.graphic_width
    env.ui.compass.graphic_width = function(g)
      if type(g) == "string" and g:find("NDGUI", 1, true) then return 0 end
      return real_width(g)
    end
    env.MapOverlay.compose()
    has = {}
    for _, g in ipairs(drawn) do has[g] = true end
    check(has.GFX_GUI_MAP_ARROW and has.GFX_GUI_MAPSQUARE_MONSTER and not has["GFX_GUI_NDGUI_MAP_PLAYER"],
      "missing skin sprites (width 0) fall back to stock markers")
    env.ui.compass.graphic_width = real_width
    local src = io.open(addons .. "/ndgui-playfield-map/markers.lua", "rb"):read("a")
    check(not src:find('"GFX_GUI_NDGUI_', 1, true) and not src:find('"GFX_NDGUI_', 1, true),
      "playfield markers do not quote a custom atlas id")
    check(src:find('"GFX_GUI_"', 1, true) and src:find('"NDGUI_MAP_"', 1, true),
      "playfield markers assemble the skin map ids")
    check(src:find("graphic_width", 1, true), "playfield markers probe graphic width")
    check(src:find("GFX_GUI_MAP_ARROW", 1, true) and src:find("GFX_GUI_MAPSQUARE_MONSTER", 1, true),
      "playfield markers fall back to stock sprites")
  end
end

-- Planet Map: hand-made provider, DarkTech beacons, route, mission distance after walking.
do
  local drawn = {}
  local map_surface = { attach = function() end, pan = function() end, zoom = function() end,
    read = function(f) return ({ width = 400, height = 400, screen_width = 2000, screen_height = 1334 })[f] or 0 end,
    markers_begin = function() for i = #drawn, 1, -1 do drawn[i] = nil end end, markers_end = function() end,
    sprite = function(g) drawn[#drawn + 1] = g end, fan = function() drawn[#drawn + 1] = "fan" end }
  local H = Mock.new(addons, core, { width = W, height = Hh, loose = true, map_surface = map_surface })
  local ok, err = pcall(H.load_package, "ndgui-planet-map")
  check(ok, "ndgui-planet-map loads (loose host)" .. (ok and "" or (": " .. tostring(err))))
  if ok then
    check(role(H, "prk.planet-map"), "planet map declares prk.planet-map")
    local env = H.env
    local P = { character = 1, character_x = 100, character_y = 100, quest = 1, quest_x = 300, quest_y = 100, held_quest = 1 }
    env.game.planet_map = { point = function(f) return P[f] or 0 end, record = function() end, choose = function() end }
    local texts = {}
    local old_text = env.ui.text
    env.ui.text = function(v, t) if v and v.name then texts[v.name] = t end return old_text(v, t) end
    local calls = { pcall(env.planet_map_choices, { { index = 1, name = "Rubi-Ka", chosen = true }, { index = 2, name = "Shadowlands", chosen = false } }) }
    check(calls[1], "planet_map_choices runs" .. (calls[1] and "" or (": " .. tostring(calls[2]))))
    calls = { pcall(env.planet_map_visibility, true) }
    check(calls[1], "planet_map_visibility runs" .. (calls[1] and "" or (": " .. tostring(calls[2]))))
    calls = { pcall(env.planet_map_update, 1, 3) }
    check(calls[1], "planet_map_update runs" .. (calls[1] and "" or (": " .. tostring(calls[2]))))
    check(drawn[#drawn] == "GFX_GUI_NDGUI_MAP_YOU", "planet 'you' beacon draws on top")
    local has = {}
    for _, g in ipairs(drawn) do has[g] = true end
    check(has["GFX_GUI_NDGUI_MAP_MARKED"] and has["GFX_GUI_NDGUI_MAP_ROUTE"] and has["GFX_GUI_NDGUI_MAP_RING"],
      "mission beacon, route and halo draw")
    check((texts.ndplanet_name or ""):find("Rubi-Ka", 1, true) and (texts.ndplanet_name or ""):find("1/3", 1, true), "status shows map name and zoom (" .. tostring(texts.ndplanet_name) .. ")")
    check((texts.ndplanet_mission or ""):find("E", 1, true), "mission bearing east before calibration (" .. tostring(texts.ndplanet_mission) .. ")")
    -- walk 100 m east: 10 content units -> 0.1 units/m; mission is 200 units away -> 2.0 km
    for _, cb in ipairs(H.subs) do cb({}, { x = 0, z = 0, playfield = 1 }, {}, {}) end
    env.planet_map_update(1, 3)
    P.character_x, P.quest_x = 110, 310
    for _, cb in ipairs(H.subs) do cb({}, { x = 100, z = 0, playfield = 1 }, {}, {}) end
    env.planet_map_update(1, 3)
    check((texts.ndplanet_mission or ""):find("2.0 km", 1, true), "mission distance after walking (" .. tostring(texts.ndplanet_mission) .. ")")
    check(type(env.planet_map_zoom) == "function", "planet map exports planet_map_zoom")
    P.map_left, P.map_top, P.map_width, P.map_height = 100, 50, 1000, 800
    local pans, chosen_record = {}, nil
    map_surface.pan = function(px, py) pans[#pans + 1] = { px, py } end
    env.game.planet_map.record = function(index)
      chosen_record = index
      P.map_left, P.map_top, P.map_width, P.map_height = 200, 100, 2000, 1600
    end
    calls = { pcall(env.planet_map_zoom, 1, 150, 80) }
    check(calls[1], "planet_map_zoom runs" .. (calls[1] and "" or (": " .. tostring(calls[2]))))
    check(chosen_record == 1, "planet_map_zoom steps the atlas record (" .. tostring(chosen_record) .. ")")
    local pan = pans[#pans]
    check(pan and math.abs(pan[1] - 150) < 0.001 and math.abs(pan[2] - 80) < 0.001,
      "planet_map_zoom holds the cursor point (" .. (pan and (pan[1] .. "," .. pan[2]) or "none") .. ")")
    check((texts.ndplanet_zoom or "") == "2/3", "zoom readout follows the gesture (" .. tostring(texts.ndplanet_zoom) .. ")")
    local status = "updating"
    env.game.planet_map.weather_status = function() return status end
    local published = {}
    env.ui.publish = function(name, value) published[name] = value end
    local weather_cb
    for i = #H.menu_items, 1, -1 do
      if H.menu_items[i].label == "Weather" then weather_cb = H.menu_items[i].cb break end
    end
    check(type(weather_cb) == "function", "planet map menu has Weather")
    local legend = H.find(H.root, "planet_weather_legend")
    check(legend and legend.visible == false, "weather legend starts hidden")
    weather_cb()
    check(published.weather == "true", "Weather publishes the overlay on (" .. tostring(published.weather) .. ")")
    check(legend.visible == true, "Weather shows the legend")
    env.planet_map_update(1, 3)
    check(texts.planet_weather_legend == "Reading world weather…", "weather legend reads the world (" .. tostring(texts.planet_weather_legend) .. ")")
    status = "showing"
    env.planet_map_update(1, 3)
    check(texts.planet_weather_legend == "Rain  ·  Storms  ·  Wind →", "showing weather names rain, storms and wind (" .. tostring(texts.planet_weather_legend) .. ")")
    weather_cb()
    check(published.weather == "false" and legend.visible == false, "Weather publishes the overlay off")
    calls = { pcall(env.planet_map_context, 10, 10, 0) }
    check(calls[1], "planet_map_context runs" .. (calls[1] and "" or (": " .. tostring(calls[2]))))
    for k in pairs(env.PlanetSpriteRejected) do env.PlanetSpriteRejected[k] = nil end
    local real_width = env.ui.compass.graphic_width
    env.ui.compass.graphic_width = function(g)
      if type(g) == "string" and g:find("NDGUI", 1, true) then return 0 end
      return real_width(g)
    end
    calls = { pcall(env.planet_map_update, 1, 3) }
    has = {}
    for _, g in ipairs(drawn) do has[g] = true end
    check(calls[1] and has.GFX_GUI_PLANETMAP_PLAYER_MARKER and has.GFX_GUI_PLANETMAP_MISSION_MARKER2 and has.fan
      and not has["GFX_GUI_NDGUI_MAP_YOU"] and not has["GFX_GUI_NDGUI_MAP_MARKED"],
      "missing planet sprites (width 0) fall back to stock beacons and dots")
    env.ui.compass.graphic_width = real_width
    env.ui.text = old_text
    local src = io.open(addons .. "/ndgui-planet-map/main.lua", "rb"):read("a")
    check(not src:find("GFX_GUI_NDGUI_MAP_", 1, true), "planet map does not quote a custom atlas id")
    check(src:find('"NDGUI_MAP_"', 1, true), "planet map assembles the skin map ids")
    check(src:find("graphic_width", 1, true), "planet map probes graphic width")
  end
end

-- Planet Map keeps its saved place. A map left open at logout is shown again at login before
-- planet_map_restore says it isn't the first opening; that must not move it to 95,72.
do
  local map_surface = { attach = function() end, pan = function() end, zoom = function() end,
    read = function(f) return ({ width = 400, height = 400, screen_width = 2000, screen_height = 1334 })[f] or 0 end,
    markers_begin = function() end, markers_end = function() end, sprite = function() end, fan = function() end }
  local function open_map(calls)
    local H = Mock.new(addons, core, { width = W, height = Hh, loose = true, map_surface = map_surface })
    local ok, err = pcall(H.load_package, "ndgui-planet-map")
    check(ok, "ndgui-planet-map loads (loose host)" .. (ok and "" or (": " .. tostring(err))))
    if not ok then return { x = "?", y = "?" } end
    H.env.game.planet_map = { point = function() return 0 end, record = function() end, choose = function() end }
    H.root.x, H.root.y = 300, 400  -- where the saved WindowFrame put it
    for _, call in ipairs(calls) do H.env[call[1]](table.unpack(call, 2)) end
    H.env.planet_map_update(1, 3)
    return H.root
  end
  local root = open_map({ { "planet_map_visibility", true }, { "planet_map_restore", 2, true, false } })
  check(root.x == 300 and root.y == 400, "planet map open at logout keeps its saved place (" .. root.x .. "," .. root.y .. ")")
  root = open_map({ { "planet_map_visibility", true } })
  check(root.x == 300 and root.y == 400, "planet map keeps its saved place if no restore arrives (" .. root.x .. "," .. root.y .. ")")
  root = open_map({ { "planet_map_restore", 2, true, false }, { "planet_map_visibility", true } })
  check(root.x == 300 and root.y == 400, "planet map opened after the restore keeps its saved place (" .. root.x .. "," .. root.y .. ")")
  root = open_map({ { "planet_map_restore", 0, true, true }, { "planet_map_visibility", true } })
  check(root.x == 95 and root.y == 72, "a character's first planet map opens at 95,72 (" .. root.x .. "," .. root.y .. ")")
end

-- Missions: collapsible header, list + detail pane, binding kept on rows and the detail icon.
do
  local H = Mock.new(addons, core, { width = W, height = Hh, loose = true })
  local ok, err = pcall(H.load_package, "ndgui-mission-hub")
  check(ok, "hub loads as Missions" .. (ok and "" or (": " .. tostring(err))))
  if ok then
    check(role(H, "prk.missions"), "hub declares prk.missions")
    local env = H.env
    local a = { token = 11, icon = 5, name = "Kill the Raider", timed = true, minutes = 90, selected = false }
    local b = { token = 12, icon = 6, name = "Find the Data Disk", timed = true, minutes = 120, selected = true }
    ok, err = pcall(env.missions_apply, { a, b })
    check(ok, "missions_apply runs" .. (ok and "" or (": " .. tostring(err))))
    local title = H.find(H.root, "window_title")
    check(title.text == "Missions (2)", "title counts missions: " .. tostring(title.text))
    local fold = H.find(H.root, "window_fold")
    check(fold.visible == true, "fold button shows in the title bar")
    local dt = H.find(H.root, "detail_title")
    check(dt.text == "Find the Data Disk", "detail shows the mission on the map first: " .. tostring(dt.text))
    check(H.find(H.root, "detail_status").text == "On your map", "detail status on map")
    check(H.find(H.root, "detail_time_text").text == "2:00 left", "detail time left")
    -- time drains from where it started
    b.minutes = 60
    env.missions_apply({ a, b })
    local fill = H.find(H.root, "detail_time_fill")
    check(fill.w and fill.w > 0 and fill.w < 120, "time bar drains: " .. tostring(fill.w))
    check(fill.tint == "#4FB3E8", "plenty of time is blue")
    b.minutes = 5
    env.missions_apply({ a, b })
    check(fill.tint == "#E0503C", "last minutes are red")
    -- left-click a row chooses the detail
    local clicked = false
    local function walk(v)
      if clicked then return end
      if v.on_click and v ~= fold then
        v.on_click()
        if dt.text == "Kill the Raider" then clicked = true; return end
      end
      for _, k in ipairs(v.kids or {}) do walk(k) end
    end
    walk(H.root)
    check(clicked, "clicking a row shows that mission")
    check(H.find(H.root, "detail_status").text == "Not on your map", "chosen mission not on map")
    -- fold
    fold.on_click()
    check(H.find(H.root, "missions_body").visible == false and fold.selected == true, "fold folds the window to its title bar")
    check(title.text == "Missions (2) - 1:30", "folded title shows time left: " .. tostring(title.text))
    fold.on_click()
    check(H.find(H.root, "missions_body").visible == true and title.text == "Missions (2)", "fold unfolds the window")
    -- no missions
    env.missions_apply({})
    check(H.find(H.root, "missions_empty").visible == true and title.text == "Missions", "empty state")
  end
end

-- Brief zone guess: last "in <Place>", with the joined spelling when the text has both.
do
  local Hz = Mock.new(addons, core, { width = W, height = Hh, loose = true })
  local ok, Bz = pcall(function() Hz.load_package("ndgui-mission-hub"); return Hz.env.ui.require("notum.ndgui-lib/briefs") end)
  if ok and Bz then
    check(Bz.zone("hurry to the Rome house at RomeBlue in Rome Blue, you will find") == "RomeBlue", "zone prefers the joined spelling")
    check(Bz.zone("the target is in RomeBlue, in a place called the Rome house.") == "RomeBlue", "zone skips 'in a place'")
    check(Bz.zone("Nothing to see here.") == nil, "no zone")
  else
    check(false, "briefs module loads: " .. tostring(Bz))
  end
end

-- Buff Watch: your buffs / debuffs, what you put on the target, the team grid and the alert banner.
do
  local H = Mock.new(addons, core, { width = W, height = Hh, loose = true })
  local registered, effects_subs, char_subs, roster, binds = {}, {}, {}, nil, {}
  local clock = 1000000
  H.env.ui.time = function() return clock end
  H.env.ui.register_view = function(v, id) registered[id] = v end
  H.env.game.effects = { subscribe = function(subject, cb) effects_subs[subject] = cb; return 1 end }
  H.env.game.character = { subscribe = function(subject, stats, cb) char_subs[subject] = cb; return 1 end }
  H.env.game.team = { subscribe = function(cb) roster = cb; return 1 end }
  H.env.game.targeting = { prepare_select = function(ref) return "select:" .. ref end }
  H.env.ui.actions = { bind = function(v, action) binds[#binds + 1] = { v, action } end }
  local ok, err = pcall(H.load_package, "ndgui-watch")
  check(ok, "ndgui-watch loads" .. (ok and "" or (": " .. tostring(err))))
  if ok then
    local function f(name) return H.find(H.root, name) end
    check(registered.buffs ~= nil and registered.team_buffs ~= nil, "Buff Watch and Team Buffs are addon windows")
    check(effects_subs.self and effects_subs.target and effects_subs.team and char_subs.self and char_subs.target and roster,
      "watches self / target / team effects, self and target, the roster")
    local function fx(ref, name, remaining, duration, extra)
      local e = { reference = ref, name = name, icon = ref, remaining = remaining, duration = duration, hostile = false,
        hidden = false, permanent = false, description = "", kind = "Friendly" }
      for k, v in pairs(extra or {}) do e[k] = v end
      return e
    end
    char_subs.self(nil, { id = 42, health = 1000, max_health = 1000, nano = 500, max_nano = 500 })
    effects_subs.self({ reset = true, sampled_at_ms = clock, data = { { subject = "me", known = true, effects = {
      fx(1, "Cyclic Coat of Barbs", 1200, 1200, {
        kind = "Self", ncu_cost = 4, nano_cost = 40, radius = 0, range = 20,
        attack_delay = 2, recharge_delay = 0.5, modifiers = { "Fast Attack +20" },
        description = "Increases the Fast Attack skill.",
      }),
      fx(2, "Minor Wilderness Protection", 40, 2700),
      fx(3, "Hidden Thing", 10, 10, { hidden = true }) } } } })
    local names = {}
    -- visible text views named `name`, skipping hidden subtrees
    local function texts(name)
      local out = {}
      local function walk(v) if v.visible == false then return end
        if v.name == name then out[#out + 1] = v.text end
        for _, k in ipairs(v.kids or {}) do walk(k) end end
      walk(H.root)
      return out
    end
    local function walk() names = texts("buff_name") end
    walk()
    check(names[1] == "Minor Wilderness Protection" and #names == 1,
      "rows: only the buff inside its warning time (hidden ones left out): " .. table.concat(names, ", "))
    -- everything else is a small icon; hover tells name, time left and caster
    local function cells()
      local out = {}
      local function walk_cells(v) if v.visible == false then return end
        if v.name == "icon_cell" then out[#out + 1] = v end
        for _, k in ipairs(v.kids or {}) do walk_cells(k) end end
      walk_cells(H.root)
      return out
    end
    local strip = cells()
    local coat = strip[1] and strip[1].tooltip or ""
    check(#strip == 1 and coat:find("Cyclic Coat of Barbs", 1, true) and coat:find("Self · NCU 4 · Nano 40", 1, true)
      and coat:find("Remaining: 20:00", 1, true) and coat:find("Total: 1200s · Radius: 0 · Range: 20", 1, true)
      and coat:find("Attack: 2s · Recharge: 0.5s", 1, true) and coat:find("Fast Attack +20", 1, true)
      and coat:find("Increases the Fast Attack skill.", 1, true)
      and coat:find("Shift-click: full description", 1, true),
      "the long buff sits in the icon strip, with the NCU tooltip: " .. coat)
    check(strip[1] and strip[1].bound == 1, "shift-click binds the icon to the effect")
    local row_tip, row_bound
    for _, r in ipairs(H.releases) do
      if r.view.name == "buff_row" and r.view.visible ~= false then
        local n = H.find(r.view, "buff_name")
        if n and n.text == "Minor Wilderness Protection" then row_tip, row_bound = r.view.tooltip, r.view.bound end
      end
    end
    check(row_tip and row_tip:find("Remaining: 00:40", 1, true) and row_tip:find("Shift-click: full description", 1, true)
      and row_tip:find("Right-click: always show as a row / hide", 1, true) and row_bound == 2,
      "a buff row has the NCU tooltip and is bound: " .. tostring(row_tip))
    -- right-click an icon: Always show as a row
    local function right_click(view)
      for _, r in ipairs(H.releases) do if r.view == view then H.menu_items = {}; r.cb(); return H.menu_items end end
    end
    local items = right_click(strip[1])
    check(items and items[1] and items[1].label == "Always show as a row" and items[2].label == "Don't warn about this buff"
      and items[3].label == "Hide this buff", "right-click an icon: Always show as a row / Don't warn / Hide this buff")
    items[1].cb()
    walk()
    check(#names == 2 and #cells() == 0, "pinned: the buff becomes a row: " .. table.concat(names, ", "))
    -- right-click its row: unpin; then hide it
    local row_view
    for _, r in ipairs(H.releases) do if r.view.name == "buff_row" and r.view.visible ~= false then
      local n = H.find(r.view, "buff_name"); if n and n.text == "Cyclic Coat of Barbs" then row_view = r.view end end end
    items = right_click(row_view)
    check(items and items[1].checked == true, "the row menu shows Always show as a row ticked")
    items[1].cb()
    walk()
    check(#names == 1 and #cells() == 1, "unpinned: back to the icon strip")
    items = right_click(cells()[1])
    items[3].cb()
    check(#cells() == 0, "Hide this buff takes it off the strip")
    -- a debuff lands: it goes first and raises the banner
    effects_subs.self({ reset = false, sampled_at_ms = clock, data = { { subject = "me", known = true, effects = {
      fx(1, "Cyclic Coat of Barbs", 1200, 1200), fx(2, "Minor Wilderness Protection", 40, 2700),
      fx(9, "Snake Venom", 30, 30, { hostile = true }) } } } })
    walk()
    check(names[1] == "Snake Venom", "debuffs on you come first: " .. tostring(names[1]))
    H.tick()
    check(f("alert").visible == true and f("alert_text").text == "DEBUFF  Snake Venom", "debuff raises the banner: " .. tostring(f("alert_text").text))
    -- timers count down between samples; an expiring long buff alerts after the debuff alert passes
    clock = clock + 30000
    H.tick()
    -- a buff in the strip moves up to an amber row once it reaches the warning time (1 min)
    effects_subs.self({ reset = false, sampled_at_ms = clock, data = { { subject = "me", known = true, effects = {
      fx(2, "Minor Wilderness Protection", 10, 2700), fx(9, "Snake Venom", 30, 30, { hostile = true }),
      fx(4, "Essence of Behemoth", 70, 3600) } } } })
    walk()
    check(#names == 2 and #cells() == 1, "Essence (70 s left) still an icon: " .. table.concat(names, ", "))
    clock = clock + 15000
    H.tick()
    walk()
    check(#names == 3 and names[3] == "Essence of Behemoth" and #cells() == 0,
      "at 55 s left it moves up to the rows: " .. table.concat(names, ", "))
    -- a short buff only warns in the last quarter of its duration
    effects_subs.self({ reset = false, sampled_at_ms = clock, data = { { subject = "me", known = true, effects = {
      fx(2, "Minor Wilderness Protection", 10, 2700), fx(9, "Snake Venom", 30, 30, { hostile = true }),
      fx(6, "Short Proc", 20, 30) } } } })
    walk()
    check(#names == 2 and #cells() == 1, "a 30 s buff with 20 s left stays an icon")
    effects_subs.self({ reset = false, sampled_at_ms = clock, data = { { subject = "me", known = true, effects = {
      fx(2, "Minor Wilderness Protection", 10, 2700), fx(9, "Snake Venom", 30, 30, { hostile = true }),
      fx(6, "Team Aura", 3, 30), fx(7, "Long Aura", 20, 240) } } } })
    walk()
    check(#names == 3 and names[3] == "Long Aura" and #cells() == 1,
      "a buff shorter than 1 min never becomes a warning row, even at 3 s: " .. table.concat(names, ", "))
    local long_row
    for _, r in ipairs(H.releases) do if r.view.name == "buff_row" and r.view.visible ~= false then
      local n = H.find(r.view, "buff_name"); if n and n.text == "Long Aura" then long_row = r.view end end end
    items = right_click(long_row)
    check(items and items[2].label == "Don't warn about this buff" and items[2].checked == false, "warning row offers Don't warn")
    items[2].cb()
    walk()
    check(#names == 2 and #cells() == 2, "Don't warn: the aura goes back to the icon strip: " .. table.concat(names, ", "))
    items = right_click(cells()[2] and (cells()[1].tooltip:find("Long Aura", 1, true) and cells()[1] or cells()[2]))
    check(items and items[2].checked == true, "the icon menu shows Don't warn ticked")
    check(f("alert_text").text == "Minor Wilderness Protection ends in 10s", "expiring buff alert: " .. tostring(f("alert_text").text))
    -- low health beats everything
    char_subs.self(nil, { id = 42, health = 200, max_health = 1000, nano = 500, max_nano = 500 })
    clock = clock + 300
    H.tick()
    check(f("alert_text").text == "LOW HEALTH  20%", "low health alert: " .. tostring(f("alert_text").text))
    -- target: only what you cast
    char_subs.target(nil, { id = 7, name = "Snake" })
    effects_subs.target({ sampled_at_ms = clock, data = { { subject = "snake", known = true, effects = {
      fx(20, "Your DoT", 18, 30, { hostile = true, caster = 42 }), fx(21, "Someone Else's DoT", 18, 30, { hostile = true, caster = 5 }) } } } })
    check(f("target_head").text == "ON SNAKE", "target section names the target")
    local found_mine, found_other = false, false
    for _, t in ipairs(texts("buff_name")) do
      if t == "Your DoT" then found_mine = true elseif t == "Someone Else's DoT" then found_other = true end
    end
    check(found_mine and not found_other, "target shows only effects you cast")
    -- targeting yourself: no repeat of your own buffs
    char_subs.target(nil, { id = 42, name = "Ninnai" })
    effects_subs.target({ sampled_at_ms = clock, data = { { subject = "me", known = true, effects = {
      fx(1, "Cyclic Coat of Barbs", 1200, 1200, { caster = 42 }) } } } })
    check(f("target_head").text == "ON YOURSELF" and #texts("buff_name") == #names, "self target is not listed twice: " .. tostring(f("target_head").text))
    -- team grid
    roster({ data = { in_team = true, members = {
      { own_team = true, character = { reference = "r1", name = "Ninnai", is_self = true } },
      { own_team = true, character = { reference = "r2", name = "Bob" } } } } })
    effects_subs.team({ sampled_at_ms = clock, data = {
      { subject = "r1", known = true, effects = { fx(1, "Cyclic Coat of Barbs", 900, 1200), fx(5, "Essence of Behemoth", 3000, 3600) } },
      { subject = "r2", known = true, effects = { fx(5, "Essence of Behemoth", 3000, 3600) } } } })
    local member_names = texts("member_name")
    check(member_names[1] == "Ninnai" and member_names[2] == "Bob  -1", "team grid rows, missing count: " .. table.concat(member_names, " | "))
    local targeted = 0
    for _, b in ipairs(binds) do if b[2] == "select:r2" then targeted = targeted + 1 end end
    check(targeted == 1, "clicking a member targets them")
    -- the menu turns the banner off
    check(f("alert").visible == true, "banner on before")
  end
end

-- Mission hub: one package provides Info and Missions; Info keeps the briefing of a mission page
-- in ui.storage and the Missions window (another VM) shows it. The terminal is its own package.
do
  local store = {}
  local function hub()
    local H = Mock.new(addons, core, { width = W, height = Hh, loose = true })
    H.env.ui.storage = { read = function(k) return store[k] or "" end, write = function(k, v) store[k] = v end }
    local surfaces = 0
    local info = H.env.game and H.env.game.info
    if type(info) == "table" then info.surface = function() surfaces = surfaces + 1 end end
    local ok, err = pcall(H.load_package, "ndgui-mission-hub")
    check(ok, "ndgui-mission-hub loads" .. (ok and "" or (": " .. tostring(err))))
    check(type(info) ~= "table" or surfaces == 1, "hub declares the Info page surface once, at load: " .. surfaces)
    H.surfaces = function() return surfaces end
    return ok and H or nil
  end
  local page = {
    { text = "Mission Assignment MXIL: The Rome house", tone = "title", indent = 0 },
    { text = "Description:", tone = "heading", indent = 0 },
    { text = "A gang has holed up in RomeBlue, in a place called the Rome house. Clear them out.", tone = "detail", indent = 0, document = true },
    { text = "Realtime left: 3 minutes.", tone = "detail", indent = 0 },
    { text = "Reward:", tone = "heading", indent = 0 },
    { text = "Cash: 1986 credits", tone = "detail", indent = 0 },
    { text = "Experience: (Up to) 365 XP.", tone = "detail", indent = 0 },
    { text = "Item reward:", tone = "heading", indent = 0 },
    { text = "Nano Crystal (Fling Shot)", tone = "detail", indent = 1, item = true, icon = 4242, token = 99 },
  }
  for _, line in ipairs(page) do line.rgb = -1 end
  local I = hub()
  if I then
    for _, r in ipairs({ "prk.info", "prk.missions" }) do
      check(role(I, r), "mission hub declares " .. r)
    end
    check(not role(I, "prk.mission-terminal"), "mission hub does not provide the terminal")
    check(I.root ~= nil and I.find(I.root, "hub_blank") ~= nil, "hub mounts an empty frame at load")
    local ok, err = pcall(I.env.info_show, 1, page, {}, false)
    check(ok, "hub info_show runs" .. (ok and "" or (": " .. tostring(err))))
    check(I.find(I.root, "info_lines") ~= nil and I.find(I.root, "window_title").text == "Info", "hub fills the frame with Info on info_show")
    local slot = I.find(I.root, "ndgui_slot")
    check(slot and slot.icon == 4242 and slot.content == true and slot.tooltip == "Nano Crystal (Fling Shot)" and slot.bound == 99,
      "mission item reward paints on the slot (" .. tostring(slot and slot.icon) .. ")")
    local well = I.find(I.root, "ndgui_slotcell")
    check(well and well.icon == nil and I.find(well, "ndgui_slot") == slot,
      "the reward well stays an empty frame")
    check(I.surfaces() <= 1, "Info does not declare its surface twice")
    check(I.find(I.root, "hub_blank") == nil or I.find(I.root, "hub_blank").visible == false, "placeholder removed")
    check((store["brief:Mission Assignment MXIL: The Rome house"] or "") ~= "", "Info keeps the mission briefing")
    check(store.brief_seq == "1", "brief revision bumps: " .. tostring(store.brief_seq))
    I.env.info_show(2, { { text = "Fling Shot", tone = "title", indent = 0, rgb = -1 }, { text = "Quality level: 10", tone = "detail", indent = 0, rgb = -1 } }, {}, false)
    check(store.brief_seq == "1", "non-mission pages are not kept")
    I.env.missions_apply({})
    check(I.root and I.find(I.root, "info_lines") ~= nil, "a VM keeps the first role it was given")
  end
  local M = hub()
  if M then
    local m = { token = 7, icon = 5, name = "The Rome house", timed = true, minutes = 50, selected = true }
    local ok, err = pcall(M.env.missions_apply, { m })
    check(ok, "hub missions_apply runs" .. (ok and "" or (": " .. tostring(err))))
    check(M.find(M.root, "detail_brief").visible == true, "Missions shows the kept briefing (loose title match)")
    check(M.find(M.root, "detail_pay").text == "1,986 credits  ·  365 XP", "brief pay: " .. tostring(M.find(M.root, "detail_pay").text))
    check(M.find(M.root, "detail_where").text == "Where: RomeBlue", "brief zone: " .. tostring(M.find(M.root, "detail_where").text))
    check(M.find(M.root, "detail_reward_name").text == "Nano Crystal (Fling Shot)", "brief item reward")
    check(M.find(M.root, "detail_text").text:match("^A gang has holed up") ~= nil, "brief text")
    M.env.missions_apply({ { token = 8, icon = 5, name = "Unknown Job", timed = false, selected = true } })
    check(M.find(M.root, "detail_brief").visible == false and M.find(M.root, "detail_hint").text:match("Look at mission once") ~= nil,
      "no brief: hint to look once")
  end
end

-- Mission Terminal: offer rows, watch list matches, roll counter, presets, chosen-reward cost.
do
  local H = Mock.new(addons, core, { width = W, height = Hh, loose = true })
  local store = {}
  H.env.ui.storage = { read = function(k) return store[k] or "" end, write = function(k, v) store[k] = v end }
  local ok, err = pcall(H.load_package, "ndgui-mission-terminal")
  check(ok, "mission terminal package loads" .. (ok and "" or (": " .. tostring(err))))
  if ok then
    check(role(H, "prk.mission-terminal"), "terminal declares prk.mission-terminal")
    local env = H.env
    local labels = {}
    for i = 1, 7 do labels[i] = { minimum = "Lo" .. i, maximum = "Hi" .. i, progress = 0.5 } end
    env.mission_terminal_configure("Request", "Accept", labels)
    local found_hit, wrapped_hit = false, false
    local function walk_hit(v, parent)
      if v.name == "offer_hit" then
        found_hit = true
        if parent and parent.name == "ndgui_btnwrap" then wrapped_hit = true end
      end
      for _, kid in ipairs(v.kids or {}) do walk_hit(kid, v) end
    end
    walk_hit(H.root)
    check(found_hit and not wrapped_hit, "offer row is a click target, not a button bar")
    check(H.root.min_h == 480, "terminal resize has a floor: " .. tostring(H.root.min_h))
    local staged = {}
    env.game.mission_terminal = setmetatable({ slider = function(i, v) staged[i] = v; return true end }, { __index = function() return function() return false end end })
    local reward = { pinned_mode = false, has_pin = false, icon = 0, name = "", ql = 0, cost = 0 }
    local state = { request = 1, accept = 2, cancel = 3, selected = false }
    local offers = {
      { reference = 11, icon = 5, description = "Assassinate a target in Rome Blue. Reward: Ofab armor", selected = false },
      { reference = 12, icon = 6, description = "Find an item in Newland City", selected = false },
    }
    -- watch for "rome blue"
    local input = H.find(H.root, "watch")
    check(input ~= nil, "watch input exists")
    local changed
    for _, v in ipairs({ input }) do changed = v.on_text_changed end
    store.watch = "rome blue, ofab"
    ok, err = pcall(function()
      -- the text callback is registered via ui.on_text_changed (loose host: no-op), so re-load reads storage
    end)
    local H2 = Mock.new(addons, core, { width = W, height = Hh, loose = true })
    H2.env.ui.storage = { read = function(k) return store[k] or "" end, write = function(k, v) store[k] = v end }
    ok, err = pcall(H2.load_package, "ndgui-mission-terminal")
    check(ok, "terminal reloads with a watch list" .. (ok and "" or (": " .. tostring(err))))
    env = H2.env
    env.mission_terminal_configure("Request", "Accept", labels)
    env.mission_terminal_apply(state, offers, reward)
    local badges = {}
    local function walk(v) if v.name == "offer_badge" then badges[#badges + 1] = v end; for _, k in ipairs(v.kids or {}) do walk(k) end end
    walk(H2.root)
    check(#badges == 6, "six offer rows")
    check(badges[1].visible == true and badges[1].text:find("rome blue", 1, true) and badges[1].text:find("ofab", 1, true),
      "matching offer gets a badge: " .. tostring(badges[1].text))
    check(badges[2].visible == false, "other offer has no badge")
    check(H2.find(H2.root, "status").text:find("Roll 1", 1, true) and H2.find(H2.root, "status").text:find("1 match", 1, true),
      "status counts the roll and the match: " .. tostring(H2.find(H2.root, "status").text))
    check(H2.find(H2.root, "window_title").text:find("MATCH", 1, true) ~= nil, "title shouts MATCH")
    check(H2.find(H2.root, "log").text:find("Rome Blue", 1, true) ~= nil, "match is logged for the session")
    -- same offers again (e.g. selection change) is not a new roll
    offers[1].selected = true
    env.mission_terminal_apply(state, offers, reward)
    check(H2.find(H2.root, "status").text:find("Roll 1", 1, true) ~= nil, "re-apply is not a roll")
    -- choosing another offer is a new reply: fresh action references, selection flipped, order swapped
    local pinned_same = { pinned_mode = true, has_pin = true, icon = 9, name = "Ofab Shark Mk 1", ql = 200, cost = 81000 }
    env.mission_terminal_apply(state, {
      { reference = 912, icon = 60, description = offers[2].description, selected = true,
        location = "", ql = 0, credits = 0, experience = 0, rewards = {} },
      { reference = 911, icon = 51, description = offers[1].description, selected = false },
    }, pinned_same)
    local status = H2.find(H2.root, "status").text
    check(status:find("Roll 1", 1, true) and status:find("1 match", 1, true) and not status:find("credits spent", 1, true),
      "picking another offer in this roll is not a new roll: " .. tostring(status))
    -- new offers in chosen-reward mode cost credits
    local pinned = { pinned_mode = true, has_pin = true, icon = 9, name = "Ofab Shark Mk 1", ql = 200, cost = 12500 }
    env.mission_terminal_apply(state, { { reference = 21, icon = 5, description = "Repair a machine", selected = false } }, pinned)
    check(H2.find(H2.root, "status").text:find("Roll 2", 1, true) and H2.find(H2.root, "status").text:find("12,500 credits spent", 1, true),
      "chosen-reward rolls add up: " .. tostring(H2.find(H2.root, "status").text))
    check(H2.find(H2.root, "reward_cost").text == "Each roll costs 12,500 credits", "cost per roll")
    check(store.recent_rewards == "Ofab Shark Mk 1\t200", "chosen reward remembered")
    -- client 0.3.5+: offers carry pay, XP, playfield, QL and reward items; no Ctrl-click needed
    store.watch = "carbonum"
    local H3 = Mock.new(addons, core, { width = W, height = Hh, loose = true })
    H3.env.ui.storage = { read = function(k) return store[k] or "" end, write = function(k, v) store[k] = v end }
    check(pcall(H3.load_package, "ndgui-mission-terminal"), "terminal loads for live offer facts")
    H3.env.mission_terminal_configure("Request", "Accept", labels)
    H3.env.mission_terminal_apply(state, {
      { reference = 31, icon = 5, description = "Repair a broken generator", selected = false, location = "Rome Blue", ql = 120,
        credits = 2827, experience = 486, rewards = { { icon = 7, name = "Carbonum Plate Helmet", ql = 118 } } },
      { reference = 32, icon = 6, description = "Kill a thug", selected = false, location = "", ql = 0, credits = 0, experience = 0, rewards = {} },
    }, reward)
    local rows3 = {}
    local function walk3(v)
      if v.name == "offer_brief" or v.name == "offer_reward" or v.name == "offer_badge" or v.name == "offer_hit" then
        rows3[v.name] = rows3[v.name] or {}; table.insert(rows3[v.name], v)
      end
      for _, k in ipairs(v.kids or {}) do walk3(k) end
    end
    walk3(H3.root)
    local pay, item, tip = rows3.offer_brief[1].text, rows3.offer_reward[1].text, rows3.offer_hit[1].tooltip or ""
    check(pay == "2,827 credits  ·  486 XP  ·  Rome Blue  ·  QL 120", "offer row shows pay, XP, zone and QL straight away: " .. tostring(pay))
    check(item == "Reward: Carbonum Plate Helmet (QL 118)", "offer row shows its reward item: " .. tostring(item))
    check(not tip:find("Ctrl-click", 1, true) and tip:find("Carbonum", 1, true), "tooltip has the facts, no Ctrl-click hint")
    check(rows3.offer_badge[1].visible == true and rows3.offer_badge[1].text:find("carbonum", 1, true),
      "the watch list matches the reward item without a Ctrl-click")
    check(rows3.offer_brief[2].visible == false and rows3.offer_badge[2].visible == false, "an offer without facts stays a plain row")
    -- client 0.3.5+: offer map beside the rows, numbered markers, watched offers gold
    local H4 = Mock.new(addons, core, { width = W, height = Hh, loose = true })
    H4.env.ui.storage = { read = function(k) return store[k] or "" end, write = function(k, v) store[k] = v end }
    local drawn = { texts = {}, fans = {}, attached = 0, targets = 0, fit = 0 }
    H4.env.game = H4.env.game or {}
    H4.env.game.map_surface = {
      attach = function(view) assert(view, "attach nil"); drawn.attached = drawn.attached + 1 end,
      read = function(k) return ({ width = 440, height = 400, x = 0, y = 0 })[k] or 0 end,
      fan = function(x, y, r, a, b, c) drawn.fans[#drawn.fans + 1] = c end,
      text = function(t, x, y, size, c) drawn.texts[#drawn.texts + 1] = t .. "=" .. c end,
      line = function() end, sprite = function(g, x, y, f, sc) assert(sc, "sprite needs a scale") end,
      pan = function() end, zoom = function() end, markers_begin = function() drawn.texts = {} end, markers_end = function() end,
    }
    local spots = { { 100, 100 }, { 300, 200 } }
    H4.env.game.mission_map = {
      offer = function(i, k) local s = spots[i]; if not s then return 0 end; return ({ placed = 1, x = s[1], y = s[2] })[k] end,
      player = function(k) return ({ placed = 1, x = 50, y = 60 })[k] end,
      planet = function() return 0 end, record = function() end, fit = function() drawn.fit = drawn.fit + 1; return 0 end,
      target = function() drawn.targets = drawn.targets + 1 end, clear_targets = function() drawn.targets = 0 end,
    }
    local ok4, err4 = pcall(H4.load_package, "ndgui-mission-terminal")
    check(ok4, "terminal with the offer map loads" .. (ok4 and "" or (": " .. tostring(err4))))
    if ok4 then
      check(drawn.attached == 1, "the map surface is attached once, at load")
      H4.env.mission_terminal_configure("Request", "Accept", labels)
      H4.env.mission_terminal_map(1, 3)
      H4.env.mission_terminal_apply(state, {
        { reference = 41, icon = 5, description = "Repair a generator", selected = false, location = "Rome Blue", ql = 120,
          credits = 100, experience = 50, rewards = { { icon = 7, name = "Carbonum Plate Helmet", ql = 118 } } },
        { reference = 42, icon = 6, description = "Kill a thug", selected = true, location = "Newland", ql = 12,
          credits = 100, experience = 50, rewards = {} },
      }, reward)
      check(drawn.fit == 1, "the map fits itself to the surface once it has records")
      table.sort(drawn.texts)
      check(table.concat(drawn.texts, " ") == "1=#3A2A00 2=#FFFFFF",
        "numbered markers; the watched offer (carbonum) is gold: " .. table.concat(drawn.texts, " "))
      check(drawn.targets == 2, "both markers are click targets (" .. drawn.targets .. ")")
      local host = H4.find(H4.root, "terminal_map_host")
      check(host and host.visible ~= false and H4.find(host, "terminal_map_tiles") ~= nil, "the map sits beside the offer rows")
      local toggle = H4.find(H4.root, "map_toggle")
      check(toggle and toggle.visible == true, "Map button shown when the client has the offer map")
    end
  end
end

local rollup = io.open(addons .. "/ndgui-lib/rollup.xml", "rb"):read("a")
local rnames = true
for _, n in ipairs({ "rollup_body", "rollup_icon", "rollup_close", "rollup_collapse", "rollup_expand", "rollup_header", "rollup_title" }) do
  if not rollup:find('name="' .. n .. '"', 1, true) then rnames = false; print("  missing " .. n) end
end
check(rnames, "ndGUI rollup frame keeps the core.rollup widget names")

-- snap to grid (ndgui-lib/lua/grid.lua): wraps Core's Snapping.offset in the package VM
do
  local magnet, room = 8, 1920
  local edge_dx = 0
  local snapping = { offset = function() return edge_dx, 0 end }
  local fake_ui = { require = function(name) assert(name == "core.snapping"); return snapping end,
    movable_geometry = { magnetism = function() return magnet end },
    parent_width = function() return room end, parent_height = function() return 1080 end,
    minimum_width = function() return 50 end, minimum_height = function() return 20 end,
    maximum_width = function() return -1 end, maximum_height = function() return -1 end }
  local env = setmetatable({ ui = fake_ui }, { __index = _G })
  local G = assert(loadfile(addons .. "/ndgui-lib/lua/grid.lua", "t", env))()
  G.size = 10 -- whatever the installer set on this machine
  check(G.active and snapping.ndgui_grid == G, "grid wraps Core's snapping")
  local dx, dy = snapping.offset({}, 103, 57, 200, 100, true, true, true, true, false)
  check(dx == -3 and dy == 3, "moving: the nearer edge lands on the 10 px grid (" .. dx .. "," .. dy .. ")")
  room = 1366
  dx = snapping.offset({}, 1164, 0, 200, 100, true, true, true, true, false)
  room = 1920
  check(dx == 2, "moving near the right edge: flush with the screen (" .. dx .. ")")
  edge_dx = 5
  dx = snapping.offset({}, 103, 57, 200, 100, true, true, true, true, false)
  check(dx == 5, "edge snapping to another window wins over the grid")
  edge_dx = 0
  -- resizing the right edge: only that edge snaps
  dx = snapping.offset({}, 103, 57, 204, 100, false, true, false, false, true)
  check(dx == 3, "resizing: the dragged right edge lands on the grid (" .. dx .. ")")
  dx = snapping.offset({}, 103, 57, 204, 100, true, false, false, false, true)
  check(dx == -3, "resizing the left edge moves the left edge onto the grid (" .. dx .. ")")
  magnet = 0
  dx, dy = snapping.offset({}, 103, 57, 200, 100, true, true, true, true, false)
  check(dx == 0 and dy == 0, "game snapping off (magnetism 0): no grid either")
  local G2 = assert(loadfile(addons .. "/ndgui-lib/lua/grid.lua", "t", env))()
  check(G2.active == nil, "a second require in the same VM does not wrap twice")
end
-- Grid Overlay: a click-through full-screen grid at the installer's grid size, amber centre lines
do
  local H = Mock.new(addons, core, { width = 1920, height = 1080, loose = true })
  local registered
  H.env.ui.register_view = function(v, id) registered = id end
  local ok, err = pcall(H.load_package, "ndgui-grid")
  check(ok, "ndgui-grid loads" .. (ok and "" or (": " .. tostring(err))))
  if ok then
    check(registered == "grid", "Grid Overlay is a registered addon window")
    local lines, centre, view = 0, 0, H.find(H.root, "ndgui_grid")
    local function walk(v) if v.name == "grid_line" then
        if v.fill == "#A0FFB040" then centre = centre + 1 elseif v.fill and v.fill ~= "" then lines = lines + 1 end end
      for _, k in ipairs(v.kids or {}) do walk(k) end end
    walk(H.root)
    local size = H.env.ui.require("notum.ndgui-lib/grid").size
    local step = size * math.max(1, math.ceil(20 / size)) -- a 10 px grid draws a line every 20 px
    local want = math.ceil(1920 / step) + math.ceil(1080 / step)
    check(lines == want and centre == 2, "grid lines every " .. step .. " px (" .. size .. " px grid) + 2 centre lines: " .. lines .. " / " .. centre)
    check(view and view.max_w == 1920 and view.max_h == 1080, "the overlay covers the screen")
  end
end
-- every hand-made package that moves things loads the grid
for _, d in ipairs({ "compass", "hotbar", "meter", "mission-hub", "mission-terminal", "planet-map", "playfield-map", "status-bars", "target-panels", "team", "watch" }) do
  local src = io.open(addons .. "/ndgui-" .. d .. "/main.lua", "rb"):read("a")
  check(src:find('ui.require("notum.ndgui-lib/grid")', 1, true), "ndgui-" .. d .. " loads the grid")
end

-- inventory cells: stacked well template + slot_cells bind (not bare icon_grid on the wrap)
do
  local slot = io.open(addons .. "/ndgui-inventory/slot.xml", "rb")
  if slot then
    local xml = slot:read("a"); slot:close()
    check(xml:find('name="ndgui_slotcell"', 1, true) and xml:find('name="ndgui_slot"', 1, true)
      and xml:find("library://notum.ndgui-lib/slots/open_54.png", 1, true),
      "inventory slot.xml is ndgui_slotcell with inner ndgui_slot")
  else
    check(false, "inventory slot.xml is ndgui_slotcell with inner ndgui_slot (missing file)")
  end
  local main = io.open(addons .. "/ndgui-inventory/main.lua", "rb")
  if main then
    local src = main:read("a"); main:close()
    check(src:find('ui.require("notum.ndgui-lib/slot_cells")', 1, true),
      "inventory uses notum.ndgui-lib/slot_cells")
    check(src:find("entry.inactive", 1, true),
      "inventory fades a held item that has no effect")
  end
  local cells = io.open(addons .. "/ndgui-lib/lua/slot_cells.lua", "rb")
  check(cells ~= nil, "ndgui-lib ships slot_cells.lua")
  local strip = io.open(addons .. "/ndgui-lib/lua/ncu_strip.lua", "rb")
  check(strip ~= nil, "ndgui-lib ships ncu_strip.lua")
  if strip then
    local body = strip:read("a")
    strip:close()
    check(body:find("notum.ndgui-lib/slot_cells", 1, true) and not body:find("shared%s*=%s*true"),
      "ncu_strip uses slot_cells without Core shared=true")
  end
  local fork = io.open(addons .. "/ndgui/tools/fork_windows.py", "rb")
  check(fork ~= nil, "fork_windows.py is present")
  if fork then
    local src = fork:read("a")
    fork:close()
    local pets = src:find('if src == "Pets"', 1, true)
    local market = src:find('if src == "Market"', 1, true)
    local write = src:find('"pet_ncu_slot.xml"', 1, true)
    check(pets and write and market and pets < write and write < market,
      "pet NCU slot layout is written with the Pets package")
    local drop = src:find('ui.image(frame.icon, "gfx://GFX_GUI_WINDOW_ICON_PET")\\n\',', 1, true)
    check(pets and drop and pets < drop and drop < market
      and src:find('the title icon is a white box', 1, true),
      "pets keeps the info icon; the stock pet graphic is a white plate")
  end
  local team_slot = io.open(addons .. "/ndgui-team/team_ncu_slot.xml", "rb")
  check(team_slot ~= nil, "ndgui-team ships team_ncu_slot.xml")
  if team_slot then
    local xml = team_slot:read("a")
    team_slot:close()
    check(xml:find("ndgui_slotcell", 1, true) and xml:find("open_36.png", 1, true),
      "team_ncu_slot is a stacked library well")
  end
  local team_main = io.open(addons .. "/ndgui-team/main.lua", "rb")
  if team_main then
    local src = team_main:read("a")
    team_main:close()
    check(src:find('ui.require("notum.ndgui-lib/ncu_strip")', 1, true),
      "ndgui-team uses notum.ndgui-lib/ncu_strip")
  end
  if cells then cells:close() end
end

-- Player NCU Buff Watch layout: NcuEffect samples become watch rows, and cancel is a right-click.
do
  local H = Mock.new(addons, core, { width = W, height = Hh })
  assert(loadfile(addons .. "/ndgui-watch/watch.lua", "t", H.env))()
  local Watch = H.env.ui.require("ndgui.watch")
  local NW = assert(loadfile(addons .. "/ndgui-lib/lua/ncu_watch.lua", "t", H.env))()
  local function ncu(token, name, seconds, total, extra)
    local effect = {
      token = token, name = name, seconds = seconds, total_time = total, icon = token,
      permanent = false, hostile = false, hidden = false, removable = true, effect_type = "Friendly",
    }
    for key, value in pairs(extra or {}) do effect[key] = value end
    return NW.adapt(effect)
  end
  local long = ncu(1, "Cyclic Coat of Barbs", 1200, 120000)
  local short = ncu(2, "Minor Wilderness Protection", 40, 270000)
  local debuff = ncu(9, "Snake Venom", 30, 3000, { hostile = true, removable = false, effect_type = "Hostile" })
  local rows, icons = Watch.split_you({ long, short, debuff }, 0, 0, { warn = 60, max_rows = 14 })
  check(rows[1] and rows[1].effect.name == "Snake Venom" and rows[2] and rows[2].effect.name == "Minor Wilderness Protection"
    and #icons == 1 and icons[1].effect.name == "Cyclic Coat of Barbs",
    "adapted NCU effects: debuff and warning are rows, the long buff is an icon")
  local pulsed = NW.adapt({
    token = 3, name = "Short Hot", seconds = 4, remaining_ticks = 34000000, total_time = 400,
    permanent = false, hostile = false, hidden = false, removable = true, effect_type = "Friendly",
  })
  check(math.abs(pulsed.remaining - 3.4) < 1e-9 and math.abs(pulsed.duration - 4) < 1e-9,
    "the bar samples remaining ticks, not the ceiled second")
  local again = NW.adapt({
    token = 3, name = "Short Hot", seconds = 4, remaining_ticks = 30000000, total_time = 400,
    permanent = false, hostile = false, hidden = false, removable = true, effect_type = "Friendly",
  })
  local held = NW.settle(pulsed, 1000, 1400, again)
  check(math.abs(held.remaining - 3.0) < 1e-9, "a later tick sample keeps draining")
  local ceiled = NW.adapt({
    token = 3, name = "Short Hot", seconds = 4, total_time = 400,
    permanent = false, hostile = false, hidden = false, removable = true, effect_type = "Friendly",
  })
  local from_ceil = NW.adapt({
    token = 3, name = "Short Hot", seconds = 4, total_time = 400,
    permanent = false, hostile = false, hidden = false, removable = true, effect_type = "Friendly",
  })
  local stuck = NW.settle(ceiled, 1000, 1400, from_ceil)
  check(math.abs(stuck.remaining - 3.6) < 1e-9, "a resample of the same ceiled second does not lift the bar")
  local recast = NW.adapt({
    token = 3, name = "Short Hot", seconds = 4, remaining_ticks = 40000000, total_time = 400,
    permanent = false, hostile = false, hidden = false, removable = true, effect_type = "Friendly",
  })
  local restarted = NW.settle(held, 1400, 1800, recast)
  check(math.abs(restarted.remaining - 4) < 1e-9, "a recast is allowed to fill the bar again")
  local rest, red, white = "#E6EEF5", "#E0503C", "#FFFFFF"
  check(NW.time_color(math.huge, 0) == rest and NW.time_color(31, 0) == rest,
    "the timer stays the normal colour past 30 s")
  check(NW.time_color(30, 0) == red and NW.time_color(30, 500) == white and NW.time_color(30, 1000) == red
    and NW.time_color(10.1, 250) == red and NW.time_color(10.1, 750) == white,
    "from 30 s the timer alternates red and white each half second")
  check(NW.time_color(10, 0) == red and NW.time_color(10, 250) == white and NW.time_color(10, 500) == red
    and NW.time_color(5.1, 250) == white,
    "from 10 s the timer alternates every quarter second")
  check(NW.time_color(5, 0) == red and NW.time_color(5, 250) == red and NW.time_color(0, 500) == red,
    "the last 5 s stay solid red")
  check(NW.offers_cancel(long) and not NW.offers_cancel(debuff), "cancel is offered only for a removable buff")
  local actions = {}
  local raw_action = H.env.ui.action
  H.env.ui.action = function(view, command, reference, button)
    actions[#actions + 1] = { command = command, reference = reference, button = button }
    return raw_action(view, command, reference, button)
  end
  NW.bind_cancel({}, long)
  NW.bind_cancel({}, debuff)
  check(actions[1] and actions[1].command == "game.ncu.cancel" and actions[1].reference == 1 and actions[1].button == "right"
    and actions[2] and actions[2].reference == 0,
    "right-click cancel is bound for a removable buff and cleared for a debuff")
  local before = H.calls["menu.action"] or 0
  NW.fill_menu({ pinned = {}, quiet = {}, hidden = {} }, {}, { effect = debuff })
  H.menu_items = {}
  NW.fill_menu({ pinned = {}, quiet = {}, hidden = {} }, {}, { effect = long })
  check((H.calls["menu.action"] or 0) == before, "pin, mute, and hide are not a cancel command")
  check(H.menu_items[1] and H.menu_items[1].label == "Always show as a row"
    and H.menu_items[2].label == "Don't warn about this buff" and H.menu_items[3].label == "Hide this buff",
    "pin, mute, and hide stay on the buff menu")
  local hud = io.open(addons .. "/ndgui/tools/fork_hud.py", "rb")
  check(hud ~= nil, "fork_hud.py is present")
  if hud then
    local src = hud:read("a")
    hud:close()
    local defined = src:find("def patch_player_ncu", 1, true)
    local call = src:find('if src == "Ncu":\n            view = patch_player_ncu(view)', 1, true)
    check(defined and call and defined < call, "player NCU view is patched inside the Ncu branch only")
    local _, uses = src:gsub("patch_player_ncu%(", "")
    check(uses == 2, "patch_player_ncu is defined once and called once")
  end
  local watch_src = io.open(addons .. "/ndgui-lib/lua/ncu_watch.lua", "rb")
  check(watch_src ~= nil, "ncu_watch.lua is present")
  if watch_src then
    local body = watch_src:read("a")
    watch_src:close()
    check(body:find('pref("NdguiNcuWatchAllRows", "true")', 1, true) ~= nil,
      "Buff Watch lists every buff as a row unless that option is turned off")
  end
  for _, name in ipairs({ "watch_host.xml", "watch_row.xml", "watch_icon.xml", "watch_line.xml", "watch_menu.xml" }) do
    local xml = io.open(addons .. "/ndgui-lib/" .. name, "rb")
    check(xml ~= nil, "ndgui-lib ships " .. name)
    if xml then xml:close() end
  end
  local stock = here .. "/../../Packages/Core/ncu_view.lua"
  local fork_py = addons .. "/ndgui/tools/fork_hud.py"
  local probe = string.format(
    "import importlib.util; spec = importlib.util.spec_from_file_location('fork_hud', %q); mod = importlib.util.module_from_spec(spec); spec.loader.exec_module(mod); src = open(%q, encoding='utf-8').read(); out = mod.patch_player_ncu(src); need = ('notum.ndgui-lib/ncu_watch', 'WatchLayout.contribute', 'WatchLayout.layout', 'WatchLayout.initial_mode', 'WatchLayout.apply_mode'); missing = [item for item in need if item not in out]; assert not missing and out.count('WatchLayout.present') == 2 and 'ncu_watch' not in src; print('ok')",
    fork_py, stock)
  local pipe = io.popen("python3 -c " .. string.format("%q", probe))
  local reported = pipe:read("*a") or ""
  local closed = pipe:close()
  check(closed and reported:find("ok", 1, true), "patch_player_ncu inserts the Buff Watch hook into stock ncu_view")
end

print(fail == 0 and "ALL PASS" or ("FAILURES " .. fail)); os.exit(fail == 0 and 0 or 1)
