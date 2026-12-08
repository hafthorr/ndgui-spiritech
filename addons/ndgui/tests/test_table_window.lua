-- Shop list window: a long catalog keeps one screen of rows, and scrolling rebinds them.
-- Run: lua5.4 tests/test_table_window.lua
local here = ((arg[0] or ""):gsub("\\", "/"):match("^(.*)/tests/[^/]+$") or ".")
package.path = here .. "/tests/?.lua;" .. package.path
local Mock = require("mock_host")
local addons = here .. "/.."
local core = here .. "/../../Packages/Core"
local fail = 0
local function check(cond, msg)
	print((cond and "PASS " or "FAIL ") .. msg)
	if not cond then fail = fail + 1 end
end

local fork = assert(io.open(here .. "/tools/fork_windows.py", "rb")):read("a")
check(fork:find("window = true", 1, true) ~= nil, "trade list opts into a windowed table")
check(fork:find("if not laid_out then", 1, true) ~= nil, "trade_apply does not fill the list again after layout")
local generator = assert(io.open(here .. "/tools/lib_table.py", "rb")):read("a")
check(generator:find("keys[entry] = policy.value(entry)", 1, true) ~= nil, "sort keys are computed once per entry")
check(generator:find("ui.limits(pad, 0, 0, -1, -1)", 1, true) == nil,
	"pads do not pair a finite minimum with a content-driven maximum")
check(generator:find("PAD_EXTENT = 16384", 1, true) ~= nil, "pad geometry stays inside the host extent")

local H = Mock.new(addons, core, { width = 400, height = 300, loose = true })
local scroll = 0
H.env.ui.scroll_offset = function() return scroll end
H.env.ui.enabled = function(view, on) view.enabled = on end
local EXTENT = 16384
local function finite(n)
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end
-- The host: -1 is content-driven, and only legal when that whole axis is -1.
-- Any other size is finite and inside the extent. Minimum cannot exceed maximum.
local function axis(min_v, max_v)
	if min_v == -1 or max_v == -1 then
		return min_v == -1 and max_v == -1
	end
	return finite(min_v) and finite(max_v) and min_v >= 0 and max_v <= EXTENT and min_v <= max_v
end
function H.env.ui.limits(view, min_w, min_h, max_w, max_h)
	assert(view, "limits nil")
	assert(axis(min_w, max_w) and axis(min_h, max_h),
		string.format("limits rejected: %s %s %s %s", tostring(min_w), tostring(min_h), tostring(max_w), tostring(max_h)))
	view.min_w, view.min_h, view.max_w, view.max_h = min_w, min_h, max_w, max_h
end
function H.env.ui.size(view, w, h)
	assert(view, "size nil")
	local function side(n)
		return n == -1 or (finite(n) and n >= 0 and n <= EXTENT)
	end
	assert(side(w) and side(h), string.format("size rejected: %s %s", tostring(w), tostring(h)))
	view.w, view.h = w, h
end
local factory = assert(loadfile(addons .. "/ndgui-lib/lua/table.lua", "t", H.env))
local Table = assert(factory())
local host = H.env.ui.shared_layout("table.xml")
local cols = {
	{
		id = "name",
		title = "Name",
		width = 120,
		text = function(entry) return entry end,
		value = function(entry) return string.lower(entry) end,
	},
}
local plain = Table.create({
	host = host,
	columns = cols,
	binding = function(entry) return entry end,
	preference = "plain",
})
local few = {}
for i = 1, 30 do few[i] = string.format("w%04d", i) end
plain:show(few)
check(#plain.rows == 30 and plain.pad_before == nil, "a short list still builds every row")

local shop = Table.create({
	host = H.env.ui.shared_layout("table.xml"),
	columns = cols,
	binding = function(entry) return entry end,
	preference = "shop",
	window = true,
	default_sort = "name",
})
local catalog = {}
for i = 1, 200 do catalog[i] = string.format("w%04d", i) end
local calls = 0
local real = cols[1].value
cols[1].value = function(entry)
	calls = calls + 1
	return real(entry)
end
shop:show(catalog)
local pool = #shop.rows
check(pool > 0 and pool < #catalog, "a long list builds a screen of rows, not the catalog (" .. pool .. ")")
check(shop.pad_before and shop.pad_after and shop.pad_before.enabled == false, "pads hold the scroll height and do not take clicks")
check(#shop.host.kids == pool + 2 and shop.host.kids[1] == shop.pad_before and shop.host.kids[pool + 2] == shop.pad_after,
	"pads sit outside the row widgets")
check(shop.rows[1].cells[1].value.text == "w0001", "the window starts at the first item")
check(calls == #catalog, "the sort reads each value once (" .. calls .. " calls for " .. #catalog .. " items)")
scroll = pool * 19
local before = #H.updates
H.updates[#H.updates]()
check(#shop.rows == pool, "scrolling does not build more rows")
check(shop.rows[1].cells[1].value.text == string.format("w%04d", pool + 1),
	"scrolling rebinds the window: " .. tostring(shop.rows[1].cells[1].value.text))
check(#H.updates == before, "the scroll watcher is registered once")
shop:clear()
check(shop.pad_before == nil and #shop.rows == 0, "clearing the list drops the pads and the rows")

local function pad_sum(list)
	local total = 0
	for _, pad in ipairs(list or {}) do
		check(pad.min_w == -1 and pad.max_w == -1 and pad.min_h == pad.h and pad.max_h == pad.h and pad.h <= EXTENT,
			"pad axis is legal (" .. tostring(pad.h) .. ")")
		total = total + pad.h
	end
	return total
end
local function kids_in_order(list)
	local kids = list.host.kids
	local nbefore, nrows = #list.pads_before, #list.rows
	if #kids ~= nbefore + nrows + #list.pads_after then
		return false
	end
	for index, pad in ipairs(list.pads_before) do
		if kids[index] ~= pad then return false end
	end
	for index, row in ipairs(list.rows) do
		if kids[nbefore + index] ~= row.root then return false end
	end
	for index, pad in ipairs(list.pads_after) do
		if kids[nbefore + nrows + index] ~= pad then return false end
	end
	return true
end

local long = Table.create({
	host = H.env.ui.shared_layout("table.xml"),
	columns = cols,
	binding = function(entry) return entry end,
	preference = "long",
	window = true,
	default_sort = "name",
})
local big = {}
for i = 1, 2000 do big[i] = string.format("w%04d", i) end
scroll = 0
long:show(big)
local long_pool = #long.rows
local gap = (2000 - long_pool) * 19
check(long_pool > 0 and long_pool < #big, "a 2000-item shop still builds one screen (" .. long_pool .. ")")
check(#long.pads_after > 1 and pad_sum(long.pads_before) == 0 and pad_sum(long.pads_after) == gap,
	"the gap below the window is split across pads and still totals " .. gap)
check(kids_in_order(long), "before pads, rows, then after pads")
check(long.rows[1].cells[1].value.text == "w0001", "the long window starts at the first item")
scroll = gap
H.updates[#H.updates]()
check(#long.rows == long_pool, "scrolling a long shop does not build more rows")
check(pad_sum(long.pads_before) == gap and pad_sum(long.pads_after) == 0, "the gap moves above the window")
check(kids_in_order(long), "a rebuilt pad run keeps before, rows, after")
check(long.rows[long_pool].cells[1].value.text == "w2000",
	"the last item is reachable: " .. tostring(long.rows[long_pool].cells[1].value.text))

if fail > 0 then
	print(fail .. " failed")
	os.exit(1)
end
print("ok")
