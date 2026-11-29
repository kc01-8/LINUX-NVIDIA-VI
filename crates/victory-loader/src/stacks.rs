//! Where every thread is: `VICTORY_STACKS=<seconds>[,<seconds>...]` prints
//! each thread's unwound stack as `module+rva` that many seconds after
//! [`dump_stacks_on_schedule`], to find what a title waits on.

use std::ffi::c_void;

use windows_sys::Wdk::System::Threading::{
    NtQueryInformationThread, ThreadBasicInformation, ThreadQuerySetWin32StartAddress,
};
use windows_sys::Win32::Foundation::{CloseHandle, HANDLE, INVALID_HANDLE_VALUE, LocalFree};
use windows_sys::Win32::System::Diagnostics::Debug::{
    CONTEXT, CONTEXT_FULL_AMD64, GetThreadContext, ReadProcessMemory,
};
use windows_sys::Win32::System::Diagnostics::ToolHelp::{
    CreateToolhelp32Snapshot, TH32CS_SNAPTHREAD, THREADENTRY32, Thread32First, Thread32Next,
};
use windows_sys::Win32::System::Threading::{
    GetCurrentProcess, GetCurrentProcessId, GetCurrentThreadId, GetThreadDescription, OpenThread, ResumeThread,
    SuspendThread, THREAD_GET_CONTEXT, THREAD_QUERY_INFORMATION, THREAD_SUSPEND_RESUME,
};

use crate::crash::{MAX_FRAMES, locate, unwind_into};

/// Reads `VICTORY_STACKS` and, if set, starts a thread that prints every
/// thread's stack at each listed time (seconds from now).
#[cfg_attr(not(feature = "diagnostics"), allow(dead_code))]
pub fn dump_stacks_on_schedule() {
    let Ok(list) = std::env::var("VICTORY_STACKS") else {
        return;
    };
    let times = schedule(&list);
    let start = std::time::Instant::now();
    std::thread::spawn(move || {
        for at in times {
            std::thread::sleep(at.saturating_sub(start.elapsed()));
            dump_stacks();
        }
    });
}

/// The times in a `VICTORY_STACKS` list (seconds, comma-separated), in
/// order. Negative times are now; times no `Duration` holds (`inf`, `NaN`,
/// `1e20`) are left out instead of panicking the dump thread.
#[cfg_attr(not(feature = "diagnostics"), allow(dead_code))]
fn schedule(list: &str) -> Vec<std::time::Duration> {
    let mut times: Vec<_> = list
        .split(',')
        .filter_map(|t| t.trim().parse::<f64>().ok())
        .filter(|t| !t.is_nan())
        .filter_map(|t| std::time::Duration::try_from_secs_f64(t.max(0.0)).ok())
        .collect();
    times.sort();
    times
}

/// `THREAD_BASIC_INFORMATION` (ntddk).
#[repr(C)]
struct BasicInfo {
    exit_status: i32,
    teb: *const usize,
    client_id: [usize; 2],
    affinity: usize,
    priority: i32,
    base_priority: i32,
}

/// `GetThreadContext` wants a 16-byte aligned context.
#[repr(C, align(16))]
struct Aligned(CONTEXT);

/// The ids of this process's threads but the caller's.
pub(crate) fn other_threads() -> Vec<u32> {
    // SAFETY: plain queries and a snapshot of this process's threads.
    let (me, process, snapshot) = unsafe {
        (
            GetCurrentThreadId(),
            GetCurrentProcessId(),
            CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, 0),
        )
    };
    if snapshot == INVALID_HANDLE_VALUE {
        return Vec::new();
    }
    let mut ids = Vec::new();
    // SAFETY: zeroed is a valid THREADENTRY32; its size is set before use.
    let mut entry: THREADENTRY32 = unsafe { std::mem::zeroed() };
    entry.dwSize = size_of::<THREADENTRY32>() as u32;
    // SAFETY: `snapshot` is open; `entry` is sized.
    let mut more = unsafe { Thread32First(snapshot, &mut entry) } != 0;
    while more {
        if entry.th32OwnerProcessID == process && entry.th32ThreadID != me {
            ids.push(entry.th32ThreadID);
        }
        // SAFETY: as above.
        more = unsafe { Thread32Next(snapshot, &mut entry) } != 0;
    }
    // SAFETY: we opened it.
    unsafe { CloseHandle(snapshot) };
    ids
}

/// Prints every other thread's stack to stderr, and puts it in the crash
/// log (a program without a console has no stderr: under Proton the lines
/// went nowhere). Each thread is suspended only while its context is read
/// and unwound into a buffer allocated beforehand (it may hold the heap
/// lock); the text is made after it runs again.
pub fn dump_stacks() {
    use std::fmt::Write;
    let ids = other_threads();
    let mut text = format!("VIctory: stacks of {} threads\n", ids.len());
    for id in ids {
        // SAFETY: opens a thread of our own process.
        let thread = unsafe {
            OpenThread(
                THREAD_SUSPEND_RESUME | THREAD_GET_CONTEXT | THREAD_QUERY_INFORMATION,
                0,
                id,
            )
        };
        if thread.is_null() {
            continue;
        }
        let (frames, (priority, base, affinity)) = frames_of(thread);
        let _ = writeln!(
            text,
            "  thread {id} \"{}\" start {} priority {priority} (base {base}) affinity {affinity:#x}",
            name_of(thread),
            locate(start_of(thread))
        );
        for (i, pc) in frames.into_iter().enumerate() {
            let _ = writeln!(text, "    #{i:<2} {}", locate(pc as usize));
        }
        // SAFETY: we opened it.
        unsafe { CloseHandle(thread) };
    }
    eprint!("{text}");
    crate::crash::append_to_log(&text);
}

/// The thread's frames and its current and base scheduling priority (0-31).
pub(crate) fn frames_of(thread: HANDLE) -> (Vec<u64>, (i32, i32, usize)) {
    let mut frames = Vec::with_capacity(MAX_FRAMES);
    let mut info: BasicInfo = BasicInfo {
        exit_status: 0,
        teb: std::ptr::null(),
        client_id: [0; 2],
        affinity: 0,
        priority: 0,
        base_priority: 0,
    };
    // Suspended first: a running thread may exit and free its TEB between
    // the query and the read below.
    // SAFETY: a thread of this process that is not this one.
    if unsafe { SuspendThread(thread) } == u32::MAX {
        return (frames, (0, 0, 0));
    }
    // SAFETY: writes `info`, whose layout and size are the system's.
    let status = unsafe {
        NtQueryInformationThread(
            thread,
            ThreadBasicInformation,
            (&raw mut info).cast(),
            size_of::<BasicInfo>() as u32,
            std::ptr::null_mut(),
        )
    };
    if status != 0 || info.teb.is_null() {
        // SAFETY: suspended above.
        unsafe { ResumeThread(thread) };
        return (frames, (0, 0, 0));
    }
    // SAFETY: the TEB of a suspended thread of this process: its NT_TIB
    // holds the stack base at +8 and the stack limit at +0x10.
    let (high, low) = unsafe { (info.teb.add(1).read(), info.teb.add(2).read()) };
    // SAFETY: zeroed is a valid CONTEXT.
    let mut context = Aligned(unsafe { std::mem::zeroed() });
    context.0.ContextFlags = CONTEXT_FULL_AMD64;
    // SAFETY: reads and resumes the thread suspended above; nothing until
    // the resume allocates or takes a lock the thread could hold besides
    // the unwinder's own.
    unsafe {
        if GetThreadContext(thread, &mut context.0) != 0 {
            unwind_into(context.0, low, high, &mut frames);
        }
        ResumeThread(thread);
    }
    (frames, (info.priority, info.base_priority, info.affinity))
}

pub(crate) fn start_of(thread: HANDLE) -> usize {
    let mut start = 0usize;
    // SAFETY: writes one pointer-sized start address.
    unsafe {
        NtQueryInformationThread(
            thread,
            ThreadQuerySetWin32StartAddress,
            (&raw mut start).cast(),
            size_of::<usize>() as u32,
            std::ptr::null_mut(),
        )
    };
    start
}

pub(crate) fn name_of(thread: HANDLE) -> String {
    let mut name = std::ptr::null_mut();
    // SAFETY: the system allocates the string; we free it with LocalFree.
    unsafe {
        if GetThreadDescription(thread, &mut name) < 0 || name.is_null() {
            return String::new();
        }
        let len = (0..).take_while(|&i| *name.add(i) != 0).count();
        let text = String::from_utf16_lossy(std::slice::from_raw_parts(name, len));
        LocalFree(name.cast::<c_void>());
        text
    }
}

#[cfg(test)]
mod tests {
    /// The raw dump of a process with a thread blocked on a lock another
    /// holds: it comes back, and the modules hold the test's own code.
    #[test]
    fn a_raw_dump_comes_back_with_a_thread_blocked_on_a_lock() {
        let lock = std::sync::Arc::new(std::sync::Mutex::new(()));
        let held = lock.lock().unwrap();
        let other = lock.clone();
        let waiting = std::thread::spawn(move || drop(other.lock()));
        std::thread::sleep(std::time::Duration::from_millis(50));
        let modules = super::modules_now();
        let here = a_raw_dump_comes_back_with_a_thread_blocked_on_a_lock as usize;
        assert!(modules.iter().any(|m| here >= m.0 && here < m.0 + m.1), "the test's own image is listed");
        super::dump_stacks_raw(&modules);
        drop(held);
        waiting.join().unwrap();
    }

    /// Under Wine the Unix side lists this process's threads, the one blocked
    /// on a lock among them, and the executable mappings (elsewhere: nothing).
    #[test]
    fn under_wine_the_unix_side_lists_every_thread() {
        let lock = std::sync::Arc::new(std::sync::Mutex::new(()));
        let held = lock.lock().unwrap();
        let other = lock.clone();
        let waiting = std::thread::spawn(move || drop(other.lock()));
        std::thread::sleep(std::time::Duration::from_millis(100));
        if let Some(text) = super::unix_side() {
            eprintln!("{text}");
            assert!(text.lines().filter(|l| l.starts_with("  ") && l.contains(" | ")).count() >= 2, "{text}");
            assert!(text.contains("executable mappings"), "{text}");
        }
        drop(held);
        waiting.join().unwrap();
    }

    use super::*;

    #[test]
    fn another_threads_stack_unwinds_to_its_start() {
        let (tx, rx) = std::sync::mpsc::channel();
        let (stop_tx, stop_rx) = std::sync::mpsc::channel::<()>();
        let parked = std::thread::spawn(move || {
            // SAFETY: plain query.
            tx.send(unsafe { GetCurrentThreadId() }).unwrap();
            stop_rx.recv().ok();
        });
        let id = rx.recv().unwrap();
        // SAFETY: a thread of this process.
        let thread = unsafe {
            OpenThread(
                THREAD_SUSPEND_RESUME | THREAD_GET_CONTEXT | THREAD_QUERY_INFORMATION,
                0,
                id,
            )
        };
        assert!(!thread.is_null());
        let (frames, _) = frames_of(thread);
        // Waiting in the kernel, several frames down from the thread start.
        assert!(frames.len() >= 3, "{frames:?}");
        assert!(start_of(thread) != 0);
        // SAFETY: opened above.
        unsafe { CloseHandle(thread) };
        dump_stacks();
        stop_tx.send(()).unwrap();
        parked.join().unwrap();
    }

    /// Times no `Duration` holds are left out instead of panicking the dump
    /// thread (`from_secs_f64` panicked on `inf`); the rest come in order.
    #[test]
    fn schedules_skip_times_out_of_range() {
        let secs = |list| {
            schedule(list)
                .iter()
                .map(|d| d.as_secs_f64())
                .collect::<Vec<_>>()
        };
        assert_eq!(secs("30, 5,x,-2,inf,NaN,1e20"), [0.0, 5.0, 30.0]);
        assert!(schedule("").is_empty());
    }
}

/// The process's modules: `(base, bytes, name)`, for [`dump_stacks_raw`].
/// Asking for them takes the loader's lock: taken while nothing is stuck.
pub fn modules_now() -> Vec<(usize, usize, String)> {
    use windows_sys::Win32::Foundation::HMODULE;
    use windows_sys::Win32::System::ProcessStatus::{
        K32EnumProcessModules, K32GetModuleBaseNameW, K32GetModuleInformation, MODULEINFO,
    };
    use windows_sys::Win32::System::Threading::GetCurrentProcess;
    let mut handles: Vec<HMODULE> = vec![std::ptr::null_mut(); 2048];
    let mut needed = 0u32;
    // SAFETY: room for `handles.len()` module handles; a pseudo handle.
    let process = unsafe { GetCurrentProcess() };
    // SAFETY: as above.
    let listed = unsafe {
        K32EnumProcessModules(process, handles.as_mut_ptr(), (handles.len() * size_of::<HMODULE>()) as u32, &mut needed)
    };
    if listed == 0 {
        return Vec::new();
    }
    let count = (needed as usize / size_of::<HMODULE>()).min(handles.len());
    let mut modules = Vec::with_capacity(count);
    for &module in &handles[..count] {
        // SAFETY: zeroed is a valid MODULEINFO; a module of this process.
        let mut info: MODULEINFO = unsafe { std::mem::zeroed() };
        // SAFETY: as above.
        if unsafe { K32GetModuleInformation(process, module, &mut info, size_of::<MODULEINFO>() as u32) } == 0 {
            continue;
        }
        let mut name = [0u16; 260];
        // SAFETY: a buffer of that many characters.
        let n = unsafe { K32GetModuleBaseNameW(process, module, name.as_mut_ptr(), name.len() as u32) } as usize;
        modules.push((info.lpBaseOfDll as usize, info.SizeOfImage as usize, String::from_utf16_lossy(&name[..n.min(name.len())])));
    }
    modules
}

/// Every other thread's place, for a process that stands still: its
/// instruction pointer and the words of its stack that point into a module
/// of `modules` ([`modules_now`]), most of them return addresses, nearest
/// first. Unlike [`dump_stacks`] it asks the loader for nothing (finding a
/// function's unwind data takes the loader's lock, which a stuck thread may
/// hold: run 106's dump never came). Each thread is suspended only while its
/// context and up to 32 KiB of its stack are copied into buffers allocated
/// before; the text is made once all run again, and goes to the crash log.
pub fn dump_stacks_raw(modules: &[(usize, usize, String)]) {
    use std::fmt::Write;
    const WORDS: usize = 4096;
    const SHOWN: usize = 32;
    let ids = other_threads();
    let mut taken: Vec<(u32, [u64; 2], Vec<u64>)> = ids.iter().map(|&id| (id, [0; 2], Vec::with_capacity(WORDS))).collect();
    for (id, place, words) in taken.iter_mut() {
        // SAFETY: opens a thread of our own process.
        let thread = unsafe { OpenThread(THREAD_SUSPEND_RESUME | THREAD_GET_CONTEXT | THREAD_QUERY_INFORMATION, 0, *id) };
        if thread.is_null() {
            continue;
        }
        let mut info: BasicInfo =
            BasicInfo { exit_status: 0, teb: std::ptr::null(), client_id: [0; 2], affinity: 0, priority: 0, base_priority: 0 };
        // SAFETY: a thread of this process that is not this one; until the
        // resume, nothing allocates or takes a lock the thread could hold.
        unsafe {
            if SuspendThread(thread) != u32::MAX {
                let status = NtQueryInformationThread(
                    thread,
                    ThreadBasicInformation,
                    (&raw mut info).cast(),
                    size_of::<BasicInfo>() as u32,
                    std::ptr::null_mut(),
                );
                let mut context = Aligned(std::mem::zeroed());
                context.0.ContextFlags = CONTEXT_FULL_AMD64;
                if status == 0 && !info.teb.is_null() && GetThreadContext(thread, &mut context.0) != 0 {
                    // The NT_TIB: the stack's base at +8, its limit at +0x10.
                    let (high, low) = (info.teb.add(1).read(), info.teb.add(2).read());
                    let rsp = context.0.Rsp as usize;
                    *place = [context.0.Rip, context.0.Rsp];
                    if rsp >= low && rsp < high {
                        let n = ((high - rsp) / 8).min(WORDS);
                        std::ptr::copy_nonoverlapping(rsp as *const u64, words.as_mut_ptr(), n);
                        words.set_len(n);
                    }
                }
                ResumeThread(thread);
            }
            CloseHandle(thread);
        }
    }
    let at = |address: u64| {
        let a = address as usize;
        modules.iter().find(|m| a >= m.0 && a < m.0 + m.1).map(|m| format!("{}+{:#x}", m.2, a - m.0))
    };
    let mut text = format!("VIctory: raw stacks of {} threads (each: where it is, then the words of its stack in a module)\n", taken.len());
    for (id, [rip, rsp], words) in &taken {
        // SAFETY: opens a thread of our own process, running again.
        let thread = unsafe { OpenThread(THREAD_QUERY_INFORMATION, 0, *id) };
        let name = if thread.is_null() { String::new() } else { name_of(thread) };
        if !thread.is_null() {
            // SAFETY: we opened it.
            unsafe { CloseHandle(thread) };
        }
        let _ = writeln!(text, "  thread {id} \"{name}\" at {} (rsp {rsp:#x})", at(*rip).unwrap_or_else(|| format!("{rip:#x}")));
        for (i, (k, word)) in words.iter().enumerate().filter_map(|(k, &w)| at(w).map(|m| (k, m))).take(SHOWN).enumerate() {
            let _ = writeln!(text, "    #{i:<2} +{:#06x} {word}", k * 8);
        }
    }
    eprint!("{text}");
    crate::crash::append_to_log(&text);
}

/// Under Wine, every thread's Unix side, from the process's own `/proc` (a
/// process may read its own; Yama keeps a debugger out): its name, state, the
/// kernel function it sleeps in and its system call line (number, six
/// arguments, stack and instruction pointers). For a thread in `futex` (202)
/// the futex word and the one 8 bytes past it are read too: in a glibc mutex
/// that is its owner's Linux thread id, which names who holds a lock others
/// wait for (Wine's lock on the address space is one). Then the executable
/// mappings, to place the instruction pointers. Nothing (no `Z:` drive): not
/// under Wine.
pub fn dump_unix_side() {
    if let Some(text) = unix_side() {
        eprint!("{text}");
        crate::crash::append_to_log(&text);
    }
}

/// This process's Linux pid under Wine: the newest in `/proc` whose first
/// argument is this executable's path (Wine shows the Windows command line
/// there). `/proc/self` is no use: Wine opens files in its server, so `self`
/// is the server; what is read is read here, so a thread's system call line
/// is ours to read.
fn unix_pid() -> Option<u32> {
    use windows_sys::Win32::System::LibraryLoader::GetModuleFileNameW;
    let mut name = [0u16; 1024];
    // SAFETY: this executable's path into a buffer of that length.
    let n = unsafe { GetModuleFileNameW(std::ptr::null_mut(), name.as_mut_ptr(), name.len() as u32) } as usize;
    let ours = String::from_utf16_lossy(&name[..n.min(name.len())]).to_lowercase();
    let mut newest: Option<(u64, u32)> = None;
    for entry in std::fs::read_dir(r"Z:\proc").ok()?.flatten() {
        let Some(pid) = entry.file_name().to_str().and_then(|n| n.parse::<u32>().ok()) else {
            continue;
        };
        let Ok(line) = std::fs::read(entry.path().join("cmdline")) else {
            continue;
        };
        let first = String::from_utf8_lossy(line.split(|&b| b == 0).next().unwrap_or_default()).to_lowercase();
        if first.trim_matches('"') != ours {
            continue;
        }
        let stat = std::fs::read_to_string(entry.path().join("stat")).unwrap_or_default();
        let start = stat.rsplit_once(") ").and_then(|(_, r)| r.split(' ').nth(19)?.parse().ok()).unwrap_or(0);
        if newest.is_none_or(|(at, _)| start >= at) {
            newest = Some((start, pid));
        }
    }
    newest.map(|(_, pid)| pid)
}

/// What [`dump_unix_side`] writes.
fn unix_side() -> Option<String> {
    use std::fmt::Write;
    let pid = unix_pid()?;
    let proc = std::path::PathBuf::from(format!(r"Z:\proc\{pid}"));
    let root = proc.join("task");
    let root = root.as_path();
    let dir = std::fs::read_dir(root).ok()?;
    let mut tids: Vec<u32> = dir.filter_map(|e| e.ok()?.file_name().to_str()?.parse().ok()).collect();
    tids.sort_unstable();
    let word = |at: u64| -> Option<u32> {
        let mut v = 0u32;
        // SAFETY: a read of our own process into a local, which fails
        // rather than faults where nothing is mapped.
        let ok = unsafe {
            ReadProcessMemory(GetCurrentProcess(), at as *const c_void, (&raw mut v).cast(), 4, std::ptr::null_mut())
        };
        (ok != 0).then_some(v)
    };
    let mut text = format!("VIctory: the Unix side of {} threads of pid {pid} (tid, name, state, wchan | syscall)\n", tids.len());
    for tid in tids {
        let read = |f: &str| std::fs::read_to_string(root.join(tid.to_string()).join(f)).unwrap_or_default();
        let stat = read("stat");
        let state = stat.rsplit_once(") ").and_then(|(_, r)| r.split(' ').next()).unwrap_or("?").to_owned();
        let syscall = read("syscall");
        let _ = write!(text, "  {tid} {:?} {state} {} | {}", read("comm").trim(), read("wchan").trim(), syscall.trim());
        let f: Vec<&str> = syscall.split_whitespace().collect();
        if f.first() == Some(&"202")
            && let Some(at) = f.get(1).and_then(|a| u64::from_str_radix(a.trim_start_matches("0x"), 16).ok())
        {
            let show = |v: Option<u32>| v.map_or_else(|| "?".to_owned(), |v| v.to_string());
            let _ = write!(text, " [futex {at:#x}: word {}, +8 {}]", show(word(at)), show(word(at + 8)));
        }
        text.push('\n');
    }
    if let Ok(maps) = std::fs::read_to_string(proc.join("maps")) {
        text.push_str("VIctory: executable mappings\n");
        for line in maps.lines().filter(|l| l.split_whitespace().nth(1).is_some_and(|p| p.contains('x')) && l.contains('/')) {
            let _ = writeln!(text, "  {line}");
        }
    }
    Some(text)
}
