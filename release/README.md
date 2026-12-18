# Maldita Castilla for MiSTer

Port of Locomalito's Maldita Castilla to the MiSTer (DE10-Nano): a GameMaker
loader (gmloader) on the ARM HPS draws through OpenGL ES 2.0 on [Pinedra
GPU](https://github.com/catallo/pinedra-gpu)'s ES2 profile core, with Mesa's
pinedra driver.

**The game is included.** Extract, launch, play.

## Install

1. Extract this zip over the root of your MiSTer SD card (`/media/fat/`).
   It adds:
   - `_Other/MalditaCastilla_YYYYMMDD.rbf` — the core (Pinedra GPU's ES2 core,
     named "Maldita Castilla")
   - `_Other/Maldita Castilla.mgl` — the Cores entry; it loads the newest core above
   - `Scripts/MalditaCastilla.sh` — **the launcher: this is how you start it**
   - `Scripts/MalditaCastilla_CoresMenu.sh` — optional one-off setup, so the
     Cores browser can start the game too (see below)
   - `games/gmloader/launch.sh` + `platform/` — engine launcher (run by
     the above)
   - `games/gmloader/` — the game engine, GL runtime (`mesa/`, with Pinedra's
     driver and Pinedra's SDL2, which reads your controller through the core),
     and the game data
   - `games/gmloader/pinedra-gpu/` — Pinedra GPU's licences (GPL 3 for the core,
     LGPL 3 for the driver), SDL's (zlib), and `SOURCE.txt`: the exact source
     they were built from
   - `games/gmloader/platform/MiSTer_hybrid` +
     `games/gmloader/platform/hybrid.d/Maldita Castilla.conf` — an alternative
     MiSTer binary and this core's entry for it, used only if you run the setup
     entry above; inert otherwise. Nothing is installed under `linux/`.
2. Start it from the MiSTer OSD: **Scripts → MalditaCastilla**. That loads the
   core and starts the engine in one step.

There is no separate download step and no game data to supply yourself.

## Game data, licence and credits

*Maldita Castilla* © 2012 **Locomalito** — music by **Gryzor87**, cover art by
**Marek Barej** — is licensed under [Creative Commons
Attribution-NonCommercial-NoDerivatives 4.0 International (CC BY-NC-ND
4.0)](https://creativecommons.org/licenses/by-nc-nd/4.0/).

The game files in this bundle are redistributed **unmodified**, byte-for-byte
from the public PortMaster port
([`PortsMaster/PortMaster-New`](https://github.com/PortsMaster/PortMaster-New/tree/main/ports/maldita.castilla/maldita.castilla)):

| in this bundle | what it is |
|---|---|
| `games/gmloader/mygame.apk` | the port's `malditacastilla.apk`, renamed — `gmloader.json`'s `apk_path` expects exactly this name |
| `games/gmloader/saves/game.droid` | the 49 MB GameMaker data file (the game) |
| `games/gmloader/saves/options.ini` | the port's display-name config |
| `games/gmloader/LICENSE.malditacastilla.txt` | the CC BY-NC-ND 4.0 licence text, as shipped with the game |
| `games/gmloader/maldita-castilla-readme.txt` | Locomalito's own readme and credits |

The engine and the GPU change how those files are *rendered* at run time;
they do not alter them, and no modified version of the game is distributed here.

This release is free. **NonCommercial**: if you mirror or repackage it, that
must stay non-commercial too. If you enjoy the game, support Locomalito at
<https://locomalito.com>.

`mygame.apk` additionally contains YoYo Games' GameMaker Android runner
(`lib/armeabi-v7a/libyoyo.so`) and `libopenal.so`, which the CC licence does
not cover — gmloader needs the runner to run the game, and it is included on
the same footing as the public PortMaster port it comes from.

The core, the GL driver and the engine are separate works under their own
licences: Pinedra GPU's are in `games/gmloader/pinedra-gpu/`; the engine's are
in the project repository.

## Updating an existing install

Extracting over an existing install overwrites `games/gmloader/saves/game.droid`
and `options.ini` with identical bytes. Your save files have different names and
are not touched.

**From v0.4.x (the FPGA blitter core) to v0.5.0 (Pinedra GPU).** Extract over
the old install as usual. Every path, the core's name, the `MiSTer.ini` line
(if you turned on the Cores option) and both Scripts entries stay as they were,
so nothing needs setting up again. The old `_Other/MalditaCastilla_YYYYMMDD.rbf`
cannot run this engine: the launcher deletes it on the first start (update_all
removes it itself). Load the game from **Cores → `_Other` → Maldita Castilla**
or **Scripts → MalditaCastilla**. A few files only the old core used stay behind
harmlessly (`games/gmloader/mesa/libtinfo.so.6`, `games/gmloader/platform/mem_wc/`,
`games/gmloader/platform/mister_map_gm_fabric.env`); delete them if you like.
The core's OSD now has Pinedra's video and CRT settings; **Reset** still restarts
the game.

## How to launch it

Use the **Scripts → MalditaCastilla** entry. It works as extracted and changes
nothing on your system.

Out of the box, selecting the core directly from the `_Other` Cores menu loads
the bitstream but starts no engine — you get a black screen. That is expected:
nothing watches for the core to load. The next section turns that on if you
want it.

No daemon or resident helper is needed, and none should be installed. Earlier
releases relied on Frontier's **Master_Daemon** watching the loaded core's name
and running `games/Maldita Castilla/_handler.sh`. That file is deliberately no
longer shipped: when a daemon and the Scripts entry both fire on the same core
load, two engine processes end up writing one FPGA control block and the
picture corrupts. **If you are upgrading from an older release, delete any
leftover `games/Maldita Castilla/_handler.sh`.**

Nothing tears the engine down when you switch cores — exit the game from its
own menu.

### Optional: starting the game from the Cores browser

Run **Scripts → MalditaCastilla_CoresMenu** once. After that, selecting
**Maldita Castilla** from **Cores → `_Other`** loads the core *and* starts
the game. Run the same entry again to undo it. It takes effect on the next core
load; no reboot.

It prints what it did. Nothing else about the install changes, and
**Scripts → MalditaCastilla** keeps working either way.

#### What it changes, and why it is a separate step

MiSTer's Cores browser lists only `.rbf`/`.mra`/`.mgl`, so a launcher script
cannot appear in it. The one per-core hook that can execute anything is
`MiSTer.ini`'s `main=`, and that file is yours — it holds your video mode, your
input config and every other core's settings. Nothing here edits it without you
asking, which is why this is an entry you select rather than something the
extract does.

The entry adds one section to `MiSTer.ini`, after backing the file up to
`MiSTer.ini.bak.<timestamp>`:

    [Maldita Castilla]
    main=/media/fat/games/gmloader/platform/MiSTer_hybrid

**`main=` does not mean "also run this".** It names a **replacement for the
`MiSTer` binary itself** — whatever you put there runs *instead of* MiSTer for
this core, inheriting the job of loading cores, driving the OSD and serving
input. Pointing it at a shell script gives you a machine with no MiSTer running
at all; do not hand-write this line at anything but the binary above.

`MiSTer_hybrid` is that binary: a normal Main_MiSTer build — upstream `main()`
and scheduler verbatim — plus one call that looks the loaded core up in the
`hybrid.d/` folder next to it and forks its `launch.sh` **after** the FPGA readiness
handshake. For this core it also turns the OSD's **Reset** into an engine
restart. That ordering is the whole point: an earlier build that
started the engine before the readiness check wedged 3 launches in 5 on
hardware, and the current one measured 0 in 5. MiSTer only runs a `main=`
target that exists; deleting `platform/hybrid.d/Maldita Castilla.conf` also
switches this off (MiSTer_hybrid then behaves as stock MiSTer for this core).
Older releases used `main=/media/fat/games/gmloader/MiSTer_Maldita`;
**Scripts → MalditaCastilla** moves that line to `MiSTer_hybrid` and deletes the
old binary.

**Upgrading from v0.4.0.** v0.4.0 installed the `main=` binary as
`/media/fat/linux/MiSTer_hybrid` with its entry in `/media/fat/linux/hybrid.d/`.
From v0.4.1 both live in `games/gmloader/platform/`, because MiSTer's
downloader (update_all) cannot install anything under `linux/`. If you had
turned on the CoresMenu option, run **Scripts → MalditaCastilla** once (or
re-run **Scripts → MalditaCastilla_CoresMenu**): it moves the `main=` line to
`/media/fat/games/gmloader/platform/MiSTer_hybrid`, removes
`linux/hybrid.d/Maldita Castilla.conf`, and deletes the old
`/media/fat/linux/MiSTer_hybrid` once no `MiSTer.ini` section uses it. Until
then the old binary keeps working as before.

Two notes if you armed it:

- Each release ships its core under a build-stamped name. The launcher deletes
  older `_Other/MalditaCastilla_*.rbf` files on its next start, so a stale core
  is not left in the list next to a current engine.
- The OSD you get after the handoff is that build of MiSTer, not the one your
  SD card boots. If your MiSTer install is much newer or older, prefer
  **Scripts → MalditaCastilla**.

## Troubleshooting

Manual launch over SSH (for debugging only — never run two engine
instances at once):

    cd /media/fat/games/gmloader
    D=/media/fat/games/gmloader
    export LD_LIBRARY_PATH=$D/mesa:$D LIBGL_DRIVERS_PATH=$D/mesa EGL_PLATFORM=surfaceless \
           LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=pinedra GMLOADER_PRESENT=egl GMLOADER_BLITTER=0
    ./gmloader -c gmloader.json

The core must be loaded first. The log says `EGL renderer: Pinedra GPU ES2`
when the game draws on it; `pinedra: no core of the ES2 profile` means another
core is loaded.

Verify file integrity against `sha256sums.txt` from the GitHub Release —
FAT can truncate files on interrupted copies, and a truncated `game.droid` is
a black screen with no other symptom.
