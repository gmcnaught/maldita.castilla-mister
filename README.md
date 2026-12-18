# Maldita Castilla for MiSTer FPGA

A MiSTer FPGA port of *Maldita Castilla*, running the original GameMaker game
through a GameMaker loader. Since v0.5.0 it draws on [Pinedra
GPU](https://github.com/catallo/pinedra-gpu)'s OpenGL ES 2.0 profile core,
through Mesa's pinedra driver; releases before it drew with this repository's
own blitter fabric (`fpga/`).

## What is in this repository

| path | what it is |
|---|---|
| `release/pinedra-es2/` | the shipped core and GL driver: Pinedra GPU's ES2 core renamed "Maldita Castilla", Mesa with the pinedra driver (`SOURCE.txt`) |
| `fpga/` | the blitter fabric core that releases up to v0.4.x shipped (no longer in the release) |
| `mister-port.toml` | launcher, Scripts entries, main= registry entry — rendered by the platform |
| `external/mister-hybrid-platform` | submodule: shared launcher (`launch_lib.sh`), `MiSTer_hybrid` main= hook |
| `dist/scripts-extra.sh` | clean-up of pre-platform files, run by the Scripts entry |
| `dist/launch-extra.sh` | removes older dated `_Other/MalditaCastilla_*.rbf` cores, run on every start |
| `external/gmloader-next` | submodule: the gmloader engine and its MiSTer port |
| `deploy.py` | deploy to a device, with provenance gates |
| `scripts/` | bench, diagnostic and release tooling |
| `docs/architecture/` | how the pieces fit together |

The engine — including all MiSTer-specific code (blitter host path, joystick
readers, native audio and video writers) — lives in
[gmloader-next](https://github.com/gmcnaught/gmloader-next), pinned here as a
submodule.

## Installing from a release

Releases are on the [Releases
page](https://github.com/gmcnaught/maldita.castilla-mister/releases). Each
tagged `v*` release publishes:

- `MalditaCastilla-MiSTer-<tag>.zip` — the SD-card bundle (core `.rbf`, engine,
  GL runtime closure, launcher, **and the game itself**)
- `MalditaCastilla_YYYYMMDD.rbf` — the core on its own, for updating in place
- `sha256sums.txt` — checksums for both

**Steps**

1. Download the `.zip` and extract it over the root of your MiSTer SD card
   (`/media/fat/`). It adds:
   - `_Other/MalditaCastilla_YYYYMMDD.rbf` — the core (Pinedra GPU's ES2 core)
   - `_Other/Maldita Castilla.mgl` — the Cores entry, which loads the newest dated core
   - `Scripts/MalditaCastilla.sh` — the Scripts-menu launcher
   - `Scripts/MalditaCastilla_CoresMenu.sh` — optional: make the Cores entry start the game
   - `games/gmloader/launch.sh` + `platform/` — the engine launcher it runs
   - `games/gmloader/platform/MiSTer_hybrid` +
     `games/gmloader/platform/hybrid.d/Maldita Castilla.conf` — the `main=`
     binary used by the CoresMenu option, and this core's entry for it
     (nothing is installed under `linux/`)
   - `games/gmloader/` — the engine, its GL runtime (`mesa/`, with Pinedra's
     driver), the game data (`mygame.apk`, `saves/game.droid`, `saves/options.ini`)
     and Pinedra GPU's licences and source note (`pinedra-gpu/`)
2. Verify the copy against `sha256sums.txt` — FAT filesystems can silently
   truncate files on an interrupted copy, and a truncated `game.droid` shows up
   as a black screen with no other symptom.
3. Start it from the MiSTer OSD: **Scripts → MalditaCastilla**.

There is no separate game-data download. Re-extracting over an existing install
rewrites `saves/game.droid` and `saves/options.ini` with identical bytes and
leaves your save files alone.

Launch from the **Scripts** menu, or run **Scripts → MalditaCastilla_CoresMenu**
once so the Cores entry starts the game too; without that, selecting the core alone
loads the bitstream and starts no engine. No daemon is involved, and a leftover
`games/Maldita Castilla/_handler.sh` from an older release must be deleted —
Frontier's **Master_Daemon** discovers cores by exactly that filename, and a
daemon firing alongside the Scripts entry on the same core load puts two engines
on one FPGA control block. The bundle's own `README.md` repeats these steps and
covers manual launch for troubleshooting.

`main=` names a **replacement for the `MiSTer` binary**, not an extra program to
run: the CoresMenu entry points it at `/media/fat/games/gmloader/platform/MiSTer_hybrid`
(upstream Main_MiSTer plus the mister-hybrid-platform hook; each port ships its own
copy, which reads the `hybrid.d/` folder next to it), which starts
`launch.sh` after the FPGA-ready wait and restarts the engine on the OSD's
**Reset**. Pointing `main=` at `launch.sh` leaves the device with no MiSTer at all.
Installs from before the platform had `main=.../games/gmloader/MiSTer_Maldita`;
the Scripts entry migrates that line and deletes the old binary.

**Upgrading from v0.4.0:** v0.4.0 put the hook at `/media/fat/linux/MiSTer_hybrid`
and its entry in `/media/fat/linux/hybrid.d/`, which MiSTer's downloader
(update_all) refuses to install for any database but the main distribution. From
v0.4.1 both are in `games/gmloader/platform/`. If you turned on the CoresMenu
option, run **Scripts → MalditaCastilla** once (or re-run
**Scripts → MalditaCastilla_CoresMenu**): it moves `main=` to the new path, removes
the old `linux/hybrid.d` entry, and deletes `/media/fat/linux/MiSTer_hybrid` once
no `MiSTer.ini` section uses it.

**Upgrading to v0.5.0 (Pinedra GPU):** extract the zip over `/media/fat/` as
before, or let update_all do it. Every path stays where it was — the core's
name, `_Other/Maldita Castilla.mgl`, `games/gmloader/`, the `main=` line in
`MiSTer.ini` and both Scripts entries — so nothing needs turning on again. The
older `_Other/MalditaCastilla_YYYYMMDD.rbf` (the fabric core) cannot run the new
engine; the launcher deletes it on the first start, and update_all removes it
itself. Files only the fabric used stay behind harmlessly after a zip upgrade
(`games/gmloader/mesa/libtinfo.so.6`, `platform/mem_wc/`,
`platform/mister_map_gm_fabric.env`). The OSD's **Reset** still restarts the
game; the core's other OSD lines are Pinedra's (video and CRT settings).

To update an existing install, re-extract the full zip: since v0.5.0 the core
and the engine's GL driver are one pair, so the `.rbf` alone is not an update.

The released core is **not** built at tag time. It is the compile vendored in
`release/pinedra-es2/` (pinned by its `SHA256SUMS`; `SOURCE.txt` names the
pinedra-gpu commit, the one change to it — the core's name and a Reset line in
its OSD string — and the timing result), the same bytes validated on hardware.

## Building

```
git clone --recurse-submodules git@github.com:gmcnaught/maldita.castilla-mister.git
cd maldita.castilla-mister
make build-engine      # cross-build the engine (Docker)
make help              # all targets
```

The core `.rbf` is built by CI (`.github/workflows/build-rbf.yml`, Quartus Lite
17.0). There is deliberately no local RBF target — push a change under `fpga/`
and fetch the result with `make deploy-rbf`, which refuses any artifact that
does not match HEAD's `fpga/` tree.

## Deploying a development build

For running your own build on a device (not needed to play a release):

```
make deploy HOST=<your-mister-ip>        # RBF + engine + content
make deploy-rbf HOST=<your-mister-ip>    # CI RBF for HEAD only
make deploy-engine HOST=<your-mister-ip> # engine binary + gmloader.json
```

This needs passwordless SSH to `root@<host>`. Always deploy through
`deploy.py` (what the `make` targets call): it verifies artifact provenance,
checksums the transfer, and restarts the engine correctly. Hand-launching
`gmloader` afterwards leaves two engines contending for one control block.

## Licensing and credits

This repository — the FPGA core, the blitter fabric, and the tooling — is
GPL-3.0 (`LICENSE`). The game it runs is not, and is not covered by that
licence.

*Maldita Castilla* © 2012 **Locomalito** — music by **Gryzor87**, cover art by
**Marek Barej** — is licensed under [Creative Commons
Attribution-NonCommercial-NoDerivatives 4.0 International (CC BY-NC-ND
4.0)](https://creativecommons.org/licenses/by-nc-nd/4.0/). Under that licence
the release bundle ships the game **unmodified**, with attribution and the
licence text alongside it. The blitter changes how the game is rendered at run
time; it does not alter the distributed files.

The game data lives in `release/gamedata/`, checked in so that a release and a
`deploy.py` run need nothing but this checkout. It came from the public
PortMaster port
([`PortsMaster/PortMaster-New`](https://github.com/PortsMaster/PortMaster-New/tree/main/ports/maldita.castilla/maldita.castilla));
`release/gamedata/SOURCE.txt` records the exact upstream commit, the file
mapping and the sha256s. Releases are free, and the NonCommercial term applies
to anyone mirroring or repackaging them.

`mygame.apk` also contains YoYo Games' GameMaker Android runner (`libyoyo.so`)
and `libopenal.so`, which the CC licence does not cover; gmloader requires the
runner, and it is redistributed on the same footing as the public PortMaster
port it is taken from.

If you enjoy the game, support Locomalito at <https://locomalito.com>.
