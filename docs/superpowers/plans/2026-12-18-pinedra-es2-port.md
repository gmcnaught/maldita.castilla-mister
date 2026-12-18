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
- [ ] 3. mister-hybrid-platform: profile `pinedra-es2` (no fabric gate; no `osd_reset`, the ES2 core's
      CONF_STR has no bit 19 for it).
- [ ] 4. Standalone: `mister-port.toml` on that profile; MGL `<rbf>` = the bundled ES2 core, setname
      `Maldita Castilla` (keeps `MiSTer.ini [Maldita Castilla] main=`); `assemble_bundle.sh` ships the RBF,
      `mesa/`, `libGLES_sw.so`; pins + SHA-256 of the ES2 RBF and libs; upgrade from v0.4.x on .81.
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
