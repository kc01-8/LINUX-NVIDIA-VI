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

## Where the 4K frame goes (runs 193-198, 2026-12-01)

Measured, not guessed: `nvidia-smi dmon -s ut` beside the runs, the layer's card meter with
`VICTORY_CARD_METER_PIPELINES=1`, and the memory lines of the log.

- **The card's cores are the limit, not its memory and not the bus.** In the world the SMs are busy 90-100 %
  of the time while the card's memory bandwidth is at 6-17 % and PCIe carries 0.1-1.7 GB/s (gen 4 x16, no
  thermal or power slowdown). The CPU waits for the card: about 2.5 cores busy, which is why it looks like one.
- **No single pass is to blame.** 89.5 ms of card time a frame in 1,156 pipeline bindings of 1,070 pipelines;
  the largest is 4.9 ms, the ten largest 24 ms. The title renders at 2560x1440 (DLSS Quality to 3840x2160),
  four times the pixels of 1440p output with DLSS Performance (18-33 ms there).
- **It costs about three times what it should.** An RTX 4060 on Windows (the VIctory-8GB fork) does the same
  frame in about 50 ms; a 3080 Ti should be faster, not slower. So part of the shader cost is ours:
  - `VICTORY_SAMPLED_MARKS=1` (from trustno1's play settings) puts an atomic in every texture read, and nothing
    acts on the marks unless `VICTORY_SAMPLED_EVICT=1`. Off in the profile now: 9-11 fps in the world (run
    198) against 7-9 (run 196), one run each.
  - Still to measure one at a time: `VICTORY_NAN_SCRUB`, `VICTORY_BVH_MISS`, `VKD3D_CONFIG=no_descriptor_heap`.
- **Xid 109 (CTX SWITCH TIMEOUT) at 4K** in runs 190-192, 194 and 195; not the MangoHud layer, not the pipeline
  workers, not the wineserver (195 had the rbtree one). Runs 196 and 198 with `VICTORY_SUBMIT_SPLIT=1
  VICTORY_SWEEP_AHEAD=1` (shorter submissions) had none; the script sets both now.
- **Memory is the next wall.** Run 198 reached 18 GB unreclaimable after 4.5 minutes (anon 7.9 GB, shared 6.8,
  driver 3.3) and ended in Xid 13 MMU faults at the cap.
- **Shaders.** A switch that changes the shader cache key (the marks do) means every pipeline is made again
  while you play: slow loads, wrong looks for minutes. `WARM=1` in the config makes them all first.

From the VIctory-8GB fork (credited by name; its changes are for 6.5-8 GB budgets), measured here:
- textures each in an allocation of its own (`VICTORY_TEXTURE_POOL=small`, ported for run 197): the NVIDIA
  driver's own memory in the PC went to 5.3 GB (about 3 before) and the run hit the 18 GB cap in 3 minutes, so
  it was not kept;
- buffers before textures on the card: run 193 turned down 28 buffers (2 MB) for room, so there is nothing for
  it to win on a 12 GB card;
- `VICTORY_SUBMIT_SPLIT=1 VICTORY_SWEEP_AHEAD=1`, which it measured faster: kept (above).
