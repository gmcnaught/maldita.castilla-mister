#!/usr/bin/env bash
# Stages a bundle from stub inputs and asserts the manifest is exactly the
# expected paths. The manifest is the release's contract -- this is the
# regression test for the mister-gmloader -> maldita path rebase.
#
# The fixed list below is the whole bundle. Since v0.5.0 (Pinedra GPU's ES2
# core) there are no mem_wc module objects: the profile has no write-combining
# window, so the list is fixed again.
#
# The game data comes from release/gamedata/ in the checkout, so it is exercised
# for real here (the 49 MB game.droid is copied, not stubbed).
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
ASSEMBLE="$REPO/scripts/release/assemble_bundle.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# The RBF is the vendored ES2 core: the assembler refuses any other bytes.
RBF=$(ls "$REPO"/release/pinedra-es2/MalditaCastilla_*.rbf 2>/dev/null)
[ "$(printf '%s\n' "$RBF" | grep -c .)" = 1 ] \
    || { echo "FAIL: expected exactly one release/pinedra-es2/MalditaCastilla_*.rbf"; exit 1; }
RBF_NAME=$(basename "$RBF")
# A stub RBF clears the 1 MB plausibility check but is not the vendored core.
dd if=/dev/zero of="$TMP/$RBF_NAME" bs=1024 count=1200 2>/dev/null

# A stub engine must pass `file ... | grep 'ELF 32-bit' | grep ARM`, so use the
# real thing if a build exists; otherwise skip -- a fake ELF header is not
# worth maintaining.
ENGINE="$REPO/external/gmloader-next/games/gmloader/gmloader"
if [ ! -f "$ENGINE" ]; then
    echo "SKIP: no engine at $ENGINE (run build_mister_arm.sh first) -- NOT VERIFIED, exiting non-zero so a CI runner checking only the exit code cannot report green"
    exit 1
fi

# Same rule for the main= hook: the assembler gates on its ELF arch, its GLIBC
# ceiling and .rodata strings only the platform build contains, none of which a
# stub can satisfy honestly.
PLAT="$REPO/external/mister-hybrid-platform"
WRAPPER="${HOOK_BIN:-$PLAT/build/main-hook/MiSTer_hybrid}"
if [ ! -f "$WRAPPER" ]; then
    echo "SKIP: no hook at $WRAPPER (run $PLAT/device/main-hook/build-hps.sh first) -- NOT VERIFIED, exiting non-zero so a CI runner checking only the exit code cannot report green"
    exit 1
fi

bash "$ASSEMBLE" \
    "$RBF" "$ENGINE" "$WRAPPER" "$TMP/out" "v0.0.0-test" || {
    echo "FAIL: assemble_bundle.sh exited non-zero"; exit 1; }

ACTUAL=$(cd "$TMP/out/bundle" && find . -type f | sed 's|^\./||' | LC_ALL=C sort)
EXPECTED=$( { echo "_Other/$RBF_NAME"; cat <<'EOF'; } | LC_ALL=C sort
README.md
_Other/Maldita Castilla.mgl
Scripts/MalditaCastilla.sh
Scripts/MalditaCastilla_CoresMenu.sh
games/gmloader/MiSTer_Maldita
games/gmloader/launch.sh
games/gmloader/platform/MiSTer_hybrid
games/gmloader/platform/hybrid.d/Maldita Castilla.conf
games/gmloader/platform/ini_main.sh
games/gmloader/platform/launch_lib.sh
games/gmloader/platform/mem_wc_load.sh
games/gmloader/platform/mister_cores.tsv
games/gmloader/platform/mister_map_pinedra_es2.env
games/gmloader/platform/mister_mem_wc.env
games/gmloader/APKs/README.txt
games/gmloader/LICENSE.malditacastilla.txt
games/gmloader/gmloader
games/gmloader/gmloader.json
games/gmloader/lib/armeabi-v7a/libstdc++.so
games/gmloader/libGLES_sw.so
games/gmloader/maldita-castilla-readme.txt
games/gmloader/mesa/libEGL.so.1
games/gmloader/mesa/libGLESv2.so.2
games/gmloader/mesa/libSDL2-2.0.so.0
games/gmloader/mesa/libdrm.so.2
games/gmloader/mesa/libglapi.so.0
games/gmloader/mesa/swrast_dri.so
games/gmloader/mygame.apk
games/gmloader/pinedra-gpu/COPYING
games/gmloader/pinedra-gpu/COPYING.LESSER
games/gmloader/pinedra-gpu/SDL2-LICENSE.txt
games/gmloader/pinedra-gpu/SOURCE.txt
games/gmloader/pinedra-gpu/confstr.txt
games/gmloader/saves/game.droid
games/gmloader/saves/options.ini
EOF
)

if [ "$ACTUAL" != "$EXPECTED" ]; then
    echo "FAIL: manifest mismatch"
    diff <(printf '%s\n' "$EXPECTED") <(printf '%s\n' "$ACTUAL")
    exit 1
fi

[ -f "$TMP/out/MalditaCastilla-MiSTer-v0.0.0-test.zip" ] || { echo "FAIL: no zip"; exit 1; }
[ -f "$TMP/out/sha256sums.txt" ] || { echo "FAIL: no sha256sums.txt"; exit 1; }

# The Downloader (update_all) refuses linux/, screenshots/, savestates/ and
# downloader/ as root folders for every database but distribution_mister
# (theypsilon/MultiDatabases_MiSTer#9 blocked v0.4.0 on linux/MiSTer_hybrid).
# Checked on the zip itself, since that is what a database indexes.
ZIPMEMBERS=$(python3 -c 'import sys,zipfile; print("\n".join(zipfile.ZipFile(sys.argv[1]).namelist()))' \
    "$TMP/out/MalditaCastilla-MiSTer-v0.0.0-test.zip")
BAD=$(printf '%s\n' "$ZIPMEMBERS" | sed 's|^\./||' | grep -E '^(linux|screenshots|savestates|downloader)(/|$)' || true)
[ -z "$BAD" ] || { echo "FAIL: zip has members under a Downloader-reserved root folder:"; echo "$BAD"; exit 1; }

# The game data is redistributed unmodified under CC BY-NC-ND, so assert the
# staged bytes are the checked-in bytes rather than trusting the copy.
for f in mygame.apk saves/game.droid saves/options.ini LICENSE.malditacastilla.txt \
         maldita-castilla-readme.txt; do
    src="$REPO/release/gamedata/${f#saves/}"
    cmp -s "$src" "$TMP/out/bundle/games/gmloader/$f" \
        || { echo "FAIL: staged games/gmloader/$f differs from $src"; exit 1; }
done

# No mem_wc: the pinedra driver maps the core's window itself.
[ ! -e "$TMP/out/bundle/games/gmloader/platform/mem_wc" ] \
    || { echo "FAIL: platform/mem_wc staged for a profile without a write-combining window"; exit 1; }

# The GL runtime is the one thing here with no on-device fallback: get it wrong
# and the engine never starts, which is exactly how v0.1.0 and v0.2.0 shipped.
# Assert the two properties that were violated, not merely that files exist.
GLDIR="$TMP/out/bundle/games/gmloader"
cmp -s "$GLDIR/libGLES_sw.so" "$GLDIR/mesa/libGLESv2.so.2" \
    || { echo "FAIL: libGLES_sw.so is not the vendored Mesa libGLESv2.so.2 (the gles2-sw build cannot run: NEEDs libGLdispatch.so.0, and SIGSEGVs even when it is supplied)"; exit 1; }
cmp -s "$GLDIR/libGLES_sw.so" "$REPO/external/gmloader-next/3rdparty/gles2-sw/libGLES_sw.so" \
    && { echo "FAIL: libGLES_sw.so is the 3rdparty/gles2-sw build -- that is the v0.1.0/v0.2.0 defect"; exit 1; }
# Since v0.5.0 the runtime is the vendored ES2 build (Mesa with the pinedra
# driver), byte for byte; a stock Mesa would draw with softpipe into a pbuffer
# nothing scans out.
for f in "$REPO"/release/pinedra-es2/mesa/*; do
    cmp -s "$f" "$GLDIR/mesa/$(basename "$f")" \
        || { echo "FAIL: staged mesa/$(basename "$f") differs from release/pinedra-es2/mesa"; exit 1; }
done
cmp -s "$REPO/release/gmloader.json" "$GLDIR/gmloader.json" \
    || { echo "FAIL: staged gmloader.json is not release/gmloader.json"; exit 1; }
grep -q '"blitter" : 0,' "$GLDIR/gmloader.json" \
    || { echo "FAIL: gmloader.json does not set blitter 0 (the runner's GL goes straight to Mesa)"; exit 1; }
LAUNCH="$TMP/out/bundle/games/gmloader/launch.sh"
for l in '^MH_PROFILE=pinedra-es2$' '^MH_FABRIC_GATE=0$' '^MH_MEM_WC=0$' 'export GALLIUM_DRIVER="pinedra"' \
         'export GMLOADER_PRESENT="egl"' 'MalditaCastilla_\*\.rbf'; do
    grep -qE "$l" "$LAUNCH" || { echo "FAIL: launch.sh lacks /$l/"; exit 1; }
done

# The main= hook. Staged bytes must be the built binary at the path the
# CoresMenu toggle writes into MiSTer.ini, and the registry entry must opt this
# core in to the OSD Reset restart (the ES2 core's "T[25],Reset;",
# release/pinedra-es2/confstr.txt).
cmp -s "$WRAPPER" "$TMP/out/bundle/games/gmloader/platform/MiSTer_hybrid" \
    || { echo "FAIL: staged games/gmloader/platform/MiSTer_hybrid differs from $WRAPPER"; exit 1; }
# games/gmloader/MiSTer_Maldita is the platform's legacy_main stand-in: a v0.3.x
# MiSTer.ini still names it as main=, so it must hand over to the hook.
grep -qF 'exec "$HOOK" "$@"' "$TMP/out/bundle/games/gmloader/MiSTer_Maldita" \
    || { echo "FAIL: games/gmloader/MiSTer_Maldita is not the legacy_main stand-in"; exit 1; }
grep -qF '/media/fat/games/gmloader/platform/MiSTer_hybrid' "$TMP/out/bundle/Scripts/MalditaCastilla_CoresMenu.sh" \
    || { echo "FAIL: CoresMenu toggle does not point main= at games/gmloader/platform/MiSTer_hybrid"; exit 1; }
REG="$TMP/out/bundle/games/gmloader/platform/hybrid.d/Maldita Castilla.conf"
grep -qxF 'T[25],Reset;' "$REPO/release/pinedra-es2/confstr.txt" \
    || { echo "FAIL: the vendored core's OSD string has no T[25],Reset; line"; exit 1; }
for l in "launcher=/media/fat/games/gmloader/launch.sh" "osd_reset=25"; do
    grep -qxF "$l" "$REG" || { echo "FAIL: registry entry lacks '$l'"; exit 1; }
done

# Negative: a plain armhf ELF that is NOT the hook build must be rejected. The
# engine stands in for a stock Main_MiSTer renamed MiSTer_hybrid, which passes
# every arch/glibc gate, execs fine, shows the OSD and never starts the engine.
if bash "$ASSEMBLE" "$RBF" "$ENGINE" "$ENGINE" \
        "$TMP/out-neg" "v0.0.0-neg" >/dev/null 2>&1; then
    echo "FAIL: assemble_bundle.sh accepted a binary without the MiSTer_hybrid strings as the hook"; exit 1
fi
# Negative: an RBF that is not the vendored core (same name, other bytes).
if bash "$ASSEMBLE" "$TMP/$RBF_NAME" "$ENGINE" "$WRAPPER" \
        "$TMP/out-neg2" "v0.0.0-neg" >/dev/null 2>&1; then
    echo "FAIL: assemble_bundle.sh accepted an RBF that is not release/pinedra-es2's"; exit 1
fi

echo "PASS: $(printf '%s\n' "$ACTUAL" | wc -l | tr -d ' ')-file manifest, zip and checksums present, game data + ES2 runtime staged byte-identical, main= hook staged and gated"
