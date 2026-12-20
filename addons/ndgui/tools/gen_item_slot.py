#!/usr/bin/env python3
"""Build addons/ndgui/data/item_slot.lua from the client's item database.

InventorySlot has no equipment slot. Attribute 298 is the wear bitmask and
attribute 76 is the wear page. Re-run after a game update that changes items:

    python tools/gen_item_slot.py
"""
import os
import sqlite3
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "data", "item_slot.lua"))
DEFAULT_DB = os.path.normpath(os.path.join(
    HERE, "..", "..", "..", "..", "PRK-Spiritech", "client", "cd_image", "rdb.db",
))

# Wear-window names. Weapon-page HUD 1 is also the vehicle slot. Bit 0 is ignored:
# it is set on gems, ingots, and as an extra flag beside a real slot.
PAGES = {
    1: (
        (0x0002, "HUD 1"),
        (0x0004, "HUD 2"),
        (0x8000, "HUD 3"),
        (0x0008, "Utils 1"),
        (0x0010, "Utils 2"),
        (0x0020, "Utils 3"),
        (0x0040, "Right Hand"),
        (0x0080, "Deck"),
        (0x0100, "Left Hand"),
        (0x0200, "Deck 1"),
        (0x0400, "Deck 2"),
        (0x0800, "Deck 3"),
        (0x1000, "Deck 4"),
        (0x2000, "Deck 5"),
        (0x4000, "Deck 6"),
    ),
    2: (
        (0x0002, "Neck"),
        (0x0004, "Head"),
        (0x0008, "Back"),
        (0x0010, "Right Shoulder"),
        (0x0020, "Chest"),
        (0x0040, "Left Shoulder"),
        (0x0080, "Right Arm"),
        (0x0100, "Hands"),
        (0x0200, "Left Arm"),
        (0x0400, "Right Wrist"),
        (0x0800, "Legs"),
        (0x1000, "Left Wrist"),
        (0x2000, "Right Finger"),
        (0x4000, "Feet"),
        (0x8000, "Left Finger"),
    ),
    3: (
        (0x0002, "Implant Eyes"),
        (0x0004, "Implant Head"),
        (0x0008, "Implant Ears"),
        (0x0010, "Implant Right Arm"),
        (0x0020, "Implant Chest"),
        (0x0040, "Implant Left Arm"),
        (0x0080, "Implant Right Wrist"),
        (0x0100, "Implant Waist"),
        (0x0200, "Implant Left Wrist"),
        (0x0400, "Implant Right Hand"),
        (0x0800, "Implant Legs"),
        (0x1000, "Implant Left Hand"),
        (0x2000, "Implant Feet"),
    ),
    # Social spirits use the implant bit layout. The Wear social labels are the
    # clothing names, which do not match the items.
    5: (
        (0x0002, "Social Eyes"),
        (0x0004, "Social Head"),
        (0x0008, "Social Ears"),
        (0x0010, "Social Right Arm"),
        (0x0020, "Social Chest"),
        (0x0040, "Social Left Arm"),
        (0x0080, "Social Right Wrist"),
        (0x0100, "Social Waist"),
        (0x0200, "Social Left Wrist"),
        (0x0400, "Social Right Hand"),
        (0x0800, "Social Legs"),
        (0x1000, "Social Left Hand"),
        (0x2000, "Social Feet"),
    ),
}

# Compact labels when every slot in the group is set.
GROUPS = {
    1: (
        (0x8006, "HUD"),
        (0x0038, "Utils"),
        (0x7E00, "NCU"),
        (0x0140, "Both Hands"),
    ),
}

BODY = r"""
local S = {}

function S.of(name, quality)
	local row = data[name]
	if row == nil then
		return ""
	end
	if type(row) == "string" then
		return row
	end
	local ql = quality or 0
	local low, high
	local i = 1
	while i <= #row do
		local point, slot = row[i], row[i + 1]
		if point <= ql then
			low = slot
		end
		if high == nil and point >= ql then
			high = slot
		end
		i = i + 2
	end
	if low == nil then
		low = high
	end
	return low or ""
end

-- Empty sorts after every slot name, so a bank of nanos groups by slot.
function S.key(name, quality)
	local text = S.of(name, quality)
	if text == "" then
		return "\255"
	end
	return string.lower(text)
end

ItemSlot = S
return S
"""


def attributes(blob):
    count = struct.unpack_from("<i", blob, 16)[0] // 1009 - 1
    attrs, pos = {}, 20
    for _ in range(count):
        key, value = struct.unpack_from("<ii", blob, pos)
        pos += 8
        attrs[key] = value
    return attrs, pos


def name_of(blob, pos):
    key = struct.unpack_from("<i", blob, pos)[0]
    if key != 21:
        return None
    name_len, _desc_len = struct.unpack_from("<HH", blob, pos + 8)
    raw = blob[pos + 12:pos + 12 + name_len].split(b"\0")[0].strip()
    return raw or None


def as_text(raw):
    try:
        return raw.decode("utf-8")
    except UnicodeDecodeError:
        return raw.decode("cp1252")


def lua_bytes(raw):
    parts = ['"']
    for byte in raw:
        if byte == 92:
            parts.append("\\\\")
        elif byte == 34:
            parts.append('\\"')
        elif byte == 10:
            parts.append("\\n")
        elif byte == 13:
            parts.append("\\r")
        elif 32 <= byte < 127:
            parts.append(chr(byte))
        else:
            parts.append("\\%d" % byte)
    parts.append('"')
    return "".join(parts)


def lua_text(text):
    return lua_bytes(text.encode("utf-8"))


def lua_value(value):
    if isinstance(value, str):
        return lua_text(value)
    parts = []
    for piece in value:
        parts.append(str(piece) if isinstance(piece, int) else lua_text(piece))
    return "{" + ",".join(parts) + "}"


def slot_mask(value):
    if value is None:
        return 0
    if value < 0:
        value &= 0xFFFFFFFF
    return value & ~1


def label_of(page, mask):
    bits = PAGES.get(page)
    if not bits or not mask:
        return None
    hit = [(bit, name) for bit, name in bits if mask & bit]
    if not hit:
        return None
    used = 0
    for bit, _name in hit:
        used |= bit
    labels = []
    consumed = 0
    for group, name in GROUPS.get(page, ()):
        if used & group == group:
            labels.append(name)
            consumed |= group
    for bit, name in hit:
        if not (bit & consumed):
            labels.append(name)
    return ", ".join(labels)


def collapse(points):
    texts = [text for _ql, text in points]
    if len(set(texts)) == 1:
        return texts[0]
    flat = []
    for ql, text in points:
        flat.extend((ql, text))
    return flat


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_DB
    if not os.path.isfile(path):
        raise SystemExit("item database not found: " + path)
    db = sqlite3.connect(path)
    by_name = {}
    raw_of = {}
    for _item_id, blob in db.execute("select id, data from rdb_1000020"):
        if not blob or len(blob) < 40:
            continue
        try:
            attrs, pos = attributes(blob)
            raw = name_of(blob, pos)
        except struct.error:
            continue
        if not raw:
            continue
        text = label_of(attrs.get(76), slot_mask(attrs.get(298)))
        if not text:
            continue
        name = as_text(raw)
        ql = attrs.get(54) or 0
        by_name.setdefault(name, {}).setdefault(ql, set()).add(text)
        raw_of.setdefault(name, set()).add(raw)
    stored = {}
    aliases = {}
    for name, qls in by_name.items():
        points = []
        for ql in sorted(qls):
            points.append((ql, " / ".join(sorted(qls[ql]))))
        value = collapse(points)
        stored[name] = value
        for raw in raw_of[name]:
            if raw != name.encode("utf-8"):
                aliases[raw] = value
        straight = name.replace("\u2019", "'").replace("\u2018", "'")
        if straight != name:
            aliases[straight.encode("utf-8")] = value
    expect = {
        "Carbonum Breastplate": "Chest",
        "A Basic Chest Implant": "Implant Chest",
        "2 - 3 NCU Memory": "NCU",
        "Night Vision Goggles": "HUD 3",
        "Yalmaha XL - 29478": "HUD 1",
        "Bitter Spirit of True Seeing": "Social Eyes",
        "Augmented Martial Artist Suit Sleeves": "Right Arm, Left Arm",
    }
    for name, text in expect.items():
        if stored.get(name) != text:
            raise SystemExit(f"{name} resolved to {stored.get(name)!r}, expected {text!r}")
    if "NanoCrystal (Toothy Grin)" in stored:
        raise SystemExit("a nano crystal has a wear slot; the page or mask read changed")
    knight = stored.get("Knight Armor")
    if not isinstance(knight, list) or "Back" not in knight or "Chest" not in knight:
        raise SystemExit("Knight Armor did not keep its QL slot change")
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    lines = [
        "-- Item equipment slot by name and quality, for the inventory list.",
        "-- Generated by tools/gen_item_slot.py. Do not hand-edit.",
        "local data = {",
    ]
    for item in sorted(stored):
        lines.append(f"\t[{lua_text(item)}]={lua_value(stored[item])},")
    for raw in sorted(aliases):
        lines.append(f"\t[{lua_bytes(raw)}]={lua_value(aliases[raw])},")
    lines.append("}")
    lines.append(BODY.strip("\n"))
    text = "\n".join(lines) + "\n"
    with open(OUT, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(text)
    print(f"wrote {OUT} ({len(stored)} items, {len(aliases)} aliases, {len(text)} bytes)")


if __name__ == "__main__":
    main()
