-- Buff Watch layout for the player NCU window (notum.ndgui-lib/ncu_watch).
-- The NCU package owns game.ncu.cancel. This module turns that snapshot into the
-- draining rows, icon strip, on-target bars, and in-window alert. The standalone
-- addon keeps the compass banner, Team Buffs, and Target Debuffs.
--
-- Countdown between ncu_apply samples is display only. The sample is
-- remaining_ticks; `seconds` is that time rounded up and must not reset the bar.
-- A removable buff cancels on right-click through ui.action, the same binding the
-- icon grid uses. Left-click
-- opens pin / mute / hide. That menu is not also a right-click, because the native
-- command runs before a menu observer and would cancel before the menu opened.
local M = {}

local STEEL, AMBER, RED, HOSTILE, MINE = "#3D6F9A", "#B8902E", "#B8433A", "#7A2626", "#A0662E"
local TEXT, HOSTILE_TEXT, MUTED = "#E6EEF5", "#FFB0A0", "#7F9BB0"
local TIME_RED, TIME_WHITE = "#E0503C", "#FFFFFF"
local ALERT_COLOR = { danger = "#E0503C", warn = "#4FB3E8", info = "#E0C040" }
local ROW_H, HEAD_H, EMPTY_H, ALERT_H, GAP = 22, 14, 16, 16, 8
local MAX_YOU, MAX_TARGET = 14, 8
local BUFF_MIN_W, BUFF_MAX_W = 200, 460
local TITLE_ENDS, CONTENT_SIDES, BORDERS = 33, 11, 6
local ICON_STEP, ICON_LINES, ICONS_PER_LINE = 22, 5, 20
local ICON_OPACITY = 0.8
local WARN_CHOICES = { 30, 60, 300 }
local WARN_DEFAULT = 60
local EXPIRING = 15
local MIN_ALERT_DURATION = 60
local WARN_FRACTION = 0.25
-- NcuEffect.remaining_ticks. Same clock ncu.presentation divides into centiseconds.
local TICKS_PER_SECOND = 10000000
local LOW_HEALTH, LOW_NANO = 0.30, 0.20
local DEBUFF_ALERT_MS = 4000
local INSPECT_HINT = "Shift-click: full description"

local presentation

-- Same ordering rules as addons/ndgui-watch/watch.lua. Kept here so the NCU
-- package can run them; that addon is a separate VM.
local function left(effect, sampled_at, now)
	if effect.permanent then
		return math.huge
	end
	local passed = (now and sampled_at) and math.max(0, (now - sampled_at) / 1000) or 0
	return math.max(0, (effect.remaining or 0) - passed)
end

local function clock(seconds)
	if seconds == math.huge then
		return ""
	end
	seconds = math.max(0, math.ceil(seconds))
	if seconds >= 3600 then
		return string.format("%dh%02d", seconds // 3600, (seconds % 3600) // 60)
	elseif seconds >= 60 then
		return string.format("%d:%02d", seconds // 60, seconds % 60)
	end
	return seconds .. "s"
end

local function fraction(effect, remain)
	if effect.permanent or not effect.duration or effect.duration <= 0 then
		return 1
	end
	return math.max(0, math.min(1, remain / effect.duration))
end

local function expiring(effect, remain, warn)
	if effect.permanent or remain == math.huge then
		return false
	end
	if effect.duration and effect.duration > 0 and effect.duration < MIN_ALERT_DURATION then
		return false
	end
	local limit = warn or WARN_DEFAULT
	if effect.duration and effect.duration > 0 then
		limit = math.min(limit, effect.duration * WARN_FRACTION)
	end
	return remain <= limit
end

local function sorted(list, sampled, now)
	for _, row in ipairs(list) do
		row.left = left(row.effect, sampled, now)
	end
	table.sort(list, function(a, b)
		if a.hostile ~= b.hostile then
			return a.hostile
		end
		if a.left ~= b.left then
			return a.left < b.left
		end
		return (a.effect.name or "") < (b.effect.name or "")
	end)
	return list
end

local function on_you(effects, sampled, now)
	local list = {}
	for _, effect in ipairs(effects or {}) do
		if not effect.hidden then
			list[#list + 1] = { effect = effect, hostile = effect.hostile == true }
		end
	end
	return sorted(list, sampled, now)
end

local function split_you(effects, sampled, now, options)
	options = options or {}
	local pinned, hidden, quiet = options.pinned or {}, options.hidden or {}, options.quiet or {}
	local rows, icons = {}, {}
	for _, entry in ipairs(on_you(effects, sampled, now)) do
		local name = entry.effect.name or ""
		entry.expiring = not entry.hostile and not quiet[name] and expiring(entry.effect, entry.left, options.warn)
		entry.pinned = pinned[name] == true
		if entry.hostile then
			rows[#rows + 1] = entry
		elseif hidden[name] then
			-- "Hide this buff"
		elseif options.all_rows or entry.pinned or entry.expiring then
			rows[#rows + 1] = entry
		else
			icons[#icons + 1] = entry
		end
	end
	local max_rows = options.max_rows or math.huge
	if #rows > max_rows then
		while #rows > max_rows do
			icons[#icons + 1] = table.remove(rows)
		end
		table.sort(icons, function(a, b)
			if a.left ~= b.left then
				return a.left < b.left
			end
			return (a.effect.name or "") < (b.effect.name or "")
		end)
	end
	return rows, icons
end

local function on_target(effects, self_id, sampled, now)
	local mine, any_caster = {}, false
	for _, effect in ipairs(effects or {}) do
		if effect.caster ~= nil then
			any_caster = true
		end
	end
	for _, effect in ipairs(effects or {}) do
		if not effect.hidden then
			local yours = self_id ~= nil and effect.caster == self_id
			if yours or (not any_caster and effect.hostile) then
				mine[#mine + 1] = { effect = effect, hostile = false }
			end
		end
	end
	return sorted(mine, sampled, now)
end

local function new_debuffs(previous, effects)
	local fresh, now_refs = {}, {}
	for _, effect in ipairs(effects or {}) do
		if effect.hostile and not effect.hidden then
			now_refs[effect.reference] = true
			if previous and not previous[effect.reference] then
				fresh[#fresh + 1] = effect
			end
		end
	end
	return fresh, now_refs
end

local function alerts(state, now)
	local list = {}
	if state.max_health and state.max_health > 0 and state.health and state.health > 0 then
		local f = state.health / state.max_health
		if f < LOW_HEALTH then
			list[#list + 1] = { kind = "health", level = "danger", key = "health",
				text = string.format("LOW HEALTH  %d%%", math.floor(f * 100 + 0.5)) }
		end
	end
	for _, hit in ipairs(state.debuffs or {}) do
		if now - hit.at < DEBUFF_ALERT_MS then
			list[#list + 1] = { kind = "debuff", level = "danger", key = "debuff:" .. hit.name,
				text = "DEBUFF  " .. hit.name }
		end
	end
	if state.max_nano and state.max_nano > 0 and state.nano then
		local f = state.nano / state.max_nano
		if f < LOW_NANO then
			list[#list + 1] = { kind = "nano", level = "warn", key = "nano",
				text = string.format("LOW NANO  %d%%", math.floor(f * 100 + 0.5)) }
		end
	end
	local expiring_rows = {}
	for _, effect in ipairs(state.effects or {}) do
		if not effect.hostile and not effect.hidden and not effect.permanent
			and (effect.duration or 0) >= MIN_ALERT_DURATION and not (state.quiet or {})[effect.name or ""] then
			local remain = left(effect, state.sampled, now)
			if remain > 0 and remain <= EXPIRING then
				expiring_rows[#expiring_rows + 1] = { effect = effect, left = remain }
			end
		end
	end
	table.sort(expiring_rows, function(a, b) return a.left < b.left end)
	for _, row in ipairs(expiring_rows) do
		list[#list + 1] = { kind = "expiring", level = "info", key = "expiring:" .. (row.effect.name or ""),
			text = (row.effect.name or "Buff") .. " ends in " .. clock(row.left), icon = row.effect.icon }
	end
	return list
end

-- Whole seconds, rounded up. The bar must not count down from this: the next
-- sample still reports that same second and the fill jumps back up.
function M.remaining_seconds(entry)
	if entry.permanent then
		return 0
	end
	local ticks = entry.remaining_ticks
	if type(ticks) == "number" then
		return math.max(0, ticks / TICKS_PER_SECOND)
	end
	return entry.seconds or 0
end

-- A later sample can only raise the bar when the buff was actually refreshed.
-- Anything smaller is the countdown, or the ceiled second catching up to it.
function M.settle(previous, sampled_at, now, incoming)
	if previous == nil or incoming.permanent or previous.permanent then
		return incoming
	end
	local token = previous.token or previous.reference or 0
	if token == 0 or token ~= (incoming.token or incoming.reference or 0) then
		return incoming
	end
	local projected = left(previous, sampled_at, now)
	local sampled = incoming.remaining or 0
	if sampled <= projected then
		return incoming
	end
	local refreshed = sampled > (previous.remaining or 0) + 0.05 or sampled > projected + 1
	if not refreshed then
		incoming.remaining = projected
	end
	return incoming
end

-- NcuEffect -> the shape split_you / the tooltip expect.
-- Duration and delays on NcuEffect are centiseconds.
function M.adapt(entry)
	local permanent = entry.permanent == true
	local token = entry.token or 0
	return {
		reference = token,
		token = token,
		removable = entry.removable == true,
		name = entry.name or "",
		icon = entry.icon or 0,
		hostile = entry.hostile == true,
		hidden = entry.hidden == true,
		permanent = permanent,
		remaining = permanent and 0 or M.remaining_seconds(entry),
		duration = (entry.total_time or 0) / 100,
		description = entry.description or "",
		modifiers = entry.modifiers or "",
		ncu_cost = entry.ncu_cost or 0,
		nano_cost = entry.nano_cost or 0,
		radius = entry.radius or 0,
		range = entry.attack_range or 0,
		attack_delay = (entry.attack_delay or 0) / 100,
		recharge_delay = (entry.recharge_delay or 0) / 100,
		kind = entry.effect_type or "Friendly",
	}
end

function M.offers_cancel(effect)
	return effect ~= nil and effect.hostile ~= true and effect.removable == true and (effect.token or 0) ~= 0
end

local function pref(key, default)
	local ok, value = pcall(ui.preference.read, key)
	if not ok or value == nil or value == "" then
		return default
	end
	return value
end

local function set_pref(key, value, kind)
	pcall(ui.preference.write, key, value, kind)
end

local function read_set(key)
	local set = {}
	for name in tostring(pref(key, "")):gmatch("[^|]+") do
		set[name] = true
	end
	return set
end

local function write_set(key, set)
	local names = {}
	for name in pairs(set) do
		names[#names + 1] = name
	end
	table.sort(names)
	set_pref(key, table.concat(names, "|"), "text")
end

local function token_of(effect)
	if not effect then
		return 0
	end
	return effect.token or effect.reference or 0
end

local function find_token(list, token)
	if token == 0 then
		return nil
	end
	for _, entry in ipairs(list or {}) do
		if token_of(entry.effect or entry) == token then
			return entry.effect and entry or { effect = entry, hostile = entry.hostile == true }
		end
	end
end

-- The slot keeps its token through combat. The timer uses the latest sample; the
-- split entry only supplies the warn colour. A token that has expired is absent.
local function lookup(view, token)
	local live = find_token(view.you_effects, token) or find_token(view.target_effects, token)
	if not live then
		return nil
	end
	local styled
	for _, list in ipairs({ view.you_data, view.icon_data, view.target_data }) do
		styled = find_token(list, token)
		if styled then
			break
		end
	end
	if not styled then
		return live
	end
	return {
		effect = live.effect,
		hostile = styled.hostile,
		expiring = styled.expiring,
		pinned = styled.pinned,
	}
end

local function modifier_text(effect)
	local modifiers = effect.modifiers
	if type(modifiers) == "table" then
		return table.concat(modifiers, "\n")
	end
	return modifiers or ""
end

local function ncu_facts(effect, remain)
	local seconds = 0
	local permanent = effect.permanent == true or remain == math.huge
	if not permanent and remain then
		seconds = math.max(0, math.ceil(remain))
	end
	return {
		name = effect.name or "",
		effect_type = effect.kind or effect.effect_type or "Friendly",
		ncu_cost = effect.ncu_cost or 0,
		nano_cost = effect.nano_cost or 0,
		permanent = permanent,
		seconds = seconds,
		total_time = math.floor((effect.duration or 0) * 100 + 0.5),
		radius = effect.radius or 0,
		attack_range = effect.range or effect.attack_range or 0,
		attack_delay = math.floor((effect.attack_delay or 0) * 100 + 0.5),
		recharge_delay = math.floor((effect.recharge_delay or 0) * 100 + 0.5),
		modifiers = modifier_text(effect),
		description = effect.description or "",
	}
end

local function effect_tooltip(effect, remain, hint)
	if not presentation then
		presentation = ui.require("ncu.presentation")
	end
	local tip = presentation.tooltip(ncu_facts(effect, remain), true) .. "\n" .. INSPECT_HINT
	if hint then
		tip = tip .. "\n" .. hint
	end
	return tip
end

function M.bind_cancel(anchor, effect)
	local token = M.offers_cancel(effect) and effect.token or 0
	pcall(ui.action, anchor, "game.ncu.cancel", token, "right")
end

function M.fill_menu(view, anchor, entry)
	ui.menu.clear(anchor)
	local effect = entry and entry.effect
	local name = effect and effect.name or ""
	if not effect or effect.hostile or name == "" then
		return
	end
	ui.menu.add(anchor, "Always show as a row", view.pinned[name] == true, function()
		if ui.in_combat() then
			return
		end
		view.pinned[name] = not view.pinned[name] or nil
		write_set("NdguiNcuWatchPinned", view.pinned)
		M.refresh(view, ui.time(), false)
	end)
	ui.menu.add(anchor, "Don't warn about this buff", view.quiet[name] == true, function()
		if ui.in_combat() then
			return
		end
		view.quiet[name] = not view.quiet[name] or nil
		write_set("NdguiNcuWatchQuiet", view.quiet)
		M.refresh(view, ui.time(), false)
	end)
	ui.menu.add(anchor, "Hide this buff", false, function()
		if ui.in_combat() then
			return
		end
		view.hidden[name], view.pinned[name] = true, nil
		write_set("NdguiNcuWatchHidden", view.hidden)
		write_set("NdguiNcuWatchPinned", view.pinned)
		M.refresh(view, ui.time(), false)
	end)
end

local function fill_color(entry, remain, mine)
	if entry.hostile then
		return HOSTILE
	end
	if mine then
		return remain <= EXPIRING and RED or MINE
	end
	if remain <= EXPIRING then
		return RED
	elseif entry.expiring or remain <= 60 then
		return AMBER
	end
	return STEEL
end

-- The time sits on the empty end of the track. Two rates fit the 250 ms paint:
-- half a second each from 30 s, a quarter second each from 10 s, then solid red.
function M.time_color(remain, now)
	if remain == math.huge or remain > 30 then
		return TEXT
	end
	if remain <= 5 then
		return TIME_RED
	end
	local half = remain <= 10 and 250 or 500
	if (now // half) % 2 == 0 then
		return TIME_RED
	end
	return TIME_WHITE
end

local function render_row(row, entry, sampled, now, inner, mine)
	ui.visible(row.root, entry ~= nil)
	row.entry = entry
	if not entry then
		return
	end
	local effect = entry.effect
	local remain = left(effect, sampled, now)
	local share = fraction(effect, remain)
	ui.size(row.root, inner, ROW_H - 2)
	ui.size(row.buff_track, inner, ROW_H - 2)
	ui.size(row.buff_fill, math.max(1, math.floor(inner * share + 0.5)), ROW_H - 2)
	ui.graphic_tint(row.buff_fill, fill_color(entry, remain, mine))
	local time_w = 44
	ui.size(row.buff_name, math.max(20, inner - 20 - 5 - time_w - 4), ROW_H - 2)
	ui.size(row.buff_time, time_w, ROW_H - 2)
	local token = token_of(effect)
	if row.shown ~= token then
		row.shown = token
		ui.icon(row.buff_icon, effect.icon or 0)
		ui.content(row.buff_icon, (effect.icon or 0) ~= 0)
		ui.text(row.buff_name, effect.name or "")
		ui.text_color(row.buff_name, entry.hostile and HOSTILE_TEXT or TEXT)
	end
	local hint
	if not entry.hostile and not mine then
		hint = M.offers_cancel(effect) and "Right-click: cancel\nLeft-click: pin / hide" or "Right-click: pin / hide"
	end
	local tip = effect_tooltip(effect, remain, hint)
	if row.tip ~= tip then
		row.tip = tip
		ui.tooltip(row.root, tip)
	end
	ui.text(row.buff_time, clock(remain))
	ui.text_color(row.buff_time, M.time_color(remain, now))
end

local function bind_slot(view, row, entry, with_menu)
	if ui.in_combat() then
		return
	end
	local token = entry and token_of(entry.effect) or 0
	if row.token == token and (not with_menu or row.menu_token == token) then
		return
	end
	row.token = token
	pcall(ui.bind, row.root, token)
	if with_menu then
		M.bind_cancel(row.root, entry and not entry.effect.hostile and entry.effect or nil)
	end
	if with_menu and entry and not entry.effect.hostile and token ~= 0 then
		M.fill_menu(view, row.root, entry)
		row.menu_token = token
	else
		if row.menu_token ~= nil and row.menu_token ~= token then
			pcall(ui.menu.clear, row.root)
		end
		row.menu_token = token
	end
end

local function show_buff_menu(view, row)
	local entry = row.entry
	local effect = entry and entry.effect
	if not effect or effect.hostile then
		return
	end
	local token = token_of(effect)
	if not ui.in_combat() then
		M.fill_menu(view, row.root, entry)
		row.menu_token = token
		row.token = token
	end
	if row.menu_token == token and token ~= 0 then
		ui.menu.show(row.root)
	end
end

local function arm_menu(view, row)
	ui.on_click(row.root, function()
		show_buff_menu(view, row)
	end)
	ui.on_pointer_release(row.root, "right", function()
		local effect = row.entry and row.entry.effect
		if effect and M.offers_cancel(effect) then
			return
		end
		show_buff_menu(view, row)
	end)
end

local function make_rows(view, host, count, with_menu)
	local rows = {}
	for _ = 1, count do
		local loaded = ui.load("library://notum.ndgui-lib/watch_row.xml")
		ui.add(host, loaded)
		local row = { root = ui.find(loaded, "buff_row"), token = 0 }
		for _, name in ipairs({ "buff_track", "buff_fill", "buff_icon", "buff_name", "buff_time" }) do
			row[name] = ui.find(loaded, name)
		end
		ui.visible(row.root, false)
		if with_menu then
			arm_menu(view, row)
		end
		rows[#rows + 1] = row
	end
	return rows
end

local function per_line(inner)
	return math.max(1, math.min(ICONS_PER_LINE, inner // ICON_STEP))
end

local function icon_line_count(view, inner)
	return math.min(ICON_LINES, math.ceil(#(view.icon_data or {}) / per_line(inner)))
end

local function render_alert(view, now)
	if not view.watch_alert then
		return
	end
	local show = view.alerts_on and view.mode == "watch"
	local top
	if show then
		local list = alerts({
			health = view.health, max_health = view.max_health, nano = view.nano, max_nano = view.max_nano,
			effects = view.you_effects, sampled = view.sample_at, debuffs = view.debuff_hits, quiet = view.quiet,
		}, now)
		top = list[1]
	end
	ui.visible(view.watch_alert, top ~= nil)
	if top then
		ui.text(view.watch_alert, top.text)
		ui.text_color(view.watch_alert, ALERT_COLOR[top.level] or ALERT_COLOR.info)
	end
	view.alert_on = top ~= nil
end

local function inner_width(view)
	return (view.watch_w or 250) - CONTENT_SIDES - BORDERS
end

local function window_height(view)
	local inner = inner_width(view)
	local lines = icon_line_count(view, inner)
	local h = (view.alert_on and (ALERT_H + 2) or 0) + HEAD_H
		+ math.min(#(view.you_data or {}), MAX_YOU) * ROW_H + lines * ICON_STEP + (lines > 0 and 2 or 0)
	if #(view.you_data or {}) == 0 and lines == 0 then
		h = (view.alert_on and (ALERT_H + 2) or 0) + HEAD_H + EMPTY_H
	end
	h = h + GAP + HEAD_H
	h = h + (#(view.target_data or {}) > 0 and math.min(#view.target_data, MAX_TARGET) * ROW_H or EMPTY_H)
	return TITLE_ENDS + BORDERS + h + 4
end

local function heads(view, inner)
	ui.size(view.you_head, inner, HEAD_H)
	ui.size(view.target_head, inner, HEAD_H)
	ui.size(view.you_empty, inner, EMPTY_H)
	ui.size(view.target_empty, inner, EMPTY_H)
	ui.size(view.watch_alert, inner, ALERT_H)
	ui.visible(view.you_empty, #(view.you_data or {}) == 0 and #(view.icon_data or {}) == 0)
	ui.visible(view.target_empty, #(view.target_data or {}) == 0)
	local on_self = view.target_name ~= nil and (view.target_is_self or (view.self_id ~= nil and view.target_id == view.self_id))
	if on_self then
		ui.text(view.target_head, "ON YOURSELF")
		ui.text(view.target_empty, "Same as above.")
	elseif view.target_name then
		ui.text(view.target_head, "ON " .. string.upper(view.target_name))
		ui.text(view.target_empty, "Nothing of yours on it.")
	else
		ui.text(view.target_head, "ON TARGET")
		ui.text(view.target_empty, "No target.")
	end
end

local function paint_icons(view, now, inner)
	local per = per_line(inner)
	local lines = icon_line_count(view, inner)
	for line = 1, ICON_LINES do
		ui.visible(view.icon_lines[line], line <= lines)
	end
	for _, cell in ipairs(view.icon_cells) do
		local entry
		if not ui.in_combat() then
			if cell.column <= per and cell.line <= lines then
				entry = view.icon_data[(cell.line - 1) * per + cell.column]
			end
		elseif (cell.token or 0) ~= 0 then
			entry = lookup(view, cell.token)
		end
		ui.visible(cell.root, entry ~= nil)
		cell.entry = entry
		if entry then
			local effect = entry.effect
			local token = token_of(effect)
			if cell.shown ~= token then
				cell.shown = token
				ui.icon(cell.slot, effect.icon or 0)
				ui.content(cell.slot, (effect.icon or 0) ~= 0)
			end
			if not ui.in_combat() and cell.token ~= token then
				cell.token = token
				pcall(ui.bind, cell.root, token)
				M.bind_cancel(cell.root, effect)
				M.fill_menu(view, cell.root, entry)
				cell.menu_token = token
			end
			local remain = left(effect, view.sample_at, now)
			local hint = M.offers_cancel(effect) and "Right-click: cancel\nLeft-click: pin / hide" or "Right-click: pin / hide"
			local tip = effect_tooltip(effect, remain, hint)
			if cell.tip ~= tip then
				cell.tip = tip
				ui.tooltip(cell.root, tip)
			end
		elseif not ui.in_combat() then
			cell.token, cell.menu_token, cell.shown = 0, nil, nil
			pcall(ui.bind, cell.root, 0)
			M.bind_cancel(cell.root, nil)
		end
	end
end

local function paint_rows(view, rows, data, sampled, now, inner, mine, with_menu)
	for index, row in ipairs(rows) do
		local entry
		if ui.in_combat() then
			if (row.token or 0) ~= 0 then
				entry = lookup(view, row.token)
			end
		else
			entry = data[index]
		end
		render_row(row, entry, sampled, now, inner, mine)
		if not ui.in_combat() then
			bind_slot(view, row, entry, with_menu)
		end
	end
end

function M.paint(view, now)
	if not view.you_rows then
		return
	end
	local inner = inner_width(view)
	render_alert(view, now)
	heads(view, inner)
	paint_rows(view, view.you_rows, view.you_data, view.sample_at, now, inner, false, true)
	paint_icons(view, now, inner)
	paint_rows(view, view.target_rows, view.target_data, view.target_sampled, now, inner, true, false)
end

local function wrap_target(effects)
	local list = {}
	for _, effect in ipairs(effects or {}) do
		list[#list + 1] = { effect = effect, hostile = effect.hostile == true }
	end
	return list
end

function M.split(view, now)
	local on_self = view.target_name ~= nil and (view.target_is_self or (view.self_id ~= nil and view.target_id == view.self_id))
	view.you_data, view.icon_data = split_you(view.you_effects, view.sample_at, now, {
		warn = view.warn, pinned = view.pinned, hidden = view.hidden, quiet = view.quiet,
		all_rows = view.all_rows, max_rows = MAX_YOU,
	})
	view.target_data = on_self and {} or on_target(view.target_effects, view.self_id, view.target_sampled, now)
	view.target_wrapped = wrap_target(view.target_effects)
end

function M.note_sample(view, now)
	if view.entries == view.noted then
		return
	end
	local previous, sampled_at = {}, view.sample_at
	for _, effect in ipairs(view.you_effects or {}) do
		local token = effect.token or effect.reference or 0
		if token ~= 0 then
			previous[token] = effect
		end
	end
	view.noted = view.entries
	view.sample_at = now
	view.you_effects = {}
	for _, entry in ipairs(view.entries or {}) do
		local effect = M.adapt(entry)
		local prior = previous[effect.token or 0]
		if prior then
			effect = M.settle(prior, sampled_at, now, effect)
		end
		view.you_effects[#view.you_effects + 1] = effect
	end
	-- The view is created with an empty entries table. That one is not a sample.
	-- The first ncu_apply establishes which debuffs are already on you.
	local fresh = {}
	if view.sample_ready then
		fresh, view.debuff_refs = new_debuffs(view.debuff_refs, view.you_effects)
	else
		_, view.debuff_refs = new_debuffs(nil, view.you_effects)
		if view.bootstrap and view.entries ~= view.bootstrap then
			view.sample_ready = true
		end
	end
	view.debuff_hits = view.debuff_hits or {}
	for _, effect in ipairs(fresh) do
		view.debuff_hits[#view.debuff_hits + 1] = { name = effect.name or "Debuff", at = now }
	end
	while #view.debuff_hits > 4 do
		table.remove(view.debuff_hits, 1)
	end
end

function M.refresh(view, now, from_layout)
	now = now or ui.time()
	M.note_sample(view, now)
	if not ui.in_combat() then
		M.split(view, now)
	end
	if not view.frame then
		return
	end
	render_alert(view, now)
	local height = window_height(view)
	local width = view.watch_w or 250
	if from_layout then
		view.laid_h = height
		ui.limits(view.frame.root, BUFF_MIN_W, height, BUFF_MAX_W, height)
		ui.request_size(view.frame.root, width, height)
		view.frame:fit_title(width, true)
		view.frame:fit_content(width, height)
		M.paint(view, now)
		return
	end
	-- A tick that needs a new height re-enters layout. Combat keeps the last height.
	if ui.in_combat() or view.laid_h == height then
		M.paint(view, now)
		return
	end
	view.laid_h = height
	view.frame:resize(width, height)
end

function M.layout(view, window, width, height)
	view.frame = window
	local w = math.max(BUFF_MIN_W, math.min(BUFF_MAX_W, math.floor(width or view.watch_w or 250)))
	if w ~= view.watch_w and not ui.in_combat() then
		set_pref("NdguiNcuWatchWidth", tostring(w), "int")
	end
	view.watch_w = w
	M.refresh(view, ui.time(), true)
end

function M.sync(view)
	M.refresh(view, ui.time(), false)
end

function M.initial_mode(mode)
	if pref("NdguiNcuWatch", "false") == "true" then
		return "watch"
	end
	return mode
end

function M.apply_mode(view)
	local on = view.mode == "watch"
	set_pref("NdguiNcuWatch", tostring(on), "bool")
	if view.frame and view.watch_index then
		pcall(ui.menu.checked, view.frame.icon, view.watch_index, on)
		pcall(ui.menu.visible, view.frame.icon, view.watch_options_index, on)
	end
	if view.watch_host then
		ui.visible(view.watch_host, on)
	end
end

function M.present(view)
	M.apply_mode(view)
end

local function collection_for(update)
	for _, collection in ipairs(update.data or {}) do
		return collection
	end
end

local function mark_warn(view)
	for index, seconds in ipairs(WARN_CHOICES) do
		pcall(ui.menu.checked, view.watch_options, index, view.warn == seconds)
	end
end

local function set_warn(view, seconds)
	if ui.in_combat() then
		return
	end
	view.warn = seconds
	set_pref("NdguiNcuWatchWarn", tostring(seconds), "int")
	mark_warn(view)
	M.refresh(view, ui.time(), false)
end

function M.contribute(view, menu)
	view.pinned = read_set("NdguiNcuWatchPinned")
	view.hidden = read_set("NdguiNcuWatchHidden")
	view.quiet = read_set("NdguiNcuWatchQuiet")
	view.warn = tonumber(pref("NdguiNcuWatchWarn", "")) or WARN_DEFAULT
	view.all_rows = pref("NdguiNcuWatchAllRows", "true") ~= "false"
	view.alerts_on = pref("NdguiNcuWatchAlerts", "true") ~= "false"
	view.watch_w = tonumber(pref("NdguiNcuWatchWidth", "")) or 250
	view.you_effects, view.you_data, view.icon_data = {}, {}, {}
	view.target_effects, view.target_data, view.target_wrapped = {}, {}, {}
	view.debuff_hits = {}
	view.sample_at, view.target_sampled = 0, 0
	view.bootstrap = view.entries

	local host = ui.load("library://notum.ndgui-lib/watch_host.xml")
	local stack = ui.find(view.content, "ncu_content_root")
	ui.add(stack or view.content, host)
	view.watch_host = ui.find(host, "watch_host")
	view.watch_alert = ui.find(host, "watch_alert")
	view.you_head = ui.find(host, "you_head")
	view.you_empty = ui.find(host, "you_empty")
	view.target_head = ui.find(host, "target_head")
	view.target_empty = ui.find(host, "target_empty")
	view.you_rows = make_rows(view, ui.find(host, "you_rows"), MAX_YOU, true)
	view.target_rows = make_rows(view, ui.find(host, "target_rows"), MAX_TARGET, false)

	local icons_host = ui.find(host, "you_icons")
	view.icon_lines, view.icon_cells = {}, {}
	for line = 1, ICON_LINES do
		local loaded = ui.load("library://notum.ndgui-lib/watch_line.xml")
		ui.add(icons_host, loaded)
		view.icon_lines[line] = ui.find(loaded, "icon_line")
		ui.visible(view.icon_lines[line], false)
		for column = 1, ICONS_PER_LINE do
			local cell_view = ui.load("library://notum.ndgui-lib/watch_icon.xml")
			ui.add(view.icon_lines[line], cell_view)
			local cell = {
				root = ui.find(cell_view, "icon_cell"), slot = ui.find(cell_view, "icon_slot"),
				line = line, column = column, token = 0,
			}
			ui.opacity(cell.slot, ICON_OPACITY)
			ui.visible(cell.root, false)
			arm_menu(view, cell)
			view.icon_cells[#view.icon_cells + 1] = cell
		end
	end

	local options = ui.load("library://notum.ndgui-lib/watch_menu.xml")
	ui.add(stack or view.content, options)
	view.watch_options = ui.find(options, "watch_options")
	ui.visible(view.watch_options, false)
	for _, seconds in ipairs(WARN_CHOICES) do
		local label = seconds < 60 and ("Warn under " .. seconds .. " s")
			or seconds == 60 and "Warn under 1 min" or "Warn under 5 min"
		local choice = seconds
		ui.menu.add(view.watch_options, label, view.warn == choice, function()
			set_warn(view, choice)
		end)
	end
	ui.menu.add(view.watch_options, "Show every buff as a row", view.all_rows, function()
		if ui.in_combat() then
			return
		end
		view.all_rows = not view.all_rows
		set_pref("NdguiNcuWatchAllRows", tostring(view.all_rows), "bool")
		pcall(ui.menu.checked, view.watch_options, 4, view.all_rows)
		M.refresh(view, ui.time(), false)
	end)
	ui.menu.add(view.watch_options, "Show hidden buffs again", false, function()
		if ui.in_combat() then
			return
		end
		view.hidden, view.quiet = {}, {}
		write_set("NdguiNcuWatchHidden", view.hidden)
		write_set("NdguiNcuWatchQuiet", view.quiet)
		M.refresh(view, ui.time(), false)
	end)
	ui.menu.add(view.watch_options, "Alerts in this window", view.alerts_on, function()
		if ui.in_combat() then
			return
		end
		view.alerts_on = not view.alerts_on
		set_pref("NdguiNcuWatchAlerts", tostring(view.alerts_on), "bool")
		pcall(ui.menu.checked, view.watch_options, 6, view.alerts_on)
		M.refresh(view, ui.time(), false)
	end)

	menu[#menu + 1] = {
		label = "Buff Watch",
		checked = view.mode == "watch",
		invoke = function()
			view:set_mode(view.mode == "watch" and "grid" or "watch")
		end,
	}
	view.watch_index = #menu
	menu[#menu + 1] = { label = "Buff Watch options", submenu = view.watch_options }
	view.watch_options_index = #menu
	ui.visible(view.watch_host, view.mode == "watch")

	view.watch_next = 0
	ui.on_update(function(now)
		if view.mode ~= "watch" then
			return
		end
		now = now or ui.time()
		if now < view.watch_next then
			return
		end
		view.watch_next = now + 250
		M.refresh(view, now, false)
	end)

	pcall(function()
		game.character.subscribe("self", "", function(_, character)
			if not character then
				return
			end
			if view.self_id ~= character.id then
				view.self_id = character.id
			end
			view.health, view.max_health = character.health, character.max_health
			view.nano, view.max_nano = character.nano, character.max_nano
			if view.mode == "watch" then
				M.refresh(view, ui.time(), false)
			end
		end)
		game.character.subscribe("target", "", function(_, character)
			view.target_name = character and character.name or nil
			view.target_id = character and character.id or nil
			view.target_is_self = character and character.is_self == true or false
			if view.mode == "watch" then
				M.refresh(view, ui.time(), false)
			end
		end)
		game.effects.subscribe("target", function(update)
			local collection = collection_for(update)
			view.target_effects = collection and collection.effects or {}
			view.target_sampled = update.sampled_at_ms or ui.time()
			if view.mode == "watch" then
				M.refresh(view, ui.time(), false)
			end
		end)
	end)
end

return M
