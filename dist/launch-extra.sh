# v0.5.0 replaced the mfgpu fabric core with Pinedra GPU's ES2 profile core under
# the same CONF_STR name and file prefix. MiSTer's Cores browser lists every dated
# _Other/MalditaCastilla_*.rbf, so a zip extracted over v0.4.x would keep offering
# the fabric core, on which this engine cannot draw (the pinedra driver logs "no
# core of the ES2 profile" and eglInitialize fails). Keep the newest by name -- the
# one _Other/Maldita Castilla.mgl loads, and the one this release ships -- and remove
# the rest. The Downloader removes them on its own; this covers zip upgrades.
mc_old_cores() {
	local f keep="" log="${MH_ROOT:-}/media/fat/logs/MalditaCastilla/launch.log"
	for f in "${MH_ROOT:-}"/media/fat/_Other/MalditaCastilla_*.rbf; do
		[ -f "$f" ] && keep=$f      # the glob sorts by name: the last is the newest date
	done
	[ -n "$keep" ] || return 0
	for f in "${MH_ROOT:-}"/media/fat/_Other/MalditaCastilla_*.rbf; do
		[ "$f" = "$keep" ] && continue
		if rm -f "$f"; then
			mkdir -p "${log%/*}" && echo "launcher: removed the older core $f (this release runs on ${keep##*/})" >> "$log"
		fi
	done
}
mc_old_cores
