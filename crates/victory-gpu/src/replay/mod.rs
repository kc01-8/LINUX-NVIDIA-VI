//! One frame's D3D12 work recorded and run again, to find out what it costs
//! the card and to try changes on it in seconds (docs/replay.md).
//!
//! [`record`] hooks the host's D3D12 objects (`hook`) and keeps what a frame
//! needs; `snap` writes one frame down; [`play`] runs it. `wire` is what a
//! capture holds, `pso` pipeline descriptions, `states` the states textures
//! are in, `edit` the experiments, `gpu` helpers.

mod edit;
mod gpu;
mod hook;
pub mod play;
mod pso;
pub mod record;
mod snap;
mod states;
mod wire;

/// `queue.ExecuteCommandLists(lists)`, with the recorder on: vkd3d-proton
/// takes a submitted list only with one of its own method tables, and the
/// recorder gives every list a shim of its own (`hook`). Its hook of the
/// drawing queue gives each list its table back while it is sent (`snap`);
/// for a queue it has not hooked (ours: the card steps, the window maps, the
/// uploads ahead) it is done here (run 119 stopped at once without it).
pub(crate) fn execute_lists(
    queue: &windows::Win32::Graphics::Direct3D12::ID3D12CommandQueue,
    lists: &[Option<windows::Win32::Graphics::Direct3D12::ID3D12CommandList>],
) {
    use windows::core::Interface;
    // SAFETY: live objects; the lists are closed and being submitted, so no
    // method of theirs is called until they are sent.
    unsafe {
        if !record::on() || hook::ours(queue.as_raw()) {
            queue.ExecuteCommandLists(lists);
            return;
        }
        let unshimmed: Vec<(*mut std::ffi::c_void, usize)> =
            lists.iter().flatten().filter_map(|l| hook::unshim(l.as_raw()).map(|t| (l.as_raw(), t))).collect();
        queue.ExecuteCommandLists(lists);
        for (p, table) in unshimmed {
            hook::reshim(p, table);
        }
    }
}
