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

local S = assert(loadfile(here .. "/data/item_slot.lua"))()
check(S.of("Carbonum Breastplate", 1) == "Chest", "Carbonum Breastplate is Chest")
check(S.of("A Basic Chest Implant", 1) == "Implant Chest", "a chest implant is Implant Chest")
check(S.of("2 - 3 NCU Memory", 1) == "NCU", "NCU memory is NCU")
check(S.of("Night Vision Goggles", 1) == "HUD 3", "Night Vision Goggles are HUD 3")
check(S.of("Yalmaha XL - 29478", 200) == "HUD 1", "a Yalmaha is HUD 1")
check(S.of("Bitter Spirit of True Seeing", 1) == "Social Eyes", "True Seeing is Social Eyes")
check(S.of("Augmented Martial Artist Suit Sleeves", 1) == "Right Arm, Left Arm", "sleeves take both arms")
check(S.of("Knight Armor", 1) == "Back", "QL 1 Knight Armor is Back")
check(S.of("Knight Armor", 220) == "Chest", "QL 220 Knight Armor is Chest")
check(S.of("Bracelet of Arul Saba", 80) == "Left Wrist / Right Wrist", "Arul Saba names both wrists")
check(S.of("NanoCrystal (Toothy Grin)", 116) == "", "a nano crystal has no wear slot")
check(S.of("Not a real item", 1) == "", "unknown item has no slot")
check(S.key("Carbonum Breastplate", 1) == "chest", "sort key is the lower-case slot")
check(S.key("NanoCrystal (Toothy Grin)", 116) > S.key("Carbonum Breastplate", 1), "an item with no slot sorts last")

local fork = assert(io.open(here .. "/tools/fork_windows.py", "rb")):read("a")
check(fork:find('id = \\"profession\\"', 1, true) ~= nil, "fork adds the Profession column")
check(fork:find('id = \\"slot\\"', 1, true) ~= nil, "fork adds the Slot column")
check(fork:find("ItemSlot.of(entry.name, entry.quality)", 1, true) ~= nil, "slot text is the wear slot name")
check(fork:find("entry.placement + 1", 1, true) == nil, "slot text is no longer the bag index")
local _, hidden = fork:gsub("starts_hidden = true", "")
check(hidden == 2, "Profession and Slot start hidden")
check(fork:find('Script src="profession.lua"', 1, true) ~= nil, "fork loads profession.lua before the inventory script")
check(fork:find('Script src="slot.lua"', 1, true) ~= nil, "fork loads slot.lua before the inventory script")
check(fork:find("item_profession.lua", 1, true) ~= nil, "fork copies the generated profession lookup")
check(fork:find("item_slot.lua", 1, true) ~= nil, "fork copies the generated slot lookup")

print(fail == 0 and "ALL PASS" or ("FAILURES " .. fail))
os.exit(fail == 0 and 0 or 1)
