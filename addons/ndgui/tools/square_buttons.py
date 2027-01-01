"""Square DarkTech buttons for ndGUI packages and optional client Layouts.

Run from the ndgui folder:
  python tools/square_buttons.py            patch packages + client UI/Layouts
  python tools/square_buttons.py --restore  put the stock UI/Layouts back (*.stock copies)
  python tools/square_buttons.py --addons-only  patch only ndgui packages

Packages (marketplace-safe): wrap labelled Buttons in ndgui_btnwrap with
library://notum.ndgui-lib/buttons/... chrome. No GFX_NDGUI_* atlas ids.

Layouts (player installer / residual skin only): still inject GFX_NDGUI_BTN*
atlas gfxids so Login/Options match when skin.py has been applied.

Optional: NDGUI_ADDONS=/path/to/UI/Addons overrides the packages root.
"""
import glob, os, re, shutil, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ADDONS = os.path.normpath(os.environ.get("NDGUI_ADDONS") or os.path.join(HERE, "..", ".."))
LAYOUTS = os.path.normpath(os.path.join(ADDONS, "..", "Layouts"))
HEIGHTS = (19, 20, 22, 23, 24, 26, 28, 32)  # must match skin.py
STATES = (("raised", "RAISED"), ("hover", "HOVER"), ("pressed", "PRESSED"))
# Self-closing, or one button and its own children. Stops at the first close so a
# button that contains another button is not swallowed whole.
TAG = re.compile(
    r"<Button\b[^>]*?/>|<Button\b[^>]*>(?:(?!</Button>).)*</Button>",
    re.S,
)
# ndgui_btnwrap chrome is BitmapViews only (never a nested View).
_CHROME = (
    r'<View name="ndgui_chrome"[^>]*>\s*'
    r'(?:<BitmapView\b[^>]*/>\s*)+'
    r'</View>'
)
WRAP = re.compile(
    r'<View name="ndgui_btnwrap"[^>]*>\s*'
    + _CHROME +
    r'\s*'
    r'(<Button\b[^>]*?/>|<Button\b[^>]*?>.*?</Button>)\s*'
    r'</View>',
    re.S,
)
SLOT = re.compile(r"<ItemSlotView\b[^>]*?/?>", re.S)
NDGUI_GFX = re.compile(r'\s+gfxid_[a-z_]+="GFX_(?:GUI_)?NDGUI_[^"]*"')
STOCK_SLOT = re.compile(r'\s+slot_gfx="GFX_GUI_[^"]*"')
CAP = 4


def split_button(tag):
    """Opening tag (no closer), inner markup, and whether the button is self-closing.

    Attribute edits belong on the opening tag. A count laid over the label is
    inner markup and has to stay inside the Button.
    """
    match = re.match(r"(<Button\b[^>]*?)\s*(/>|>(.*)</Button>)\s*$", tag, re.S)
    if not match:
        return tag, "", tag.rstrip().endswith("/>")
    opening, closer, inner = match.group(1), match.group(2), match.group(3)
    return opening, inner or "", closer.startswith("/")


def join_button(opening, inner, self_closing):
    if self_closing:
        return f"{opening} />"
    return f"{opening}>{inner}</Button>"


def height(tag):
    for attr in ("max_size", "min_size"):
        m = re.search(attr + r'="Point\(\s*-?\d+\s*,\s*(-?\d+)\s*\)"', tag)
        if m and int(m.group(1)) > 0:
            h = int(m.group(1))
            return min(HEIGHTS, key=lambda k: (abs(k - h), -k))
    return 28


BAKED = {"FAVOURITES": ("Favorites", 80), "COMBAT": ("Combat", 66), "MEDICAL": ("Medical", 68),
         "PROT": ("Prot", 50), "PSI": ("Psi", 42), "SPACE": ("Space", 56)}
BAKED_H, BAKED_FONT = 22, 11
BAKED_TAG = re.compile(r'gfxid_raised="GFX_GUI_NANO_([A-Z]+)"')


def unbake(tag):
    m = BAKED_TAG.search(tag)
    if not m or m.group(1) not in BAKED:
        return tag
    label, width = BAKED[m.group(1)]
    tag = re.sub(r'\s+gfxid_[a-z_]+="[^"]*"', "", tag)
    # School tabs now carry their own label and use GFX_GUI_NANO_PROT as shared chrome.
    # Appending the baked name would put a second label on the same button.
    if re.search(r'\blabel="', tag):
        if 'min_size="' not in tag and 'max_size="' not in tag:
            close = "/>" if tag.endswith("/>") else ">"
            body = tag[: -len(close)].rstrip()
            tag = (f'{body} min_size="Point(-1,{BAKED_H})" max_size="Point(-1,{BAKED_H})" {close}')
        return tag
    close = "/>" if tag.endswith("/>") else ">"
    body = tag[: -len(close)].rstrip()
    body = body.replace('layout_borders="Rect(8,0,0,0)"', 'layout_borders="Rect(4,0,0,0)"')
    return (f'{body} label="{label}" font_size="{BAKED_FONT}" min_size="Point({width},{BAKED_H})" '
            f'max_size="Point({width},{BAKED_H})" {close}')


def strip_ndgui_gfx(tag):
    return NDGUI_GFX.sub("", tag)


def attr(tag, name):
    m = re.search(r'\b' + name + r'="([^"]*)"', tag)
    return m.group(1) if m else None


def unwrap_buttons(text):
    """Peel ndgui_btnwrap layers until none remain (fixes nested wraps).

    Spacing and visibility live on the wrap after skinning. Put them back on
    the Button so the next skin pass can move them again.
    """
    total = 0

    def peel(m):
        nonlocal total
        total += 1
        wrap = m.group(0)
        btn = m.group(1)
        open_end = wrap.find(">")
        open_tag = wrap[:open_end]
        for name in ("weight", "layout_borders", "v_alignment", "h_alignment", "visible"):
            val = re.search(r'\b' + name + r'="([^"]*)"', open_tag)
            if val and not re.search(r'\b' + name + r'="', btn):
                btn = btn.replace("<Button", f'<Button {name}="{val.group(1)}"', 1)
        return btn

    while True:
        text, n = WRAP.subn(peel, text)
        if n == 0:
            break
    return text, total


def skin_atlas(tag):
    """Player Layouts path: inject GFX_NDGUI_BTN* atlas ids (requires skin.py merge)."""
    opening, inner, self_closing = split_button(tag)
    if self_closing:
        tag = unbake(tag)
        opening, inner, self_closing = split_button(tag)
    opening = strip_ndgui_gfx(opening)
    if "gfxid_raised" in opening or 'flat="true"' in opening or 'button_style="select"' in opening:
        return join_button(opening, inner, self_closing) if opening != split_button(tag)[0] else tag
    if "label=" not in opening and "font_size=" not in opening:
        return tag
    h = height(opening)
    attrs = " ".join(f'gfxid_{s}_{p}="GFX_NDGUI_BTN{h}_{S}_{p.upper()}"'
                     for s, S in STATES for p in ("left", "middle", "right"))
    if f'gfxid_selected="GFX_NDGUI_BTN{h}_SELECTED"' not in opening and "gfxid_selected" not in opening:
        attrs += f' gfxid_selected="GFX_NDGUI_BTN{h}_SELECTED"'
    return join_button(f"{opening} {attrs}", inner, self_closing)


def skin_package(tag):
    """Marketplace-safe: wrap labelled buttons with library:// DarkTech chrome."""
    opening, inner, self_closing = split_button(tag)
    if self_closing:
        tag = unbake(tag)
        opening, inner, self_closing = split_button(tag)
    had_ndgui = bool(NDGUI_GFX.search(opening))
    opening = strip_ndgui_gfx(opening)
    if 'button_style="select"' in opening:
        return join_button(opening, inner, self_closing)
    shown = attr(opening, "label")
    if shown is None and "font_size=" not in opening:
        return join_button(opening, inner, self_closing)
    # An empty label is a hit target stretched over a row (Mission Terminal offers), not a button.
    if shown is not None and shown.strip() == "":
        return join_button(opening, inner, self_closing)
    # Stock icon buttons (non-NDGUI gfxid) stay on the atlas.
    if "gfxid_raised" in opening and not had_ndgui:
        return join_button(opening, inner, self_closing)
    h = height(opening)
    # A button with children (category name plus a right-hand count) keeps its
    # alignment. A plain labelled button is centred on the chrome.
    keep_align = not self_closing and attr(opening, "text_alignment")
    opening = re.sub(r'\s+flat="true"', "", opening)
    if not keep_align:
        opening = re.sub(r'\s+text_alignment="[^"]*"', "", opening)
    opening += ' flat="true"'
    if not keep_align:
        opening += ' text_alignment="center"'
    wrap_bits = []
    for name in ("weight", "layout_borders", "v_alignment", "h_alignment", "visible", "enabled"):
        val = attr(opening, name)
        if val is not None and name in ("weight", "layout_borders", "v_alignment", "h_alignment", "visible"):
            wrap_bits.append(f'{name}="{val}"')
            opening = re.sub(r'\s+' + name + r'="[^"]*"', "", opening, count=1)
    btn = join_button(opening, inner, self_closing)
    min_size = attr(opening, "min_size") or f"Point(-1,{h})"
    max_size = attr(opening, "max_size") or f"Point(-1,{h})"
    base = f"library://notum.ndgui-lib/buttons/btn{h}_raised"
    chrome = (
        f'<View name="ndgui_chrome" interactive="false" view_layout="horizontal">'
        f'<BitmapView name="ndgui_btn_l" interactive="false" image="{base}_left.png" '
        f'min_size="Point({CAP},{h})" max_size="Point({CAP},{h})" />'
        f'<BitmapView name="ndgui_btn_m" interactive="false" image="{base}_middle.png" '
        f'weight="1" min_size="Point(0,{h})" max_size="Point(-1,{h})" />'
        f'<BitmapView name="ndgui_btn_r" interactive="false" image="{base}_right.png" '
        f'min_size="Point({CAP},{h})" max_size="Point({CAP},{h})" />'
        f"</View>"
    )
    wrap_attr = " ".join(wrap_bits)
    return (
        f'<View name="ndgui_btnwrap" view_layout="stacked" min_size="{min_size}" '
        f'max_size="{max_size}"{(" " + wrap_attr) if wrap_attr else ""}>'
        f"{chrome}{btn}</View>"
    )


def slot_size(tag):
    for name in ("min_size", "max_size"):
        m = re.search(name + r'="Point\(\s*(\d+)\s*,\s*(\d+)\s*\)"', tag)
        if m:
            return int(m.group(1)), int(m.group(2))
    return 54, 54


def slot_asset(w, h):
    """Pick open_*.png for a slot size (exact 46x30, else nearest square)."""
    if (w, h) == (46, 30):
        return "library://notum.ndgui-lib/slots/open_46x30.png"
    side = min((36, 48, 54), key=lambda s: abs(s - max(w, h)))
    return f"library://notum.ndgui-lib/slots/open_{side}.png"


def skin_slot(tag):
    """Wrap an ItemSlotView in a stacked cell with library:// well art behind it."""
    if "ndgui_slot_back" in tag or 'name="ndgui_slotcell"' in tag or 'name="ndgui_slotwrap"' in tag:
        return tag
    if 'name="wear_cell_' in tag:
        return tag
    gfx = attr(tag, "slot_gfx")
    if gfx and gfx != "" and not gfx.startswith("GFX_GUI_"):
        return tag
    close = "/>" if tag.endswith("/>") else ">"
    body = tag[: -len(close)].rstrip()
    body = STOCK_SLOT.sub("", body)
    body = re.sub(r'\s+slot_gfx="[^"]*"', "", body)
    body = re.sub(r'\s+fill_color="[^"]*"', "", body)
    body = re.sub(r'\s+view_layout="[^"]*"', "", body)
    # Hotbar already draws its own well behind shortcut_slot.
    if 'name="shortcut_slot"' in tag:
        body += ' slot_gfx=""'
        return f"{body} {close}"
    w, h = slot_size(tag)
    # Tiny NCU status dots: strip atlas chrome only.
    if min(w, h) < 24:
        body += ' slot_gfx=""'
        return f"{body} {close}"
    if 'slot_gfx=""' not in body:
        body += ' slot_gfx=""'
    name = attr(tag, "name") or ""
    # Collection templates: rename the slot so slot_cells.lua can find it.
    if name in ("", "action_slot", "trade_slot", "nano_slot", "ncu_slot", "knowledge_slot") or name.startswith("ndgui_slot"):
        body = re.sub(r'\s+name="[^"]*"', "", body)
        body += ' name="ndgui_slot"'
        cell_name = "ndgui_slotcell"
    elif name.startswith("wear_slot_"):
        cell_name = "wear_cell_" + name[len("wear_slot_"):]
    else:
        # Named icons (detail_icon, reward_slot, ...): keep the name; ui.find is recursive.
        cell_name = "ndgui_slotcell"
    slot = f"{body} {close}"
    uri = slot_asset(w, h)
    back = (
        f'<BitmapView name="ndgui_slot_back" interactive="false" image="{uri}" '
        f'min_size="Point({w},{h})" max_size="Point({w},{h})" />'
    )
    return (
        f'<View name="{cell_name}" view_layout="stacked" '
        f'min_size="Point({w},{h})" max_size="Point({w},{h})">'
        f"{back}{slot}</View>"
    )


def unwrap_slots(text):
    """Peel ndgui_slotcell / wear_cell / legacy wraps so re-skin is idempotent."""
    total = 0
    for pattern in (
        r'<View name="ndgui_slotwrap"[^>]*>\s*'
        r'<BitmapView name="ndgui_slot_back"[^>]*/>\s*'
        r'(<ItemSlotView\b[^>]*?/>)\s*'
        r'</View>',
        r'<View name="ndgui_slotcell"[^>]*>\s*'
        r'<BitmapView name="ndgui_slot_back"[^>]*/>\s*'
        r'(<ItemSlotView\b[^>]*?/>)\s*'
        r'</View>',
        r'<View name="wear_cell_[^"]*"[^>]*>\s*'
        r'<BitmapView name="ndgui_slot_back"[^>]*/>\s*'
        r'(<ItemSlotView\b[^>]*?/>)\s*'
        r'</View>',
    ):
        rx = re.compile(pattern, re.S)

        def peel(match, counter):
            # Slots under 24px are left bare on purpose. Keep a well that was
            # authored by hand (team 16px, pet 26x18) or the next pass deletes it.
            w, h = slot_size(match.group(1))
            if min(w, h) < 24:
                return match.group(0)
            counter[0] += 1
            return match.group(1)

        while True:
            counter = [0]
            text = rx.sub(lambda match: peel(match, counter), text)
            total += counter[0]
            if counter[0] == 0:
                break
    CHILD = re.compile(
        r'(<ItemSlotView\b[^>]*?)\s*>\s*'
        r'<BitmapView name="ndgui_slot_back"[^>]*/>\s*'
        r'</ItemSlotView>',
        re.S,
    )

    def flatten(m):
        nonlocal total
        total += 1
        body = m.group(1).rstrip()
        body = re.sub(r'\s+view_layout="[^"]*"', "", body)
        return f"{body} />"

    text = CHILD.sub(flatten, text)
    return text, total


def skin_wear_panels(text):
    """Flat DarkTech fills instead of stock GFX_GUI_WEARVIEW_BG* / tab border atlas."""
    if 'name="wear_frame"' not in text and "GFX_GUI_WEARVIEW_BG" not in text:
        return text, 0
    n = 0
    frame = re.compile(
        r'<BorderView name="wear_frame" view_layout="stacked"\s*'
        r'min_size="Point\(([^"]+)\)"\s*max_size="Point\(([^"]+)\)"\s*'
        r'tl_gfx="GFX_GUI_TAB_BORDER_TL"[^>]*bg_gfx="GFX_GUI_TAB_BACKGROUND">',
        re.S,
    )
    text2, c = frame.subn(
        r'<View name="wear_frame" view_layout="stacked" fill_color="0xFF0A121C" '
        r'min_size="Point(\1)" max_size="Point(\2)">',
        text,
        count=1,
    )
    if c:
        text, n = text2, n + c
        # wear_frame is the only BorderView in stock wear content.
        text, c = re.subn(r"</BorderView>", "</View>", text, count=1)
        n += c
    panel = re.compile(
        r'<BitmapView (name="wear_(?:weapons|clothing|implants|social)"[^>]*)\s*'
        r'image="gfx://GFX_GUI_WEARVIEW_BG[12]"\s*graphic_mode="tinted"',
        re.S,
    )
    text, c = panel.subn(r'<View \1 fill_color="0xFF070B0F"', text)
    n += c
    if c:
        for name in ("wear_weapons", "wear_clothing", "wear_implants", "wear_social"):
            text, c2 = re.subn(
                rf'(<View name="{name}"[^>]*>.*?)</BitmapView>',
                r"\1</View>",
                text,
                count=1,
                flags=re.S,
            )
            n += c2
    return text, n


WEAR_TAB_WIDTH = {
    "wear_weapons_tab": 45,
    "wear_clothing_tab": 45,
    "wear_implants_tab": 43,
    "wear_social_tab": 49,
}


def skin_wear_tabs(text):
    """Wear switches pages in Lua. These four are ordinary buttons so the
    package chrome can draw them. Widths sum to the 182px row. Height 19
    matches the button slices. The names stay so main.lua can find them.
    """
    if "wear_weapons_tab" not in text or "<TabButton" not in text:
        return text, 0

    def repl(m):
        attrs = m.group(1)
        name = re.search(r'\bname="([^"]*)"', attrs)
        key = name.group(1) if name else ""
        width = WEAR_TAB_WIDTH.get(key)
        if width is None:
            return m.group(0)
        attrs = re.sub(r'\s+target="[^"]*"', "", attrs)
        attrs = re.sub(r'\s+layout_borders="[^"]*"', "", attrs)
        attrs = re.sub(r'\s+min_size="[^"]*"', "", attrs)
        attrs = re.sub(r'\s+max_size="[^"]*"', "", attrs)
        return f'<Button{attrs.rstrip()} min_size="Point({width},19)" max_size="Point({width},19)" />'

    text, n = re.subn(r"<TabButton\b([^>]*?)/>", repl, text)
    text = text.replace(
        'name="wear_tabs" view_layout="horizontal" selected_on_top="true" paint_on_top="true" '
        'min_size="Point(-1,17)" max_size="Point(-1,17)"',
        'name="wear_tabs" view_layout="horizontal" selected_on_top="true" paint_on_top="true" '
        'min_size="Point(-1,19)" max_size="Point(-1,19)"',
    )
    text = text.replace(
        'name="wear_content" view_layout="vertical" min_size="Point(182,311)" max_size="Point(182,311)"',
        'name="wear_content" view_layout="vertical" min_size="Point(182,313)" max_size="Point(182,313)"',
    )
    return text, n


PERK_TAB_WIDTH = {
    "perk_tab_profession": 130,
    "perk_tab_group": 110,
    "perk_tab_general": 118,
}


def skin_perk_tabs(text):
    """Perk tabs sit on the title bar. Engine TabButtons draw the client tab
    atlas, which marketplace packages cannot replace. Convert them to Buttons
    so the wrap pass can draw ndGUI chrome. Names stay so main.lua can find
    them. Widths match the sizes main.lua already applies. Height 19 matches
    the smallest button slices. Stock TabButtons overlapped by 6 px; square
    ndGUI buttons need a gap, so that overlap becomes 4 px of padding.
    """
    if "perk_tab_profession" not in text or "<TabButton" not in text:
        return text, 0

    def repl(m):
        attrs = m.group(1)
        name = re.search(r'\bname="([^"]*)"', attrs)
        key = name.group(1) if name else ""
        width = PERK_TAB_WIDTH.get(key)
        if width is None:
            return m.group(0)
        attrs = re.sub(r'\s+target="[^"]*"', "", attrs)
        attrs = re.sub(r'\s+layout_borders="[^"]*"', "", attrs)
        attrs = re.sub(r'\s+min_size="[^"]*"', "", attrs)
        attrs = re.sub(r'\s+max_size="[^"]*"', "", attrs)
        gap = ' layout_borders="Rect(0,0,4,0)"' if key != "perk_tab_general" else ""
        return (
            f'<Button{attrs.rstrip()} min_size="Point({width},19)" '
            f'max_size="Point({width},19)"{gap} />'
        )

    text, n = re.subn(r"<TabButton\b([^>]*?)/>", repl, text)
    text = text.replace(
        'name="perk_tabs" view_layout="horizontal" selected_on_top="true" '
        'min_size="Point(-1,17)" max_size="Point(-1,17)"',
        'name="perk_tabs" view_layout="horizontal" selected_on_top="true" '
        'min_size="Point(-1,19)" max_size="Point(-1,19)"',
    )
    return text, n


RESEARCH_TAB_WIDTH = {
    "research_tab_allocate": 132,
    "research_tab_available": 136,
    "research_tab_finished": 132,
}


def skin_research_tabs(text):
    """Research tabs sit on the title bar. Engine TabButtons draw the client tab
    atlas, which marketplace packages cannot replace. Convert them to Buttons
    so the wrap pass can draw ndGUI chrome. Names stay so main.lua can find
    them. Widths match the sizes main.lua already applies. Height 19 matches
    the smallest button slices. Square ndGUI buttons need a gap, so 4 px of
    padding sits between tabs.
    """
    if "research_tab_allocate" not in text or "<TabButton" not in text:
        return text, 0

    def repl(m):
        attrs = m.group(1)
        name = re.search(r'\bname="([^"]*)"', attrs)
        key = name.group(1) if name else ""
        width = RESEARCH_TAB_WIDTH.get(key)
        if width is None:
            return m.group(0)
        attrs = re.sub(r'\s+target="[^"]*"', "", attrs)
        attrs = re.sub(r'\s+layout_borders="[^"]*"', "", attrs)
        attrs = re.sub(r'\s+min_size="[^"]*"', "", attrs)
        attrs = re.sub(r'\s+max_size="[^"]*"', "", attrs)
        gap = ' layout_borders="Rect(0,0,4,0)"' if key != "research_tab_finished" else ""
        return (
            f'<Button{attrs.rstrip()} min_size="Point({width},19)" '
            f'max_size="Point({width},19)"{gap} />'
        )

    text, n = re.subn(r"<TabButton\b([^>]*?)/>", repl, text)
    text = text.replace(
        'name="research_tabs" view_layout="horizontal" selected_on_top="true" '
        'min_size="Point(-1,17)" max_size="Point(-1,17)"',
        'name="research_tabs" view_layout="horizontal" selected_on_top="true" '
        'min_size="Point(-1,19)" max_size="Point(-1,19)"',
    )
    return text, n


def skin_market_tabs(text):
    """Market tabs are engine TabButtons, which draw the client tab atlas.
    Marketplace packages cannot replace that atlas. Convert them to Buttons so
    the wrap pass can draw ndGUI chrome. Names stay so main.lua can find them.
    Stock TabButtons overlapped by 6 px. Square ndGUI buttons need a gap, so
    that overlap becomes 4 px of padding. main.lua budgets 504 px for the row.
    """
    if 'name="tab_browse"' not in text or "<TabButton" not in text:
        return text, 0

    def repl(m):
        attrs = m.group(1)
        name = re.search(r'\bname="([^"]*)"', attrs)
        key = name.group(1) if name else ""
        if not key.startswith("tab_"):
            return m.group(0)
        attrs = attrs.replace('layout_borders="Rect(0,0,-6,0)"', 'layout_borders="Rect(0,0,4,0)"')
        return f"<Button{attrs.rstrip()} />"

    text, n = re.subn(r"<TabButton\b([^>]*?)/>", repl, text)
    frame = re.compile(
        r'<BorderView name="tab_frame" view_layout="stacked" weight="1"\s*'
        r'tl_gfx="GFX_GUI_TAB_BORDER_TL"[^>]*bg_gfx="GFX_GUI_TAB_BACKGROUND">',
        re.S,
    )
    text2, c = frame.subn(
        '<View name="tab_frame" view_layout="stacked" weight="1" fill_color="0xFF0A121C">',
        text,
        count=1,
    )
    if c:
        text = text2
        text, c2 = re.subn(r"</BorderView>", "</View>", text, count=1)
        n += c + c2
    return text, n


MARKET_LIB = "library://notum.ndgui-lib/"
# plate.png is 128x32. Stretching it across a panel scales the 2 px border with
# the panel, so large frames grow a thick pale band. Fill colours keep a 2 px
# frame at any size.
MARKET_FRAME = (
    '<View interactive="false" fill_color="0xFF3D6F9A" />'
    '<View interactive="false" fill_color="0xFF1C3248" layout_borders="Rect(1,1,1,1)" />'
    '<View interactive="false" fill_color="0xFF0E141B" layout_borders="Rect(2,2,2,2)" />'
)
MARKET_PAD = 4
MARKET_RECOLOR = {
    "FFFFFF": "C5D7E6", "White": "C5D7E6", "0xFFFFFF": "C5D7E6",
    "B4C4C8": "7F9BB0", "0xB4C4C8": "7F9BB0",
    "FFFFCC": "C6A24E", "0xFFFFCC": "C6A24E",
    "3C6A74": "3D6F9A", "0x3C6A74": "3D6F9A",
}
WINDOW_RECOLOR = dict(MARKET_RECOLOR)
WINDOW_RECOLOR.update({
    "88AAAA": "7F9BB0", "0x88AAAA": "7F9BB0",
    "F2F25C": "C6A24E", "0xF2F25C": "C6A24E",
    "FFFF66": "C6A24E", "0xFFFF66": "C6A24E",
    "CCFFFF": "C5D7E6", "0xCCFFFF": "C5D7E6",
    "B0B0B0": "7F9BB0", "0xB0B0B0": "7F9BB0",
    "808080": "7F9BB0", "0x808080": "7F9BB0",
})
WINDOW_MARKERS = (
    'name="organization_content"', 'name="vehicles_content"', 'name="research"',
    'name="research_level_row"', 'name="research_line_row"', 'name="advantage"',
    'name="vehicle"',
)
MARKET_COLOR_ATTR = re.compile(r'\b(color|tint|hover_color|fill_color)="([^"]*)"')
MARKET_MARKERS = (
    'name="market_content"', 'name="browse_root"', 'name="sell_root"',
    'name="orders_root"', 'name="work_root"', 'name="history_root"',
    'name="carried_panel"', 'name="advanced_filters"', 'name="progress"',
    'name="research_quality"', 'name="item_icon_cell"', 'name="chosen_icon"',
    'name="first_icon"', 'name="ndgui_slot"',
)


def market_xml(text):
    return any(mark in text for mark in MARKET_MARKERS) or "GFX_GUI_INSET" in text and (
        "market" in text or "browse_" in text or "sell_" in text or "work_" in text
        or "history_" in text or "order_" in text or "carried_" in text or "filter_" in text
    )


def window_xml(text):
    return any(mark in text for mark in WINDOW_MARKERS)


def _drop_attr(attrs, name):
    return re.sub(r'\s+' + name + r'="[^"]*"', "", attrs)


def _take_attr(attrs, name):
    match = re.search(r'\b' + name + r'="([^"]*)"', attrs)
    return (match.group(1) if match else None), _drop_attr(attrs, name)


def skin_market_selects(text):
    """Select buttons draw the stock combo atlas. Drop the style so the wrap
    pass can draw ndGUI chrome. Lua opens the menu on click.
    """
    text2, n = re.subn(r'\s+button_style="select"', "", text)
    return text2, n


def skin_market_insets(text):
    """Replace stock GFX_GUI_INSET frames with a 2 px DarkTech frame. Names stay
    so Lua can still find the host. Empty hosts keep the name on an inset inner
    view, so Table.create adds the list inside the frame.
    """
    n = 0

    def frame(attrs, inner, self_closing):
        attrs = _drop_attr(attrs, "border_gfx")
        attrs = _drop_attr(attrs, "draw_background")
        attrs = _drop_attr(attrs, "tint")
        layout, attrs = _take_attr(attrs, "view_layout")
        layout = layout or "vertical"
        pad = f"Rect({MARKET_PAD},{MARKET_PAD},{MARKET_PAD},{MARKET_PAD})"
        if self_closing:
            name, attrs = _take_attr(attrs, "name")
            host = f' name="{name}"' if name else ""
            return (
                f'<View{attrs} view_layout="stacked">{MARKET_FRAME}'
                f'<View{host} view_layout="{layout}" weight="1" layout_borders="{pad}" />'
                f"</View>"
            )
        return (
            f'<View{attrs} view_layout="stacked">{MARKET_FRAME}'
            f'<View view_layout="{layout}" weight="1" layout_borders="{pad}">{inner}</View>'
            f"</View>"
        )

    tag = re.compile(r"<BorderView\b[^>]*?/?>|</BorderView>")
    while True:
        target = None
        stack = []
        for match in tag.finditer(text):
            token = match.group(0)
            if token.startswith("</"):
                if stack:
                    start, open_tag = stack.pop()
                    inner = text[start + len(open_tag) : match.start()]
                    if 'border_gfx="GFX_GUI_INSET"' in open_tag and "<BorderView" not in inner:
                        target = (start, match.end(), open_tag, inner, False)
                        break
            elif token.endswith("/>"):
                if 'border_gfx="GFX_GUI_INSET"' in token:
                    target = (match.start(), match.end(), token, "", True)
                    break
            else:
                stack.append((match.start(), token))
        if not target:
            break
        start, end, open_tag, inner, self_closing = target
        if self_closing:
            attrs = open_tag[len("<BorderView") : -2]
            repl = frame(attrs, "", True)
        else:
            attrs = open_tag[len("<BorderView") : -1]
            repl = frame(attrs, inner, False)
        text = text[:start] + repl + text[end:]
        n += 1
    return text, n


def skin_market_inputs(text):
    """Engine TextInputViews keep the stock field chrome. Wrap them in a plate
    and turn the engine border off. Names stay on the input.
    """
    n = 0
    pattern = re.compile(r"<TextInputView\b([^>]*?)/>")

    def repl(m):
        nonlocal n
        start = m.start()
        window = text[max(0, start - 120) : start]
        if 'name="ndgui_input"' in window:
            return m.group(0)
        attrs = m.group(1)
        wrap_bits = []
        for name in ("weight", "layout_borders", "v_alignment", "h_alignment"):
            value, attrs = _take_attr(attrs, name)
            if value is not None:
                wrap_bits.append(f'{name}="{value}"')
        min_size, attrs = _take_attr(attrs, "min_size")
        max_size, attrs = _take_attr(attrs, "max_size")

        def inset_size(value):
            match = re.match(r"Point\((-?\d+),(-?\d+)\)", value or "")
            if not match:
                return value
            width, height = int(match.group(1)), int(match.group(2))
            if width > 8:
                width -= 8
            if height > 6:
                height -= 6
            return f"Point({width},{height})"

        if min_size:
            wrap_bits.append(f'min_size="{min_size}"')
            attrs += f' min_size="{inset_size(min_size)}"'
        if max_size:
            wrap_bits.append(f'max_size="{max_size}"')
            attrs += f' max_size="{inset_size(max_size)}"'
        if 'draw_border="' not in attrs:
            attrs += ' draw_border="false"'
        n += 1
        wrap = " ".join(wrap_bits)
        return (
            f'<View name="ndgui_input" view_layout="stacked"{(" " + wrap) if wrap else ""}>'
            f"{MARKET_FRAME}"
            f'<View view_layout="stacked" layout_borders="Rect(4,3,4,3)">'
            f"<TextInputView{attrs} />"
            f"</View>"
            f"</View>"
        )

    return pattern.sub(repl, text), n


def skin_market_bars(text):
    """PowerBars draw the stock bar atlas. Replace them with ndGUI track and fill.
    The fill keeps the old name so Lua can size it.
    """
    n = 0

    def bar(name, fill, extra):
        return (
            f'<View view_layout="stacked"{extra}>'
            f'<BitmapView interactive="false" image="{MARKET_LIB}bars/track_thin.png" />'
            f'<BitmapView name="{name}" interactive="false" image="{MARKET_LIB}bars/{fill}" '
            f'h_alignment="left" min_size="Point(0,12)" max_size="Point(-1,12)" />'
            f"</View>"
        )

    progress = re.compile(
        r'<PowerBar name="progress"[^>]*/>',
    )
    text2, c = progress.subn(
        bar("progress", "np_h.png", ' min_size="Point(-1,12)" max_size="Point(-1,12)" capture_input="false" layout_borders="Rect(1,0,9,0)"'),
        text,
    )
    n += c
    text = text2
    quota = re.compile(r'<PowerBar name="work_quota_bar"[^>]*/>')
    text2, c = quota.subn(
        bar(
            "work_quota_bar",
            "xp_h.png",
            ' min_size="Point(120,12)" max_size="Point(120,12)" v_alignment="center" layout_borders="Rect(0,0,6,0)"',
        ).replace(
            '<View view_layout="stacked"',
            '<View name="work_quota_bar_host" view_layout="stacked"',
            1,
        ),
        text,
    )
    n += c
    return text2, n


def skin_window_bars(text):
    """PowerBars draw the stock bar atlas. Replace them with ndGUI track and fill.
    The fill keeps the old name so Lua can size it.
    """
    n = 0
    fills = {
        "tax_bar": "xp_h.png",
        "rent_bar": "np_h.png",
        "research_level_bar": "np_h.png",
        "research_line_bar": "np_h.png",
    }

    def repl(m):
        nonlocal n
        name, attrs = m.group(1), m.group(2)
        fill = fills.get(name)
        if fill is None:
            return m.group(0)
        n += 1
        keep = []
        for attr_name in ("min_size", "max_size", "v_alignment", "h_alignment", "layout_borders", "weight"):
            value = re.search(r'\b' + attr_name + r'="([^"]*)"', attrs)
            if value:
                keep.append(f'{attr_name}="{value.group(1)}"')
        extra = (" " + " ".join(keep)) if keep else ""
        height = 12
        size = re.search(r'\bmax_size="Point\(-?\d+,(-?\d+)\)"', attrs)
        if size and int(size.group(1)) > 0:
            height = int(size.group(1))
        return (
            f'<View view_layout="stacked"{extra}>'
            f'<BitmapView interactive="false" image="{MARKET_LIB}bars/track_thin.png" />'
            f'<BitmapView name="{name}" interactive="false" image="{MARKET_LIB}bars/{fill}" '
            f'h_alignment="left" min_size="Point(0,{height})" max_size="Point(-1,{height})" />'
            f"</View>"
        )

    text = re.sub(r'<PowerBar name="([^"]+)"([^>]*)/>', repl, text)
    return text, n


def skin_market_colors(text):
    return MARKET_COLOR_ATTR.sub(
        lambda m: f'{m.group(1)}="{MARKET_RECOLOR.get(m.group(2), m.group(2))}"',
        text,
    )


def skin_window_colors(text):
    return MARKET_COLOR_ATTR.sub(
        lambda m: f'{m.group(1)}="{WINDOW_RECOLOR.get(m.group(2), m.group(2))}"',
        text,
    )


def skin_window(text):
    if not window_xml(text) and "GFX_GUI_INSET" not in text and "<PowerBar" not in text:
        return text, 0
    if not window_xml(text):
        return text, 0
    n = 0
    text, c = skin_market_insets(text)
    n += c
    text, c = skin_window_bars(text)
    n += c
    recoloured = skin_window_colors(text)
    if recoloured != text:
        n += 1
        text = recoloured
    return text, n


def skin_market(text):
    if not market_xml(text):
        return text, 0
    n = 0
    text, c = skin_market_selects(text)
    n += c
    text, c = skin_market_insets(text)
    n += c
    text, c = skin_market_inputs(text)
    n += c
    text, c = skin_market_bars(text)
    n += c
    recoloured = skin_market_colors(text)
    if recoloured != text:
        n += 1
        text = recoloured
    return text, n


def patch_text(text, package_mode, market=False, window=False):
    count = 0
    if package_mode:
        text, n = unwrap_buttons(text)
        count += n
        text, n = unwrap_slots(text)
        count += n
        text, n = skin_wear_tabs(text)
        count += n
        text, n = skin_perk_tabs(text)
        count += n
        text, n = skin_research_tabs(text)
        count += n
        text, n = skin_market_tabs(text)
        count += n
        if market:
            text, n = skin_market(text)
            count += n
        if window:
            text, n = skin_window(text)
            count += n

    skin = skin_package if package_mode else skin_atlas

    def one_btn(m):
        nonlocal count
        tag = m.group(0)
        if package_mode:
            # Skip buttons already inside a wrap (look farther back for nested leftovers).
            start = m.start()
            window = text[max(0, start - 200):start]
            if window.rstrip().endswith(">") and 'name="ndgui_btnwrap"' in window[-200:]:
                # Still inside an unwrapped-failed nest; unwrap pass should have cleared.
                pass
            if 'ndgui_btnwrap' in window and window.rfind("ndgui_btnwrap") > window.rfind("</View>"):
                opening, inner, self_closing = split_button(tag)
                opening = strip_ndgui_gfx(opening)
                labelled = "label=" in opening or "font_size=" in opening
                keep_align = (not self_closing and attr(opening, "text_alignment")) or 'text_alignment="center"' in opening
                if labelled and not keep_align:
                    opening = re.sub(r'\s+text_alignment="[^"]*"', "", opening)
                    opening += ' text_alignment="center"'
                cleaned = join_button(opening, inner, self_closing)
                if cleaned != tag:
                    count += 1
                return cleaned
        new = skin(tag)
        count += new != tag
        return new

    text = TAG.sub(one_btn, text)

    if package_mode:
        def one_slot(m):
            nonlocal count
            tag = m.group(0)
            start = m.start()
            window = text[max(0, start - 120):start]
            if (
                'name="ndgui_slotwrap"' in window
                or 'name="ndgui_slotcell"' in window
                or 'name="wear_cell_' in window
                or "ndgui_slot_back" in window[-100:]
            ):
                return tag
            new = skin_slot(tag)
            count += new != tag
            return new

        text = SLOT.sub(one_slot, text)
        text, n = skin_wear_panels(text)
        count += n
        if market:
            recoloured = skin_market_colors(text)
            if recoloured != text:
                count += 1
                text = recoloured
        if window:
            recoloured = skin_window_colors(text)
            if recoloured != text:
                count += 1
                text = recoloured

    return text, count


MARKER = "NDGUI"


def patch(path, source=None, package_mode=True):
    text = open(source or path, encoding="utf-8").read()
    normalized = path.replace("\\", "/")
    market = "ndgui-market" in normalized or "notum.ndgui-market" in normalized
    window = any(
        token in normalized
        for token in (
            "ndgui-organization", "notum.ndgui-organization",
            "ndgui-vehicles", "notum.ndgui-vehicles",
            "ndgui-research", "notum.ndgui-research",
        )
    )
    new, n = patch_text(text, package_mode, market=market, window=window)
    if new != text or source:
        open(path, "w", encoding="utf-8", newline="\n").write(new)
    return n


def addon_xml_paths():
    paths = []
    for pattern in ("ndgui-*", "notum.ndgui-*", "ndgui"):
        paths.extend(glob.glob(os.path.join(ADDONS, pattern, "**", "*.xml"), recursive=True))
        paths.extend(glob.glob(os.path.join(ADDONS, pattern, "*.xml")))
    out = []
    seen = set()
    for path in paths:
        path = os.path.normpath(path)
        if path in seen:
            continue
        seen.add(path)
        if path.endswith(os.path.join("ndgui-lib", "window.xml")):
            continue
        if path.endswith(os.path.join("ndgui-lib", "button_chrome.xml")):
            continue
        # Marketplace renamed lib folder
        if path.replace("\\", "/").endswith("notum.ndgui-lib/window.xml"):
            continue
        if path.replace("\\", "/").endswith("notum.ndgui-lib/button_chrome.xml"):
            continue
        out.append(path)
    return sorted(out)


def main(argv):
    layouts = sorted(glob.glob(os.path.join(LAYOUTS, "*.xml")))
    if "--restore" in argv:
        core_window = os.path.normpath(os.path.join(LAYOUTS, "..", "Packages", "Core", "window.xml"))
        for path in layouts + [core_window]:
            if os.path.exists(path + ".stock") and MARKER in open(path, encoding="utf-8").read():
                shutil.copyfile(path + ".stock", path)
        print("stock layouts restored")
        return
    total = 0
    for path in addon_xml_paths():
        total += patch(path, package_mode=True)
    if "--addons-only" in argv:
        print(f"square buttons: {total} package controls wrapped (library:// chrome/slots)")
        return
    for path in layouts:
        text = open(path, encoding="utf-8").read()
        if not os.path.exists(path + ".stock") and patch_text(text, False)[1]:
            shutil.copyfile(path, path + ".stock")
        elif os.path.exists(path + ".stock") and MARKER not in text:
            shutil.copyfile(path, path + ".stock")
        if os.path.exists(path + ".stock"):
            total += patch(path, path + ".stock", package_mode=False)
    core_window = os.path.normpath(os.path.join(LAYOUTS, "..", "Packages", "Core", "window.xml"))
    if not os.path.exists(core_window + ".stock") or MARKER not in open(core_window, encoding="utf-8").read():
        shutil.copyfile(core_window, core_window + ".stock")
    text = open(core_window + ".stock", encoding="utf-8").read()
    pin = 'gfxid_pressed="GFX_GUI_WINDOW_PIN_STATE3"'
    if text.count(pin) == 1 and "GFX_NDGUI_PIN_ON" not in text:
        text = text.replace(pin, pin + ' gfxid_selected="GFX_NDGUI_PIN_ON"')
        open(core_window, "w", encoding="utf-8", newline="\n").write(text)
        total += 1
    elif "GFX_NDGUI_PIN_ON" not in text and text.count(pin) != 1:
        print("Core/window.xml pin changed upstream; not patched")
    print(f"square buttons: {total} controls skinned")


if __name__ == "__main__":
    main(sys.argv[1:])
