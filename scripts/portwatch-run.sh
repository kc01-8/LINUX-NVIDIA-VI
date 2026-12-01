#!/usr/bin/env bash
# One PortWatch Lab test run: the title at a 3840x2160 output inside a nested gamescope window (your desktop is left
# as it is), DLSS Quality, no frame generation, ray tracing off; 4K screenshots through gamescopectl; then the numbers
# the Lab's report form asks for, a draft report (JSON, the form's fields) and a short note for the screenshot post.
# Settings: portwatch-config.sh at the repo root (copy portwatch-config.example.sh), or PORTWATCH_CONFIG=<file>.
# Usage: scripts/portwatch-run.sh [name]   (output: ~/.local/share/victory/portwatch/<name or UTC time>/)
# Nothing is sent anywhere: post the screenshot and send the form yourself.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
cfg=${PORTWATCH_CONFIG:-$root/portwatch-config.sh}
[[ -f $cfg ]] || { echo "no $cfg: copy portwatch-config.example.sh to portwatch-config.sh and fill it in" >&2; exit 1; }
# shellcheck source=/dev/null
. "$cfg"
: "${TITLE_EXE:?set TITLE_EXE in $cfg}" "${VICTORY_EXE:?set VICTORY_EXE in $cfg}"
for c in gamescope gamescopectl umu-run nvidia-smi; do command -v $c >/dev/null || { echo "needs $c" >&2; exit 1; }; done
out=${XDG_DATA_HOME:-$HOME/.local/share}/victory/portwatch/${1:-$(date -u +%Y%m%dT%H%M%SZ)}
mkdir -p "$out"
used=$(nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits | head -1)
(( used > 2500 )) && echo "warning: $used MB of the card already in use by other programs"

# umu-run inside gamescope, first in PATH for this run only.
wrap=$(mktemp -d); trap 'rm -rf "$wrap"' EXIT
umu=$(command -v umu-run)
cat > "$wrap/umu-run" <<W
#!/bin/bash
exec gamescope -w $OUT_W -h $OUT_H -W $WIN_W -H $WIN_H ${GAMESCOPE_ARGS:-} ${MANGOHUD_LOG:+--mangoapp} -- "$umu" "\$@"
W
chmod +x "$wrap/umu-run"

# Screenshots and card-memory samples while the title runs. gamescopectl needs gamescope's socket on the host side
# (the title's own environment names the path inside Proton's runtime container).
(
  until pid=$(pgrep -f '^Z:.*victory\.exe run ' | head -1); [[ -n $pid ]]; do sleep 1; done
  start=$(date +%s); shots=" ${SHOTS:-} "
  while kill -0 "$pid" 2>/dev/null; do
    s=$(( $(date +%s) - start ))
    # The game's own memory, as the build's F3 panel counts it: RAM = Pss_Anon + Pss_Shmem of the process (each page
    # once); VRAM = what nvidia-smi books to the process (the whole card's use is the last column, for reference).
    ram=$(awk '/^Pss_Anon:|^Pss_Shmem:/ {k += $2} END {print int(k/1024)}' /proc/$pid/smaps_rollup 2>/dev/null)
    vproc=$(nvidia-smi --query-compute-apps=pid,used_memory --format=csv,noheader,nounits | awk -F', ' -v p=$pid '$1 == p {print $2}')
    echo "$s ${ram:-0} ${vproc:-0} $(nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits | head -1)" >> "$out/memory.txt"
    for at in $shots; do
      if (( s >= at )); then
        gw=$(ls -t "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" | grep -E '^gamescope-[0-9]+$' | head -1)
        GAMESCOPE_WAYLAND_DISPLAY=$gw gamescopectl screenshot "$out/shot-$at.png" >/dev/null 2>&1 || true
        shots=${shots/ $at / }
      fi
    done
    sleep 2
  done
) &
watcher=$!

# Same settings for the warm-up and the run (the shader cache is keyed by them).
runenv=(VICTORY_EXE="$VICTORY_EXE" VICTORY_NATIVE_1440P=0 VICTORY_DLSS=1 VICTORY_DLSS_MODE=quality WINEDLLOVERRIDES=nvngx_update.exe=d
  ${VICTORY_STREAMLINE_DIR:+VICTORY_STREAMLINE_DIR="$VICTORY_STREAMLINE_DIR"}
  VICTORY_TEXTURE_ROOM_PERCENT="$VICTORY_TEXTURE_ROOM_PERCENT" VICTORY_CARD_ROOM_FOR_TARGETS_MB="$VICTORY_CARD_ROOM_FOR_TARGETS_MB"
  VICTORY_PIPELINE_WORKERS=${VICTORY_PIPELINE_WORKERS:-4} VICTORY_SUBMIT_SPLIT=${VICTORY_SUBMIT_SPLIT:-1} VICTORY_SWEEP_AHEAD=${VICTORY_SWEEP_AHEAD:-1})
if [[ -n ${WARM:-} ]]; then
  # Every pipeline made ahead on this PC's cores, no window (about 20 minutes the first time, after a switch that
  # changes the cache key again); no watchdog, which waits for frames a warm-up never shows.
  env "${runenv[@]}" VICTORY_SUBCOMMAND=warm "$root/scripts/kc-run.sh" --dry --profile linux-foxhound --mem-max "$MEM_MAX" \
    --timeout 3600 ${VKD3D:+--vkd3d "$VKD3D"} "$TITLE_EXE" --jobs "${WARM_JOBS:-$(( $(nproc) - 2 ))}" > "$out/warm.txt" 2>&1 || true
fi
prev=$(ls -dt "${XDG_DATA_HOME:-$HOME/.local/share}"/victory/runs/*/ 2>/dev/null | head -1 || true)
env PATH="$wrap:$PATH" "${runenv[@]}" VICTORY_PANEL=1 VICTORY_KEYS=18:Enter \
  ${MANGOHUD_LOG:+MANGOHUD_CONFIG="fps,frametime,position=top-right,output_folder=$out,autostart_log=$WORLD_AT,log_duration=$((SECS - WORLD_AT - 10)),log_interval=0"} \
  "$root/scripts/kc-run.sh" --profile linux-foxhound --mem-max "$MEM_MAX" --watchdog --timeout "$SECS" \
  ${VKD3D:+--vkd3d "$VKD3D"} "$TITLE_EXE" > "$out/console.txt" 2>&1 || true
wait $watcher 2>/dev/null || true
run=$(ls -dt "${XDG_DATA_HOME:-$HOME/.local/share}"/victory/runs/*/ | head -1)
[[ $run != "$prev" ]] || { echo "no run folder was made; see $out/console.txt" >&2; exit 1; }

# mangoapp writes its log when gamescope ends: give it up to 30 s.
if [[ -n ${MANGOHUD_LOG:-} ]]; then for _ in $(seq 15); do ls "$out"/*_summary.csv >/dev/null 2>&1 && break; sleep 2; done; fi
PLAYED=${PLAYED:-} python3 -I - "$run" "$out" "$WORLD_AT" "${PC:-}" <<'PY'
import datetime, json, os, re, sys
run, out, world_at, pc = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4]
stamp = re.compile(r"^(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d)")
t0, fps = None, []
for line in open(os.path.join(run, "victory.log"), errors="replace"):
    m = stamp.match(line)
    if not m:
        continue
    t = datetime.datetime.fromisoformat(m.group(1))
    t0 = t0 or t
    f = re.search(r"\b([0-9.]+) fps\b", line)
    if f and (t - t0).total_seconds() >= world_at:
        fps.append(float(f.group(1)))
mem = [l.split() for l in open(os.path.join(out, "memory.txt"))] if os.path.exists(os.path.join(out, "memory.txt")) else []
secs = int(mem[-1][0]) if mem else 0
# The game process's own RAM (Pss: the page pool's windows map pages more than once, so RSS would count them twice)
# and its own VRAM, peaks; the whole card's use only when the process wasn't listed.
mem = [m for m in mem if len(m) == 4]
ram = max((int(m[1]) for m in mem), default=0) / 1024
vram = max((int(m[2]) for m in mem), default=0) / 1024 or max((int(m[3]) for m in mem), default=0) / 1024
meta = open(os.path.join(run, "meta.txt"), errors="replace").read()
crashed = os.path.exists(os.path.join(run, "crashes.log")) and os.path.getsize(os.path.join(run, "crashes.log")) > 0
avg = round(sum(fps) / len(fps), 1) if fps else None
in_world = max(0, secs - world_at)
report = {
    "native1440": True, "upscaler": "dlss", "frameGen": "none", "rt": "off",
    "build": "victorynvidialinux", "rig": None, "version": None,
    "reached": ("playable" if os.environ.get("PLAYED") else "world") if fps else "loads", "minutes": round(secs / 60), "crashes": int(crashed),
    "fps": {"avg": avg, "low": min(fps) if fps else None, "max": max(fps) if fps else None},
    "vramUsed": round(vram, 1), "vramOut": False, "ramUsed": round(ram, 1), "ramOut": "oom_kill 1" in meta,
    "picture": None, "features": {}, "screenshot": None,
    "note": "Linux, Proton. %dx%d output through a nested gamescope window, DLSS Quality, no frame generation, "
            "ray tracing off. %d s in the world; fps from the build's frame lines over that time.%s" % (
            3840, 2160, in_world, " Played by hand during the run." if os.environ.get("PLAYED") else " Nobody played: the title was left running."),
}
# MangoHud's log (MANGOHUD_LOG=1, through gamescope's --mangoapp: MangoHud as a layer in the title's own Vulkan
# ended runs 190 and 191 in NVRM Xid 109; mangoapp reads gamescope's frame timings from outside): one row a frame; the Lab's API takes the frame times as {app, times, kinds}.
import glob
logs = sorted(p for p in glob.glob(os.path.join(out, "*.csv")) if not p.endswith("_summary.csv"))
if logs:
    rows = [l.rstrip("\n").split(",") for l in open(logs[-1], errors="replace")]
    head = next((i for i, r in enumerate(rows) if "frametime" in r), None)
    if head is not None:
        col = rows[head].index("frametime")
        times = [round(float(r[col]), 2) for r in rows[head + 1:] if len(r) > col and r[col].replace(".", "", 1).isdigit() and 0 < float(r[col]) < 5000]
        if len(times) >= 300 and sum(times) >= 60000:
            report["log"] = {"app": "victory.exe", "times": times, "kinds": ""}
            report["note"] += " Frame-time log: MangoHud (%d frames over %d s, %s)." % (len(times), sum(times) / 1000, os.path.basename(logs[-1]))
            print("frame-time log: %d frames, %.0f s, average %.1f fps" % (len(times), sum(times) / 1000, len(times) * 1000 / sum(times)))
json.dump(report, open(os.path.join(out, "report.json"), "w"), indent=1)
note = "RAM: %.1f GB | VRAM: %.1f GB | FPS: %s | 4K | %s\nhttps://github.com/kc01-8/VIctoryNVIDIALINUX" % (ram, vram, avg, pc)
open(os.path.join(out, "post-note.txt"), "w").write(note + "\n")
print("run folder:", run)
print("in the world: %d s (the Lab wants 300 or more); fps lines %d" % (in_world, len(fps)))
print(note)
PY
ls "$out"/shot-*.png 2>/dev/null || echo "no screenshots taken (see $out/console.txt)"
