# **NO COPYRIGHTED CONTENT PERMITTED. 100% CORRECTLY LICENSED CODE ONLY.**

## **ALL IN ACCORDANCE WITH THE LICENSES OF THE FORKED PROJECTS: GPL-3.0-OR-LATER (a currently unavailable project and its forks).**

## **NO PULL REQUESTS WILL BE ACCEPTED WHICH DO NOT STRICTLY COMPLY WITH THESE LICENSES.**

> [!IMPORTANT]
> **Reminder: protected, original work.** Everything in this repository, and all activity around it, is
> independent interoperability work, published under GPL-3.0-or-later. The code is the original work of its
> authors: this fork's own, and that of the GPL-3.0-or-later projects it builds on (credited below).
>
> **No affiliation.** This project is not affiliated with, endorsed by, or connected to Microsoft or Xbox,
> Sony or PlayStation, or any game developer or publisher. Their names and trademarks belong to their owners
> and appear here only to say what the software is compatible with.
>
> **None of their content, in any capacity.** This repository contains no game files, assets, shaders,
> dumps, logs, screenshots, keys, firmware, SDK code or other material from any console maker, game
> developer or publisher, and never will. Nothing here downloads such material. Users supply their own
> legally obtained copies of anything they run.

---

> [!NOTE]
> **This fork is no longer developed: use [larp](https://github.com/larpcity/larp) instead (2026-12-07).**
> larp continues the same project (it was renamed) and runs much faster on the same PC. Measured here on an
> RTX 3080 Ti under Linux and Proton Experimental, 1440p, DLSS performance: **37–39.5 fps in play** at
> 4,700–5,000 draws a frame, against 17.8–19.1 fps for this fork's best build. The card was 96–97 % busy
> (this fork left it underfed, issue #6), 10.2–10.6 GB of process memory, no driver errors over 47 minutes.
> The run used larp's `linux-test` branch (798cd0369) and its replacement shaders. Before moving, each fix
> of this fork was checked against larp: larp has rewritten the code most of them changed, or already has
> the fix or an open pull request for it. The history below stays for reference.

---

<div align="center">

# LINUX-NVIDIA-VI

**Running an Xbox Series title on an NVIDIA GeForce card under Linux and Proton.**

A fork of a currently unavailable project.
By [kc01-8](https://github.com/kc01-8), developed with
[Claude Code](https://claude.com/claude-code). GPL-3.0-or-later.

[Status](#status-at-a-glance) ·
[Progress](#progress-so-far) ·
[What this fork adds](#what-this-fork-adds-for-linux) ·
[Next steps](#whats-next) ·
[Run it](#running-under-proton) ·
[Continue the work](#for-agents-and-contributors) ·
[Credits](#credits)

</div>

> **No game files, code or assets are in this repository, and none ever
> will be.** You need your own copy of the game. This project is not
> affiliated with or endorsed by the game's developer or publisher, or by
> Microsoft. **It downloads nothing**: no DLSS, FSR, Direct3D or mod files
> are fetched; supply them yourself if you want them. **The BCPack tables
> must be sourced by you** (see [What you need](#what-you-need)).

## Status at a glance

On the test PC (RTX 3080 Ti 12 GB, NVIDIA 620.73.04, 32 GB RAM, Proton
Experimental with vkd3d-proton from master), branch `kc/trustno1`
(the currently unavailable project's tree of 2026-11-29 with this fork's Linux work; before run 137,
`kc/foxhound`), 2026-11-30, runs 125–165:

| | |
|---|---|
| **Boots and plays** | ✅ Loads into the 3D world and stays there until stopped (runs of 6–9 minutes; one of 20 minutes on `kc/nvidia`) |
| **Looks** | ✅ Beside a 1440p Xbox capture of the same moment: the same geometry, materials, hair, glass and scenery. ⚠️ Rooms are lit evenly and cooler where the console's are darker and warmer: its ray-traced indirect light is an estimate here (run 130) |
| **Shaders** | ✅ **Every shader the title asks for translates** (runs 125–130: none refused). The last one, the meshlet collect `6b82bc7d`, runs through the currently unavailable project's wave64 fold, placed where the currently unavailable project's fork places it (37 other programs folded, at 0.6 GB of memory) |
| **What reaches the screen** | ⚠️ Of about 4,800 draws and dispatches a frame in play, **~970 are ray tracing, off on purpose**: ~340 stages of its structure builder and ~630 passes that shade its hits. Nothing else is dropped. Ray tracing off works well; ray tracing on (`VICTORY_BVH_BUILDER=1`) is ready to test |
| **Frame rate** | ✅ **19.5 fps rendered in play, 21.4 over the first 150 s** on `kc/trustno1` with DLSS performance and vkd3d-proton's older descriptor path (`VKD3D_CONFIG=no_descriptor_heap`, run 158; `kc/foxhound`'s best: 18.2 and 14.9, run 136). **With AMD FSR 3 frame generation** (the user's own DLLs): **35.8–37.4 shown** a second in play, 18.5–18.7 rendered (runs 159 and 161). In play the card is the limit (2026-12-02): about 9,000 small dependent compute dispatches a frame leave it busy but mostly idle inside. Goal: **60** |
| **Memory (RAM)** | ✅ **14.1–16.5 GB** at most on `kc/trustno1` (runs 158–161), above the goal of 12–14 GB as on a console: about 7 GB of the process's own (some 1.5 GB more than `kc/foxhound`'s), 6.7 GB of shared title memory, and 0.5–2.6 GB of the driver's allocations in the PC's memory once the card is full. 15.9 GB with the textures' room at 75 % and slot eviction from 80 % of the card's budget (run 165) |
| **Card memory (VRAM)** | ✅ **10.5 GB** at the peak (median of the last 30 runs) on a 12 GB RTX 3080 Ti, other programs' share included; vkd3d-proton keeps to a budget of about 10 GB |
| **Driver** | ⚠️ NVIDIA 620.73.04 can **crash the desktop or the kernel** during a run (runs 26 and 124: a reboot): see [Known problems](#where-it-stands-in-detail) |
| **Overlay** | ✅ A numbers panel (`VICTORY_PANEL=1` or F3): frame rate, frame-time and FPS graphs, every core, the card, VRAM and RAM, a frame's work, and a tape of the shaders and pipelines being made |
| **Builds on Linux** | ✅ `victory.exe` cross-builds (gnullvm); unit tests run under Proton's Wine |

Upstream:
- **Wine's server** walks a process's whole list of views for every map
  and unmap; with 40,000+ views that is the 1–3 fps stretch (run 127: the
  wineserver 57–81 % busy, the title process at 3.5 cores). Upstream Wine
  keeps them in a tree since 2026-11-25
  ([3217449b](https://gitlab.winehq.org/wine/wine/-/commit/3217449b1f719c8f7a73a6de768df536495ddcbf),
  Wine bug 60868); Proton Experimental 11.0-20261123b and Valve's
  `bleeding-edge` do not have it yet. Carried over to Proton
  Experimental's Wine (branch `experimental_11.0-views-rbtree` of
  [kc01-8/wine](https://github.com/kc01-8/wine)); Valve closed the pull
  request ([ValveSoftware/wine#384](https://github.com/ValveSoftware/wine/pull/384))
  under [Proton's policy](https://github.com/ValveSoftware/Proton#llm-policy):
  no code written with language models, here or in Wine. Runs here use it
  from a copy of Proton (below). With 40,000 views of one section, remapping 40,000 at random takes
  1.9 s instead of 23.3 (map 3.8 → 1.1 s, unmap 6.1 → 0.6 s), every view
  and query still right.
- **Wine's ntdll** does not answer `MemoryRegionInformationEx`, the query that
  tells a placeholder from an ordinary reservation. Fixed in branch
  `experimental_11.0-region-info-placeholder` of kc01-8/wine;
  [ValveSoftware/wine#385](https://github.com/ValveSoftware/wine/pull/385)
  was closed under the same policy. With it, Wine's own `ntdll:virtual` tests pass (2,356, the 9 new ones
  included). This fork no longer needs it: the runtime tells the watch of the
  placeholders it makes (below).
- **The memory work** (title memory in place over the page pool, soft
  writes, the write-watch and lock fixes: 12–13 GB at copies' speed under
  Proton, against 15.4–16.6 GB as copies) is a pull request to
  the currently unavailable project.
  All of it is off unless switched on. One fork of it closed its copy:
  it gave no gain on Windows there, and they would take it with frame times
  from two Windows runs, on and off.
- The DXC fallback for Wine and the Linux notes are merged in the currently unavailable project's tree
  (#925,
  #926).
  #2776 merges with the currently unavailable project's main again (2026-11-30), beside main's own
  section views (#2538), which it extends to scattered pages and holes.
- **FSR 3 frame generation with FidelityFX SDK 2.3.0's DLLs** (the swap chain
  at API 3.1.7): merged in one fork of the currently unavailable project,
  open in the currently unavailable project's tree
  (#3728).
- Sent to the currently unavailable project's tree on 2026-11-30: why every start remade its pipelines
  on vkd3d-proton's descriptor heaps, and warm-ups in one process, in its
  Linux notes (#4134);
  scheduled stack dumps into the crash log
  (#4132).
- vkd3d-proton's maintainers do not take reports that come from this title
  ([vkd3d-proton#3541](https://github.com/HansKristian-Work/vkd3d-proton/issues/3541)),
  so nothing more goes there from this work; its fixes stay in a local build.
- The currently unavailable project has none of the
  code the memory work extends (`inplace.rs`, `port.rs`, soft views, and
  its forks' larger `shadow.rs`, `watch.rs` and `xmem.rs`),
  so it cannot go there as a pull request of this fork's own changes.

Every number here comes from a recorded run; each run is in
[docs/kc-linux-status.md](https://github.com/kc01-8/LINUX-NVIDIA-VI/blob/kc/trustno1/docs/kc-linux-status.md)
(runs 33–165) and in `kc/nvidia`'s
[status doc](https://github.com/kc01-8/LINUX-NVIDIA-VI/blob/kc/nvidia/docs/kc-linux-status.md)
(runs 3–32).

## Branches

| Branch | What it is |
|---|---|
| [`kc/trustno1`](https://github.com/kc01-8/LINUX-NVIDIA-VI/tree/kc/trustno1) | **The main work from 2026-11-30.** The currently unavailable project's latest tree (41adb5516 with #2776), brought in as content on top of `kc/foxhound`'s history (no BCPack tables, no downloaders), with this fork's Linux work on it. Faster than `kc/foxhound` from run 158 on |
| [`kc/foxhound`](https://github.com/kc01-8/LINUX-NVIDIA-VI/tree/kc/foxhound) | The main work until 2026-11-30: the currently unavailable project's tree (v0.8.1, itself from the currently unavailable project's), with this fork's Linux work on it (runs 33–136) |
| [`kc/nvidia`](https://github.com/kc01-8/LINUX-NVIDIA-VI/tree/kc/nvidia) | The first line: the currently unavailable project's NVIDIA fork with the same Linux work, and the history of runs 3–32 |
| [`kc/linux`](https://github.com/kc01-8/LINUX-NVIDIA-VI/tree/kc/linux) | The Linux work on top of the currently unavailable project |
| [`kc/hlsl-probe`](https://github.com/kc01-8/LINUX-NVIDIA-VI/tree/kc/hlsl-probe) | `kc/linux` plus the HLSL helper test |
| `main` | The currently unavailable project plus this README |

---

## Progress so far

From the first Linux commit to the 3D world at up to 14 fps took **two
days** (2026-11-26 to 2026-11-27) and 44 recorded runs.

| When | Where | What changed | What it did |
|---|---|---|---|
| 11-26 | `kc/linux` | `victory.exe` cross-built on Linux; the Proton launcher, a smoke test, DXC for the helper shaders Wine's compiler refuses | Launcher and smoke tests pass under Proton |
| 11-26 – 11-27 | `kc/nvidia`, runs 3–24 | vkd3d-proton from master (the shader converter in Proton recursed forever on the title's largest shaders); the empty pipeline library; fewer pipeline workers | From crashes at start to the first 3D scenes: up to 6,000 draws a frame, **0.1–0.8 fps**, killed at an 18 GB cap |
| 11-27 | `kc/nvidia`, runs 25–32 | Title memory read in place instead of copied (`VICTORY_INPLACE`, `VICTORY_INPLACE_VIEWS`); the title's progress watchdog disarmed | Memory from the 18 GB cap to **12.2–13.1 GB**; a full **20-minute** run |
| 11-27 | `kc/foxhound`, runs 33–36 | Moved to the currently unavailable project's tree, the Linux work carried over; every helper shader compiled at run time falls back to DXC | **1.6 → 5.6 fps** at 1,600–3,100 draws, 12.9 GB |
| 11-27 | runs 37–43 | The sampling profiler found to crash the title; write faults without the guards' lock; the wineserver's requests traced; the root signatures Wine's compiler drops sent to DXC | **8.4–14 fps** at 1,400–3,700 draws; the depth planes, the scatter, the upload check, the tiles' look and keeping the card awake all working |
| 11-28 | run 44 | 48 KiB of shared memory for thread groups; a CPU profile with `perf` | NVIDIA's shader compiler is 46 % of CPU samples three minutes in: compiled pipelines are not kept between runs |
| 11-28 | runs 45–51 | NVIDIA's shader cache kept between runs; the title borderless at the screen's size; the numbers panel | a second run has half the pipelines left to compile at 90 s; the picture no longer resampled; 11.8–12.7 GB |
| 11-28 | runs 52–56 | The currently unavailable project's 64 newer commits, the 0.2.0-pre.4 settings and the static-sampler order of its forks brought over; write faults under the guards' lock again | **every pipeline made by 90 seconds** on a second start (NVIDIA's compiler had been 41–46 % of the CPU in play); no more early stops (all five came of unlocked write faults); 12.1–12.3 GB |
| 11-28 | runs 57–69 | A timeline of where each frame waits; the waits on our own locks and on Wine's address-space calls shortened one by one | The waits moved, the frame rate did not (4.4 fps over the same stretch) |
| 11-28 | runs 70–78 | `perf` of the process and of the wineserver; maps and unmaps counted; the windows over the page pool limited to cells that do not churn | **Found what holds frames back**: the wineserver walks the process's ~90,000 views for every map and unmap, 90 % of a core, and the process waits behind it (1.2 of 16 cores busy). **2.65 → 4.94 fps** at 11.9 GB; 10.0 fps with no windows at 15.4 GB. Lower resolution changes nothing |
| 11-28 | runs 79–87 | The currently unavailable project's mouse and keyboard and a fork's 0.2.0-pre.5 brought over (three of its defaults off here); the title's views kept in the runtime's books; what shaders wrote put into their pages | **The wineserver from 88 % of a core to 3 %**: **14.6–15.6 fps** in play from 2 minutes in, 10.1 over the first four minutes, at 12.3–14.7 GB |
| 11-28 – 11-29 | runs 88–116 | the card as the frames' chain; a deadlock between the guards and the runtime's lock fixed; vkd3d-proton's budget lock unlocked twice, fixed in a local build; a hang watcher that dumps every thread without the loader lock | 12–15 fps in play; the occasional whole-process stop (3 in about 30 runs) not explained yet |
| 11-29 | runs 117–121, replay | the frame recorder and `victory replay` working under vkd3d-proton | **a frame costs 56–61 ms on the card**, spread over 1,082 pipelines; our own passes under 2 ms; barriers not the cost |
| 11-29 | runs 122–124 | A fork's v0.8 and v0.8.1 brought over; the memory work sent upstream (#2776 and #51) | no change in fps (12.76 over 120–240 s); **the slow minutes found**: 1–3 fps for ~90 s while our copies of title memory run at ~100 MB/s; run 124 crashed the NVIDIA driver (a reboot) |
| 11-29 | runs 125–130 | The currently unavailable project's wave64 fold (aventureroestelar-source), placed as the currently unavailable project places it; DLSS through the user's Streamline 2.10.3 with NVIDIA's updater kept from starting; a per-thread probe, a timeline and frame shots | **every shader translates** (the meshlet collect `6b82bc7d` too); **15.5 fps with DLSS** at 12.5–14.3 GB (14.3 fps without); the slow minutes are the wineserver's (fixed upstream in Wine); beside an Xbox capture only the indoor light differs |
| 11-29 | run 131 | Wine's tree of views in a copy of Proton (#384), holes known under stock Wine (dc4cd5d8a), the write-watch fix, the FSR swap chain fix (not in use) | **the slow minutes are gone**: 60–150 s at 9–16 fps (run 130: 1–4), the guards' lock waited for 93–170 ms a frame (400–2,060), questions about holes 20–44 a frame (up to 7,700), the wineserver at about 8 % of a core for twice the requests (57–81 % on the stock server, run 127). **The memory guard stopped it at 125 s**: the driver's allocations in the PC's memory reached 4.8 GB (run 130: 0.1) with the card at its 10.7 GB budget |
| 11-29 | runs 132–133 | the same with the textures' room at 75 % of the card's budget (`VICTORY_TEXTURE_ROOM_PERCENT=75`, the profile's 85), then with **AMD FSR 3 frame generation** as well (the user's own signed FidelityFX SDK 2.3.0 DLLs; its swap chain at API 3.1.7, 3657952a6) | run 132: the title crashed in its own code at 47 s (a null read, a place no run crashed at before; run 131 passed it with the same exe). **Run 133 played the whole 260 s**: 14.70 fps rendered over 0–150 s (run 130: 5.82), **16.68 over 150–255** (15.49), 18.34 over 120–240; frame generation on for every present from 55 s, when DLSS starts (none failed), so about twice that is shown (one generated frame between each two). At most 14.8 GB (the driver's allocations in the PC's memory 2.4 GB) |
| 11-30 | runs 134–136 | the frames shown counted at the swap chain (ab1ec18e7); DLSS preset J (a DLSS 4 transformer model) tried; captures in the intro cutscene; `VICTORY_CARD_ROOM_FOR_TARGETS_MB=1536` and `VICTORY_GUARD_HOT=50` | **the black objects in the intro cutscene were textures waiting**: the 3,072 MB kept for render targets stayed at 1.4–2.0 GB through the cutscene, as DLSS's 1280x720 targets never hold half of it, so up to 17,058 textures waited, the oldest 773 frames, showing a gray stand-in (run 135). With 1,536 MB kept (run 136) the oldest waited 64 frames there and what was flat in the captures is textured; **18.18 fps over 150–255 s** (run 135: 16.76), but 16.2 GB at most (3.5 GB of it the driver's). Frame generation measured at the swap chain: 292 frames shown in 10.5 s, 146 of them generated (run 134, stopped by the memory guard at 105 s) |
| 11-30 | `kc/trustno1`, runs 137–161 | The currently unavailable project's latest tree brought in as content; why every start made some 2,500 pipelines again (NVIDIA's cache side files from parallel warm-ups, its size read into 32 bits, warm marks by program path, and vkd3d-proton's descriptor-heap path, on which the static samplers primed at start do not keep their places in the driver's table); `VKD3D_CONFIG=no_descriptor_heap` | **the slow start gone and the best play yet**: 21.4 fps over 0–150 s and 19.5 over 150–255 (run 158), nothing left to make 40 s in; **35.8–37.4 shown a second with FSR 3 frame generation** (runs 159, 161); one NVRM Xid 109 in two frame-generation runs |
| 12-02 | 1440p, DLSS performance, runs of 300 s | the card's work measured without NVIDIA's counters: vkd3d-proton's queue timeline (`VKD3D_QUEUE_PROFILE`) and a local vkd3d-proton built with `-Denable_profiling=true` (`VKD3D_TIMESTAMP_PROFILE`, card time per pipeline); the console's float rules in their RDNA form (`VICTORY_HOST_RDNA=1 VICTORY_RDNA_FLOAT=15`); `VICTORY_INDIRECT_BATCH=3`; warm-ups that end a runaway compile alone (`VICTORY_WARM_CHILD_MB`) | **in play the card is the limit, and it is underfed**: some queue has work 93–97 % of the time and kernels run 85–89 % of it, yet its memory bus is 7–8 % busy. About **9,000 compute dispatches a frame**, 90 % of them under 20 µs (55 % of the compute time); one 0.6 µs pipeline, most likely the runtime's indirect-argument clamp, runs about 2,900 times a frame beside ~4,500 indirect executions. **The RDNA float forms change nothing** (18.6 fps against 19.1); `VICTORY_INDIRECT_BATCH=3` **19.6 against 17.8** over 200–300 s (one run each, the picture not checked yet). Warm-ups had died at the 18 GB cap: a few pipelines take the compiler past 4 GB; now that process alone ends and the pipeline is marked (9.5 GB at most). NVRM Xid 109 in 2 of 5 runs at about 300–350 s |
| 11-30 | runs 162–165 | the descriptor-heap path again with a pipeline per static sampler made first (not kept); a timeline in play with the diagnostics build; the textures' room at 75 % and slot eviction from 80 % | **no help on that path**: 2,602 of 3,177 early pipelines still waiting 53 s into a second start, so `no_descriptor_heap` stays. In play (run 165) 18.5 fps at 15.9 GB at most; frames of 50–53 ms whose chain is mostly the title's own threads outside our spans (25–39 ms), 9.6 cores busy |

## What this fork adds for Linux

All of it is in `kc/trustno1` (up to run 136, `kc/foxhound`), each with its own commit and measurements.

- **Proton launcher and run harness.**
  - `scripts/victory-proton.sh`: runs `victory.exe` through umu-launcher and converts Linux paths to Wine ones.
  - `scripts/kc-run.sh`: a run with a memory cap (`--mem-max`, a systemd scope, no swap), a freeze watchdog, a vkd3d-proton build of your choice (`--vkd3d`) and a run folder with the log and readings.
  - `profiles/*.env`: the switches for a run. A switch already in the environment wins over the profile's line.
- **Helper shaders under Wine.** victory compiles its own helper shaders at run time, and Wine's built-in HLSL compiler gets them wrong in two ways:
  - It refuses many of them.
  - It accepts `[RootSignature(...)]` and leaves it out of the code, which vkd3d-proton then rejects with `E_FAIL`.
  - Both now go to DXC (`crates/victory-gpu/src/hlsl.rs`). This brought back the depth planes, the indirect clamp, the card compare, the ambient light's stand-in, the scatter, the upload check, the tiles' look and keeping the card awake.
- **Shared memory past D3D12's 32 KiB.** `VICTORY_HOST_LDS_KB` gives the translator what Vulkan allows: 48 KiB on NVIDIA. Translated code is not validated, and vkd3d-proton passes it on.
- **Title memory read in place.** The GPU reads it where it is, instead of through copies:
  - `VICTORY_INPLACE`: private memory, opened as a heap from its address.
  - `VICTORY_INPLACE_VIEWS`: the page pool, through views of our own.

  This matters because NVIDIA's Linux driver pins every page of a buffer it is given, and Windows does not. In-place reading is what brought a run under 14 GB.
- **The title's progress watchdog disarmed** (`VICTORY_NO_WATCHDOG`, checked against the build's hash). Under Wine the title is slow enough for it to fire.
- **The empty pipeline library.** A null-pointer fix in the pipeline library, so pipelines are made early on a second start.
- **The BCPack tables supplied by the user.** They are no longer in the repository (`VICTORY_BCPACK_TABLES`, or beside `victory.exe`).
- **NVIDIA's shader cache under umu.** The launcher gives the driver a cache folder of its own (`~/.cache/victory/nvidia`) and a size it takes (under 4 GiB), so compiled pipelines are kept between runs.
- **The title borderless at the screen's size** (`VICTORY_FULLSCREEN=1` in the profile), so the picture is shown pixel for pixel.
- **A numbers panel** (`VICTORY_PANEL=1`, F3): drawn on the CPU in the system's own fonts through GDI (no font ships with it), copied onto the picture. Under Wine its RAM is the process's own proportional anonymous and shared memory from Linux (`/proc/<pid>/smaps_rollup`; `Z:\proc\self` is the wineserver's).
- **Pipelines compiled once.** NVIDIA's cache only answers for a pipeline whose static samplers sit where they sat before; a kept order of them made at start (the currently unavailable project's `pipeline/sampler_order.rs` on `kc/foxhound`, the currently unavailable project's `pipeline/samplers.rs` on `kc/trustno1`) gives them those places. On vkd3d-proton's newer descriptor-heap path the samplers are built into each pipeline and the order no longer holds, so the profile puts vkd3d-proton on its older path (`VKD3D_CONFIG=no_descriptor_heap`): nothing is left to make 40 s into a second start (runs 155–158). Warm-ups go in one process: NVIDIA's cache has one main file, and a second process writing at once puts its work in side files.
- **Soft writes** (`VICTORY_SOFT_VIEWS=1`, the profile's): the currently unavailable project keeps the title's views in the runtime's books; what shaders wrote now goes into such a view's pages through its section instead of making the view real. With the title's mapping calls kept there too, the wineserver went from 88 % of a core to 3 % (runs 85–87). Sent upstream with the in-place work (#2776 and #51).
- **The write watch not asked about views** of the title's pages, nor again about a range it refused, and windows made with no lock on their table: each a wait under Wine's address-space lock taken out.
- **The frame recorder and `victory replay` under vkd3d-proton** ([docs/replay.md](docs/replay.md)): one frame's work timed on the card, translator changes tried on it in seconds.
- **A hang watcher.** When frames stop for 20 s, every thread's place goes to the crash log, read without the loader's lock (`dump_stacks_raw`).
- **vkd3d-proton's budget lock unlocked twice**: a one-line fix for a local build (see [What you need](#what-you-need)), reported as [vkd3d-proton#3542](https://github.com/HansKristian-Work/vkd3d-proton/issues/3542).
- **No downloads.** The currently unavailable project's launcher fetched DLSS, FSR, the Direct3D 12 runtime and a mod; here those commands say where to put the files and stop.

## Where it stands, in detail

**Shaders and pipelines (run 44; what is dropped now: run 122).**
- The title knows about 19,100 shaders in 89,000 pipelines.
- Of those it used in a 7-minute run, 2,533 shaders translated and 1 did not. 2,185 host pipelines were made, and none failed.
- What a frame still leaves out:
  - **Ray tracing** (about 450–570 dispatches a frame). This tree leaves it out unless its structure builder is on (`VICTORY_BVH_BUILDER=1`, called slow and broken on this base by the currently unavailable project), and draws an ambient stand-in for the light.
  - **Pipelines still compiling** (about 300 draws a frame, 3–5 minutes in). See [next](#whats-next).
  - **One compute program**, `6b82bc7d22016cb5`: the triangle clip's meshlet collect, groups of 1,024. It has no 32-lane form yet ("no wave32 lowering"), so its dispatches are dropped, and with what reads its output that is **~340 of 5,000 draws and dispatches a frame** in play (run 122). The currently unavailable project's newer translator lowers more such programs (a wave-wide form, `VICTORY_WAVE_FOLDED`): the first thing to try.
  - **The title's upscaler's precompiled pipelines**, through device method `0x218`, `DeserializeComputePipelineStateX`. No tree implements it, so the title goes without them.

**Where a frame goes now (runs 127–130).** Two different stretches:
- **About 55 s to 150 s in: 1–3 fps, the wineserver.** It is 57–81 % busy (6 % in play) while the title process uses 3.5 cores (7 in play): each 10 s some 3,000–5,000 maps and 1,000–9,000 unmaps of title memory and 5,000–14,000 maps and 5,000–11,000 unmaps of windows over the page pool, each walking the process's 40,000–45,000 views, with Wine's lock on the address space held meanwhile, so every page protection and fault of ours waits too. Our copies run at ~100 MB/s there and ~1 GB/s after.
- **From about 150 s: 15.5 fps with DLSS, the CPU.** A 53 ms frame's chain (run 130's timeline): the title's own work 25–30 ms (one thread, likely its render thread, 19 ms), threads woken but not yet running 3–8 ms, our fault handling 1–3 ms, `VirtualProtect` and `VirtualQuery` 1–3 ms, a copy's refresh up to 7 ms. The card's part is 3–10 ms with DLSS performance (20–29 ms at native 1440p).

**Where a frame went in run 44** (before the shader cache): the card 28–39 % busy, the frame the CPU's. `perf` over 20 seconds of play:

| Share of samples | Where |
|---|---|
| 29 % | NVIDIA's shader compiler (`libnvidia-gpucomp`) on victory's pipeline workers |
| 17 % | The same compiler on the title's own threads |
| 10 % | The kernel on the title's threads, mostly system calls (Wine's sync objects) |
| 9 % | The title's and victory's code |

The prefix's shader cache is empty: compiled pipelines are not reused from one run to the next.

**The wineserver holds frames back (runs 70–78).** Under Wine every view mapped or unmapped is a request to the wineserver, one thread for the whole prefix, and for each it walks the process's whole list of views (`is_valid_view_addr` 54 % and `req_unmap_view` 41 % of its samples). The process holds ~90,000 views, so at ~2,000 requests a second the server is 88–90 % busy. Wine keeps its address-space lock while a thread waits for it, so every `VirtualQuery`, `VirtualProtect` and `GetWriteWatch` in the process queues behind it: the process had 1.2 of 16 cores busy, the card 10–20 %.
- **Who asks:** the windows over the page pool made three quarters of the requests, because a window is remade whole when the title remaps any page under it; the runtime's views of title memory are most of the list (~77,000).
- **With views for every cell:** 2.65 fps over 60–240 s, 12.7 GB (run 72).
- **As copies:** 10.04 fps, the wineserver at 29 %, but 15.4 GB (run 73).
- **Copies for cells let go 4 times** (`VICTORY_INPLACE_VIEWS_CHURN=4`, the profile's now): 4.94 fps at 11.9 GB (run 74). With the title's mapping calls kept in the books as well (`VICTORY_SOFT_VIEWS=1`): 8.61 fps, 16.0 GB (run 75).
- The card's memory is full in play (9.3–10.3 GB of its 10.3 GB budget), so the copies cannot move there.

**Known problems.**
- **NVIDIA's 620 drivers can freeze the desktop or crash the kernel.** After `NVRM: intermapRegisterDmaMapping: Failed to insert new mapping node` (`journalctl -k`), the driver can loop holding its lock when a process exits (run 26), or fault and dereference a NULL pointer in `btreeUnlink` mid-run, which needs a reboot (run 124: 30 such lines in 5 s, then Xid 31) ([open-gpu-kernel-modules#1540](https://github.com/NVIDIA/open-gpu-kernel-modules/issues/1540), fix in [#1542](https://github.com/NVIDIA/open-gpu-kernel-modules/pull/1542)). Every run here logs 1–3 such lines; a burst is what kills it. Other Proton games hit it too. Low memory and many buffers made and freed make it likelier. **Save your work before a run.**
- **Until dc4cd5d8a no hole of title memory was known under Wine**: Wine's ntdll does not answer the query that tells a placeholder, so the uncommitted blocks of title memory were asked about at every asking, 12,500–13,400 questions a frame, and threads spent 50–95 ms a frame (all of them together) waiting for the guards' lock (run 130). Now the runtime tells the watch of each placeholder it makes, and where the host does not answer, the watch goes by that and by what `VirtualQuery` shows (reserved private memory without access); the log says so once ("those the runtime made are known from its own notes"). The 4 watch tests that failed only under Wine pass on stock Proton (63 of 63 watch and in-place tests). A title run with it is next. The currently unavailable project's tree has had the same idea since ee85549b4 (Dominik Fuchs, 11-28: 18.6 → 20.5 fps in the prologue on Proton, RTX 4090), which this tree, from the currently unavailable project's, did not carry; ours also asks the host what is at the block now (a view in a placeholder's place, or memory freed, is no hole kept). The ntdll fix (closed [ValveSoftware/wine#385](https://github.com/ValveSoftware/wine/pull/385)) makes Wine answer the query itself.
- **The built-in sampling profiler crashes the title under Wine** (`VICTORY_PROFILE`): it suspends the title's threads to read their stacks (runs 101 and 128). `perf stat` reaches the wineserver; `perf record` of the sandboxed processes is refused at `perf_event_paranoid` 2.
- **An NVRM Xid 109 (CTX SWITCH TIMEOUT)**, once in nine runs with `VKD3D_CONFIG=no_descriptor_heap` (run 159, with frame generation, 210 s in; the watchdog stopped it, the desktop stayed up). Another user's report of the same Xid on the same driver came with that switch as well; none in some 150 runs on the descriptor-heap path. Keeping that path and making a pipeline for each static sampler first did not keep the cache (runs 162–163). The currently unavailable project's Linux notes stopped Xid 13 and 109 on an RTX 4090 with `VKD3D_DISABLE_EXTENSIONS=VK_NV_raw_access_chains` (the currently unavailable project#542: a 32-bit buffer offset wraps); not tried here yet. On an RTX 4060 Ti 16 GB with the same driver ([#2](https://github.com/kc01-8/LINUX-NVIDIA-VI/issues/2), 13 runs of `kc/trustno1` with that extension off): three Xid 109 on the stock wineserver, none in a 27.5-minute run on Wine's tree of views (one run, so a hint, not proof); Xid 31 at one address in both runs on the descriptor-heap path; Xid 13 at one address both times `VICTORY_TEXTURE_ROOM_PERCENT` was moved off 85.
- **The F1 menu shows `victory play`'s settings**, which `kc-run.sh` does not read: under `kc-run.sh` set switches in the profile or the environment.
- **A rare crash in the title's own code about 47 s in** (runs 132 and 160, twice in some 30 runs, in the same function), with nothing in our log beside it.
- **An Xid 31 when a run is stopped** (`FAULT_PDE`, the same address from run to run): the card still runs the process's work as it is torn down. Not a fault of the run before it.
- **An occasional stop** (4 in about 35 runs, 76–145 s in): the whole process still, a title thread in `VirtualProtect` in our guards and others in `VirtualAlloc` for 20 s and more (run 126). The hang watcher now writes every thread's Unix side too (system call, futex and its owner), to name the thread holding Wine's lock.
- **On `kc/nvidia`, the title stopped after 10–17 minutes** with an object pool full, while its opening scene was still streaming.

## What's next

**Where it stands (2026-11-30):**

- **Memory is low.** The process stays at 12.5-16.5 GB at most in full runs
  (runs 130 and 158-161) on a 32 GB PC, under an 18 GB cap.
- **So is the card's memory.** The card holds a median of 10.5 GB at its peak
  over the last 30 runs on a 12 GB RTX 3080 Ti, other programs' share
  included.
- **The frame rate is good for this stage.** It's 19.5 fps rendered in play
  with DLSS performance (run 158), and 35.8-37.4 shown with FSR 3 frame
  generation (runs 159 and 161). Next to what other builds' users post on
  GitHub, these memory and frame numbers compare well, though they were not
  measured side by side on one PC.
- **Ray tracing off works well.** Every shader translates; only the ~970
  ray-tracing draws and dispatches a frame are left out, and the picture
  matches the Xbox reference except the indoor light (an ambient estimate
  stands in for the ray-traced light).
- **Ray tracing on is ready to test.** `VICTORY_BVH_BUILDER=1` turns on the
  title's structure builder and its ray-traced light (play.ps1's
  `-RayTracing`). It has not been run on Linux yet.

**Measured 2026-12-02 (1440p, DLSS performance):** the card, not the CPU, sets
the frame rate in play on `kc/trustno1` now. vkd3d-proton's queue timeline has
work queued on the card 93-97 % of the time and kernels run 85-89 % of it, but
its memory bus is only 7-8 % busy: a frame is about 9,000 small compute
dispatches, each waiting for the one before, which leave most of the card idle.
A console's GPU takes such small dispatches cheaply; here each pays a fixed
cost. Shader arithmetic is not it: the RDNA float forms gave nothing. Next:
count the barriers a frame (`VICTORY_BARRIER_STATS`) and join or drop the
waits between small dispatches; `VICTORY_INDIRECT_BATCH=3` is a first step
(+10 % in one run). Card profiling without NVIDIA's counters: see
[issue #1](https://github.com/kc01-8/LINUX-NVIDIA-VI/issues/1).

**The major issues (2026-11-30, runs 158-185):**

- **The CPU sets the frame rate, not the card.** The card is busy 3-11 ms of
  a 50-60 ms frame. 60 shown with frame generation needs about 30 rendered;
  play renders about 19.5 (run 158), 35.8-37.4 shown with FSR 3 frame
  generation (runs 159 and 161).
- **Found: the "title's own" 25-39 ms is a wait for a fence (runs 183-185).**
  The timeline now samples every title thread. 85 % of their samples sit in
  `WaitForSingleObject`, 2 % in the title's code. The thread on the chain
  spins (`monitorx`/`mwaitx`, then `Sleep(0)`) on a D3D12 fence's value in
  memory; a poll of memory has no event, so the timeline counted it as the
  title's. The relay sets that fence at the end of each landing, a median
  1.1 ms (p90 5.6 ms) after the card is done. Per frame the landing's merge
  takes 5-7.5 ms on the relay's path (16-26 ms over all threads), and 13-24
  ms of the threads' time is opening or noting the write watch's guards, not
  copying. **Open:** the chain is card, then landing, then fence, then title:
  cut the guard work in the merge (`land.rs` `piece_at`, `Notes::flush`,
  `watch::landing`/`landed_beside`), or set a fence as soon as the bytes the
  title reads behind it have landed.
- **Fixed: threads waiting for a core came from processor numbering (run
  182).** The title pins its threads by Windows numbers, a core's two
  threads side by side; Linux, and so Wine, numbers every core's second
  thread after all the first ones (on 8 cores, 8 is core 0's second thread).
  Its 0-7 and 8-12 put 19 of its threads on 5 cores while 3 stood idle. The
  title's numbers are now mapped core by core (`kernel.rs`
  `order_fast_first`): "woken, not running" went from 4-8 ms to 1.1 ms a
  frame, and the title's threads waited for a core 0.39 of their running
  time instead of 0.49. **Open:** the fps in play with it, once a run gets
  past the memory guard.
- **Memory stops runs at the first scene load.** When the card's own use
  reaches its budget (about 10 GB), vkd3d-proton falls back to the PC's memory
  ("Memory allocation failed, falling back to system memory" in Proton's log)
  and the driver maps it in 6 MB pieces: 0.1 to 3.9 GB in 20 s (run 172: 332
  pieces, 2 GB, at 70 s). It stopped runs 172 and 173 at about 70 s, with the
  textures' room at 85 % and at 75 %; run 179 kept it to 1.9 GB but still
  reached the 16.8 GB guard. Command lists are not the cause: a test program
  shows they take 2 MB pieces, about 0.3 GB in the title.
- **A new exe slows the next run.** The driver rejects the host pipeline
  library after a run of another exe or vkd3d-proton setup, and that run saves
  a nearly empty one. Compare builds only on the second of two runs in a row.

Ranked by what they should give. Each item names where to start. Every
step is judged by the wineserver's load (`perf stat -p $(pgrep -n wineserver)`),
the log's 10-second "views mapped and unmapped" line and the frame rate over
one stretch of the run (`fpsavg.py --skip 150 --until 255`: every run passes
the same scenes at the same times), within 12–14 GB.

1. **The CPU in play.** 19.5 fps rendered (run 158) is 51 ms a frame; 60
   shown with frame generation needs about 30 rendered, about 33 ms. In
   `kc/trustno1`'s timeline in play (run 165, frames of 50–53 ms) the chain
   is mostly the title's own threads outside our spans (25–39 ms at 200 s),
   then our landings spread over threads (3–9 ms), threads woken but
   waiting for a core (3–8 ms) and `VirtualProtect` (1–5 ms); at 235 s the
   card's submissions are 11 ms of it. 9.6 cores are busy, the busiest title
   thread at 72 % of one, the twelve list workers 2.8 cores off the chain.
   Next: what the title's threads wait on there, then the largest of ours.
2. **Memory.** 14.1–16.5 GB at most (runs 158–161), the goal 12–14: about
   1.5 GB more of the process's own than `kc/foxhound`, and up to 2.9 GB of
   the driver's allocations in the PC's memory once the card is full (the
   memory guard stops about one run in three). Less room for textures and
   eviction from 80 % kept run 165 at 15.9 GB. The spill starts when the card
   fills at the first scene load (runs 172-173, see above). Next: less on the
   card at that load (the render targets' reserve, textures, mirrors), counted
   by vkd3d-proton's fallback warnings and the 6 MB mappings
   (`/proc/<pid>/maps`, `/dev/nvidiactl`).
3. **Frame generation without the Xid.** AMD's FSR 3 frame generation
   (`VICTORY_FSR_FRAMEGEN`, the user's own DLLs) doubles what is shown
   (35.8–37.4 a second, runs 159 and 161). Run 159 hit an Xid 109 with
   `no_descriptor_heap`; a pipeline per static sampler did not let the
   descriptor-heap path keep its cache (runs 162–163). Next:
   `VKD3D_DISABLE_EXTENSIONS=VK_NV_raw_access_chains`, which stopped Xid 109
   in the currently unavailable project's runs.
4. **The light indoors.** The console's ray-traced indirect light makes
   rooms darker and warmer than the ambient estimate here (run 130 beside a
   capture). Ray tracing (`VICTORY_BVH_BUILDER=1`) costs some 40 ms of the
   card and its dynamic structures overlap; a better estimate is the
   cheaper road (`crates/victory-gpu/src/ambient.rs`).
5. **The occasional stop.** When it comes again, `crashes.log` names the
   Unix side of every thread: find who holds Wine's lock and what it waits
   on.
6. **The driver's mapping failures.** Every run logs 0–3 `Failed to insert
   new mapping node`; a burst crashed the driver (run 124). Fewer buffers
   and views made and freed lower the odds.
7. **The Series S start**, still not measured (run 78 passed its switch to
   the title).
8. **Device method `0x218`**, precompiled native modules
   (the currently unavailable project parses their pieces).

---

## Running under Proton

**Testing for PortWatch Lab** (4K output in a gamescope window, DLSS Quality, screenshots, report draft):
[docs/portwatch-lab.md](docs/portwatch-lab.md) and `scripts/portwatch-run.sh`. At that rule (2560x1440 rendered)
the card's cores are the limit (SMs 90-100 % busy, its memory bandwidth 6-17 %, PCIe under 2 GB/s): 7-11 fps on
an RTX 3080 Ti. `VICTORY_SAMPLED_MARKS` is off in the profile now (an atomic in every texture read for nothing:
7-9 → 9-11 fps), and the script sets `VICTORY_SUBMIT_SPLIT=1`, which ended the Xid 109 hangs at 4K in the runs
since. `WARM=1` makes every pipeline first. Details and what is still open: the doc above.

### What you need

- x86-64 Linux, a CPU with AVX2, and an NVIDIA card with the proprietary
  driver. vkd3d-proton must expose Shader Model 6.6 and mesh shaders.
- `umu-run` from [umu-launcher](https://github.com/Open-Wine-Components/umu-launcher#installation).
- **Proton Experimental** (in Steam, install "Proton Experimental"), passed
  with `PROTONPATH`. UMU-Proton 11.0-2e's vkd3d-proton turns two of the
  title's compute shaders into invalid SPIR-V, and NVIDIA's driver crashes
  on it.
- **vkd3d-proton from master**, until a Proton release carries it. The
  shader converter in Proton Experimental 2026-11-12 recurses forever on
  some of the title's largest shaders; dxil-spirv fixed this on
  2026-11-25. Build it (needs meson, ninja, glslang, mingw-w64 and its
  `widl`):

  ```sh
  git clone --recursive https://github.com/HansKristian-Work/vkd3d-proton
  cd vkd3d-proton
  meson setup --cross-file build-win64.txt --buildtype release build.64
  ninja -C build.64
  ```

  Put `build.64/libs/d3d12/d3d12.dll` and `build.64/libs/d3d12core/d3d12core.dll`
  beside `victory.exe`, or pass their folder to `kc-run.sh --vkd3d`.

  Master as of `71cae091` unlocks its memory budget lock twice when an
  allocation falls back to the PC's memory, which a full card makes it do
  60–350 times a run (`RtlReleaseSRWLockExclusive Lock … is not owned
  exclusive!` in Proton's log); another thread can then be inside the
  budget accounting with it. (The occasional stop described below happened
  with the fix too.) Reported upstream as
  [vkd3d-proton#3542](https://github.com/HansKristian-Work/vkd3d-proton/issues/3542).
  Before building, change one line in `libs/vkd3d/memory.c`, in the
  accounting after the loop over memory types of
  `vkd3d_try_allocate_device_memory`:

  ```c
  if (!rebar_budget || !respect_budget)                       /* before */
  if (vr != VK_SUCCESS || !rebar_budget || !respect_budget)   /* after  */
  ```

  The loop has already released the lock unless it ended on a successful
  allocation from a budgeted ReBAR type.
- **DXC**, Microsoft's open-source shader compiler: `dxcompiler.dll` and
  `dxil.dll` from `bin/x64` of a
  [DirectXShaderCompiler release](https://github.com/microsoft/DirectXShaderCompiler/releases),
  in one folder named by `VICTORY_DXC`. Without it many helper passes are
  off and indirect draws are dropped.
- **The BCPack tables, which you must source yourself.** Decoding the
  title's BCPack-packed textures needs the format's constant tables. They
  are not this project's work, its licence does not cover them, and this
  repository does not carry them (not in its history either). Supply them
  from material you are entitled to use as one file, `bcpack-tables.bin`
  (77,982 bytes, SHA-256 `1f1d4760…c36b`, in full in
  [docs/asset-policy.md](https://github.com/kc01-8/LINUX-NVIDIA-VI/blob/kc/foxhound/docs/asset-policy.md)),
  beside `victory.exe` or named by `VICTORY_BCPACK_TABLES`. Without them
  those textures stay empty.
- **Memory.** Plan for 12–14 GB with the `linux-foxhound` profile, more in
  the faster mode, and more while the title's pipelines are first built
  (`VICTORY_PIPELINE_WORKERS=4` builds fewer at a time).
- Your own dump of the title, outside this repository, and a Windows build
  of `victory.exe` (below).

### Build `victory.exe` on Linux

Use rustup; the toolchain is pinned in `rust-toolchain.toml`. Install the
x86-64 Linux UCRT build of
[LLVM-MinGW](https://github.com/mstorsjo/llvm-mingw/releases) and put its
`bin` first on `PATH`.

```sh
rustup target add x86_64-pc-windows-gnullvm
cargo build --locked --release -p victory --target x86_64-pc-windows-gnullvm
```

`scripts/kc-env.sh` sets this up when sourced (`. scripts/kc-env.sh`). Read
it first and adjust it to your machine.

### Check without the game

```sh
bash tests/proton-launcher.sh   # the launcher's argument and path handling; no Wine
bash tests/kc-run-watchdog.sh   # Xid handling with a synthetic journal and scope
bash tests/kc-run-default.sh    # the default profile and optional compiler lookup with fake UMU
bash tests/kc-run.sh            # run folder and vkd3d bundle checks; no Wine
./tests/proton-smoke.sh         # a synthetic title under real Proton; expects exit 42
```

### Run the title

`scripts/kc-run.sh` uses the empty `profiles/default.env` when you omit
`--profile`. Use `--profile linux-foxhound` to apply this fork's tuning.
With a prebuilt `victory.exe`, you can launch even if `kc-env.sh` warns
that LLVM-MinGW is missing. Set `VICTORY_EXE` to the path of that build.

```sh
export VICTORY_DXC=/path/to/dxc
export PROTONPATH="$HOME/.local/share/Steam/steamapps/common/Proton - Experimental"
export WINEPREFIX="$HOME/.local/share/victory/proton-exp"
export VICTORY_PIPELINE_WORKERS=4

# a recorded run: memory cap, freeze watchdog, run folder, this fork's switches
scripts/kc-run.sh --profile linux-foxhound --mem-max 18G --watchdog \
    --vkd3d /path/to/vkd3d-proton/build "/path/to/your/dump/title.exe"

# the same switches by hand
set -a; . profiles/linux-foxhound.env; set +a
./scripts/victory-proton.sh "/path/to/your/dump/title.exe"             # map and bind only
./scripts/victory-proton.sh "/path/to/your/dump/title.exe" --execute   # run it
```

If the kernel journal is unreadable, `kc-run.sh` records that in `xid.log`.
The watchdog uses the run scope and log files to check for CPU inactivity
and missing output.

- **DLSS** (the user's own NVIDIA files, nothing fetched): a folder with
  Streamline's `sl.interposer.dll`, `sl.common.dll`, `sl.dlss.dll` (and
  `sl.reflex.dll`, `sl.pcl.dll`, `sl.dlss_g.dll`) of one version and NGX's
  `nvngx_dlss.dll`, then `VICTORY_DLSS=1 VICTORY_DLSS_MODE=performance
  VICTORY_STREAMLINE_DIR='Z:\path\to\that\folder'`. Check it first with
  `VICTORY_SUBCOMMAND=upscaler-check scripts/victory-proton.sh title.exe
  --device` (DLSS run three times on stand-in textures). Streamline 2.10.3
  with NGX 310.9.16 works under Proton; a 2.14.16 interposer with a 2.10.3
  `sl.dlss.dll` fails at the device hand-over. Streamline 2.10 starts
  NVIDIA's updater whatever it is told; `victory-proton.sh` keeps it from
  starting (`WINEDLLOVERRIDES=nvngx_update.exe=d`).
- **With Wine's tree of views** (the slow minutes' fix, not yet in any
  Proton): build only the server from Valve's Wine `experimental_11.0` with
  upstream Wine's 3217449b carried over (kc01-8/wine's branch
  `experimental_11.0-views-rbtree`, the closed
  [ValveSoftware/wine#384](https://github.com/ValveSoftware/wine/pull/384)),
  and put it in a copy of Proton Experimental.
  Steam's own copy stays as it is. Setting `WINESERVER=` is not enough:
  Wine starts the `wineserver` next to its own files first. In the Wine
  checkout: `autoreconf -fi`, `perl tools/make_specfiles`, `perl
  tools/make_requests`, and an empty `include/wine/vulkan.h` (Proton
  generates it, and the server does not use it). Then in a build folder
  run `../wine/configure --enable-win64 --without-x --without-freetype
  --without-mingw` (Makefile creation may still fail, but `include/config.h`
  is all the server needs), compile `server/*.c` with
  `-D__WINESRC__ -Iinclude -I../wine/include -I../wine/server` (and, for
  `server/unicode.c`, `-DBINDIR='"/usr/bin"' -DDATADIR='"/usr/share"'`, or it
  fails on undeclared `BINDIR`/`DATADIR`; thanks to leonpersi, #2) and link
  them into `wineserver` with `-lm`. Copy the whole `Proton - Experimental` folder,
  replace `files/bin/wineserver` in the copy, and start a run with
  `PROTONPATH=` set to the copy. The server must come from the same Wine
  commit as the Proton, or the client refuses it: protocol 931 for
  11.0-20261123b.
- **With Wine's placeholders** (Wine answering the query itself; not needed by this fork since dc4cd5d8a, not yet in any Proton):
  `ntdll.so` from the same Wine with kc01-8/wine's branch
  `experimental_11.0-region-info-placeholder` (the closed
  [ValveSoftware/wine#385](https://github.com/ValveSoftware/wine/pull/385)),
  in a copy of Proton like the server's. With the generated headers made
  as above and the same configure (add `--without-unwind`), run
  `scripts/kc-build-ntdll.sh <wine checkout> <build folder> <out folder>`.
  It builds the library the way Wine's makefiles do, with the install paths
  Proton's own `ntdll.so` has, and says how to check the result against it.
  Replace `files/lib/wine/x86_64-unix/ntdll.so` in the copy; both fixes can
  share one copy.
- **The numbers panel:** `VICTORY_PANEL=1`, or F3 in play. `VICTORY_PANEL_BLEND=1` blends it with a translucent ground (off by default: two runs with it stopped early).
- **Faster but heavier:** `VICTORY_INPLACE_VIEWS=0` (page-pool windows as
  copies: the best frame rate so far, 16–17 GB).
- **Paths in `victory.toml`** are in Windows form; your files are on drive
  `Z:` (for example `Z:\home\you\dumps\title`).
- **Don't run `winetricks d3dcompiler_47`**: it is too old for these
  shaders.
- **No pad input with Steam running?** Steam Input's four virtual pads take
  every XInput slot. In the prefix set `DisableHidraw`=1 and
  `DisableInput`=1 under `HKLM\System\CurrentControlSet\Services\winebus`,
  and `SDL_GAMECONTROLLER_IGNORE_DEVICES=0x28de/0x11ff`.
- Treat a run as a test, not a way to play, for now.

---

## For agents and contributors

How this fork works, so that you can pick it up where it is.

**Rules that are not negotiable.**
- **Nothing from the title, ever.** That means no dumps, shaders, shader dumps, logs of real runs or screenshots in git. The pre-commit hook is an allowlist ([asset policy](https://github.com/kc01-8/LINUX-NVIDIA-VI/blob/kc/foxhound/docs/asset-policy.md)), and `cargo xtask policy` checks the whole tree. The title's name stays out of code, comments and commit messages.
- **GPL-3.0-or-later.** Code taken from another fork keeps its author in the commit and says where it came from.
- **No network path.** The title stays offline, and nothing is downloaded at run time.

**Working on it.**
- **Build and tests.** `. scripts/kc-env.sh` sets up the cross-build. Unit tests run under Proton's own Wine binary in the run prefix, while no run is live:

  ```sh
  exe=$(cargo test --no-run -p victory-gpu --features diagnostics --target x86_64-pc-windows-gnullvm 2>&1 | grep -oE '\(.*victory_gpu-[0-9a-f]+\.exe\)' | tr -d '()')
  WINEPREFIX=~/.local/share/victory/proton-exp ".../Proton - Experimental/files/bin/wine" "$exe" <filter>
  ```

  `victory-shader` tests run natively: `cargo test -p victory-shader --lib`.
- **Don't run `cargo fmt` on `victory-gpu`.** The crate is not rustfmt-clean, and fmt rewrites dozens of files.
- **Measure, then claim.** Every change here came with a run, recorded in the status doc with what changed and what it did. A run folder (`~/.local/share/victory/runs/<UTC>-<commit>-<profile>-<suffix>/`) holds:
  - `victory.log`;
  - `mem-cg.csv`: the run's memory each second. Anonymous + shmem + kernel is what cannot be reclaimed, and the kernel part is the driver's pins;
  - `gpu.csv`: `nvidia-smi` each second;
  - `meta.txt`: the commit, the profile and any overrides.
- **Read the logs.** victory prints a line every 10 seconds on frame rate, draws, dropped work, copies, memory and title memory in place.
- **Profile with `perf`**, not with `VICTORY_PROFILE`. For example, `perf record -F 499 -p <pid of victory.exe> -- sleep 20`, then `perf report --sort comm,dso`. victory's own frames show as `[JIT]` and can be named with `llvm-symbolizer` against the diagnostics build.
- **Mind the driver.** On NVIDIA's 620 drivers, keep runs under a memory cap. Watch `journalctl -k` for the mapping error above, and restart before more runs if it shows.

**Credit.** If you build on this work, keep the GPL notices and credit
**LINUX-NVIDIA-VI by [kc01-8](https://github.com/kc01-8)** with the
projects below.

## Credits

- **A currently unavailable project and its forks**, and their
  contributors: the loader, runtime services, Direct3D 12 back end and
  shader recompiler that all of this is built on. Their own credits are in
  [docs/README-trustno1.md](https://github.com/kc01-8/LINUX-NVIDIA-VI/blob/kc/foxhound/docs/README-trustno1.md);
  the authors of every commit taken are kept in the history. Among them:
  JokerAttack, edsuuu, MrEjecutor, Dilim0n, Jineggegg, tv7, Ingenioeren,
  Belobug, openragee, hatefulpineapple (the texture pool's tightest-fit
  and card-holes-first placement), xss3009 (the water's light on 32-lane
  cards), dcastell1 (the retired objects' queue in 16 shards, 89f5f511d;
  this fork's 53955db09 is the same design, written again here before it
  was found there), aventureroestelar-source (the wave64 fold), and Codex,
  SkippySteve, MiguVT, pablogonz12 and NiHuShu (the Proton launcher, the
  smoke test, the Linux notes, the DXC fallback for the helper shaders,
  and the name of device method `0x218`).
- **[vkd3d-proton](https://github.com/HansKristian-Work/vkd3d-proton)**,
  **[Proton](https://github.com/ValveSoftware/Proton)** and
  **[umu-launcher](https://github.com/Open-Wine-Components/umu-launcher)**,
  which make Direct3D 12 on Linux possible at all.
- **This fork, LINUX-NVIDIA-VI:** [kc01-8](https://github.com/kc01-8),
  with [Claude Code](https://claude.com/claude-code) (Claude Opus 5.5,
  Anthropic).

## License

**Reminder:** this is protected, independent, original work under GPL-3.0-or-later. It has no affiliation with
Microsoft or Xbox, Sony or PlayStation, or any game developer or publisher, and contains none of their content
in any capacity (see the notice at the top).

GPL-3.0-or-later, as the currently unavailable project and its forks. See
[LICENSE](LICENSE).
