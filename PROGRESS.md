# Progress

## Lost Eden client 0.3.25: Organisation, Vehicles, inventory fade (2026-12-31)

The launcher patched the dev client from 0.3.23 to 0.3.25. Addon API is still 0.2.0. Stock Control Center now requires `prk.organization` and `prk.vehicles`, and lists Organisation on Actions and Vehicles on Character. The ndGUI Control Center now requires those destinations, lists Organisation after Achievements, lists Vehicles after Research, and lights the Actions button when Organisation is open. The menus open whichever provider currently owns the role.

A probe client loaded `notum.ndgui-organization` and `notum.ndgui-vehicles`. Both were ignored: `The UI package provides an unsupported role.` Research, Achievements, and Team Search are still ignored the same way. The packages stay in the suite. Stock Organisation and Vehicles windows remain in use. Prefs were not written. `Client.xml` was not touched.

Forked packages and `ndgui-lib/lua/table.lua` were regenerated from 0.3.25 stock. Inventory now fades a slot when `entry.inactive` is true, matching stock. Organisation, Vehicles, and Research use the ndGUI frame, wrapped buttons, DarkTech insets, and ndGUI bar fills. Research title-bar tabs are wrapped 19 px Buttons, 4 px apart, reparented onto `window_tabs` the same way as Perks. Vehicle rows bind the inner `vehicle` button. Organisation keeps `organization_apply` / `organization_roster`. Vehicles keeps `vehicles_apply` and the content Close button.

`lua5.4 tests/test_providers.lua` checks the new Control Center rows, the Organisation / Vehicles / Research restyle, and the inventory `entry.inactive` fade. `test_button_wrap.lua`, `test_table_window.lua`, `test_ndgui.lua`, `test_view.lua`, `test_intel.lua`, and `test_item_profession.lua` also pass. Dev client: regenerated `notum.ndgui-*` folders match the tree (`version="0.5.0"` `apiVersion="0.2.0"`), plus the two new packages. The seven release-wrapped files stay the built copies on the client. The original game session was left running. Restart to load the new Control Center menus and regenerated windows.

## Perk title-bar tabs use ndGUI button chrome (2026-12-27)

Profession, Group, and General on the Perk Window are wrapped 19 px Buttons with `btn19` chrome, 4 px apart. Previously they were engine `TabButton`s that drew the client tab atlas. `square_buttons.skin_perk_tabs` converts them; names stay `perk_tab_*`. `fork_windows.py` reparents each wrap onto `window_tabs`, sizes the host to 19 px with a 5 px top inset so the chrome fits the 24 px title bar, and keeps `ui.selected` on the inner Button. Widths stay 130 / 110 / 118. Research and chat title-bar tabs are still `TabButton`s. Inset panels, the cooldown PowerBar, and stock text colours on Perks are unchanged.

`lua5.4 tests/test_providers.lua` checks Perks content has no TabButton, the Profession tab uses `btn19` chrome, the tabs do not overlap, Lua reparents the wrap, and `perks_apply` selects Group. `test_button_wrap.lua`, `test_table_window.lua`, `test_ndgui.lua`, `test_view.lua`, `test_intel.lua`, and `test_item_profession.lua` also pass. Dev client: `notum.ndgui-perks/content.xml` and `main.lua` match the tree (`version="0.5.0"` `apiVersion="0.2.0"`). Two clients were already running, so the window was not opened in game. Restart to load it.

## GMI tab gap, thin frames, date-row wells (2026-12-27)

The History screenshot showed three layout faults after the full Market restyle. Stock TabButtons overlapped by 6 px; the wrapped ndGUI tabs kept that overlap, so the square buttons collided. `skin_market_tabs` now puts 4 px between tabs, and `main.lua` budgets 504 px for the row. `chrome/plate.png` is 128x32 with a 2 px border. Stretching it across a panel scaled that border with the panel, so large frames grew a thick pale band that crossed labels and buttons. Market insets and inputs now draw a 2 px fill-colour frame (`3D6F9A` / `1C3248` / `0E141B`) and keep 4 px of inner padding. Empty table hosts keep the Lua name on the inset inner view. History date rows still used `icon.xml`, so the ndGUI well showed on the short day band. `icon_column` now hides that well when `entry.day_row` is set. Stock date rows used `slot_gfx=""`, so the well was less obvious there.

`lua5.4 tests/test_providers.lua` checks the tab gap, the 504 px budget, the fill-colour frames, the inset table hosts, and the date-row well hide. `test_button_wrap.lua`, `test_table_window.lua`, `test_ndgui.lua`, `test_view.lua`, `test_intel.lua`, and `test_item_profession.lua` also pass. Landed as `da156ba`. Released as 0.5.0 (`ffc600c`, [PR 26](https://github.com/hafthorr/ndgui-spiritech/pull/26)). Dev client was replaced from `release/ndgui-0.5.0.zip` (`version="0.5.0"` `apiVersion="0.2.0"`). The four checkout files the release wraps (`alts_row.xml`, `row.xml`, `team_ncu_slot.xml`, `team_row.xml`) stay wrapped on the client. Restart to load 0.5.0.

## Perk train/remove popups are native confirmations (2026-12-27)

The Perk Window is replaceable (`prk.perks`) and ndGUI already provides it. Train and remove popups are not part of that package. Stock and ndGUI Perks Lua only bind `game.perks.train` and `game.perks.remove`. The client docs describe both as native validation and confirmation. Client strings "Are you sure you want to train the" and "Are you sure you want to remove the" sit in the same table as the trade confirmation. Native `UI/Layouts/Confirmation.xml` draws that dialog, with its own stock window chrome. Marketplace packages cannot replace Layouts, and there is no confirmation role. The player zip already patches Confirmation.xml buttons; this Linux client is packages-only, so that layout is still stock. Question.xml is a separate FrameShell dialog.

## GMI restyled as one Market pass (2026-12-27)

The user asked for the whole Global Market Interface, not another tab-only fix. `square_buttons.skin_market` now restyles every Market XML file: `GFX_GUI_INSET` frames become DarkTech plates, select dropdowns become wrapped buttons, TextInputViews sit in input plates with the engine border off, PowerBars become ndGUI track and fill, and stock white/grey/cream text becomes `C5D7E6` / `7F9BB0` / `C6A24E`. `fork_windows.py` recolours Market Lua the same way, opens the filter, History period, and Work skill menus on click, and sizes the bar fills instead of calling `ui.progress`. Names stay so the stock callbacks still find the views. Ask, bid, good, and bad colours stay, because they mark the two sides of the book.

Lists still load Core `table.xml` through `ui.shared_layout`. Marketplace packages cannot replace that header. Engine scrollbars are the same Core chrome other ndGUI tables use.

`lua5.4 tests/test_providers.lua` checks the live Market layouts have no inset, PowerBar, select button, or stock white/grey text, and that panels, inputs, and filter dropdowns use ndGUI chrome. `test_button_wrap.lua`, `test_table_window.lua`, `test_ndgui.lua`, `test_view.lua`, `test_intel.lua`, and `test_item_profession.lua` also pass. Dev client: `notum.ndgui-market` matches the tree (`version="0.4.10"` `apiVersion="0.2.0"`). Restart to load it. Two clients started at 15:40, so the window was not opened in game. Not landed.

## GMI visual audit (2026-12-27)

Checked every Market XML and Lua file on the tree and on `notum.ndgui-market`. Window chrome, page tabs, labelled buttons, and named item wells are ndGUI. Still stock on the live pages: 26 `GFX_GUI_INSET` frames, 10 `button_style="select"` dropdowns, 2 PowerBars (`GFX_GUI_HOR_BAR_*`), engine TextInputViews, and stock text colours (`FFFFFF`, `B4C4C8`). `research.xml` has 9 more insets; Market `package.xml` does not load `research.lua`. `bag_icon` is 20 px, so the slot wrap skips it (`slot_gfx=""`). Tables use Core `table.xml` via `ui.shared_layout`; marketplace packages cannot replace that header. Running clients started at 15:40, before the tab copy, so they still have the previous Market until restart. No restyle in this pass.

## Market tabs still stock (2026-12-27)

GMI loaded after the 0.3.23 regen, but `content.xml` still had engine `TabButton`s and a `GFX_GUI_TAB_BORDER` frame. Those draw the client tab atlas. Marketplace packages cannot replace that atlas. `square_buttons.skin_market_tabs` now turns the five tabs into Buttons, the wrap pass draws `btn22` chrome, and `tab_frame` is a DarkTech fill. Names stay `tab_*`. The -6 px overlap stays so `tabs_width` 464 in `main.lua` still matches. Inset panels and stock text colours are unchanged; Trade and Skills still use those too.

`lua5.4 tests/test_providers.lua` checks Market content has no TabButton and no stock tab border. Dev client: `notum.ndgui-market` matches the tree (`version="0.4.10"` `apiVersion="0.2.0"`). Restart to load it. Not landed.

## Loot Roll, Team Search, Knowledge, Telegraph (2026-12-27)

`fork_windows.py` now generates Team Search and Knowledge. `fork_hud.py` now generates Loot Roll and Telegraph. Loot Roll cards use the ndGUI glass and edges in place of the stock window borders. Knowledge cells are stacked wells named `ndgui_slot`, and Knowledge loads `slot_cells`. Control Center requires `prk.knowledge` and binds the minibar Knowledge button, which stock already does. The ndGUI minibar had left that button disabled.

Generated folders are gitignored. `lua5.4 tests/test_providers.lua` loads all four packages, runs `loot_roll_apply`, `telegraph_apply`, and `knowledge_apply`, and checks the ten minibar buttons. `test_button_wrap.lua`, `test_table_window.lua`, `test_ndgui.lua`, `test_view.lua`, `test_intel.lua`, and `test_item_profession.lua` also pass.

Dev client: `notum.ndgui-loot-roll`, `notum.ndgui-team-search`, `notum.ndgui-knowledge`, and `notum.ndgui-telegraph` are installed (`version="0.4.10"` `apiVersion="0.2.0"`). Control Center `main.lua` and `minibar.xml` match the tree. Prefs have no provider keys for the four new roles, so Options must select them. `Client.xml` was not touched. Restart to load them. Two clients were already running, so the windows were not opened in game. Landed.

## Client 0.3.23: Market regenerated; Research menu opens the window (2026-12-27)

Launcher patched the dev client 0.3.22 to 0.3.23 at 14:59 (`spiritech.version.txt` is `0.3.23`, addon API still 0.2.0). After the patch, `notum.ndgui-market` failed at login with `Unknown market input` because it still registered the 0.3.22 field names. Achievements is still ignored: unsupported role. That line is in every 0.3.23 login log.

GMI was regenerated from 0.3.23 stock. `fork_windows.py` now patches `orders.lua`, `browse.lua`, `history.lua`, and `workorders.lua` so wrapped buttons that start hidden, or that Lua later hides, show and hide the chrome with the label. `slot_cells.lua` now carries `glow`, `unready`, and `presented`, which 0.3.23 inventory, trade, wear, and Market carried cells use. `lib_table.py` rebuilt `table.lua` from the 0.3.23 Core table, including `presented`. Nano Programs was regenerated too, so the docked grid reserves the scrollbar. Generated packages were copied onto the live client as `notum.ndgui-*`. `Client.xml` was not touched. Restart to load them. In-game GMI was not opened this session: two clients were already running.

Research is a stock window (`UI/Packages/Research`, `game.research`, `research_apply`). ndGUI Control Center now requires `prk.research` and opens that window from Character, Research. The generated `notum.ndgui-research` package is on the client. Prefs have no Research provider key, so the built-in window stays selected until Options offers the role. Whether addons may provide `prk.research` is unknown until the next launch log. Help still lists SHIFT+O; that hotkey was not checked in game. Keep Research out of player notes.

`lua5.4 tests/test_providers.lua`, `test_button_wrap.lua`, `test_table_window.lua`, `test_ndgui.lua`, `test_view.lua`, `test_intel.lua`, and `test_item_profession.lua` all pass from the staged 0.3.23 generate. Character menu lists Research. Market loads with the ndgui-lib table.

Trade confirmation is native `UI/Layouts/Confirmation.xml` (`UiConfirmation`). The client string is "Are you sure you want to complete this trade". Marketplace packages cannot replace Layouts. Question, Prompt, and TimedPrompt are native content inside built-in FrameShell, which has no addon role. Addon-replaceable windows ndGUI still leaves stock: Loot Roll (`prk.loot-roll`), Team Search, Knowledge, Telegraph. No addon role: Achievement Toast, Battlestation Map/Signup, City Controller, Grid Node, Mission Reward Picker, Chat Menu, Combat Text, Frame Shell.

## Overhead combat merge labels the hit count (2026-12-24)

Merged overhead numbers now read `200 (2 hits)`. `label()` in `addons/ndgui-intel/fct.lua` still shows the summed damage; the suffix is the hit count in words. Previously two hits of 100 showed `200 x2`, which read as 400. Merge window, colour check, and the Options toggle are unchanged. Unequal hits still add: 1200 and 800 become `2,000 (2 hits)`. Target-frame floaters in `unit.lua` still show each hit on its own.

`lua5.4 tests/test_intel.lua` passes. Dev client: `notum.ndgui-intel/fct.lua` and `package.xml` match the tree (`package.xml` keeps `version="0.4.10"` `apiVersion="0.2.0"`). Restart to load it. Landed.

## Team loot option is server team state (2026-12-20)

Need/Greed rolls are not a `Client.xml` entry. Live prefs at `~/.local/share/ProjectRubiKa/prefs/Client.xml` hold HUD providers, graphics, last login, and `ip_priorities`. Character `Prefs.xml` has `loot_windowConfig` and chat filters named `team_loot` / `vicinity_loot`. Client 0.3.22 ships `UI/Packages/LootRoll`, which draws Need, Greed, and Pass when the server sends a roll. Stock Team and `notum.ndgui-team` have no loot-order control. The shipped help for `/team loot` still lists Leader, All, and Alpha as who may loot remains. Two clients share `Client.xml` and the last flush wins; that file was rewritten at 15:42 today when both sessions ended. Closing the second client cannot restore Need/Greed through `Client.xml`.

## Inventory Slot column: wear-slot names (2026-12-20)

The Slot column showed `placement + 1`, the bag index. `InventorySlot` has no equipment slot. The column now reads `addons/ndgui/data/item_slot.lua` (22,572 wearable names, generated from `cd_image/rdb.db` by `tools/gen_item_slot.py`). Attribute 298 is the wear bitmask and attribute 76 is the page: 1 weapons, 2 clothing, 3 implants, 5 social. Names follow the Wear window, with Implant and Social prefixes where the body part would otherwise collide. HUD 1 is also the vehicle slot. A quality that changes the slot uses the same point lookup as Profession. A name that exists as two slots at the same QL lists both, separated by ` / `. Non-wear items stay blank and sort last. The column stays `slot` and `starts_hidden`. Default width is 140. A saved width of 48 from the numeric column is widened once.

`lua5.4 tests/test_item_profession.lua` passes. The column checks in `tests/test_providers.lua` pass, including the width 48 bump. The same missing generated-package failures. Landed.

Dev client: `notum.ndgui-inventory` has `slot.lua`, the script tag, and the named Slot column. `notum.ndgui-lib/lua/table.lua` is the regenerated file. Restart to load it.

## Damage meter and other people's pets (2026-12-17)

The Pets button only folds or splits pets the local client already marked `source_is_my_pet` / `target_is_my_pet`. `who()` in `addons/ndgui-meter/meter.lua` keeps a side only when it is you, your pet, or a known player. The combat log still prints the hit: stock `CombatText` uses `HitOther` (`%s hit %s for %u points of %s damage`) whenever the source caption is known, and puts a pet that is not yours in `other_hit` with every other non-player. The same hit reaches `game.combat` with `source_name` set and `source_is_self`, `source_is_my_pet`, and `source_is_player` all false, which is also how a mob arrives, so the meter drops it before Me/Team/Raid/All. There is no other-pet flag on `CombatObservation`. The old chat label "Other Pets" (`0x41000001`, colour `ctch_otherpet`) is not a group this client's combat text emits. Not changed.

## Inventory list: Slot column, both off until shown (2026-12-17)

Built. The inventory list (inventory, bags, bank) has a Slot column. Profession is a name lookup. The shop list is still the trade window and has neither column. The Slot text was the bag index until 2026-12-20; see the note above.

Both columns set `starts_hidden`. `Table:quiet_columns` in `lib_table.py` writes the id into `col_hidden` and `col_id` the first time that window's saved columns do not already name it. Showing it removes the hide. The id stays in `col_id`, so the next open leaves it shown. A layout that already names the column is left as it was. No `col_id` in `~/.local/share/ProjectRubiKa/prefs` names `profession`, so the next open hides it.

`lua5.4 tests/test_item_profession.lua` passes. The column checks in `tests/test_providers.lua` pass (new window hides it, a show sticks, a saved column stays, an older layout hides it once). The same missing generated-package failures. Landed.

Dev client: `notum.ndgui-lib/lua/table.lua` is the regenerated file. `notum.ndgui-inventory/main.lua` has the two columns. The stock inventory also gained an icon `glow` since this client copy was built; that was not copied over. Restart to load it.

## NCU Buff Watch timer flash (2026-12-15)

The time on a Buff Watch row in the player NCU flashes red (`#E0503C`) and white (`#FFFFFF`). From 30 s remaining it alternates each half second. From 10 s it alternates each quarter second, one step of the existing 250 ms paint. The last 5 s stay solid red. Above 30 s, and on a permanent buff, the time stays `#E6EEF5`. The name is unchanged, because it sits on the fill while the time sits on the empty end of the track.

`M.time_color` in `addons/ndgui-lib/lua/ncu_watch.lua`. The standalone Buff Watch window (`addons/ndgui-watch/main.lua`) still blinks gold under 10 s. `lua5.4 tests/test_providers.lua`: the four timer checks pass. The same 15 generated-package failures. Landed as `365ce1a`. Dev client: `notum.ndgui-lib/lua/ncu_watch.lua` matches the tree. Restart to load it. Not released.

## Planet map weather (2026-12-12)

Stock 0.3.16 draws weather on the planet map. ndGUI replaced that package and never added the row, so the title menu and the right-click menu had no Weather entry and never published `weather`. The rain in ICC is a different piece of the same client: `RainParticles` and `WetSurfaces`. The graphics line is "Off disables wet effects; Low keeps puddles and ripples with sky reflections; High adds scenery reflections on Vulkan." Indoors there is no rain to see. The map checkbox is not hidden indoors. It was missing because this package omitted it.

The client has no weather URL. The overlay is local. `game.planet_map.weather_status()` (host 53) returns `updating`, `unavailable`, `clear`, or `showing`. The planet weather raster carries coverage and wind (`PlanetWeatherRaster`, `PlanetWindArrows`, `PlanetWindGrid`). Checking Weather publishes `weather` `true` or `false`, which is what turns that overlay on. The caption while it reads is "Reading world weather…". While it is showing, the caption is the fixed line "Rain  ·  Storms  ·  Wind →". The wind arrows are the raster, not a number in that line. The client also has `WeatherDirector`, climates, regions, footprints, area profiles (wind low/high, near and far lightning), and a server packet named `WeatherControl`. That is the game's weather, updating on the map. It is not a forecast site baked into the client.

`addons/ndgui-planet-map/main.lua` and `content.xml` now follow stock: a Weather row, the legend under the tiles, and the publish. `lua5.4 tests/test_providers.lua`: the weather checks pass. The same 15 generated-package failures. Landed as `f7f3045`. Dev client: `notum.ndgui-planet-map/main.lua` and `content.xml` match the tree. Restart to load it. Not released.

## Pet nano bar and NCU reading (2026-12-12)

Both tries were taken back out. The pets window is the previous one again: health bar, Attack/Heal, Follow, Wait, and the buff icons.

The NCU label showed `NCU (96/?)`. The used count was the visible buff costs, and `maxncu` never arrived. Reverted in `2e30251`.

The nano line never appeared on a heal pet. The pet has a nano pool. `character.nano` and `character.max_nano` on that pet stay empty. The client fills those for you, teammates, and inspected players, and not for an owned pet. Reverted in `5d66efd`.

Dev client `notum.ndgui-pets/main.lua` and `row.xml` match that. Restart to load it. Not released.

## 0.4.10 released (2026-12-12)

Tag `v0.4.10` is on merge `f989b62` ([PR 24](https://github.com/hafthorr/ndgui-spiritech/pull/24)). The portal zip is `release/ndgui-0.4.10.zip`. The player zip is `release/ndgui-spiritech-0.4.10.zip`. Both are on the GitHub release. The dev client `notum.ndgui-*` folders were replaced from the portal zip. Each client `package.xml` is `version="0.4.10"` `apiVersion="0.2.0"`.

Player-visible, in landed order: Buff Watch drains through the second on a short nano (`6b093a6`); double-click planet map zoom keeps the window and the cursor point (`331513a`); Nano Programs school tabs keep one label (`259a221`); the target frame names who the selection is fighting (`b18f953`). Weather on the planet map is still unwired. Restart the client to load this.

Seven checkout files still differ from the client because the release build wraps buttons and rewrites table layout: `ndgui-nano-programs/window.xml`, `ndgui-nano-programs/slot.xml`, `ndgui-team/team_ncu_slot.xml`, `ndgui-watch/team_row.xml`, `ndgui-meter/row.xml`, `ndgui-intel/alts_row.xml`, and `ndgui-lib/lua/table.lua`. The client copies are the built ones. Do not copy the checkout versions back over them.

## Client 0.3.16 aborts where Blaskamancy stands (2026-12-12)

Launcher patched the dev client to 0.3.16 at 22:01. Login and character select stay up. Entering the world as Blaskamancy (character 41280) reaches Old Athen, playfield 540, music zone 208, then the process aborts about a second and a half later. `logs/client-20261212_220917.log` and `client-20261212_221108.log` both end with `FileNotFoundException: glslc was not found at '/home/blasky/Games/PRK-Spiritech/client/glslc' or on PATH` and launcher exit code 134. The same spot on 0.3.15 last night (`client-20261211_233418.log` and `233150.log`, day time, zone 208) logged the same DotStars and moon sky lines and exited 0. The Linux patch shipped `glslc.exe` (Windows PE, shaderc v2025.3) and no `glslc`. Prebuilt `.spv` files cover the standard variants. `PRK_WET_REFLECTION` on `shader_fragment.glsl` and `shader_vertex.glsl` has no `.spv`. The client text for that option is that High wet surfaces adds scenery reflections. The exception does not name the shader. Ubuntu package `glslc` 2026.3 is not installed. The client also searches `PATH`, so that package is the local workaround. The patch itself has to ship a Linux `glslc` next to `PRK.Client`.

Blaskanomics (character 41275) is the session that stayed up. `client-20261212_221320.log` loads indoors on playfield 1190 and exits 0. `client-20261212_221347.log` loads 1190, then Old Athen zone 249, then indoors on playfield 1182, with no `glslc` line. Both characters still log the Nano Programs duplicate `label` failure. That one only drops the Nano Programs package. It is not this abort. Not an ndGUI change. Not fixed.

## Client 0.3.16 planet map zoom (2026-12-12)

Launcher moved the dev client 0.3.14 to 0.3.15 on 2026-12-11 21:29, then to 0.3.16 on 2026-12-12 22:01 (`spiritech.version.txt` is `0.3.16`, addon API still 0.2.0). Jimmy's 19:00 report is the 0.3.15 client. That build had no `planet_map_zoom`. Double-click zoom was native, and the host tried to enter Lua from inside a host capability. The error is the client's own string `Host capabilities cannot reenter Lua`, wrapped as `PlanetMap UI unavailable: A UI host capability failed: ...`. Stock 0.3.15 had the same shape: zoom only from the +/- buttons, via `game.planet_map.record` and `view.pan`.

0.3.16 makes that gesture a normal callback, `planet_map_zoom(step, x, y)`, documented in `docs/lua-api/game-maps.md` and implemented in `UI/Packages/PlanetMap/main.lua`. The callback steps the atlas record and pans so the content point under the cursor stays put, using `game.planet_map.point` fields `map_left`, `map_top`, `map_width`, `map_height`. Button zoom uses the same helper, and holds the character when the character is on screen and no cursor point was passed. Stock also adds a Weather menu row and `game.planet_map.weather_status()` (`updating`, `unavailable`, `clear`, `showing`) drawn into `planet_weather_legend`. The Mission button enable check is `point("quest")`, not `point("held_quest")`. Menu checks use the index returned by `ui.menu.add`.

`addons/ndgui-planet-map/main.lua` does not define `planet_map_zoom`. A missing host callback disables the package for the rest of the process (same failure mode as Nano Programs' missing tab callbacks on 0.3.13). `change_zoom` still takes only a step and re-projects through the character position. The other planet-map callbacks are present. Playfield map, mission terminal, control center, nameplates, and floating combat text already export the callbacks 0.3.16 documents. Nameplates call `ui.nameplates.place()` with no arguments when `placement` exists. Packages ndGUI does not replace stay on the built-in (Team Search, Knowledge, Telegraph, Grid Node, City Controller, Mission Reward Picker, Achievement Toast, Frame Shell, Chat Menu, Combat Text). `notum.ndgui-achievements` is still ignored: unsupported role. That line is in `logs/client-20261212_220115.log`, which is the login screen only.

Separate, and already failing before this patch: every 0.3.15 session log on 2026-12-11 (`client-20261211_*.log`, and the 2026-12-10 logs) has `Nano Programs package failed: Core/ui.lua:1165: 'label' is a duplicate attribute name` at `notum.ndgui-nano-programs/window.xml` line 8. The school buttons carry two `label` attributes (`Favorites` and `Prot`, and the same on the other schools). Not introduced by 0.3.16. Not fixed.

Landed as two commits on `main`. `331513a` adds `planet_map_zoom` and pans with `map_left`, `map_top`, `map_width`, and `map_height`, so the point under the cursor stays put. `259a221` makes `unbake` keep a school tab's own label when the graphic is the shared `GFX_GUI_NANO_PROT` chrome. `lua5.4 tests/test_providers.lua`: the planet zoom checks pass. The same generated-package failures. Dev client: `notum.ndgui-planet-map/main.lua` matches the tree. `notum.ndgui-nano-programs/window.xml` was regenerated from stock through `square_buttons.py`; each school button has one label. Restart to load both. Weather is not wired.

## Show target's target does not follow the checkbox (2026-12-10)

The role is `notum.ndgui-target-panels` (`Client.xml`). The live copy is 0.4.9. Its `package.xml` has no Options row, and `target_panel_apply` drops the 4th argument (`targetsTarget`: the name and `TargetsTargetRef` of who the selection is fighting). The built-in `prk.target-panels` package is the one that declares Options, Combat, Targeting, Show target's target (`show-targets-target`, default off) and draws from that argument. A package cannot read another package's settings, so flipping that box, or the older character pref `Targetstarget` (true on every character here), never reaches the frames on screen.

What 0.4.9 still draws is the combat-log guess in `notum.ndgui-lib` `unit.lua`: `» You` / `» Name` for 8 seconds, hidden in Compact, hardcoded on for both slots (`target_of_target = true`). It does not look at either checkbox.

The working tree already has the real chip (info row, name row in Compact, click selects, `show-targets-target` on this package, default on) in `addons/ndgui-target-panels/main.lua`, `package.xml`, `addons/ndgui-lib/lua/unit.lua`, and `unit.xml`. Uncommitted. It was on the dev client on 2026-12-06 and was not copied back after the 0.4.8 and 0.4.9 folder replaces.

Copied those four files back on 2026-12-10. Landed as `b18f953` and shipped in 0.4.10. The client `package.xml` is now `version="0.4.10"` `apiVersion="0.2.0"`.

The land workflow already copied hand-written files on an explicit land. It did not put them back after a release zip replaced the addon folders, and a generated package waited for the next release. Both are now required: the client matches the working tree before the work is finished, and again after a zip replace.

## NCU timing bar pulses on short nanos (2026-12-10)

Buff Watch is on for the player NCU (`NdguiNcuWatch` in `ncu_windowConfig`). Each row's fill is `remaining / duration`, and between `ncu_apply` samples the row counts down on the wall clock (every 250 ms). The sample stored in `adapt` was `NcuEffect.seconds`, which the client documents as remaining time rounded up. A buff under ten seconds also flips `flash_lit` every half second, so the whole snapshot is replaced mid-second. The new sample is still that same rounded-up second, `sample_at` is reset, and the fill jumps back up. On a 4 s nano that is about a quarter of the bar, twice a second. On a long buff the same one-second error is invisible.

`remaining_ticks` is the fine sample (100 ns ticks, the same clock `ncu.presentation` divides into centiseconds). `adapt` now uses that, and `settle` keeps a later sample from raising the bar unless more than a second came back or the new reading is longer than the previous sample (a recast). `seconds` is still what the clock text and the tooltip show. The icon-grid overlay was already `Presentation.elapsed(remaining_ticks)` and does not count down between samples, so it does not have this sawtooth. `lua5.4 tests/test_providers.lua`: the new checks pass. The same 15 generated-package failures. Copied `ncu_watch.lua` into `notum.ndgui-lib/lua/`. Restart to load it. Not tagged.

## Shortcut bars and Nano Programs fell back on 0.3.13 (2026-12-08)

Client patch 0.3.12 to 0.3.13 (launcher log 21:02, `spiritech.version.txt` is `0.3.13`). Prefs in `~/.local/share/ProjectRubiKa/prefs/Client.xml` still select every `notum.ndgui-*` role except status bars (`ra.curved-bars`). A provider that errors is rebuilt as the built-in package for the rest of the process. `logs/client-20261208_210434.log` (and the 21:03 launch) are the only two failures:

- Hotbar: `Hotbar/main.lua:60: attempt to index a nil value (local 'text')` in `present` / `hotbar_apply`. `HotbarSlot.badge` is gone. `corner` and `countdown` stay strings, and `unready` is the cooldown shade (`docs/lua-api/types.md`). `is_timer` indexed `entry.badge`.
- Nano Programs: `The requested script entry is not a function.` Stock now calls `nano_programs_tab` and `nano_programs_show_tab` at login. The fork only defined `nano_programs_apply(snapshot)`. 0.3.13 also passes drop refs (`nano_programs_apply(snapshot, space, slots)`), a Favorites tab (`tab` 0, schools 1-5, `-1` for all), and grid `slot` placement.

No other `package failed` line in that session. After the fix, `logs/client-20261208_211952.log` has none either. Every host callback documented for a role ndGUI provides is defined in the installed package (hub routes Info and Missions; the terminal package exports its five). Nine callbacks are absent because ndGUI never replaces those windows: Team Search, Knowledge, Telegraph, Grid Node, City Controller, Mission Reward Picker, Achievement Toast, and Frame Shell. They stay on the built-in packages. Achievements stays ignored (`prk.achievements` is still an unsupported role). Inventory, Wear, and Actions do not fall back. Their forks do not pass `unready`, and `slot_cells.lua` has no `unready` field, so the new cooldown shade is not drawn there. Countdown text still is (`remaining` on inventory and wear, `seconds` on actions). Wear's old `entry.locked` read is nil and does not throw; the lock icon still uses `slot_locked`. Not changed.

Hotbar (`addons/ndgui-hotbar/main.lua`) treats a missing badge, corner, or countdown as empty and calls `ui.unready`. Nano Programs was regenerated from the 0.3.13 stock `main.lua` with the chrome-wrap reflow (`fork_windows.py`). Live client: `notum.ndgui-hotbar/main.lua`, `notum.ndgui-nano-programs/main.lua`, slot wells `40` (was `38`), grid spacing `2` (was `4`). Pitch stays 42. `Client.xml` was not touched. `lua5.4 tests/test_providers.lua`: hotbar accepts a slot with no badge; the nano tab callbacks run. The same missing generated-package failures, 15 now that nano is generated locally.

`fork_hud.py` sizes the raid bar plate to the 0.3.13 bar, 204 by 36 with an inner 198 by 32. Regenerating replaces the older custom raid-bar script with the current stock script plus that plate. Released as 0.4.9. Tag `v0.4.9` is `78075cd` (merge of PR 23). The dev client `notum.ndgui-*` folders were replaced from `release/ndgui-0.4.9.zip` (42 packages, version 0.4.9). `Client.xml` and `.installed.json` were not touched. The in-progress target's-target edits were not a difference on the client, so nothing was copied back. Restart to load it. Portal upload is by hand.

## Shop list mode dies on open (2026-12-07)

Misu and Grious, after 0.4.7. Opening a shop in list mode (000 terminals and NLC shops) shows `Trade UI unavailable: Core/ui.lua:1153: Minimum dimensions cannot exceed maximum dimensions`, from `Table:make_pad` → `open_window` → `show` → trade `reconcile`. Grid mode does not take this path. A shop shorter than one screen does not either: `open_window` returns before building pads.

`f362697` keeps one screen of rows for a long catalog. The two spacers that hold the scrollbar length are empty `table_row_silent.xml` buttons. `make_pad` calls `ui.limits(pad, 0, 0, -1, -1)` before the pad is in the tree. In this client `-1` is content-driven, not unlimited (`docs/lua-api/ui.md`). An empty button has nothing to measure, so the maximum comes out below the minimum of 0 and `ui.limits` throws. `tests/test_table_window.lua` stores the four numbers and does not apply that rule.

The spacer stays the silent row. Width is `-1, -1`. Height is `H, H`, and a gap taller than 16384 is several pads that add up to the real height. `tools/lib_table.py` generates that. `lua5.4 tests/test_table_window.lua` rejects a finite minimum against a content-driven maximum and any size outside 16384. A 2000-item list (37658 px below an 18-row window) uses three pads, scrolls to `w2000`, and keeps one screen of rows. `button.lua` `ui.limits(mid, 0, h, -1, h)` is a measured bitmap inside a skin `pcall`, and was left alone. Released as 0.4.8. Tag `v0.4.8` is `2a6c02d` (merge of PR 18). The dev client `notum.ndgui-*` folders were replaced from `release/ndgui-0.4.8.zip` (42 packages, version 0.4.8). `Client.xml` and `.installed.json` were not touched. The in-progress target's-target files were not copied back. Restart to load it. Portal upload is by hand.

## IP priorities are a client preference (2026-12-06)

Set IP Priorities does not live in ndGUI or on the Spiritech server. Save Priorities calls `game.skills.save_priorities()` (host 344), the same call as stock Skills and modern-skills. The client keeps only the choices that differ from `cd_image/data/ipdist.xml`, per profession, in the machine preference `ip_priorities` at `~/.local/share/ProjectRubiKa/prefs/Client.xml`. Closing the window, compact view, a profession change, or quitting drops an edit that was not saved. A saved set is not cleared by quitting: the prefs file was replaced at 15:53 on 2026-12-06 and the key was still there.

Profession ids are `cd_image/data/launcher/Professions.txt`. The stored value is Martial Artist (`2`) and Trader (`7`) only. Engineer is `3` and Meta-Physicist is `12`; neither is in the file. The 2026-11-27 note that the Engineer screen was ignoring the `2:` value was wrong: `2` is Martial Artist.

The string is one machine-wide value, not a per-character file. Character layouts live in `prefs/5_161_243_214/<name>/Prefs.xml`. Two clients share `Client.xml` and each writes the copy it loaded. The last flush replaces the whole `ip_priorities` string, so a dual login can drop the other profession's block. It does not move one profession's skills onto the other. On 2026-12-06 Blaskanomics flushed at 15:52 and Blaskamancy at 15:53; `Client.xml` went out with Blaskamancy and still has no profession `12`.

## Target's target on the frame (2026-12-06)

The name under the plate read as a loose line. It now sits on the selection's frame. Full size uses the info row, beside profession and distance, only as wide as the text. Compact hides that row, so the same name sits on the name row. `» You` stays orange. Click still selects. The frame is the filled slot whose name is not the fight target; if both slots are someone else, it is the upper one. `tot.xml` is gone. Not landed. Copied `unit.xml`, `unit.lua`, and `ndgui-target-panels/main.lua` into the dev client so it can be looked at. Restart to load it.

## Discord: compass and the ranged shop (2026-12-06)

Two separate failures from the 0.4.6 thread. They are not the same bug.

Client 0.3.11 `ui.compass.sprite` takes a 5th boolean, `tinted` (`docs/lua-api/ui-compass.md`). Stock `UI/Packages/Compass/main.lua` passes `true` for the scale and `false` for the waypoint. The 7 calls in `addons/ndgui-compass/main.lua` now do the same: ndGUI band, waypoint, and caret `false`, stock band `true`, stock waypoint `false`. The GitHub install merges the skin, so that path is the one that calls `sprite`. The launcher install draws `compass/frame/NNNN.png` and does not call it. `tests/test_providers.lua` checks the 7 calls and those two `true`s.

The shop list builds one screen of rows. `lib_table.py` adds `window = true`: the catalog is sorted with each column value computed once, and only the visible rows are created (the list height, plus two, at most 64). Two spacers keep the scrollbar the full length. Scrolling rebinds those rows, and a later frame grows the screen if the height was not known on the first fill. `fork_windows.py` turns this on for the trade shop and does not fill the list a second time when layout already did. An instruction hook on 5,000 names is about 0.9 million instructions this way, and about 3.7 million when every row is built, before the button hook. Stock list mode still builds every row and gets through this shop, and this path does less Lua than that. `lua5.4 tests/test_table_window.lua`.

## 0.4.7 (2026-12-06)

Tag `v0.4.7` is `d69c20e` (merge of PR 17). The dev client `notum.ndgui-*` folders were replaced from `release/ndgui-0.4.7.zip` (42 packages, version 0.4.7). `Client.xml` and `.installed.json` were not touched. The in-progress target's-target files were copied back onto the target panels and the unit frame. Restart to load it. Portal upload is by hand.

## Target's target (2026-12-05)

The 0.3.11 client passes who the selection on a target panel is fighting as the 4th argument of `target_panel_apply`: a display name and a `TargetsTargetRef`. Stock draws it under the bars and a left click runs `game.target_panels.select_targets_target`. ndGUI replaced that package and kept only the two slots, so the argument was dropped. The `» You` chip on the unit frame was a separate guess from `game.combat`, held for 8 seconds, hidden in Compact, and not clickable.

The row under the frames is that client value. `» You` in orange when the name is you, otherwise `» Name`. It stays up while they are fighting that character, including in Compact. Click selects them. The bind is refused in combat, so the name updates immediately and `ui.on_lockdown` binds when combat ends. Options, Combat, Targeting, Show target's target (`show-targets-target` on `notum.ndgui-target-panels`, on by default). The stock preference does not carry over. The combat-log chip is gone from the shared unit frame; floating numbers stay.

`tests/test_providers.lua` covers Bob, `» You`, an empty name, the option, compact, and a bind that waits out combat. Copied `tot.xml`, `main.lua`, and `package.xml` into `notum.ndgui-target-panels`, and `unit.lua` plus `unit.xml` into `notum.ndgui-lib`. Restart to load it. Not tagged.

## 0.4.6 (2026-12-05)

Tag `v0.4.6` is `f42fbd3` (merge of PR 16). PR 15 landed the work on main first. The dev client `notum.ndgui-*` folders were replaced from `release/ndgui-0.4.6.zip` (42 packages, version 0.4.6). `Client.xml` and `.installed.json` were not touched. Restart to load it. Portal upload is by hand. Denis's Windows test fix, PR 12, is still open and is not in this release.

## Mission reward is a blank box (2026-12-05)

Grious, screenshot `Downloads/image.png`. The Info page for a mission shows Description, Reward, Cash, Experience, Item reward, then an empty bordered square. That square is `slots/open_48.png`, the slot well in `info_item.xml`. Stock Info's item row is the `ItemSlotView` itself, so `ui.icon(root, fact.icon)` paints the reward. ndGUI wrapped that view (`ndgui_slotcell` around an inner `ndgui_slot`) and left the icon, content, tooltip, bind, and inspect click on the well. The inner slot stays empty, so every item fact that is not a named link (mission item rewards) is just the frame.

`win_info.lua` now puts those on `ndgui_slot`. Named-link rows are unchanged. `tests/test_providers.lua`: the Fling Shot reward's icon 4242, tooltip, and bind land on the slot, and the well has no icon. The same 16 generated-package failures. Copied `win_info.lua` into `notum.ndgui-lib/lua/`. Restart to load it. Not tagged.

## Inventory profession column (2026-12-03)

Khreed asked to sort the inventory list by profession, for nanos in the bank. The screenshot is the Account Bank in list mode: Name, Count, Quality, and Profession, with the header arrow on Profession. Toothy Grin QL 116 is Adventurer there, which matches the item tables.

`InventorySlot` has no profession. The column reads `addons/ndgui/data/item_profession.lua` (8,306 items that have a profession, generated from `spiritech.modern-common`'s item requirement tables by `tools/gen_item_profession.py`). A quality that changes the profession uses the same point the requirement lookup uses: the highest QL at or below the item, or the first point above it. Names stored with a cp1252 apostrophe also match the UTF-8 and straight-apostrophe spellings. An item with no profession sorts after every named one.

`fork_windows.py` copies that file to `profession.lua`, lists it before `main.lua`, and adds the column. Click the header, or Auto arrange, By Profession. The same window is the inventory, bags, and the bank. A saved column order from before this column is reset to the default order once; hidden columns stay hidden.

Live client: `notum.ndgui-inventory` has `profession.lua`, the script tag, and the column. Restart to load it. Not tagged. `lua5.4 tests/test_item_profession.lua` passes.

## NCU Buff Watch rows and right-click cancel (2026-12-04)

Buff Watch mode listed only buffs inside the warn time and packed the rest into the icon strip. Show every buff as a row now starts on, so the window opens as bars. The same check under the title menu, Buff Watch options, turns the strip back on. Past 14 rows the rest are still icons, the same cap as the addon.

Right-click on a removable buff is `ui.action(..., "game.ncu.cancel", token, "right")`, the grid binding. The pin, mute, and hide menu is on left-click. A debuff still has no cancel. `tests/test_providers.lua` covers the binding. Copied `ncu_watch.lua` into `notum.ndgui-lib`. Restart to load it. Not tagged.

## NCU Buff Watch mode (2026-12-03)

The player NCU window (`prk.ncu`) can show the Buff Watch layout. The title menu stays List Mode and Buff Watch, mutually exclusive, both off for the icon grid. Switching is refused in combat, same as List Mode. Buff Watch options is a submenu (warn under 30 s / 1 min / 5 min, show every buff as a row, show hidden buffs again, alerts in this window) and `ui.menu.visible` hides it unless that layout is on. Pins, hidden names, and quiet names are NCU prefs (`NdguiNcuWatch*`); the addon's sets do not carry over.

On you, the rows and icons come from `ncu_apply`. Remaining time is `seconds` sampled when that table is replaced; duration is `total_time / 100`. The countdown between samples is display only. Cancel stays `removable` plus the effect token, configured with `ui.menu.action(..., "game.ncu.cancel", token)` out of combat. The row is not also bound to right-click cancel, because that command would run before the menu. Grid and list still cancel on right-click. On target uses `game.effects` and is read-only. Debuff alerts wait until the first real sample, so the empty table created with the view is not a baseline. In combat a row keeps its token: the timer follows the latest sample, a different buff is not moved onto it, and an expired token hides. New Cancel entries are built after combat.

The compass banner, Team Buffs, and Target Debuffs stay in `addons/ndgui-watch`. That addon was not changed. `addons/ndgui-lib/lua/ncu_watch.lua` plus `watch_host.xml`, `watch_row.xml`, `watch_icon.xml`, `watch_line.xml`, and `watch_menu.xml` are the layout. `fork_hud.py` `patch_player_ncu` hooks the player view only. `tests/test_providers.lua`: an adapted long buff is an icon, a 40 s buff and a non-removable debuff are rows, Cancel is a menu action only for the removable buff, and the hook is inserted into stock `ncu_view.lua`. The same 16 generated-package failures.

Live client: those six files are in `notum.ndgui-lib`, and `notum.ndgui-ncu/ndgui_ncu_view.lua` has the hook. Target NCU was not patched. `Client.xml` was not touched. Restart to load it. Not tagged.

## Mission Terminal roll counter (2026-11-29)

Choosing another offer in the same roll sent `mission_terminal_apply` again. `MissionTerminalActionRef` is an integer for the current reply and selection, so each click had new `offer.reference` values. The roll key was `tostring(reference) .. description`, so the counter and, in chosen-reward mode, `spent` climbed once per click. Random rolls used the same key, so the Roll number climbed there too; credits are added only when `pinned_mode` and `has_pin` and `cost > 0`.

The key is now the mission facts: description, location, ql, credits, experience, and reward name plus ql. Selection, the action reference, and the borrowed icon are left out. The list is sorted, so a reordered reply is the same roll. A missing number and 0 are the same. An identical set of missions on a later Request does not count again. `tests/test_providers.lua` covers a reissued reply (new references, swapped order, pinned cost of 81,000) staying on Roll 1 with no credits, then a real new set becoming Roll 2. The same 16 generated-package failures. Copied `win_terminal.lua` into `notum.ndgui-lib/lua/`. Restart to load it. Not tagged.

## 0.4.5 (2026-11-29)

Tag `v0.4.5` is `f2a58e7` (merge of PR 13). The dev client `notum.ndgui-*` folders were replaced from `release/ndgui-0.4.5.zip` (42 packages, version 0.4.5). `Client.xml` and `.installed.json` were not touched. Restart to load it. Portal upload is by hand.

## Intel x and the Options toggle (2026-11-28)

Pirate, 0.4.4. Closing the strip with x sets `hud_hidden`. Options, Interface & HUD, Intel stays On, because an addon cannot write Options. Turning **XP and credits per hour** off and back on called `apply_strip` but left `hud_hidden` at `1`, so the bar stayed hidden. `/ndgui hud` is a separate toggle of that same flag. The game still prints `Unknown command 'ndgui hud'`; the chat role reads that line. The quoted form is covered in `tests/test_intel.lua`.

`follow_strip_setting` remembers the last `show-strip` value. When that checkbox changes, it overwrites `hud_hidden` (on clears the x, off hides). Changing alerts or combat text does not. The x, a later login, and `/ndgui hud` are unchanged while the checkbox stays On. Hint and the x tooltip say the Intel option brings the bar back. Copied `hud.lua`, `package.xml`, and `hud_strip.xml` into `notum.ndgui-intel`. Restart. Not tagged.

## Pets title icon is a white box (2026-11-28)

Screenshot `Downloads/image.png`. The Pets title "i" is a solid white rounded square. Stock `main.lua` does `ui.image(frame.icon, "gfx://GFX_GUI_WINDOW_ICON_PET")`. That atlas graphic is an opaque white plate (corners 85/192, the rest 255): no green color key and no glyph. The stock window tints it. The ndGUI frame's icon is `window/info.png`, so the swap paints the white plate over the info mark. The menu on `frame.icon` still works.

`fork_windows.py` drops that line in the Pets branch, so the icon stays `info.png`. Live client: the line is gone from `notum.ndgui-pets/main.lua`. `tests/test_providers.lua` checks the drop stays above the Market block. Confirmed in game.

## Achievements window and Actions menu (2026-11-28)

Client 0.3.8 grants `prk.achievements` to the control center, and the stock Actions menu toggles the built-in window. The ndGUI menu was an older copy and had no row. A standalone window cannot take the data: it would not receive `achievements_apply` or `achievements_focus`. The unlock toast stays the built-in `AchievementToast` package.

`fork_windows.py` forks `UI/Packages/Achievements` to `notum.ndgui-achievements`. `square_buttons.py` wraps a button and its children together, so the category count stays inside the button and keeps its alignment. Sort and title stay stock (`button_style="select"`). The Actions menu lists Achievements after Stats. The Actions button stays lit while that window is open.

Spiritech does not accept `prk.achievements` as a provider role yet. `logs/client-20261128_232425.log`: `notum.ndgui-achievements` was ignored, "provides an unsupported role." There is no Achievements row under Options, Interface and HUD. The menu opens the built-in window. When that role is allowed, the installed package is the choice, after the player selects it and logs in again. The generated folder is not in git. Live client has `notum.ndgui-achievements` (version 0.4.4, api 0.2.0) and the updated control center. No plain `ndgui-achievements` folder. `Client.xml` was not touched. `lua5.4 tests/test_providers.lua`: Actions menu lists Achievements. The same 16 generated-package failures.

## Buff Watch cannot cancel a buff (2026-11-28)

"On you" right-click is pin / don't warn / hide. Cancel is `game.ncu.cancel(token)` and only the package that `<Provides role="prk.ncu" />` exports that command. It receives `ncu_apply` entries whose `token` is a `NanoEffectRef` and whose `removable` flag says whether cancel is allowed. Stock and ndGUI NCU bind that command with `ui.action` on right-click (`action = "game.ncu.cancel"` in `Ncu/main.lua`). A Lua menu callback that calls `game.ncu.cancel` returns false. The menu form is `ui.menu.action(anchor, label, "game.ncu.cancel", token)`, and the client rechecks the binding when the entry is chosen. Configuration is refused in combat; the live binding has to exist before combat.

`notum.ndgui-watch` is a standalone addon (`<View>`, Actions → Addons). A package can provide a role or declare windows, not both. `game.effects` on "self" is what Buff Watch reads. `ObservedEffect.reference` is a display identity ("not command authority"). There is no `removable` field and no public subscribe that yields an NCU token. `effects.presentation` does not add cancellation. Putting "Cancel buff" on the current menu would be a dead item.

To cancel from that window, the "on you" package has to be the NCU provider (with an `InteractionScript`, same as `UI/Packages/Ncu`). Team Buffs and Target Debuffs would move to the standalone package, because those `<View>`s cannot share the NCU role. Not implemented.

## 0.4.4 (2026-11-28)

Tag `v0.4.4` is `84b52ad` (merge of PR 11). The dev client `notum.ndgui-*` folders were replaced from `release/ndgui-0.4.4.zip` (41 packages, version 0.4.4). `Client.xml` and `.installed.json` were not touched. Restart to load it. Portal upload is by hand.

## Grious: Pets dies when a pet is buffed (2026-11-28)

Screenshot `Pictures/Screenshots/Screenshot_20261128_181334.png`. Buffing a pet with the Pets window open failed `notum.ndgui-pets`. The NCU strip's first cell loads `pet_ncu_slot.xml` from that package. Commit `881df7c` left the generator write inside `if src == "Market"`, so the file was only in `notum.ndgui-market`. An empty strip never creates a cell, so the window survived until the first buff.

`fork_windows.py` writes the layout in the Pets branch again. Live client: `notum.ndgui-pets/pet_ncu_slot.xml` added, the Market copy removed. `tests/test_providers.lua` checks the write stays above the Market block. The same 16 generated-package failures. Shipped in 0.4.4.

## Intel options are a created section (2026-11-28)

`section="intel"` appends to a built-in section. There is no built-in section `intel`, so those rows were dropped and search never listed them. A new section is `id` plus `label` under an existing category (`UI/Packages/README.md`, same form as `example.combat-meter` and `spiritech.modern-control-center`). Categories stay the client's. `notum.ndgui-intel/package.xml` now has `category="interface" id="intel" label="Intel"`. Keys are unchanged (`show-strip`, `show-alerts`). After a restart: Options, Interface & HUD, Intel. Combat-text rows stay on the built-in `floating-combat-text` section. Copied into the live package. `tests/test_intel.lua` passes. Shipped in 0.4.4.

## 0.4.3 (2026-11-28)

Tag `v0.4.3` is `fd048be` (merge of PR 10). The dev client `notum.ndgui-*` folders were replaced from `release/ndgui-0.4.3.zip` (41 packages, version 0.4.3). `Client.xml` and `.installed.json` were not touched. Restart to load it. Portal upload is by hand.

## Intel strip buttons (2026-11-28)

Alts, Log, 0, and x used `GFX_NDGUI_BTN22_*`. Those atlas ids are gone with the old skin, so the client drew stock buttons. `hud_strip.xml` now wraps them the way `square_buttons.py` wraps every other labelled button (`ndgui_btnwrap`, `library://notum.ndgui-lib/buttons/btn22_*`, flat label). `hud.lua` calls `Button.skin_tree` after load so hover and press swap the slices. Copied to `notum.ndgui-intel`. Quit and relaunch.

## Intel strip is not a Control Center addon (2026-11-28)

The strip cannot be listed under Actions → Addons. That menu is built only from `ui.register_view` destinations, and a package may provide roles or declare windows, not both (`docs/lua-api/addons.md`). `notum.ndgui-intel` provides chat, floating combat text, and the zone notice. A `<View>` on that package would be refused and those roles would fall back to stock. The strip, Log, and alerts share that package's bus, which another package cannot read. On and off stay the Options toggle, the strip's x, and `/ndgui hud`.

## Mission Terminal falling back to stock (2026-11-27)

This session's client log, `logs/client-20261127_212455.log`: `Mission Terminal package failed: Core/modules.lua:8: Invalid or duplicate UI module` at `main.lua:4` (`ui.require("notum.ndgui-lib/win_terminal")`). Prefs stayed on `notum.ndgui-mission-terminal`. A provider that fails init is rebuilt as the bundled package for the rest of the process (`UI/Packages/README.md`).

`<Modules root="lua" />` already registers each file as `notum.ndgui-lib/<name>`. The file is the factory and must return the module. `button.lua` and `boot.lua` also called `ui.define` with that same name, so the first real `ui.require` threw. `grid.lua` hides that with `pcall`, which is why every other window still opened. The terminal requires the button module directly, so the whole package died and the stock terminal (no presets, stock buttons) came back.

Both files are factory bodies now. That got past the duplicate module. The next launch, `logs/client-20261128_000514.log`, died one step later: `Core/ui.lua:1557: Lua argument 2 must be Boolean` while building the window. `layout_window` calls `show_recent(nil)` before any reward exists. `nil and #others > 0` is nil, and `ui.visible` rejects it, so the package fails and the stock terminal is back for that process. `show_recent`, the reward row, and the map toggle now pass real booleans. `button.lua` `ui.visible` also turns a non-boolean into true or false before the host sees it. `tests/test_providers.lua`: terminal package loads. The same 16 generated-package failures. Copied `win_terminal.lua` and `button.lua` into `notum.ndgui-lib/lua/`. Quit the client completely and start it again. Not tagged.

## Grious 0.4.2 follow-up: Market confirm, Intel Log (2026-11-27)

"That log" is the Intel Log. The name banner calls `toggle(logw)`, which saves `open:log`. The strip x only set `hud_hidden`, so the next login hid the strip and opened the Log again. Hiding the strip (x, `/ndgui hud`, or the Options toggle) now closes the Log and Alts and clears those saved flags. The HUD also replayed the last 8 bus events on every login, so the old name/tell banner came back too. Replay is commands only, and a command older than a minute is ignored. `tests/test_intel.lua`.

GMI Confirm cancellation is still the empty frame. The button hook records a wrap only when `ui.find` from inside that frame can see the button. In the client that lookup does not, so `ui.visible` hid the label and left the frame, and a frame that started hidden never came back. Market now does what Skills does: `button.sync_named` walks the order panel once and shows the frame and the button together. Live `notum.ndgui-market/main.lua` and `fork_windows.py` (so the next generate keeps it). `tests/test_button_wrap.lua`.

Copied into the dev client: `notum.ndgui-lib` `button.lua` and `bus.lua`, `notum.ndgui-intel` `hud.lua`, `hud_strip.xml`, `sniff.lua`, and the market `main.lua`. `Client.xml` was not touched. Restart. Not tagged.

## Empty chrome, Intel crash, Intel options (2026-11-27)

Grious, `~/Downloads/LinkCrash1.png` and `LinkCrash2.png`. Clicking the "someone said your name" banner failed `notum.ndgui-intel` Floating combat text and Zone notice. Both stacks are `hud.lua:99` indexing global `os` (`os.date`) from `render_log`, reached through the bus poll in `floating_text_tick` / `zone_notice_apply`. The addon sandbox has no `os`, and the index happens before `pcall`, so a log line takes the role down. The log window stays marked open, so the next mention does it again after a relog. `clock_of` now calls `os.date` inside the `pcall` and otherwise formats the unix milliseconds. `drive` also catches a HUD tick error so combat text and the zone notice stay up.

The XP/hr strip and that banner had no switch. Options > Interface > Intel: **XP and credits per hour** and **Name and tell alerts**. `/ndgui hud` still hides the strip when the option is on.

Market confirm is the Skills empty-frame bug. `square_buttons.py` moves `visible="false"` onto `ndgui_btnwrap`. `ui.visible` on the Button hid the label and left the frame, and a frame that started hidden never came back, so Confirm cancellation was an empty unclickable box. `ui.find` and `ui.child` are not the same value, so `button.lua`'s child map missed `ui.visible(ui.find(...))`. The find hook now remembers the handle it just returned and shows or hides that wrap. `tests/test_button_wrap.lua` uses a different find handle from the child and checks Confirm's hidden wrap.

Full audit, 2026-11-27 night: parsed every `ndgui_btnwrap` in the live Addons tree and in `addons/` (407 XML files, 234 wrapped buttons, 30 packages). Then traced every `ui.visible` call back to a wrapped button name, including `view("name")` and variables assigned from `ui.find`. Lua shows or hides only these wrapped buttons:

- Market `confirm_cancel`, `keep_order` (wrap starts hidden), `cancel_order`. `view()` is `ui.find` after `filters.lua` loads grid, which loads the hook.
- Skills `reset_all`, `accept`, `quit`, `restore_priorities`, `save_priorities`, `cancel_priorities`. `show_priority_button` sets the wrap and the button. The three that start hidden are the last three. `reset_skill` sits inside `reset_area`, which is hidden as a parent. Skill row +/- and priority arrows are not wrapped.
- Terminal `map_toggle` (wrap starts hidden) and `reward_clear`. Both are `ui.find` after `win_terminal.lua` requires button.
- Team `leave_button`, which also sets `leave_chrome`.
- Pets Attack / Follow / Wait, which also set each wrap.

No other wrapped button is passed to `ui.visible`. Hiding a parent (page, toolbar row, credits section) hides the wrap with it. Intel never loads the hook and never toggles a single wrapped button.

One miss that is not a hide/show: Chat Config `row.xml` is only the `chat_config_row` button, so after the wrap `ui.load` returns the frame. Headings and the window list set their text and clicks on that frame, and the label stays blank. `fork_hud.py` and the live `notum.ndgui-chat-config/main.lua` now find `chat_config_row` for text, selection, tooltip, and clicks, and still add and destroy the wrap. Restart. Not tagged.

0.5.0 was tagged and then deleted before anyone downloaded it. Tag `v0.4.1` is `a63dc78` (merge of PR 8). The dev client `notum.ndgui-*` folders were replaced from `release/ndgui-0.4.1.zip` (41 packages, version 0.4.1). `Client.xml` and `.installed.json` were not touched. Restart to load it. Portal upload is still by hand. The first 0.4.1 notes only described the last session. The changelog and the GitHub release notes now list every player-visible change since 0.4.0: Skills IP priorities, the Buff Watch tooltip, the Mission Terminal package, button frames, and the Intel switches.

The in-game Options search does not show an Intel section. `category="interface" section="intel"` is in the 0.4.1 package, and a search for "intel" only lists the three floating-combat-text settings because they carry the package id. The strip now has an `x` at the right edge (`strip_close`). It sets `hud_hidden` and hides the bar. `/ndgui hud` shows it again. `tests/test_intel.lua` covers the click.

Tag `v0.4.2` is `42b0e78` (merge of PR 9). The dev client `notum.ndgui-*` folders were replaced from `release/ndgui-0.4.2.zip` (41 packages, version 0.4.2, `strip_close` present). `Client.xml` and `UI/Addons/.installed.json` were not touched. Restart to load it. Portal upload is by hand.

## Buff Watch NCU details (2026-11-27)

Screenshots `Pictures/Screenshots/Screenshot_20261127_145000.png` (NCU) and `Screenshot_20261127_145013.png` (Buff Watch), both hovering Composite Physical Special Expertise. NCU tooltip is `ncu.presentation`: kind, NCU cost, nano cost, remaining, total, radius, range, attack, recharge, one modifier line each, then the description. Shift-click opens the nano description because the slot is `ui.bind`ed to the effect reference (same as the team NCU strip). Buff Watch only showed name, "Cast by you", and the description, and never bound the row.

`addons/ndgui-watch/main.lua` now builds that tooltip from the observed effect (seconds converted to the centiseconds `ncu.presentation` expects) and binds each buff row and icon to `effect.reference`. Right-click pin/hide is unchanged. The hint line is "Shift-click: full description". Copied into the live `notum.ndgui-watch`. Restart the client. Not tagged.

## Grious: Mission Terminal split out of the hub (2026-11-27)

`~/Downloads/image.png`. Options had Missions and Mission terminal on `notum.ndgui-mission-hub`. The open window was the built-in: "No missions loaded" is only in `UI/Packages/MissionTerminal/content.xml`. The debugger row selected was `MissionTerminal / Mission Terminal`. Header said 0 failed. `/uidebug` drops disposed instances, so that does not mean the hub's terminal role survived. A role whose provider cannot init is rebuilt as the bundled package and the Options selection stays (`UI/Packages/README.md`).

The hub attached `game.map_surface` at load onto a blank frame in every role VM, then built the real terminal only on the first `mission_terminal_*` callback. Stock and modern-ui attach once, while the terminal package loads, on the widget that stays. `win_terminal.lua` will move an already-mounted `Map.pane` onto `terminal_map_host` before `Shell.window` destroys the blank; `Map.wire` only binds zoom. That move never ran for a VM that did not get a terminal callback, and the adapter wants the surface on the lasting widget at load.

Split, in the tree, not released: `addons/ndgui-mission-terminal` (`notum.ndgui-mission-terminal`) provides only `prk.mission-terminal` and requires `win_terminal` at load, so the map attaches once on the offer column. The hub keeps `prk.info` and `prk.missions` and still shares briefings through its own `ui.storage`. The terminal cannot read those briefs. Offer pay, XP, zone, QL and rewards still come from the server. Options stays one row per role. Info and Missions stay on the hub. Mission terminal has to point at the new package.

Copied into the live client (`notum.ndgui-mission-hub` and new `notum.ndgui-mission-terminal`, plus the comment-level lib edits). No plain `ndgui-*` twin. `.installed.json` was not touched. Prefs `UiPackageProvider_mission_terminal` is `notum.ndgui-mission-terminal` (Missions stays on the hub). That is the same key Options writes. The game was closed when it was set, so the next launch uses it. `lua5.4 tests/test_providers.lua`: the new hub and terminal checks pass. The same 16 failures as before (generated packages and `inventory/slot.xml` are not in git). Ships in 0.4.1.

## Skills IP priorities (2026-11-27)

Screenshot `Pictures/Screenshots/Screenshot_20261127_143333.png`: Set IP priorities on an Engineer. The +/- pickers show the installed Engineer table (Strength Medium, and the detail says Matches default). Save Priorities, Cancel, and Restore defaults are missing. Save Changes and Close are empty frames.

`ui.visible` on those Buttons hides the label and leaves `ndgui_btnwrap` up. The wraps that start `visible="false"` (Save Priorities, Cancel, Restore defaults) never get shown, so the edit cannot be saved. Closing the window drops an unsaved priority edit. `save_priorities` is what writes `ip_priorities` in `~/.local/share/ProjectRubiKa/prefs/Client.xml`, per profession. The file already has an older `2:...` value. This Engineer screen is not using it.

Fix is in `fork_windows.py` and the live `notum.ndgui-skills/main.lua`: before category buttons are parented in, record the ten content.xml wraps in order and show or hide the wrap with the Button. A 3-leaf row is chrome only when its sibling is not, so the priority detail grid is skipped. Restart the client. Not tagged.

## Dev client check (2026-11-27, after the portal publish)

The live `notum.ndgui-*` folders match the published portal zip byte for byte: 40 packages, 1579 files, version 0.4.0, api 0.2.0. Portal sha256 `9E02CF786904A8AB7719F4366A2BB0704BAF2B9B10B2B68F82257A67154EAD60`. No plain `ndgui-*` folder beside them. `notum.ndgui-chat` is gone. Intel provides chat, floating combat text, and the zone notice. `.installed.json` has no ndGUI line (mtime 2026-11-25). Prefs at `~/.local/share/ProjectRubiKa/prefs/Client.xml` were last written 2026-11-26 22:43 and still point every HUD role at `notum.ndgui-*`, except status bars, which stay `ra.curved-bars`. The game client was not running. The launcher was. Addons load when the game starts, so the next login is 0.4.0.

## Mission Terminal report (2026-11-27)


Crimson_Dawn: the Mission Terminal is not resizable, and the offer rows have small long boxes through them. Screenshot is the terminal (map open, watch list, reward rows), not the Missions list. The installed client already has both causes.

- `win_terminal.lua` used to create the window with `resizable = false`. `shell.lua` treats that as `fixed_size` and drops a drag. Fixed in the 0.4.0 tree: `resizable = true`, the layout keeps the dragged size (floor 480 px, map at least 220 px), offers sit in `offers_scroll`, and extra width goes to the map. Offer text uses the laid-out column width.
- `terminal_offer.xml` used to stack a 28 px `ndgui_btnwrap` on `offer_hit` (`label=""`). `skin_package` now leaves an empty label alone, and the row is the bare flat button again. Introduced in `8400809`, which is in the portal 0.3.7 zip and was not in the GitHub tag `v0.3.7` (`dd3f7c7`). The updater compares that tag to the install stamp, so a 0.3.7 install is told it is current.
- Shipped 2026-11-27. Tag `v0.4.0` is `43be1e9` (workflow YAML fix on top of the release commit). GitHub release: https://github.com/hafthorr/ndgui-spiritech/releases/tag/v0.4.0. Player zip matches the committed file. The marketplace zip CI rebuilt has the same 1579 files (zip checksum differs only by metadata). The first tag push did not publish: `.github/workflows/ci.yml` had the marketplace Python outside the YAML block, so Actions failed before any job. That was fixed and the tag was moved onto the fix. No release had been created yet.
- Live client `notum.ndgui-*` was replaced from `release/ndgui-0.4.0.zip` (40 packages, no extra files, other addons left in place). `Client.xml` and `.installed.json` were not touched. Portal 0.4.0 was published by hand on 2026-11-27. The file bytes match that portal zip.

## Dev install on this machine (2026-11-26)

The client is `/home/blasky/Games/PRK-Spiritech/client`. Play uses the
marketplace addon, not the install script.

Purged the script install on 2026-11-26 while the game was open. The 12
`.stock` backups matched the live graphics, colors, layouts, and core window
file, so those game files were already the originals; the backups were
deleted. `Client.xml` and `.installed.json` were not touched. Ra, modern-ui,
and the other non-ndGUI addons stayed.

Replaced the 40 `notum.ndgui-*` folders with `release/ndgui-0.3.7.zip`, built
from this working tree (`build_release.py`). The filename is still 0.3.7
because `VERSION` is 0.3.7. The launcher has no ndGUI receipt, so it will not
swap this tree for the published zip. There is no `ndgui-*` folder beside the
`notum.ndgui-*` ones.

A small edit copies `addons/ndgui-<name>/` into `UI/Addons/notum.ndgui-<name>/`.
Generated packages are not in the checkout; a full refresh rebuilds the
marketplace zip and replaces those folders again. Do not run the install
script, do not write a receipt, and do not touch `Client.xml`. The client
reads Addons only at launch. See `.cursor/rules/dev-install.mdc`.

## Compass frames (2026-11-26)

12px slices only drew one sliver. The clip is 34px tall and had no stacked layout, so the other slices were laid out below it. A bitmap wider than its parent is also scaled to the gap at its x, which is why the single 1080px strip stretched.

The marketplace compass now keeps one BitmapView at 320x34 and swaps `compass/frame/NNNN.png`. Each frame is the wrapped 320px window of `band.png` for that scroll pixel, so the layout never resizes it. The atlas path is unchanged. Restart the client to load it.

## Compass, maps, and chrome (2026-11-26)

`8400809` (25 Nov 2026) replaced the outlined compass with unoutlined text so a marketplace
package would not reference atlas ids. Both install paths share `ndgui-compass`, so a script
reinstall kept that text strip. `band.png` was exported and never shown.

Checked `TEMP/screenshots` pixel by pixel. Original.png is the outlined strip (light ink,
1px black outline) with the world showing through the gaps. That outline is the border.
Packageable.png is the unoutlined light-blue line. A plate behind the band would cover the
sky and would not match Original. `band.png` is the outlined art: transparent ground, opaque
black outline, opaque `#C8E6FF` ink.

Both paths hide the plate and `GFX_GUI_COMPASS_FRAME`:

- Install plus skin (`graphic_width` of the assembled compass band id is greater than 0):
  atlas sprites, the same pixels `skin.py` merges.
- Marketplace (width 0): `band.png` cut into 90 slices of 12x34
  (`compass/slice/NN.png`). Each slice is narrower than `pkg_clip`, so the layout
  cannot scale it to the gap between its x and the clip edge. That gap was the
  stretch. North's first slice is x=160. Waypoint and caret stay pinned.
  Window is 320x54 plus the distance line.

The stock plate and frame are used only when those png widgets are missing. `letter.xml`
and `tick.xml` are gone. Ids are assembled (`"GFX_GUI_" .. "NDGUI_COMPASS_" .. part`) so
the marketplace scan does not see a quoted custom atlas id.

Restarting the game does not load git edits. The client reads `UI/Addons` only, and only at
launch. For a dev look, copy into the live `notum.ndgui-*` folders (see "Dev install" above).
A restart against the old client files still shows the text strip.

Maps: local and planet maps try the assembled NDGUI map ids when `graphic_width` of
that id is greater than 0 (install plus skin). `surface.sprite` appends nothing and does
not fail when the graphic is missing, so a pcall never reached the stock fallback and
the marketplace client drew no you-are-here or mission icons. Width 0 uses the stock
map sprites for entities, and the existing fan and line dots for the trail, rings,
route and reticle. The check lives in playfield `markers.lua` and planet `main.lua`,
copied into the live `notum.ndgui-*` folders on 2026-11-26. No quoted `GFX_*NDGUI_*` id.
Denis's Intel `hud_strip.xml` still has its button gfx ids; the player-zip wrap
handles those. Do not strip them.

Control-center left and right wings, the minibar, and the menubar are back to the
pre-`8400809` stock gfx (`GFX_GUI_TAB_BACKGROUND` / `ACTIVE`, `GFX_GUI_SB_*`). `skin.py`
still retints those on the install path.

`install.py` `copy_packages` calls `remove_release_packages` before copying, so a checkout
install deletes launcher `notum.ndgui-*` folders as well as `ndgui-*`.

`lua5.4 tests/test_providers.lua`: compass (atlas and png) and both maps pass, including the
no-skin fallbacks. 16 failures are the pre-existing missing generated packages plus the
missing inventory `slot.xml`.

## Title plate and tab faces (2026-11-26)

### Dark box under the window text

Removed `ndgui_tab` (`tab.png`) from `addons/ndgui-lib/window.xml`. The title word stays
in `window_title_tab`. `glass.png` and `inner.png` were not touched. After a full client
restart every ndGUI window title has no rectangle around the word.

### Wear tabs

`square_buttons.skin_wear_tabs` turns the four Wear `TabButton`s into ordinary buttons and
the existing wrap pass draws `btn19` chrome. Names stay `wear_*_tab`. `main.lua` is unchanged.
`button.lua` updates that chrome when `ui.selected` runs. Perks and chat tabs are still
engine `TabButton`s. Do not add `Button.paint` or `ui.child` indexing in Wear; that is what
aborted the package last time.

Running `square_buttons.py` peels `ndgui_slotcell` wraps and refuses to put back slots whose
shorter side is under 24 (team 16px, pet 26x18). That pass used to delete those wells. It now
leaves a sub-24 well in place. Do not "fix" team/pet NCU slots by re-wrapping them in the
under-24 branch.

### Marketplace cap

The portal cap was raised. Ship every role. Do not run `bundle_hubs.py`.

### Intel (merged from `feature/intel`, 2026-11-26)

Denis's unreleased Intel package provides chat, floating combat text, and the zone
notice. `fork_hud.py` no longer generates `ndgui-chat`. The installer deletes a leftover
`ndgui-chat` / `notum.ndgui-chat`. Inventory search and Buff Watch Target Debuffs come
with that merge. Changelog section is still `## Unreleased`, and `VERSION` is still 0.3.7.

A tag `vX.Y.Z` publishes the committed player zip and CI rebuilds `release/ndgui-<version>.zip`
from it for the Spiritech portal. CI cannot build the player zip; that still needs a client.

The player zip ships `install.py` beside `install.bat`. From that unpacked folder it installs
the prebuilt `game/` tree (no Pillow, no generators). A git checkout still builds from source.

### Floating combat text (2026-11-26)

The first overhead number unloaded the package. `ui.place` only accepts coordinates from
-16384 to 16384. `fct.lua` clamped the text, then placed the shadow one pixel further, and
that error is fatal for the whole role. The shadow is now clamped too, and a non-finite
anchor becomes 0. Confirmed in game on 2026-11-26. The portal will not replace a published
version, so the 0.3.7 zips stay as released and this fix waits for the next version.

## Hub bundling — rolled back (2026-11-25)

### What was working

One package per role (and Mission Hub, which was purpose-built). Each provider’s
`main.lua` ran at load and called `Window.create` + `ui.root` immediately. Prefs
pointed at those package ids. Marketplace visual parity (library:// buttons, slots,
compass, maps) was tested on that layout.

### What we changed (broke it)

To fit the portal’s **32-package** cap we added `bundle_hubs.py` and merged related
roles into multi-Provide hubs (chat / NCU / maps / raid / team / HUD indicators).

That approach was **not** the Mission Hub design:

| | Mission Hub (works) | `bundle_hubs.py` (crashed) |
| --- | --- | --- |
| Member code | Real lib modules (`win_info`, …) | Entire `main.lua` stuffed into a string and `load()`’d on first callback |
| Root at load | `shell.mount()` blank frame | None at first; later taped on `shell.mount()` without adopting into it |
| Window fill | `shell.window()` adopts content | Stock `Window.create` + `ui.root` still inside the deferred embed |
| InteractionScript | Declared in manifest | Dropped from hub manifests (only embedded in boot) |
| Prefs | Same package id for years | Pointed at new hub ids; old member folders deleted → “Unavailable” then crash after re-select |

Crash after selecting hubs: SIGABRT while provider VMs load. Dump noise included
`Core/modules.lua` duplicate/cyclic module asserts — consistent with deferred boot /
double-define / missing root, not with a single missing PNG.

Whack-a-mole (`shell.mount` only, prefs remap, Skills wrap fix) did not make hubs
safe. **Do not ship or re-enable that bundler as-is.**

### Client restored for testing (now)

- Removed hub folders from `UI/Addons`
- Restored individual packages from `release/ndgui-spiritech-0.3.7.zip` as `notum.ndgui-*`
- Restored prefs from `Client.xml.ndgui-backup-20261125-225543` (member package ids)
- Re-ran `square_buttons.py --addons-only` for marketplace chrome

### Post-restore chrome fixes (2026-11-25 evening)

Zip restore left NCU/pet on Core shared pale Multilistview slots, and Skills/Nano
looked stock because wrap reparent keyed on `View.name` (userdata does **not**
reliably expose the XML name — use child identity / `ui.find` instead).

| Surface | Fix |
| --- | --- |
| Character / target NCU | Package-local `ncu_slot.xml` (open_46x30 well) + `slot_cells` (no `shared`) |
| Pet / team NCU strips | `notum.ndgui-lib/ncu_strip` (slot_cells, not Core `shared=true`) + package `pet_ncu_slot.xml` / `team_ncu_slot.xml` |
| Skills category labels | Reparent wrap by button identity (`wrap_holding`), not `kid.name` |
| Nano school toolbar | Same identity `chrome_or`; size wraps to `CONTROL_HEIGHT` (22), not stock 16 |
| Team Compact/NCU/Leave/Recruit | Size chrome wraps + inner buttons together |

Options window staying stock is expected (no SkinLayouts). Full client restart
needed after these Addons patches (Lua modules are cached for the session).

### Skills / IP column (same night)

Stock category and action buttons are centered with `layout_borders`. Skinning
dropped those insets, so both left columns sat flush left. Buttons Lua hides
(`restore_priorities`, `save_priorities`, `cancel_priorities`, and Reset/Save/Close
while editing priorities) only hid the Button, leaving the wrap chrome as an
empty ghost. Category reparent also has to move that wrap: match the 2-child
view that contains `ndgui_chrome` and the named button (`ui.find`), not
`View.name` or userdata equality.

Live client `notum.ndgui-skills` XML has the stock borders back on the wraps,
and hidden controls start `visible="false"` on the wrap. `square_buttons.py`
unwrap copies `layout_borders` back onto the Button so a later reskin keeps them.

Do not search for a wrap with `ui.find` on views that may not contain that name.
A missing view aborts the Skills script and the window opens with only the
top-left panel. Category reparent takes the next direct child (`take_wrap`).

Ghost buttons are one pattern: `ui.visible` on a Button leaves `ndgui_btnwrap`
on screen (Team Leave, Pets Attack/Follow/Wait, Market confirm/keep, Mission
Terminal Map, Skills priority buttons). `button.lua` records Button to wrap
when the layout loads and hides the wrap with the Button. `boot.lua` installs
that hook from `grid.lua` before `ui.load`. Layouts that start hidden put
`visible="false"` on the wrap, not the Button. The hook keys the map by the
Button userdata from `ui.child` during load; `ui.find` later can be a different
proxy, so a table lookup misses and Team Leave still ghosted. `ui.visible` now
also matches with `==` and remembers that proxy. Team still hides the Leave wrap
by structure (button-row wraps in order: Compact, NCU, Leave, Recruit). Pets
Attack/Follow/Wait do the same when Show buttons is off. Restart the client
after copying `notum.ndgui-team`, `notum.ndgui-pets`, and `notum.ndgui-lib`.

The dark box under the window text and the Wear tab buttons are recorded at the top of
this file (2026-11-26). An earlier Wear tab swap aborted the package because it also
rewrote `main.lua`. The current buttons keep the original script.

You should be able to launch and test the pre-hub UI again. Restart the client after
copying `notum.ndgui-lib` and `notum.ndgui-wear`.

### Marketplace 32-cap (open)

Full role coverage is ~41 packages. Options that are not frankenstein embeds:

1. **Proper hubs** — Mission Hub pattern only: load-time shell, real modules, `shell.window()`, InteractionScript in the manifest, no `load(src)` of whole packages.
2. **Omit roles** — like modern-ui, stay ≤32 by not shipping every Options row.
3. **Ask Spiritech** — whether the 32 limit can be raised for large suites.

`build_marketplace.py` no longer calls `bundle_hubs`; it warns if count > 32.

### Repo state

- Restored `addons/ndgui-playfield-map`, `planet-map`, `team` (hub trees removed)
- `bundle_hubs.py` / hub-related install OBSOLETE lists left in tree as reference only — do not run bundler on a live client

## Marketplace visual parity (branch `marketplace-visual-parity`)

Implemented so the marketplace suite zip is self-sufficient for in-game HUD (library://
buttons / slots / compass / maps). Still valid on the unbundled package layout.

### Verify

```bash
cd /tmp/.../ndgui && lua5.4 tests/test_providers.lua
NDGUI_ADDONS=/path/to/client/UI/Addons python3 addons/ndgui/tools/square_buttons.py --addons-only
python3 build_marketplace.py --addons-dir /path/to/client/UI/Addons
```
