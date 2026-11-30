//! The generated stores of the frame allocator's users. Upstream keeps a table here that its
//! heap-sites generator builds from the title's executable: offsets of the title's code and
//! digests of windows of it. This fork leaves that table out (data derived from the title's
//! executable; docs/asset-policy.md), so no generated site is hooked. The heap hooks
//! (`VICTORY_HEAP_HOOKS=1`, off by default) use the sites written by hand alone.

use super::Site;

/// What the generated sites set up before they run: none here.
pub(super) const SETUP: &[(usize, &[(u8, u8, u32)])] = &[];

/// The generated sites seen to work in live runs: none here.
pub(super) const TESTED: &[usize] = &[];

/// The generated sites: none here.
pub(super) fn sites() -> Vec<Site> {
    Vec::new()
}
