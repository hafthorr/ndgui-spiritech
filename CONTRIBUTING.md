# Working on ndGUI for Spiritech

## Layout of the repo

```
addons/                     hand-made packages, copied into client/UI/Addons as-is
  ndgui/                    settings host + all the tools and tests
    tools/                  generators (Python 3.8+, Pillow)
    tests/                  offline Lua 5.4 tests against a mock client host
  ndgui-lib/                shared library: window frame, art kit (assets/), Lua modules (lua/)
  ndgui-control-center/     prk.control-center   bottom strip
  ndgui-status-bars/        prk.status-bars      HP/NP/XP
  ndgui-compass/            prk.compass
  ndgui-target-panels/      prk.target-panels
  ndgui-hotbar/             prk.hotbar
  ndgui-playfield-map/      prk.playfield-map    Local Map
  ndgui-planet-map/         prk.planet-map       Planet Map
  ndgui-mission-hub/        prk.info + prk.missions
  ndgui-mission-terminal/   prk.mission-terminal
  ndgui-intel/              prk.chat + prk.floating-combat-text + prk.zone-notice: Intel HUD, alerts, alts
install.ps1, install.bat    the player installer (PowerShell; ships in the release zip)
install.py                  install straight from this checkout (developers, Linux/Mac)
build_release.py            builds release/ndgui-spiritech-<version>.zip (committed; CI publishes it)
docs/background/            original research and design notes
```

The other packages (`ndgui-inventory`, `ndgui-wear`, …) are **generated** from the game's own `UI/Packages`. They aren't in git: generate them with the tools below. Chat is not generated; `ndgui-intel` provides that role. `ndgui-lib/lua/table.lua` is generated too.

## Tools (`addons/ndgui/tools`, run from the installed `client/UI/Addons/ndgui`)

| Tool | Does |
| --- | --- |
| `fork_windows.py` | `core.window` windows → `ndgui-<window>` with the ndGUI frame |
| `fork_hud.py` | NCU, target NCU, faction, chat config, raid bars, timer bars, team invite, sneak, logout, loot roll, telegraph (not chat; Intel provides it) |
| `bundle_hubs.py` | Old 32-package bundler. Do not run it; it crashed the client, and the portal cap is no longer binding |
| `lib_table.py` | `ndgui-lib/lua/table.lua` from Core's table: movable and hideable list columns |
| `square_buttons.py` | square 3-slice buttons in every ndgui package and the game's `UI/Layouts`; `--restore`, `--addons-only` |
| `skin.py` | DarkTech skin into `cd_image/gui/Default` (from `*.stock`); `--restore`, `--preview DIR`, `--overlay DIR` |
| `select_providers.py` | select all ndGUI providers in prefs; `--reset` |
| `make_art.py`, `make_icons.py` | regenerate the original art kit in `ndgui-lib/assets` |

All generators **stop instead of guessing** when the game file they patch changed shape upstream. That's the signal to update the patch after a game update.

## Dev loop

```bash
python install.py --install          # checkout -> your client, builds everything (game closed)
# ...play, then edit files directly in client/UI/Addons/<package>...
python install.py --pull             # copy the hand-made packages back into addons/
git diff
```

Don't use the player installer (`install.bat` / `install.ps1`) on your dev client: it replaces `ndgui` with the release copy, which has no `tools/`, `tests/`, `fixtures/` or `examples/`. Edits you made only there are lost. Use `install.py`, and `--pull` before reinstalling.

Restart the game after every change. Package changes apply from the next character session.
Logs: `PRK-AO-Native/logs/client-*.log`.

## Tests (Lua 5.4)

They load the real Core modules from the client, so run them from the installed copy:

```bash
cd <client>/UI/Addons/ndgui
lua tests/test_providers.lua    # every provider loads and runs its callbacks in the mock host
lua tests/test_ndgui.lua
lua tests/test_view.lua
```

All three must print `ALL PASS`. CI only syntax-checks (it has no game client).

## Making a release

1. Bump `VERSION` in `install.py` and add a `## <version>` section to `CHANGELOG.md` (it becomes the release notes).
2. `python build_release.py` (game closed or not; it works on a staged copy of your client's stock files). It replaces the zips in `release/`: the player zip and `ndgui-<version>.zip` for the marketplace.
3. Smoke-test: unpack `release/ndgui-spiritech-<version>.zip`, run `install.bat`, play.
4. Commit (including both zips), `git tag v<version>`, `git push --follow-tags`.

The release job in `.github/workflows/ci.yml` then creates the GitHub release: notes from the changelog, the player zip as the download. It also rebuilds `ndgui-<version>.zip` from that player zip (no game client needed) and attaches it to the same release, which is the file to upload to the Spiritech portal. It fails if the player zip, `VERSION`, or changelog section doesn't match the tag. CI still cannot build the player zip itself, because that needs a game client.

## Sharing data between roles (`ndgui-lib/lua/bus.lua`)

A package can provide several roles, but the client runs each in its own Lua VM, and they all load the same scripts. A VM learns its role from its first callback (see `ndgui-intel/main.lua` and `ndgui-mission-hub/main.lua`). The VMs share the package's `ui.storage`, so `bus.lua` puts an event ring (`publish` / `reader().poll`), last-value state (`set` / `get`) and a lease (`lease(name, owner, now, ttl)`, for "only one VM draws this") on top of it. Storage is per package id, so only roles of the same package can talk. Info and Missions share briefings that way. The Mission Terminal is its own package: it builds the real window and attaches the offer map while its script loads. `tests/test_intel.lua` runs several mock VMs over one storage table.

## Rules of thumb

- Colors come from `ndgui-lib/lua/dovvetech.lua` / `ndgui/theme.lua`; don't hard-code new ones in a window.
- Map sprite names must start with `GFX_GUI_` (the client refuses others on map surfaces); button art can be `GFX_NDGUI_*`.
- Inactive tabs are drawn by the client at ~50 % alpha with dark ink, so tab art must stay light.
- No baked text in art: use labelled buttons so text stays crisp at high UI scale.
- Every piece must stay movable.
