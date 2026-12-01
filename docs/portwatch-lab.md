# Testing for PortWatch Lab on Linux

[PortWatch Lab](https://portwatch-vi.xyz/lab/) scores builds from testers' reports. Its rule: a 3840x2160 output
from 2560x1440 rendered (DLSS or FSR on Quality), no frame generation, a few minutes of normal play in the world,
and 3840x2160 screenshots with an fps overlay, posted in its Fluxer server's #evidence channel.

`scripts/portwatch-run.sh` makes such a run without changing your desktop:

1. `cp portwatch-config.example.sh portwatch-config.sh` and fill it in (your title dump, `victory.exe`, optional vkd3d-proton
   and Streamline folders, your PC's name for the post note). `portwatch-config.sh` is ignored by git.
2. `scripts/portwatch-run.sh [name]`. It runs the title through `kc-run.sh` inside a nested gamescope window: the
   title sees a 3840x2160 screen, gamescope shows it scaled into a 2560x1440 window. It takes 4K screenshots at the
   times in `SHOTS` (gamescopectl, on gamescope's host-side socket) and samples the game process's RSS and the
   card's memory.
3. In `~/.local/share/victory/portwatch/<name>/`: `shot-*.png`, `report.json` (the form's fields: fill in `rig` and
   `version`), and `post-note.txt` (`RAM | VRAM | FPS | 4K | your PC` and the repo link, for the screenshot post).
4. Post a screenshot in #evidence, then send the form with the message link. The script sends nothing.

Frame-time log: with `MANGOHUD_LOG=1` gamescope runs MangoHud as `--mangoapp` (outside the title) and logs one row a
frame from `WORLD_AT`; `report.json` carries those frame times as the form's log. `VICTORY_PIPELINE_WORKERS=4` (the
script's default) matters: runs without it hung the card (Xid 109) three times in a row.

Overlay: the build's own F3 panel (`VICTORY_PANEL=1`) shows the frame rate in the screenshot. With MangoHud
installed, `GAMESCOPE_ARGS=--mangoapp` adds MangoHud's overlay instead.

## Measured on an RTX 3080 Ti (12 GB), Ryzen 7 5800X3D, 32 GB

| Run | Settings | Result |
|---|---|---|
| 186 | profile defaults (textures 85 %, render-target reserve 3,072 MB) | stopped by the 18 GB memory cap at ~135 s: the card full, ~4.5 GB of driver memory in system RAM |
| 188 | textures 70 %, reserve 1,536 MB, 200 s | the world at ~130 s, 9.3 fps there; 11.4 GB VRAM, 15.9 GB RAM peak |
| 189 | textures 65 %, reserve 1,536 MB, 500 s | full 500 s, ~6 minutes in the world at 9.3 fps (frame lines up to 18); 11.9 GB VRAM, 17.1 GB RAM peak |
| 190–192 | MangoHud (layer, then gamescope's mangoapp), no `VICTORY_PIPELINE_WORKERS` | all three ended in NVRM Xid 109 (a GPU hang; the watchdog stopped them) |
| 193 | as 189 + mangoapp log, `VICTORY_PIPELINE_WORKERS=4` | full 500 s, ~6 minutes in the world, 8.7 fps over 3,140 logged frames; 11.6 GB VRAM, 16.9 GB RAM |

## Why it looks worse, and takes longer to look right, than a 1440p run

- **Four times the pixels rendered.** DLSS Quality at a 4K output renders 2560x1440; the usual 1440p run with DLSS
  Performance renders 1280x720. The render targets take about four times the card memory and the card time.
- **Less room for textures.** On a 12 GB card the bigger targets leave less for textures, and the run needs
  `VICTORY_TEXTURE_ROOM_PERCENT=65` (85 by default) to stay under the memory cap. Textures then wait longer for
  room, so surfaces show low-detail or placeholder textures for longer after a load. On a 16 GB card or more,
  raise it back toward 85.
- **A new cache for the new size.** Images and pipelines made for 3840x2160 with DLSS Quality are not the ones made
  for 1440p, so the first run at this size makes them again.
- **gamescope scales the 4K picture down into the window**, which softens it on screen; the screenshots are the
  full 3840x2160 frame.
