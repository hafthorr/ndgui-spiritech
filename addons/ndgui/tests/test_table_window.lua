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

local H = Mock.new(addons, core, { width = 400, height = 300, loose = true })
local scroll = 0
H.env.ui.scroll_offset = function() return scroll end
H.env.ui.enabled = function(view, on) view.enabled = on end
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

if fail > 0 then
	print(fail .. " failed")
	os.exit(1)
end
print("ok")
