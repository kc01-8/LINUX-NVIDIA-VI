# Settings for scripts/portwatch-run.sh. Copy to portwatch-config.sh (ignored by git) and adjust for your PC.
# The rule PortWatch Lab tests under: a 3840x2160 output from 2560x1440 rendered (DLSS Quality), no frame generation.

# Your own title dump's executable and the victory.exe to run it with.
TITLE_EXE="/path/to/your/title.exe"
VICTORY_EXE="$HOME/path/to/victory.exe"
# Optional: a vkd3d-proton build folder (kc-run.sh --vkd3d), and the Streamline folder for DLSS (Windows path).
VKD3D=""
VICTORY_STREAMLINE_DIR=""

# gamescope: what the title sees (OUT) and the window on your desktop (WIN). The desktop itself is not changed.
OUT_W=3840 OUT_H=2160
WIN_W=2560 WIN_H=1440
# Extra gamescope options, e.g. --mangoapp for MangoHud's overlay (needs mangohud). Empty: the build's own F3 panel.
GAMESCOPE_ARGS=""

# MangoHud frame-time log (needs mangohud; gamescope's --mangoapp, not the in-game layer, which hung the card
# with Xid 109 in runs 190-191): one row a frame from WORLD_AT on, attached to report.json for the
# Lab's "frame-time log" (it adds points). Its fps counter shows in the screenshots too. Empty: no log.
MANGOHUD_LOG=1

# Run length and screenshots (seconds after the title starts). The Lab counts a report for less under 5 minutes in
# the world; on a 3080 Ti the world shows about 130 s in.
SECS=500
# WARM=1 makes every pipeline ahead first (no window, all cores but two; about 20 minutes the first time, and again
# after a switch that changes the shader cache key). Without it the first runs make them while you play.
#WARM=1
SHOTS="200 300 400 480"
WORLD_AT=130

# Memory: kc-run's cap for the run, and how much of the card textures and render targets may take. On a 12 GB card
# 4K output fills it: 65 and 1536 kept run 189 (500 s) under 17.2 GB.
MEM_MAX=18G
VICTORY_TEXTURE_ROOM_PERCENT=65
VICTORY_CARD_ROOM_FOR_TARGETS_MB=1536

# For the post note: your PC, as you want it shown.
PC="your CPU, GPU, OS"

# 1 if you play during the run (the report then says "playable"); empty if the title is only left running.
PLAYED=
