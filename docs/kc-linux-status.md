# Linux status of `kc/foxhound` and, from run 137, `kc/trustno1`

trustno1-coder/VIctory-NVIDIA (foxhound base) under Proton on one PC:
RTX 3080 Ti (12 GB, driver 620.73.04), 32 GB RAM, Proton Experimental
2026-11-12 with vkd3d-proton built from master (`71cae091`; from run 105 with
the budget lock fix the README describes, `b70885a5`), `scripts/kc-run.sh
--profile linux-foxhound --mem-max 18G --watchdog`, diagnostics build, Enter
pressed once 18 s in. The runs before these, on hyphennn's tree, are in
`docs/kc-linux-status.md` of `kc/nvidia` (runs 3–32).

| Run | What changed | What happened |
|---|---|---|
| 33 | this tree as it came, with the DXC fallback for the indirect clamp, the empty pipeline library and the watchdog hook | 1.6–1.9 frames a second at about 3,100 draws, against 1 at about 870 on `kc/nvidia`; 870–886 pipelines still being made (a cold start); killed at the 18 GB cap after 2m20s, 5.8 GB of it the driver's |
| 34 | windows of title memory in place, those over the page pool through views of our own (`VICTORY_INPLACE=1 VICTORY_INPLACE_VIEWS=1`) | the driver's memory 0.2 GB, at most 12.9 GB that could not be reclaimed; 1.4–2.2 frames a second; stopped by hand at 6.5 minutes |
| 35 | the sampling profiler (`VICTORY_PROFILE`) | the title stopped itself at 2m29s, the profile not written; it lost, to Wine's compiler, the stand-in for the indirect light, the card compare, the depth planes' pass and keeping the card awake (below) |
| 36 | every helper shader compiled at run time falls back to DXC; refused write-watch askings not asked again | 3–5.6 frames a second at 1,600–2,400 draws (179 ms a frame at best); no CPU snapshots for shader writes (187 ms a frame before); the title stopped itself at 1m30s, again with the profiler on |
| 37 | no profiler | ran 9 minutes until stopped: the stops of runs 35–36 were the profiler's. 1.3–7 frames a second at 600–3,800 draws; the guards' lock: the title's threads waited 57 ms a frame for it in 154 write faults, ours 196 ms |
| 38 | write faults open guarded blocks without the guards' lock (`VICTORY_FAULT_UNLOCKED=1`) | faults no longer wait (257 a frame opened without it); 1.3–15.5 frames a second; the wineserver at 81 % of a core, the whole process at 1.7–1.8 cores |
| 39 | a trace of the wineserver's requests (`WINEDEBUG=+server`) | some 2,000 views mapped and as many unmapped a second, by the page-pool windows in views of our own |
| 40 | (stopped while loading: the profile then overrode the environment; `kc-run.sh` now lets the environment win) | — |
| 41 | page-pool windows as copies (`VICTORY_INPLACE_VIEWS=0`) | the wineserver at 30 %; **8.4–14 frames a second at 1,400–3,700 draws** at 5 minutes, the best yet; but 16.6 GB that could not be reclaimed, 4.4 GB of it the driver's pins of the copies |
| 42 | Wine's compiler's lost root signatures go to DXC; cells let go twice get copies | the depth planes' pass and keeping the card awake work; 880 cells went to copies, and the run reached the 18 GB cap at 3–5 minutes |
| 43 | (no data: the D3D12 device was not made, `E_OUTOFMEMORY`, right after run 42 was killed at the cap) | — |
| 44 | `VICTORY_HOST_LDS_KB=48`; cells' churn counted; a CPU profile with `perf` | 2.2–5.5 frames a second at 1,800–2,700 draws, at most 14.0 GB that could not be reclaimed; 2,533 of 2,534 shaders translated, 2,185 pipelines made, none failed; the meshlet collect still has no 32-lane form; cells let go at least 1, 2, 4, 8, 16 times by 5 minutes: 646, 522, 380, 226, 37; NVIDIA's shader compiler 46 % of the CPU samples (17 % on the title's threads), with the prefix's shader cache empty |
| 45 | NVIDIA's shader cache in a folder of its own, at a size under 4 GiB (`kc-run.sh`'s 16 GiB, 2^34, had left it unwritten) | the cache filled (153 MB); 13.9 GB at most; one 10-second stretch at 13.7 fps over 3,334 draws |
| 46 | the same, a second time; the new numbers panel (copied) | the cache reused: 237 pipelines still being made at 90 s, against 508 at 2 minutes in run 45, none left a minute sooner; 15.6 GB at most |
| 47 | the panel blended over the picture, with a tape of shaders and pipelines | the title stopped in its own crash handler at 1m32s |
| 48 | the same | stopped again, at 1m48s |
| 49 | the panel copied, opaque (`VICTORY_PANEL_BLEND=0`) | the full 6 minutes, 12.4 GB at most; one panel reading of 19.1 fps with the card 78 % busy: blending is off by default since |
| 50 | the title's window borderless (`VICTORY_FULLSCREEN=1`): without it the window was fitted to the work area (2488x1400) and every frame resampled | the full 6 minutes, 12.7 GB at most; the panel's graphs sharp |
| 51 | the panel's letters drawn three times wider and averaged across (lightly hinted) | the full 6 minutes, 11.8 GB at most; the panel's RAM read from the wineserver's books, not ours (fixed after) |
| 52 | trustno1's 64 newer commits brought over (cherry-picks: their history still has the BCPack tables) | 7 minutes, 15.0 GB at most; NVIDIA's compiler 41 % of the CPU's samples (the translator changed, so every pipeline anew); the title's main threads half the rest in one walk of its handle table |
| 53 | `victory play`'s memory stack and texture passes in the profile; the handle table measured | the title stopped at 3 minutes: an unhandled write to read-only title memory, in the table's own code. The table: 15 % full, every key in its home group |
| 54 | write faults under the guards' lock again (`VICTORY_FAULT_UNLOCKED` was in all five runs that ended so: 39, 42, 47, 48, 53); the panel blended again | the full 8 minutes, 12.3 GB at most; 5.6–11.9 fps at 6 minutes; NVIDIA's compiler still 44 % three minutes in, with the cache "warm" |
| 55 | hyphennn's static samplers in one kept order (the driver's cache had answered for nothing: their places differed at every start) | the first start in that order compiled everything; the title waited on a pipeline compiled on its own thread for its last 5 minutes |
| 56 | the same, a second start | **every pipeline made by 90 seconds**, 17 slow; no stall, 8 minutes, 12.1 GB at most; NVIDIA's compiler gone from the profile; 1.1–13.2 fps. What is left: the title's threads' system calls (a quarter of the samples in the kernel) and its own code |
| 57 | a release build (the builds before were `--profile diag` without the `diagnostics` feature, so this compared two builds without diagnostics) | the same speed: 1.9–5.9 fps at 360–3,700 draws, 12.9 GB at most; the panel's painting was 7.3 ms a frame on the presenting thread (since on a thread of its own) |
| 58 | the same, the panel painted on its own thread | the card faulted 2.5 minutes in (NVIDIA Xid 13, "SM Global Exception: Multiple Warp Errors" on a compute channel; device removed). Not seen in any other run |
| 59 | the same again, with the kernel's call chains | the full 7 minutes, 11.9 GB at most. The title's threads: 57.5 % in user space, 25.6 % in the kernel's entries and returns, 6.7 % `ioctl` (Wine's sync objects), 4.0 % `getrusage` (from Wine's `NtDelayExecution`: the title sleeps a great deal), 2.0 % `futex`, 1.2 % `mprotect`; the machine 33 % busy, so frames wait on a chain, not on the processors |
| 60 | the timeline asked for (`VICTORY_TIMELINE`), on a build without the `diagnostics` feature | nothing recorded: `--profile diag` does not turn the feature on |
| 61 | the same with `--features diagnostics` | the title stopped 3 minutes in, as the timeline asked Wine's dbghelp for symbols (a read of -1 inside it): under Wine the timeline names no functions since |
| 62 | the timeline at 3 and 4 minutes | **where frames wait**: of six frames, two on landing jobs (84 and 94 ms), one on a `victory-under` thread outside our spans (1.2 s), one on Wine's address-space calls (277 ms). Over the 2 seconds recorded, the title's threads spent 1.0 s in `VirtualQuery` and 0.6 s in `VirtualProtect`, all of it **inside our guards' write-fault handler**, waiting on Wine's one lock for its address space; the submitting thread 0.3 s in `GetWriteWatch` |
| 63 | a release build, the kernel's call chains | `NtQueryVirtualMemory` 1 sample in 23,394: the queries wait, they do not work. Proton's `ntdll.so` keeps write watches with userfaultfd and `PAGEMAP_SCAN` (no faults, no protection changes) on this kernel |
| 64 | `VICTORY_GUARD_HOT=1000` (hot blocks stay open) | re-guards and faults about 60 % fewer, the frame rate the same (4.49 fps over 120–330 s) |
| 65 | windows of title memory made with no lock on their table (`LOOSE`) | 4.37 fps over 120–330 s; landing jobs left the frames' chains (timeline of 66) |
| 66–68 | diagnostics builds with the timeline; who makes each long kernel call | the frames' chains: `VirtualQuery` 22 %, `GetWriteWatch` 19 %, the frame meter 9–23 % (the panel's system queries on the presenting thread). Fixed after: the panel asks on its painter's thread, views are not asked of the write watch, the memory-map walk is off under a timeline, a window asks one query per region of holes |
| 69 | a release build with those fixes | 4.37 fps over 120–330 s, as 64 and 65: the waits moved, the frame rate did not. Every run passes the same scenes at the same times, and from 330 s on is always slow (about 1 fps), so runs are compared over one window from here on |
| 70 | `perf stat` and `perf record` of the process | **1.2 of 16 cores busy**; 22,600 context switches a second; the title's main thread spins in a yield loop; the submitting thread has 4 % of the samples, so its "preparing" is waiting. The wineserver: 90 % of a core |
| 71 | `perf record` of the wineserver | **`is_valid_view_addr` 54 %, `req_unmap_view` 41 %**: each map and unmap walks the process's whole list of views |
| 72 | the runtime's and the windows' maps and unmaps counted (every 10 s) | the process holds ~77,000 of the runtime's views and ~11,000 of the windows'; the windows make three quarters of the requests (7,000 maps and 7,500 unmaps in 10 s), as a window is remade whole when the title remaps any page under it. **2.65 fps** over 60–240 s, 12.7 GB at most |
| 73 | no windows (`VICTORY_INPLACE_VIEWS=0`: copies) | **10.04 fps** over 60–240 s, the wineserver at 29 %; 15.4 GB at most, over the 12–14 GB aim |
| 74 | a page-pool cell let go 4 times gets copies (`VICTORY_INPLACE_VIEWS_CHURN=4`, now the profile's) | **4.94 fps**, the wineserver at 68 %, **11.9 GB** at most |
| 75 | 74 with the title's mapping calls kept in the books alone too (`VICTORY_SOFT_VIEWS=1`) | **8.61 fps**, the wineserver at 34 %; 16.0 GB at most (such views are read through copies) |
| 76 | the title's own FidelityFX upscaling at the performance scale (`VICTORY_FSR_PATH=1`, `VICTORY_DLSS_MODE=performance`) | the title stopped at the start: a division by zero in its code (0xc0000094), as `play.rs` notes for small scenes |
| 77 | 1080p upscaled by the title to 1440p (`VICTORY_RENDER_1080P=1`) | 4.88 fps against 74's 4.94, 14.1 GB: the resolution changes nothing, as the card is not what holds frames back |
| 78 | meant as the Series S start, but `--console series-s` went to the title's arguments (after kc-run's `--`) | not a Series S run; kc-run's usage line corrected |
| 79 | trustno1's mouse and keyboard commits and foxhound 0.2.0-pre.5 brought over (the rest of both was here already) | 4.12 fps, 15.9 GB at most: pre.5 makes the textures the card has no room for in the PC's memory (28,000 textures, 3.3 GB by 4 minutes) |
| 80 | those textures off (`VICTORY_TEXTURES_IN_PC=0`) | 4.19 fps, 15.2 GB: 3.4 GB of the driver's allocations in the PC's memory, counted as the kernel's, from the moment the card had no room (65 s in). Some runs before the merge had it too |
| 81 | run 74's own build again | 5.08 fps, 11.9 GB, no such allocations: run 74 was not luck |
| 82 | the merged tree with pre.5's joined card-step reads, its full bake order, its first-start hold and the textures off | **5.49 fps, 12.1 GB** |
| 83 | only the joined reads and the textures off | 4.44 fps, 12.0 GB: the joined reads went with the driver's allocations (both runs with them, none of five without) |
| 84 | 83 with bake mode 1 (`VICTORY_THIN_BAKE=1`) | 5.35 fps, 11.9 GB: mode 2, pre.5's default, waits on the title's thread for every list before a bake and took a frame a second (4.12–4.44 in three runs). The profile has the joined reads off, mode 1 and the textures off |
| 85 | the title's mapping calls kept in the runtime's books too (`VICTORY_SOFT_VIEWS=1`) | **8.36 fps at 12.3 GB**, the wineserver from 69 % to 31 %: run 75's 16 GB with the same switch were the driver's allocations, not these views. Now the profile's |
| 86 | the same, 8 minutes | **8.50 fps** over 60–240 s and **6.70** over 240–480 s (the stretch from 330 s had been about 1 fps); **15–18 fps** from 210 to 300 s; the wineserver at 28 %. 14.5 GB at most: the driver's allocations in the PC's memory grew from 0.2 to 2.1 GB as the card filled, the anonymous memory from 4.4 to 5.5 GB |
| 87 | what shaders wrote put back into the pages of views kept in the books, not through views made real for it (`SoftViews::write`) | **10.10 fps** over 60–240 s, **14.6–15.6 fps from 120 s on**, about 4,800 draws a frame (3,200 before); the wineserver at **3 %**, maps and unmaps in play down to tens in 10 s. 14.7 GB at most, 2.7 GB of it the driver's allocations as the card filled |
| 88 | the same, `perf` of the process at 190 s | 9.64 fps, 13.9 in the median line, 13.6 GB. **8.4 of 16 cores busy** (1.2 in run 70), 87,000 context switches and 55,000 page faults a second; no thread at a whole core: the title's busiest thread 64 %, the submitting thread 41 %, twelve list threads 17 % each. The samples spread: victory.exe 25 %, the title's code 26 %, the kernel 26 %, Wine 9 %, NVIDIA's driver 6 % |
| 89 | the timeline at 3 and 4 minutes (diagnostics build) | **the card is the frames' chain now**: running submissions 45 %, the title's threads outside our spans 22 %, our list threads 10 %; Wine's address-space calls about 1 % each. By our own count the card is 91–95 % busy in play |
| 90 | 1080p upscaled by the title to 1440p (`VICTORY_RENDER_1080P=1`) | **11.22 fps** over 60–240 s and **15.60** over 120–240 s (13.9–14.4 at 1440p), 12.1 GB: 44 % fewer pixels for 10 % more frames, so most of the card's time is not the picture's size |
| 91 | keeping the card awake off (`VICTORY_CARD_AWAKE=0`) | **the whole process stood still 76 s in** (no present, no mapping call of the title's, until the time ran out): a deadlock between the runtime's lock on its views and the guards' lock. A view kept in the books made real told the guards with the runtime's lock held and waited for theirs; a thread that holds the guards and touches such a view faults into that path itself. With every mapping call of the title in the books, views are made real thousands of times in 10 s while the world loads. Fixed after (2c0b7f09): it never waits, the next to take the guards opens the view |
| 92 | the same, again | 10.04 fps, 12.0 GB, no stop: keeping the card awake is neither the cause nor a cost (9.64–10.10 with it) |
| 93 | pre.5's joined card-step reads again, the card being the chain now | 13.03 fps over 120–240 s against 13.9–14.4 without, 12.7 GB: off still |
| 94–96 | the deadlock fix, three runs | 9.37 and 9.90 fps (13.35 and 13.87 over 120–240 s), but **run 95 stood still 80 s in again**: not that deadlock, or not it alone. Run 94 had 3.9 GB of the driver's allocations in the PC's memory with the joined reads off: vkd3d-proton falls back to the PC's memory when the full card refuses an allocation, 62–103 times in every run (Proton's log), and in some runs for 3–4 GB |
| 97–101 | every thread's stack at 100, 150 and 200 s (`VICTORY_STACKS`, diagnostics builds) | no stop in four runs (6.0–9.5 fps); in run 101 the second dump crashed in the system's unwinder. Since: the stacks go to the crash log, and only once frames have stopped for 20 s (every build, `VICTORY_HANG_STACKS=0` off) |
| 102–104 | the texture line at 78 % of the card's budget (85 % when unset) | one of three runs still had 2.6 GB of the driver's allocations in the PC's memory; 12.66–13.83 fps over 120–240 s. Unset again |
| — | Proton's log of every run since run 69 | **vkd3d-proton unlocks its memory budget lock twice**: `RtlReleaseSRWLockExclusive Lock … is not owned exclusive!` 60–1,400 times a run, about two for each allocation that falls back to the PC's memory. In `vkd3d_try_allocate_device_memory` the loop over memory types releases `budget_lock` when a budgeted ReBAR type fails or is over budget, and the accounting after it unlocked again when that type was the last one tried. Wine clears the owner anyway, so another thread can be inside with it and waiters can miss their wakeup: the stops of runs 91 and 95 came right as the full card made allocations fall back. Fixed in a local build of vkd3d-proton (71cae091 plus one commit, b70885a5) |
| 105–112 | that build of vkd3d-proton (`--vkd3d …/b70885a5`) | no lock unlocked twice in any run (77–96 allocations fell back to the PC's memory); **run 106 stood still 145 s in all the same**, and the hang watcher's unwound dump never came (unwinding asks the loader, whose lock a stuck thread may hold). Since: a raw dump that asks the loader for nothing (`dump_stacks_raw`). No stop in runs 107–112; 11.75–13.89 fps over 120–240 s |
| 113–116 | 71cae091 without the fix: the old build, then rebuilt with this toolchain | 13.80 and 14.20 fps over 120–240 s with the old build; 13.74 and 11.73 (with 4 GB of the driver's allocations) rebuilt: the fix is not what the frames went by, the runs differ by about a frame a second whatever the build |
| 117–121 | a frame recorded at 3 minutes (`VICTORY_RECORD`, diagnostics build) | the title stopped at its first submission with the recorder on: vkd3d-proton takes a submitted list only with one of its own method tables, and the recorder gives every list its own copy. Fixed (lists have their own tables back while they are sent); run 121 recorded 39 submissions, 299 lists, 33,665 resources, 1,082 pipelines (6.8 GB) |
| replay | `victory replay` of it under Proton's wine | **the frame costs 56–61 ms on the card** (about 17 fps; the console's is 33 ms): dispatches 16 ms, indirect dispatches 8 ms, mesh draws 6 ms, draws 4 ms, our own passes (argument clamps, card compares) under 2 ms; no pipeline above 1.3 ms of 1,082. Barriers merged: no change (57.4 → 57.0 ms); none of the unordered-access ones: slower. What the card spends is the title's shaders as translated: the next work is the translation's speed, and fewer pixels (DLSS, FSR) |
| 122–123 | foxhound v0.8 and v0.8.1 brought over (`kc/foxhound-v081`, 08b28212), release build, `b70885a5` | 12.76 fps over 120–240 s (run 123) against 12.10–12.45 before (runs of 13:10–13:15 UTC, cbfab2f8): no change beyond the runs' own spread; 13.5 GB at most. **Run 122 reached 16.8 GB that could not be reclaimed at about 180 s and the memory guard stopped it**, the 1-in-4 run with the driver's allocations in the PC's memory |
| 124 | the same, with `perf` of the process and the wineserver 72 s in, in the slow stretch | **the NVIDIA driver crashed at about 156 s**: 30 `Failed to insert new mapping node` in 5 s, Xid 31 (an MMU fault), then a NULL pointer in the driver's `btreeUnlink`; the kernel needed a reboot. The same bug as run 26's frozen desktop (open-gpu-kernel-modules#1540); every run since 11-27 logs 1–3 of those lines, a burst is what kills it. No profile came of it |
| 125 | trustno1's wave64 fold (`kc/fold`, 1b9b7c5f; the folder is labelled 7808661c, its exe sha f8364b5258fecfe8), release, the shader cache warmed again | **every shader translates**: `CS_CollectTriangles_Meshlets` (6b82bc7d22016cb5) folded and its host pipeline made. In play the frame is as before (64–67 ms, 33 preparing, 20–29 on the card: run 122's 66–69). The ~340 draws a frame still dropped are the ray-tracing structure builder's stages (off), not that program. **The memory guard stopped the run at 181 s** (16.8 GB that could not be reclaimed): 80 s in, the process's own 6.2 GB against 4.6 and the driver's allocations in the PC's memory 2.3 GB against 0.1 |
| 126 | the same exe, the driver's pipeline cache warm, frame shots from 150 s | the same memory 80 s in (5.8 GB and 2.0 GB): the fold's, not a first compile. **The whole process stood still 80 s in**, the fourth such stop (runs 91, 95, 106): two of the title's threads at 100 % in its own code, a third in `VirtualProtect` in our `watch::unguard` (the guards held), three in `VirtualAlloc`, all of them there in both dumps 20 s apart, while our pipeline workers went on making pipelines. No frame shot came (they were due from 150 s). `perf` cannot open the sandboxed process (`perf_event_paranoid` 2) |
| 127 | the fold where trustno1 places it (`kc/fold` ac946028: after the exact forms that cost nothing, before those with group barriers and the approximate ones; 37 of the 77 folded, `CS_CollectTriangles_Meshlets` too), release, a per-thread probe (`/proc` every 3 s) | the process's own memory 5.35 / 5.52 / 5.66 GB at 90 / 120 / 150 s, against 4.67 / 4.92 / 5.08 without the fold (run 123) and 7.16 / 6.22 / 6.30 with it first (run 125). **The slow stretch is the wineserver's**: from 60 s to 150 s it is 57–81 % busy, the title process uses 3.5 cores (5.6 in the opening, 7.0 in play); in play it is 6 %. Each 10 s there: 3,000–5,000 maps and 1,000–9,000 unmaps of title memory and 5,000–14,000 maps and 5,000–11,000 unmaps of windows over the page pool, each a request that walks the process's 40,000–45,000 views. The memory guard stopped the run at 177 s (driver allocations in the PC's memory 4.5 GB: another program held 1 GB of the card); the Xid 31 that followed is the dying process's (as in runs 125, 128, 129) |
| 128 | the diagnostics build, the in-process profiler (`VICTORY_PROFILE`) from 70 s | **the profiler crashed the process at 85 s** (the system's unwinder, as in run 101): not to be used under Wine. `perf stat` reaches the wineserver; `perf record` does not |
| 129 | ac946028 with DLSS Super Resolution, performance (1280x720 to 2560x1440; Streamline 2.10.3 with NGX 310.9.16, user-sourced, NVIDIA's updater kept from starting) | **15.58 fps over 150–255 s** (run 123: 14.34), 13.46 over 120–240 (12.76), with other programs on the PC busy. Every frame upscaled by DLSS, jittered, none failed. The card's part of a frame 3–10 ms (20–29 without), so preparing (40–50 ms) is what is left; at most 14.3 GB, the driver's allocations in the PC's memory 1.9 GB (4.5 in run 127) |
| 130 | the same, the diagnostics build, a timeline of three frames at 200 s and frame shots (`VICTORY_POP_WATCH`, `VICTORY_CAPTURE`: both diagnostics only) | 15.49 fps over 150–255 s; **12.5 GB at most, the driver's allocations in the PC's memory 0.13 GB**. A frame of 53 ms in play is the title's own work for 25–30 ms of its chain (one thread, likely its render thread, 18.9 ms "outside our spans"), threads woken but not yet running 3–8 ms (other programs on the PC held 5–6 cores), our fault handling 1–3 ms, `VirtualProtect` and `VirtualQuery` 1–3 ms, a copy's refresh 0–7 ms. Beside a 1440p Xbox capture of the same moment (the first controls in the cell): the same geometry, materials, hair, glass and yard; the room is lit evenly and cooler where the console's is darker and warmer (orange bounce on the window frame and bunk, the character backlit): the ray-traced indirect light, here the ambient estimate |
| 131 | 3657952a (diagnostics build): holes known under stock Wine from the runtime's own placeholders, the write-watch fix, the FSR 3 swap chain fix (FSR off); Wine's tree of views in a copy of Proton Experimental (`proton-exp-rbtree`, ValveSoftware/wine#384), DLSS performance as runs 129–130 | **60–150 s at 9–16 fps** (run 130: 1.2–4.0), the guards' lock waited for 93–170 ms a frame there (400–2,060) and protections took 28–58 ms (200–477); questions about holes 4–70 a frame (run 130: up to 7,700 there, 12,500–13,400 in play). The title's views mapped and unmapped: about 50,000–70,000 requests per 10 s (twice run 130's, at the faster pace) with the wineserver at about 8 % of a core (57–81 % for 14,000–39,000 on the stock server, run 127): each request about 12–17 times cheaper. **The memory guard stopped the run at 125 s**: the process's own memory as in run 130 (anon 5.4 GB, sections 6.7 GB) but the driver's allocations in the PC's memory 4.8 GB (run 130: 0.13), the card at 10.8 GB of its 10.7 GB budget. No driver mapping errors; the Xid 31 at the end is the stopped process's |
| 132 | run 131's exe and setup, the textures' room at 75 % of the card's budget (`VICTORY_TEXTURE_ROOM_PERCENT=75`; the profile's 85) | the title crashed at 47 s in its own code (`+0x35a3ce4`, a read at 0x40: nothing mapped), a place no run crashed at before; run 131 passed it with the same exe, and nothing in the log points at a failed allocation. 10.2 GB at most |
| 133 | run 132's, with AMD FSR 3 frame generation (`VICTORY_FSR_FRAMEGEN=1`, the user's own signed FidelityFX SDK 2.3.0 DLLs: loader 2.3.0.2740, frame generation 4.0.1.2740) | the whole 260 s. **14.70 fps rendered over 0–150 s, 16.68 over 150–255, 18.34 over 120–240** (run 130: 5.82 and 15.49). FidelityFX's frame interpolation swap chain at API 3.1.7 (2.3.0's; it refuses 2.4.0's 4.0.0), its frame generation context (provider 3.1.6) made when DLSS starts at 55 s; from then every present with frame generation on and the colour without the interface, no prepare failed: one generated frame between each two rendered, about 33–37 a second shown. At most 14.8 GB (anon 5.8, sections 6.7, the driver's allocations in the PC's memory 2.4). The generated frames not looked at yet (no frame shots in this run) |
| 134 | run 133's with DLSS preset J (`VICTORY_DLSS_PRESET=j`, a DLSS 4 transformer model), frame shots, a timeline, the shown frames counted at the swap chain (ab1ec18e7) | the memory guard stopped it at about 105 s (the driver's allocations in the PC's memory from 15 s, 4.9 GB at 91 s): no shots, no timeline. FidelityFX's swap chain showed 292 frames in 10.5 s, 146 of them generated (27.7 shown a second in the opening) |
| 135 | room back at 85, frame generation and preset J off; shots at 65, 85, 100 and 115 s; a timeline of 5 frames at 90 s and 105 s | the whole 260 s: 14.16 fps over 0–150 s, 16.76 over 150–255, 13.7 GB at most (1.1 GB the driver's). Seen on the screen: black objects in the intro cutscene, gameplay 70–80 % right, windows off. The texture queue: up to 17,058 due, the oldest 773 frames (about 45 s) at 119 s, "no room, new textures wait" with 1.4–2.0 GB kept for render targets (`targets_room_kept`: 3,072 MB on Series X, given up once the targets hold half; DLSS's 1280x720 targets hold about 1.4 GB). Timeline (cutscene, 80 ms frames): about 600 write faults a frame at 0.28 ms each (167 ms of all threads' time), 211 `VirtualProtect` |
| 136 | run 135's with `VICTORY_CARD_ROOM_FOR_TARGETS_MB=1536` and `VICTORY_GUARD_HOT=50`; the timeline in play (200 s and 235 s) | the whole 260 s: 14.90 fps over 0–150 s, **18.18 over 150–255** (run 135: 16.76). Kept for render targets at most 1,358 MB; in the cutscene the oldest texture waited 64 frames (773), and what was flat in run 135's shots of the same moments is textured. Blocks made read-only 326 a frame in play (376), waiting for the guards 26.9 ms (30.1). 16.2 GB at most, 3.5 GB of it the driver's. Timeline in play (46 ms frames): the title's own work 16.7 ms of the chain, threads woken but waiting for a core 5.6 ms; all threads: our list calls 107 ms a frame (`execute_indirect` 56 ms in 144, `dispatch` 36 ms in 63), faults 89 ms in 301 |
| 137 | **`kc/trustno1`**: trustno1's tree (41adb5516 with #2776) brought in as content, this fork's Linux work on it (281c5c8b) | stopped at the start (exit 53): the unwinder's DLL missing, their `.cargo/config.toml` lacking `+crt-static` (restored) |
| 138 | the same, caches cold | about 2,100 pipelines waiting to be made, some 15 a second; under 1 fps from 80 s; the memory guard at 145 s (anon 6.2 GB, the driver's allocations in the PC's memory 2–3 GB) |
| 139–152 | warm-ups (`victory warm`, `victory preload`) and runs to find why every start had 2,500–2,800 pipelines to make | every start made them again at about a second of a worker's time each, the first 150 s at under 1 to 12 fps; the memory guard stopped most runs at 110–145 s. Found on the way: NVIDIA's cache on disk has one main file, which a process opens; a process that finds it taken writes a side file that no later process reads, so `victory warm`'s parallel processes put most of their work where no run looks (3 GB of side files moved out of the cache); the driver reads the cache's size into 32 bits (`victory-proton.sh`'s default is now kc-run's, 4 GiB less one); `victory warm` marks what it made by the program's path, and kc-run ran each program from a new folder, so no mark counted (kc-run now runs it from one folder per vkd3d-proton build); vkd3d-proton's own cache on disk keeps only shader identifiers on NVIDIA. `VKD3D_CONFIG=pipeline_library_app_cache` (the pipeline library keeping SPIR-V, 1.4 GB) did not help. A dump of every thread at 35 s (`VICTORY_STACKS`, diagnostics builds, now into the crash log too) found the four pipeline workers inside the driver's pipeline compile |
| 153–154 | without DLSS | as slow: not Streamline. Each start added 45 MB of compiled pipelines to the driver's cache: every run compiled again what the one before had |
| 155–156 | `VKD3D_CONFIG=no_descriptor_heap` | **the second start made its early pipelines from the driver's cache**: 707 of 3,177 left at 50 s (some 2,400 with VK_EXT_descriptor_heap). On that path a root signature's static samplers are embedded in each pipeline, so the samplers this tree primes in one kept order when the device is made (`pipeline/samplers.rs`) do not fix their places in the driver's table, and the places follow the order in which the workers first meet them |
| 157 | the same, for the whole run | the memory guard at 101 s (17.2 GB: anon 8.0, the driver's 1.7) |
| 158 | the same | **the whole 260 s: 21.43 fps over 0–150 s, 19.47 over 150–255, 20.22 over 200–255** (`kc/foxhound`'s best, run 136: 14.90 and 18.18); nothing left to make 40 s in; 16.5 GB at most (anon 7.2, the driver's 2.6) |
| 159 | with AMD FSR 3 frame generation | **37.4 frames a second shown** at 200 s (18.7 rendered and as many generated, by the swap chain's count); 14.1 GB at most (the driver's 0.5). The watchdog stopped it at 210 s on an NVRM **Xid 109** (CTX SWITCH TIMEOUT), the first here; another user's report of the same Xid on the same driver came with `no_descriptor_heap` too |
| 160 | the same | the title crashed at 48 s in its own code (`+0x5214e87`, called from beside run 132's `+0x35a3ce4`, also at 47 s): the same rare crash, twice in some 30 runs |
| 161 | the same | the whole 260 s, no Xid: **35.8–36.5 shown a second in play**, 18.49 rendered over 150–255 s, 16.0 GB at most (the driver's 2.4) |
| 162–163 | the descriptor-heap path again (`VKD3D_CONFIG` empty), with a compute pipeline sampling through each static sampler of the list made right after its root signature, in the list's order, when the device is made (not kept) | no better: the second start still had 2,602 of 3,177 early pipelines waiting at 53 s; both runs reached the memory guard at 60–65 s. On that path the driver does not share a sampler's place between pipelines that embed it, so no pipeline made first fixes it: the older descriptor path stays (`no_descriptor_heap`) |
| 164 | `no_descriptor_heap` again, the diagnostics build, timelines of 3 frames at 200 s and 235 s | nothing left to make from the start (the driver's cache had it all); the memory guard at about 95 s, the driver's allocations in the PC's memory 2.9 GB at 80 s |
| 165 | the same with the textures' room at 75 % (`VICTORY_TEXTURE_ROOM_PERCENT`, the profile's 85) and slot eviction from 80 % of the card's budget (`VICTORY_SLOT_EVICT_PERCENT`, 85) | the whole 260 s: 18.52 fps over 150–255 s (diagnostics build), 15.9 GB at most (the driver's 2.1). Timeline in play: frames of 50–53 ms whose chain is mostly the title's own threads outside our spans (25–39 ms of it at 200 s), then landings' work spread over threads 3–9 ms, threads woken but waiting for a core 3–8 ms, `VirtualProtect` 1–5 ms; at 235 s the card running submissions 11 ms of it. Per thread over 200–250 s: 9.6 cores busy; the busiest title thread 72 % of a core, the next 52 % (17 % of it in the kernel); the twelve list workers 24 % each (2.8 cores translating lists, off the chain) |

**Where the slow minutes go (runs 113–123).** Every run plays at 30 fps
through the opening, then at **1–3 fps for about 90 s** (from about 55 s to
150 s), then at 14–16. In that stretch the frame line's "preparing" is
300–1,000 ms, almost all of it **copies of title memory: 40–110 MB a frame
at about 100 MB/s**, with 0.0 ms on the GPU. Afterwards the same copies run
at about 1 GB/s (20–46 ms for 33–37 MB). The card is idle in that stretch, so
it is the CPU side: what those copies wait on (most likely Wine's one lock
for the address space, taken by every page protection, write-watch question
and fault) is the next thing to profile.

**What the frame leaves out (run 122).** About 340 of 5,000 draws and
dispatches a frame are dropped "without a host pipeline (0 being made)":
the one compute program that does not translate, `6b82bc7d22016cb5` ("no
wave32 lowering"), and the draws that read what it makes. About 600 indirect
dispatches of the ray-tracing passes are left out on purpose (no structure
builder). trustno1's newer translator lowers more 64-lane programs on
32-lane hosts (a wave-wide form for those no other form lowers, programs
folded onto 32 lanes, `VICTORY_WAVE_FOLDED`): the first thing to try on this
program, on the recorded frame.

**The wineserver (runs 70–78).** What bounds the frame rate under Proton is
the wineserver, one thread for the whole prefix. Every `MapViewOfFile3` and
`UnmapViewOfFile2` is a request to it, and for each it walks the process's
list of views from the start (`is_valid_view_addr` for a map,
`find_mapped_view` for an unmap): with ~90,000 views and ~2,000 requests a
second it is 88–90 % busy. Wine holds its address-space lock while a thread
waits for the server, so every `VirtualQuery`, `VirtualProtect` and
`GetWriteWatch` in the process queues behind it: that is why those calls took
a median of 0.5–1.4 ms whatever their size, and why shortening our own waits
on them (runs 64–69) moved the waits without changing the frame rate. Two
things set its load: how many views the process holds (the runtime's ~77,000
of title memory, a view per run of pages; the windows' ~11,000) and how many
it maps and unmaps (the windows' remaps, then the title's). The 10-second
"views mapped and unmapped" line of the log says both. Keeping the title's
views in the runtime's books (`VICTORY_SOFT_VIEWS=1`, run 85) and writing
what shaders wrote into their pages (run 87) took the server from 88 % to
3 % and the frame rate from 2.65 to 10.1 fps over the same stretch.

**No known holes under Wine (run 130).** Most ranges of title memory asked
about have uncommitted blocks in them, reservations the title maps pages
into as it streams. When such a block is a placeholder, pages can come there
only through mapping calls the runtime sees, so the watch keeps it as a
known hole and stops asking. It learns that from `NtQueryVirtualMemory`'s
`MemoryRegionInformationEx`, which Wine does not answer (Proton Experimental
11.0-20261123b; upstream as of 2026-11-27). So under Wine every asking asks
about each hole again: 12,500–13,400 questions a frame in play, with 50–95 ms
a frame of all threads' time waiting for the guards' lock and 13–23 ms
changing protections (run 130's per-frame asking line). The same is why 4
watch tests fail only under Wine. ntdll answering the class with its
placeholder flag ([ValveSoftware/wine#385](https://github.com/ValveSoftware/wine/pull/385))
passes Wine's own `ntdll:virtual` tests (2,356, 9 new) and all 61 watch and
in-place tests here. The fork does not wait for it: the runtime tells the
watch of each placeholder it makes for the title, the watch forgets what the
title frees, and where the host does not answer, a block is a placeholder
when it lies in one told of and the host shows it as reserved private memory
without access (a view mapped in its place shows as mapped memory). On stock
Proton the 4 tests pass, 63 of 63 watch and in-place tests (dc4cd5d8a). A
title run with it is next.

**DLSS and FSR here.** trustno1's tree has DLSS upscaling and frame
generation through NVIDIA Streamline, and AMD FSR 3 frame generation for
cards without DLSS frame generation. Both kinds of frame generation take the
inputs of DLSS's upscaling on the Series X start, so all of it needs
Streamline's `sl.dlss.dll` plugin and NVIDIA's `nvngx_dlss.dll`, which are
NVIDIA's files and are not in this repository (user-sourced, from NVIDIA's
Streamline SDK). DLSS frame generation does not run on RTX 30 cards in any
case; FSR 3 frame generation would. Without those files the title's own
FidelityFX upscaling is all there is, and a lower scene size does not help
while the CPU side holds frames back (run 77).

**Helper shaders.** This tree compiles more of its own shaders at run time
than hyphennn's: the stand-in for the title's ray-traced light
(`ambient.rs`), the card compare, the depth planes' pass, the scatter, the
upload check, the composer. Wine's builtin d3dcompiler_47 refuses most, and
each failure quietly turns its feature off: without the card compare, run
35 compared 3 GB of title buffers on the CPU every frame. All of them now go
through `crate::hlsl::compile_for` (the system's compiler, then DXC at the
6.0 model of the same stage). Wine's compiler also accepts
`[RootSignature(...)]` and leaves it out of the code, and vkd3d-proton then
fails `CreateRootSignature` with E_FAIL (no `RTS0` part): that, not the
driver, was why the depth planes' pass and keeping the card awake failed,
and the scatter, the upload check and the tiles' look were off without a
word. Code without the root signature its source declares now goes to DXC
too (run 42: all of them made).

**Pipelines.** With the pipeline library, every pipeline is made early on a
second start. What is still dropped: the title's ray-tracing passes, which
this tree leaves out without its structure builder (`VICTORY_BVH_BUILDER=1`
turns it on; trustno1 calls it slow and broken on this base), the two named
in `VICTORY_LEAVE_OUT`, and one compute program,
`6b82bc7d22016cb5` (the triangle clip's meshlet collect, groups of 1,024):
it uses the host group's whole 32 KiB of shared memory, so no 32-lane form
fits (`VICTORY_WAVE_WHY=1`: "LDS for the console waves' meetings past the
host's 32 KiB is not supported"). Its 58–65 indirect dispatches a frame
are dropped. `VICTORY_HOST_LDS_KB=48` (in the Linux profile) lets the
translator use Vulkan's 48 KiB on NVIDIA: translated code is not
validated, and vkd3d-proton passes it on. Not yet seen in a run.

Device method `0x218` (`DeserializeComputePipelineStateX`, named by
JMAN730's tree) is not implemented in any tree: it makes compute pipelines
from precompiled native modules for the title's own upscaler, and the
title goes without them.

**Page-pool windows: views or copies.** Under Wine every view mapped or
unmapped is a request to the wineserver, one thread for the whole prefix.
With the windows over the page pool in views of our own the title's
remaps keep it busy (81 % of a core, run 38) and the title's threads wait
behind it; as copies (run 41) the frame rate doubles but NVIDIA's Linux
driver pins the copies, 4.4 GB more. Copies only for cells that churn
(`VICTORY_INPLACE_VIEWS_CHURN`, off by default) did not pay: most cells
churn. The card's memory is full in play (11.4–11.9 GB of 12), so the
copies cannot move there (`VICTORY_WINDOWS_BAR_MB`) either.

**Where a frame goes (run 36).** The card is about 29 % busy; the frame is
the CPU's. The submitting thread works about 214 ms a frame: refreshes 72,
waiting for the card 54, asking the write watch 39. Over all threads Wine's
`VirtualProtect` takes 121 ms a frame for the guards (278 blocks).

**Stops.** Runs 35 and 36 ended at 1.5–2.5 minutes in the title's own
crash handler, both with the sampling profiler on (it suspends threads to
read their stacks); run 34, without it, ran 6.5 minutes until stopped.
On hyphennn's tree the title stopped at 10–17 minutes with an object pool
full while its opening scene was still streaming.
