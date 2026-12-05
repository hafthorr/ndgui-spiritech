#!/usr/bin/env python3
"""Build addons/ndgui/data/item_profession.lua from the item-requirement tables.

The inventory list has no profession field. Those tables (spiritech.modern-common,
one file per letter) already record each item's profession requirement. Re-run
after a game update that changes items:

    python tools/gen_item_profession.py
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "data", "item_profession.lua"))
DEFAULT_SRC = os.path.normpath(os.path.join(
    HERE, "..", "..", "..", "..", "PRK-Spiritech", "client", "UI", "Addons",
    "spiritech.modern-common", "lua",
))

LINE = re.compile(r'^\["((?:\\.|[^"\\])*)"\]=(\{\{.*\}\}),?\s*$')
POINT = re.compile(r'\{(\d+),"((?:\\.|[^"\\])*)","((?:\\.|[^"\\])*)","((?:\\.|[^"\\])*)"\}')

BODY = r"""
local P = {}

function P.of(name, quality)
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
		local point, prof = row[i], row[i + 1]
		if point <= ql then
			low = prof
		end
		if high == nil and point >= ql then
			high = prof
		end
		i = i + 2
	end
	if low == nil then
		low = high
	end
	return low or ""
end

-- Empty sorts after every profession name, so a bank of nanos groups by profession.
function P.key(name, quality)
	local text = P.of(name, quality)
	if text == "" then
		return "\255"
	end
	return string.lower(text)
end

ItemProfession = P
return P
"""


def unescape(text):
    out = bytearray()
    raw = text.encode("latin-1")
    i = 0
    while i < len(raw):
        byte = raw[i]
        if byte != 92:
            out.append(byte)
            i += 1
            continue
        i += 1
        if i >= len(raw):
            raise SystemExit("trailing backslash in item string")
        nxt = raw[i]
        if nxt in (34, 39, 92):
            out.append(nxt)
        elif nxt == 110:
            out.append(10)
        elif nxt == 114:
            out.append(13)
        elif nxt == 116:
            out.append(9)
        else:
            raise SystemExit("unsupported lua escape \\" + chr(nxt))
        i += 1
    return bytes(out)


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


def profession_of(points):
    profs = [prof for _, prof in points]
    if set(profs) == {""}:
        return None
    if len(set(profs)) == 1:
        return profs[0]
    flat = []
    for ql, prof in points:
        flat.extend((ql, prof))
    return flat


def load(folder):
    found = []
    for name in sorted(os.listdir(folder)):
        if not (name.startswith("itemreqs_") and name.endswith(".lua")):
            continue
        path = os.path.join(folder, name)
        for line in open(path, encoding="latin-1"):
            line = line.strip()
            if not line.startswith('["'):
                continue
            match = LINE.match(line)
            if not match:
                raise SystemExit(f"{name}: unparsed item line")
            raw_name = unescape(match.group(1))
            points = []
            for ql, _stats, prof, _damage in POINT.findall(match.group(2)):
                points.append((int(ql), as_text(unescape(prof))))
            if not points:
                raise SystemExit(f"{name}: no QL points for {as_text(raw_name)}")
            found.append((as_text(raw_name), raw_name, points))
    return found


def main():
    folder = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_SRC
    if not os.path.isdir(folder):
        raise SystemExit("item requirement tables not found: " + folder)
    stored = {}
    aliases = {}
    for item, raw, points in load(folder):
        value = profession_of(points)
        if value is None:
            continue
        stored[item] = value
        if raw != item.encode("utf-8"):
            aliases[raw] = value
        straight = item.replace("\u2019", "'").replace("\u2018", "'")
        if straight != item:
            aliases[straight.encode("utf-8")] = value
    if stored.get("NanoCrystal (Toothy Grin)") != "Adventurer":
        raise SystemExit("Toothy Grin did not resolve to Adventurer; the extract format changed")
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    lines = [
        "-- Item profession by name and quality, for the inventory list.",
        "-- Generated by tools/gen_item_profession.py. Do not hand-edit.",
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
