-- Profession column data for the inventory list.
-- Run: lua5.4 tests/test_item_profession.lua
local here = ((arg[0] or ""):gsub("\\", "/"):match("^(.*)/tests/[^/]+$") or ".")
local fail = 0
local function check(cond, msg)
  print((cond and "PASS " or "FAIL ") .. msg)
  if not cond then fail = fail + 1 end
end

local P = assert(loadfile(here .. "/data/item_profession.lua"))()
check(P.of("NanoCrystal (Toothy Grin)", 116) == "Adventurer", "Toothy Grin is Adventurer")
check(P.of("Nano Crystal (Knowledge of Inferno)", 150) == "Adventurer", "Knowledge of Inferno is Adventurer")
check(P.of("Not a real item", 1) == "", "unknown item has no profession")

check(P.of("Blister Pack with Basic Defensive Screen", 4) == "Enforcer", "QL 4 blister is Enforcer")
check(P.of("Blister Pack with Basic Defensive Screen", 10) == "Enforcer", "QL between points keeps the lower profession")
check(P.of("Blister Pack with Basic Defensive Screen", 35) == "Engineer", "QL 35 blister is Engineer")
check(P.of("Blizzard Boots", 50) == "Enforcer/Shade/Martial Artist", "below the first QL uses that profession")
check(P.of("Blizzard Boots", 150) == "Enforcer/Shade/Martial Artist", "mid QL keeps the lower point")
check(P.of("Blizzard Boots", 180) == "", "QL 180 boots have no profession")

local curly = "NanoCrystal (A sergeant" .. string.char(226, 128, 153) .. "s knowledge)"
local raw = "NanoCrystal (A sergeant" .. string.char(146) .. "s knowledge)"
check(P.of(curly, 30) == "Soldier", "curly apostrophe matches")
check(P.of("NanoCrystal (A sergeant's knowledge)", 30) == "Soldier", "straight apostrophe matches")
check(P.of(raw, 30) == "Soldier", "cp1252 apostrophe matches")

check(P.key("NanoCrystal (Toothy Grin)", 116) == "adventurer", "sort key is the lower-case profession")
check(P.key("NanoCrystal (Toothy Grin)", 116) < P.key("Mortiig Beater of Misery", 105), "Adventurer sorts before Enforcer")
check(P.key("Not a real item", 1) > P.key("Zealot's Body Armor", 1), "an item with no profession sorts last")

local fork = assert(io.open(here .. "/tools/fork_windows.py", "rb")):read("a")
check(fork:find('id = \\"profession\\"', 1, true) ~= nil, "fork adds the Profession column")
check(fork:find('id = \\"slot\\"', 1, true) ~= nil, "fork adds the Slot column")
check(fork:find("entry.placement + 1", 1, true) ~= nil, "slot text counts from 1")
local _, hidden = fork:gsub("starts_hidden = true", "")
check(hidden == 2, "Profession and Slot start hidden")
check(fork:find('Script src="profession.lua"', 1, true) ~= nil, "fork loads profession.lua before the inventory script")
check(fork:find("item_profession.lua", 1, true) ~= nil, "fork copies the generated lookup")

print(fail == 0 and "ALL PASS" or ("FAILURES " .. fail))
os.exit(fail == 0 and 0 or 1)
