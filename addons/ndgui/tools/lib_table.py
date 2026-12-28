"""Build ndgui-lib/lua/table.lua: Core's table.lua with the column menu on every list.

Run from the ndgui folder:  python tools/lib_table.py
Since client 0.3 Core moves and hides columns itself (drag a header, or right-click it: the columns to
show + Move Left / Move Right; order and widths in <preference>.col_id / .col_width, hidden ones in
.col_hidden), but only for tables that pass column_menu (Inventory, bank, bags). This build turns that
on for every table, and carries over what older ndGUI saved: hidden ids as ",id,id," text (0.2.9 and
older) and the column order as <preference>.col_order (0.2.x). A column with starts_hidden is off
until that window's saved columns already name it; the id is stored so turning it on stays on.
Every ndgui-* package that used
ui.require("core.table") is pointed at ui.require("notum.ndgui-lib/table") (fork_windows.py /
fork_hud.py do the same on regeneration). Re-run after a client update.
"""
import glob, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ADDONS = os.path.normpath(os.path.join(HERE, "..", ".."))
CORE = os.path.normpath(os.path.join(ADDONS, "..", "Packages", "Core", "table.lua"))
OUT = os.path.join(ADDONS, "ndgui-lib", "lua", "table.lua")

OLD_REQ, NEW_REQ = 'ui.require("core.table")', 'ui.require("notum.ndgui-lib/table")'

MIGRATE = '''	-- ndGUI: settings saved by older ndGUI, rewritten once in the stock format
	local function ndgui_migrate(options)
		local key = options.preference or "listview_config"
		local function text(name)
			local ok, value = pcall(ui.preference.read, key .. name)
			return ok and type(value) == "string" and value or ""
		end
		-- hidden columns as ",id,id," text (ndGUI 0.2.9 and older)
		if not pcall(Preferences.read_array, key .. ".col_hidden", "text") then
			local ids = {}
			for id in text(".col_hidden"):gmatch("[^,]+") do
				ids[#ids + 1] = id
			end
			pcall(Preferences.write_array, key .. ".col_hidden", ids, "text")
		end
		-- column order as ",id,id," text (ndGUI 0.2.x) -> the stock col_id / col_width arrays
		local order = text(".col_order")
		if order ~= "" then
			local ok_ids, ids = pcall(Preferences.read_array, key .. ".col_id", "text")
			local ok_widths, widths = pcall(Preferences.read_array, key .. ".col_width", "float")
			local width_of = {}
			if ok_ids and ok_widths then
				for index, id in ipairs(ids) do
					width_of[id] = widths[index]
				end
			end
			local known, used, new_ids, new_widths = {}, {}, {}, {}
			for _, column in ipairs(options.columns) do
				known[column.id] = column
			end
			local function place(id)
				if known[id] and not used[id] then
					used[id] = true
					new_ids[#new_ids + 1] = id
					new_widths[#new_widths + 1] = width_of[id] or known[id].width
				end
			end
			for id in order:gmatch("[^,]+") do
				place(id)
			end
			for _, column in ipairs(options.columns) do
				place(column.id)
			end
			pcall(Preferences.write_array, key .. ".col_id", new_ids, "text")
			pcall(Preferences.write_array, key .. ".col_width", new_widths, "float")
			pcall(ui.preference.write, key .. ".col_order", "", "text")
		end
	end

	-- Off until this window's saved columns name it. The id is stored in col_id so a later show
	-- is not treated as a first open and hidden again.
	function Table:quiet_columns(ids, widths)
		local named = {}
		for _, id in ipairs(ids) do
			named[id] = true
		end
		local hidden = Preferences.read_array(self.preference .. ".col_hidden", "text")
		for _, id in ipairs(hidden) do
			named[id] = true
		end
		local fresh = false
		for _, column in ipairs(self.columns) do
			if column.starts_hidden and column.title ~= "" and not named[column.id] then
				hidden[#hidden + 1] = column.id
				ids[#ids + 1] = column.id
				widths[#widths + 1] = column.width
				named[column.id] = true
				fresh = true
			end
		end
		-- The numeric Slot column saved width 48. Names need the new default.
		local widened = false
		for index, id in ipairs(ids) do
			if id == "slot" and widths[index] == 48 then
				for _, column in ipairs(self.columns) do
					if column.id == "slot" and (column.width or 0) > 48 then
						widths[index] = column.width
						widened = true
					end
				end
			end
		end
		if fresh or widened then
			Preferences.write_array(self.preference .. ".col_hidden", hidden, "text")
			Preferences.write_array(self.preference .. ".col_id", ids, "text")
			Preferences.write_array(self.preference .. ".col_width", widths, "float")
		end
		return ids, widths
	end

	function Table.create(options)
		options.column_menu = options.column_menu ~= false -- ndGUI: the column menu on every list
		ndgui_migrate(options)
'''

# One screen of rows. A shop catalog is sorted in full and only this many widgets are built,
# recycled as the list scrolls. Past this, one trade_apply crosses the client's instruction budget.
WINDOW = r'''
	local WINDOW_CAP = 64
	-- The host rejects a widget taller than this ("UI geometry must be finite and within the supported extent").
	local PAD_EXTENT = 16384

	-- Width is content-driven on both sides. Height is one finite size on both sides, never above the extent.
	function Table:size_pad(pad, height)
		if height < 0 then
			height = 0
		end
		if height > PAD_EXTENT then
			height = PAD_EXTENT
		end
		ui.limits(pad, -1, height, -1, height)
		ui.size(pad, -1, height)
	end

	function Table:make_pad()
		local pad = ui.shared_layout("table_row_silent.xml")
		ui.enabled(pad, false)
		self:size_pad(pad, 0)
		return pad
	end

	-- Pieces of at most PAD_EXTENT that add up to the gap. One widget cannot hold a long shop.
	function Table:gap_chunks(pixels)
		if pixels < 0 then
			pixels = 0
		end
		local chunks = {}
		repeat
			local height = pixels
			if height > PAD_EXTENT then
				height = PAD_EXTENT
			end
			chunks[#chunks + 1] = height
			pixels = pixels - height
		until pixels <= 0
		return chunks
	end

	function Table:drop_list(list)
		if not list then
			return
		end
		for _, pad in ipairs(list) do
			ui.destroy(pad)
		end
	end

	function Table:drop_pads()
		self:drop_list(self.pads_before)
		self:drop_list(self.pads_after)
		self.pads_before, self.pads_after = nil, nil
		self.pad_before, self.pad_after = nil, nil
	end

	function Table:stop_window()
		self:drop_pads()
		self.window_start = nil
		if self.window_tracking then
			self.window_tracking = false
			ui.stop_updates()
		end
	end

	function Table:window_count(total)
		local height = ui.height(self.drop_host)
		if type(height) ~= "number" or height < self.row_height then
			height = self.row_height * 12
		end
		local count = math.ceil(height / self.row_height) + 2
		if count > WINDOW_CAP then
			count = WINDOW_CAP
		end
		if count > total then
			count = total
		end
		if count < 1 then
			count = 1
		end
		return count
	end

	-- nil: materialize every entry. Otherwise the visible slice, with pads holding the scroll height.
	function Table:open_window(ordered)
		if not self.options.window or self.options.stable then
			return nil
		end
		local count = self:window_count(#ordered)
		if #ordered <= count then
			self:stop_window()
			return nil
		end
		local offset = ui.scroll_offset(self.drop_host)
		if type(offset) ~= "number" or offset < 0 then
			offset = 0
		end
		local start = math.floor(offset / self.row_height)
		local max_start = #ordered - count
		if start > max_start then
			start = max_start
		end
		if start < 0 then
			start = 0
		end
		local before_chunks = self:gap_chunks(start * self.row_height)
		local after_chunks = self:gap_chunks((#ordered - start - count) * self.row_height)
		local pads_match = self.pads_before and #self.pads_before == #before_chunks
			and self.pads_after and #self.pads_after == #after_chunks
		if not pads_match or #self.rows ~= count then
			self:drop_pads()
			while #self.rows > 0 do
				ui.destroy(self.rows[#self.rows].root)
				self.rows[#self.rows] = nil
			end
			self.pads_before = {}
			for index = 1, #before_chunks do
				local pad = self:make_pad()
				self.pads_before[index] = pad
				ui.add(self.host, pad)
			end
			self.pad_before = self.pads_before[1]
			while #self.rows < count do
				self.rows[#self.rows + 1] = self:create_row()
			end
			self.pads_after = {}
			for index = 1, #after_chunks do
				local pad = self:make_pad()
				self.pads_after[index] = pad
				ui.add(self.host, pad)
			end
			self.pad_after = self.pads_after[1]
		end
		for index, height in ipairs(before_chunks) do
			self:size_pad(self.pads_before[index], height)
		end
		for index, height in ipairs(after_chunks) do
			self:size_pad(self.pads_after[index], height)
		end
		local slice = {}
		for index = 1, count do
			slice[index] = ordered[start + index]
		end
		self.window_start = start
		if not self.window_tracking then
			self.window_tracking = true
			ui.on_update(function()
				if not self.window_tracking or not self.cached_order then
					return
				end
				local next_offset = ui.scroll_offset(self.drop_host)
				if type(next_offset) ~= "number" or next_offset < 0 then
					next_offset = 0
				end
				local count = self:window_count(#self.cached_order)
				if math.floor(next_offset / self.row_height) ~= self.window_start or count ~= #self.rows then
					self:show(self.entries, self.cached_order)
				end
			end)
		end
		return slice
	end

'''

ORDERED_OLD = '''	function Table.ordered(entries, policy)
		local ordered, positions = {}, {}
		for index, entry in ipairs(entries) do
			ordered[index], positions[entry] = entry, index
		end
		table.sort(ordered, function(left, right)
			if policy.group then
				local group = policy.group(left, right)
				if group ~= 0 then
					return group < 0
				end
			end
			if policy.value then
				local a, b = policy.value(left), policy.value(right)
				if a ~= b then
					if policy.descending then
						return a > b
					end
					return a < b
				end
			end
'''

ORDERED_NEW = '''	function Table.ordered(entries, policy)
		local ordered, positions, keys = {}, {}, nil
		for index, entry in ipairs(entries) do
			ordered[index], positions[entry] = entry, index
		end
		-- Once per entry. The comparison used to call value again for every pair.
		if policy.value then
			keys = {}
			for _, entry in ipairs(entries) do
				keys[entry] = policy.value(entry)
			end
		end
		table.sort(ordered, function(left, right)
			if policy.group then
				local group = policy.group(left, right)
				if group ~= 0 then
					return group < 0
				end
			end
			if keys then
				local a, b = keys[left], keys[right]
				if a ~= b then
					if policy.descending then
						return a > b
					end
					return a < b
				end
			end
'''

SHOW_OLD = '''	function Table:show(entries, ordered)
		self.entries = entries
		ordered = ordered or self:order(entries)
		local locked = ui.in_combat()
'''

SHOW_NEW = '''	function Table:show(entries, ordered)
		self.entries = entries
		ordered = ordered or self:order(entries)
		self.cached_order = ordered
		local locked = ui.in_combat()
'''

UNLOCKED_OLD = '''		if not locked then
			if self.options.stable then
'''

UNLOCKED_NEW = '''		if not locked then
			local slice = self:open_window(ordered)
			if slice then
				ordered = slice
			end
			if self.options.stable then
'''

CLEAR_OLD = '''	function Table:clear()
		if ui.in_combat() then
			return
		end
		for _, row in ipairs(self.rows) do
'''

CLEAR_NEW = '''	function Table:clear()
		if ui.in_combat() then
			return
		end
		self:stop_window()
		self.cached_order = nil
		for _, row in ipairs(self.rows) do
'''


def build():
    code = open(CORE, encoding="utf-8").read()
    m = re.match(r'\s*ui\.define\("core\.table", function\(\)\n(.*)\nend\)\s*$', code, re.S)
    if not m:
        raise SystemExit("Core/table.lua changed shape: no ui.define(\"core.table\", ...) wrapper")
    body = m.group(1)
    anchor = "\tfunction Table.create(options)\n"
    for needed in (anchor, "if options.column_menu then\n\t\t\tself:column_menu()", "function Table:restore_order(",
                   "function Table:move_column(", 'Preferences.read_array(self.preference .. ".col_hidden"'):
        if body.count(needed) != 1:
            raise SystemExit("Core/table.lua is not the shape this ndGUI expects (" + needed.strip().splitlines()[0] +
                             "). Update the game first; if it is up to date, this ndGUI needs an update.")
    body = body.replace(anchor, MIGRATE)
    quiet_old = "\t\tself:restore_order(options.column_menu and ids or {})\n"
    quiet_new = (
        "\t\tif options.column_menu then\n"
        "\t\t\tids, widths = self:quiet_columns(ids, widths)\n"
        "\t\t\tsaved = {}\n"
        "\t\t\tfor index, id in ipairs(ids) do\n"
        "\t\t\t\tsaved[id] = widths[index]\n"
        "\t\t\tend\n"
        "\t\tend\n"
        + quiet_old
    )
    if body.count(quiet_old) != 1:
        raise SystemExit("Core/table.lua is not the shape this ndGUI expects (restore_order).")
    body = body.replace(quiet_old, quiet_new)
    show_at = "\tfunction Table:show(entries, ordered)\n"
    for old, new, label in (
        (ORDERED_OLD, ORDERED_NEW, "ordered"),
        (SHOW_OLD, SHOW_NEW, "show"),
        (UNLOCKED_OLD, UNLOCKED_NEW, "unlocked show"),
        (CLEAR_OLD, CLEAR_NEW, "clear"),
    ):
        if body.count(old) != 1:
            raise SystemExit("Core/table.lua is not the shape this ndGUI expects (" + label + ").")
        body = body.replace(old, new)
    if body.count(show_at) != 1:
        raise SystemExit("Core/table.lua is not the shape this ndGUI expects (show anchor).")
    body = body.replace(show_at, WINDOW + show_at, 1)
    head = ("-- ndGUI: generated by ndgui/tools/lib_table.py from UI/Packages/Core/table.lua. Do not hand-edit.\n"
            "-- Core's column menu (show / hide, Move Left / Right, drag a header) on every table.\n"
            "-- Shop lists (window = true) keep one screen of rows. Sort keys are computed once.\n")
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    open(OUT, "w", encoding="utf-8", newline="\n").write(head + body + "\n")


def repoint():
    n = 0
    for path in glob.glob(os.path.join(ADDONS, "ndgui-*", "*.lua")):
        code = open(path, encoding="utf-8").read()
        if OLD_REQ in code:
            open(path, "w", encoding="utf-8", newline="\n").write(code.replace(OLD_REQ, NEW_REQ))
            n += 1
    return n


if __name__ == "__main__":
    build()
    print(f"lib table written; {repoint()} packages repointed")
