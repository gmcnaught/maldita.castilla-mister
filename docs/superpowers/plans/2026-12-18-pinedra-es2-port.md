# Maldita Castilla on Pinedra GPU's ES2 core — two install methods

Goal: Maldita runs on Pinedra GPU's core with the OpenGL ES 2 profile (`Pinedra ES2.rbf`, the
unreleased profile bundled with the Collection's Celeste and Neverball ports) instead of the mfgpu
fabric RBF, and installs either way:

1. **Standalone** (this repo's release zip / update_all DB): the zip carries `Pinedra ES2.rbf`, the
   ES2 libraries and the EGL engine. Decision 2026-12-18 (user): the mfgpu fabric RBF is retired from
   the release.
2. **Pinedra Collection**: `ports/maldita/` in `pinedra-collection/collection`, as Neverball's port,
   `cores.txt` line `p_Maldita Castilla|maldita|run|pinedra/config/Pinedra ES2`.

## How it runs (verified on .81, 2026-12-18)

- Engine: gmloader-next `feat/egl-present` (local, worktree `../gmloader-mfgpu2`), `GMLOADER_PRESENT=egl`
  `GMLOADER_BLITTER=0`, `gmloader.json` `"blitter": 0`.
- Libraries: the ES2 Mesa build (`driver/es2/build.sh`, same files as Neverball 0.1.0's `lib/es2/`).
  The engine hard-codes their places: `./mesa/{libEGL.so.1,libglapi.so.0,libdrm.so.2,swrast_dri.so}` and
  `./libGLES_sw.so` (= `libGLESv2.so.2`); plus `libtinfo.so.6`. Env: `EGL_PLATFORM=surfaceless
  LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=pinedra LIBGL_DRIVERS_PATH=./mesa`.
- Sound: SDL → ALSA default → `/etc/asound.conf` → `/dev/MrAudio` (MiSTer framework). Input: SDL
  `MiSTer gamepad`; `/dev/shm/maldita-joy` (joy_script) still wins when present.
- Screenshots: MiSTer's `screenshot` command saves noise on Pinedra cores; use the Collection's
  `pinedra_shot.py - OUT.png` from `c766211` or later (the one installed on .81 is older and returns 1).
- `PND_ES2_STATS=1` prints `0 triangles` for this game although it draws; `PND_ES2_TRACE=1` shows the passes.

Results (.81, `Pinedra ES2.rbf` of 2026-12-17, setname `MalditaES2Test`): intro, story, stage 1 via
`scripts/scenes/ingame-stage1.joy`; 150 s alive; ALSA `RUNNING`; gameplay 7262 pictures mean 16.68 ms,
p50 16.70, p99 19.30, max 21.6.

Differences from the fabric build: the game's CRT overlay (`obj_old_tv`) shows, as the game's own
option (no `config.ini` until the player changes it); the 288x216 app surface is scaled to 320x240.

## Tasks

- [x] 1. Device smoke test on .81 (above).
- [x] 2. Rebase `feat/egl-present` (6 commits) onto gmloader-next master (29 ahead, incl. #45 save-path
      heap-overflow fix, absent on the branch: log says `using the long path`); build; rerun task 1; PR.
      Rebased: `feat/egl-present-rebased` (4 commits on ae19136; dropped the WIP input tape and `GMLOADER_JOY_KEYS`,
      which master's `GMLOADER_JOY_KEYMAP` covers). Pushed as `feat/egl-present`, gmcnaught/gmloader-next#49 (13de3d3).
      .81: save path through `/tmp/s`, 150 s alive, stage 1, gameplay mean 16.68 ms, p99 19.10. Host tests ok except
      `native-audio-shim-test`, which fails identically on master ae19136.
- [x] 3. mister-hybrid-platform `feat/pinedra-es2-profile` (0c57abf, pushed, no PR yet): profile `pinedra-es2`
      (core window for reference, no fabric_ctrl role -> no gate/stall watch, no mem_wc); "Maldita Castilla" moves
      to it from gm-fabric; new `[launch] extra` (snippet run by launch.sh on every start); Maldita example moved.
      unittest 37/37, render 94/94; launch_lib 69/70 with the same `gate-window change` failure on unmodified main
      (macOS host).
- [x] 4. Standalone v0.5.0 (this branch). Core = pinedra-gpu main 7631283, CONF_STR renamed "Maldita Castilla" +
      `T[25],Reset;` (bit 19 is the ES2 core's CRT flicker filter), seed 4, no negative slack; driver libs from the
      same commit. Vendored in `release/pinedra-es2/` (SOURCE.txt, SHA256SUMS). Engine: #49 + 016fa3c (logs
      `EGL renderer:`; `GMLOADER_EGL_RENDERER` makes a mismatch fatal; on a non-ES2 core the driver already fails
      eglInitialize). `dist/launch-extra.sh` deletes older dated `_Other/MalditaCastilla_*.rbf` (MiSTer lists
      every dated RBF). release.yml no longer resolves a build-rbf.yml artifact. deploy.py defaults to the ES2 inputs.
      .81 upgrade test (zip over v0.4.x, main= armed; backup `/media/usb0/maldita-v04-backup-20261218.tgz`): MGL
      load -> CORENAME "Maldita Castilla", hook "pinedra-es2 ... OSD Reset armed on status bit 25", old RBF removed,
      `EGL renderer: Pinedra GPU ES2`, ALSA RUNNING, stage 1 via joy scene: 6218 frames mean 16.68 ms, p50 16.70,
      p99 17.50, max 18.8. OSD Reset itself not pressed (no remote OSD input).
      Open: update_all DB generator (theypsilon/MultiDatabases_MiSTer `maldita-castilla/generate_db.py`) still
      requires libtinfo, mem_wc modules and `"blitter": 2`; until it changes, a v0.5.0 release fails its generator
      and DB users stay on v0.4.2 (no breakage, no upgrade). Upgrade via update_all not yet tested.
- [x] 4b. Collection's ES2-core launcher support split out of the ports and proposed upstream:
      pinedra-collection/collection#104 (fork `gmcnaught/collection`, branch `es2-core-games`, d91b5eb; worktree
      `../pinedra-collection-es2core`). Tests 11/11 on Linux; public Config builds without new warnings.
- [x] 5. Collection (stack on #104, worktree `../pinedra-collection-maldita`, branch `maldita`, pushed to the fork
      at 15f546e; no upstream PR yet: it needs #104 and gmloader-next#49 merged, and its pin moved to #49's merge):
      Get the game from the v0.4.2 zip (new plain-zip branch in install.c), package via `ports/maldita/build.sh`.
      .81: shortcut → daemon → run.sh → stage 1 for 120 s; core change ends it in 1 s; Get the game run on the
      MiSTer through install.c placed the four files (game.droid identical). Was: `ports/maldita/` (build.sh from the release artifacts, run.sh, VERSION, README),
      `cores.txt`, catalogue entry; install on .81 next to the standalone one; both launch.
- [ ] 6. CRT overlay default (game option) and 288x216 vs 320x240 framing: decide per install.
