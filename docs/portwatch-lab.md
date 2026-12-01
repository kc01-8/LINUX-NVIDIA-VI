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
frame from `WORLD_AT`; `report.json` carries those frame times as the form's log. `VICTORY_PIPELINE_WORKERS=4` is the
script's default, as in the other runs here (it did not stop Xid 109: run 194).

Overlay: the build's own F3 panel (`VICTORY_PANEL=1`) shows the frame rate in the screenshot. With MangoHud
installed, `GAMESCOPE_ARGS=--mangoapp` adds MangoHud's overlay instead.

## Measured on an RTX 3080 Ti (12 GB), Ryzen 7 5800X3D, 32 GB

| Run | Settings | Result |
|---|---|---|
| 186 | profile defaults (textures 85 %, render-target reserve 3,072 MB) | stopped by the 18 GB memory cap at ~135 s: the card full, ~4.5 GB of driver memory in system RAM |
| 188 | textures 70 %, reserve 1,536 MB, 200 s | the world at ~130 s, 9.3 fps there; 11.4 GB VRAM, 15.9 GB RAM peak |
| 189 | textures 65 %, reserve 1,536 MB, 500 s | full 500 s, ~6 minutes in the world at 9.3 fps (frame lines up to 18); 11.9 GB VRAM, 17.1 GB RAM peak |
| 190–192 | MangoHud (layer, then gamescope's mangoapp), no `VICTORY_PIPELINE_WORKERS` | all three ended in NVRM Xid 109 (a GPU hang; the watchdog stopped them) |
| 193 | as 189 + mangoapp log, `VICTORY_PIPELINE_WORKERS=4` | full 500 s, ~6 minutes in the world, 8.7 fps over 3,140 logged frames; the game's own 9.9 GB VRAM, 12.7 GB RAM |
| 194 | as 193, textures 50 % | Xid 109 at ~145 s again, so the 4 workers were not what kept 193 clean: Xid 109 comes in about 4 of 9 runs here at 4K |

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

## Where the 4K frame goes (runs 193-194 against a 1440p run)

| | 1440p, DLSS Performance (1280x720 rendered) | 4K, DLSS Quality (2560x1440 rendered) |
|---|---|---|
| Card time of the title's lists a frame | 18-33 ms | 85-108 ms |
| The card's own memory in use / budget | 8.6 / 10.3 GB | 10.0 / 10.0 GB |
| The PC's memory the card reads | 8.4 GB | 6.4-7.2 GB |
| Textures on the card | 3.2 GB | 2.4-2.9 GB |
| Copies of title buffers on the card | 1.1 GB | 1.2 GB, and "0 MB kept" for them once textures fill the card |
| CPU | the limit (19-21 fps) | 2.5 cores busy on average (run 194's first 146 s), waiting for the card |

The card's time grows about four times with four times the pixels, while the PC memory it reads does not grow:
at this rule the card is the limit, not the CPU and not the bus. An RTX 4060 8 GB on Windows with an 8 GB fork
of trustno1's tree (VIctory-8GB) measured 9.6-9.8 fps by the same rule (about 50 ms of card time), so 9 fps here
is in line with other builds at this rule.

Candidates from that fork for the card's memory (written for 6.5-8 GB budgets; `VICTORY_SMALL_CARD=1` would turn
them on for any card), to port by hand (they do not apply to this tree as it is):
- textures each in an allocation of their own instead of 64 MiB pool blocks (it measured 1 GB free inside
  thin blocks on a full card);
- the title's buffers get their place on the card before textures (`card_buffers_first`);
- 16 MiB pool blocks; up to 1 GiB of windows of title memory on the card;
- a fault at a console-only instruction that another thread has replaced meanwhile continues (a loading crash).
