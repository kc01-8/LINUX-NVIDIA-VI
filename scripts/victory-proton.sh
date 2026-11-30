#!/usr/bin/env bash
# Start the Windows build with UMU and its Steam Linux Runtime.
set -euo pipefail

usage() {
    echo 'Usage: victory-proton.sh TITLE.exe [--execute] [other victory run options]'
}

if [[ ${1:-} == --help ]]; then
    usage
    exit 0
fi
if (( $# == 0 )); then
    usage >&2
    exit 2
fi

script_dir=$(cd -- "$(dirname -- "$0")" && pwd)
target_dir=${CARGO_TARGET_DIR:-$script_dir/../target}
binary=${VICTORY_EXE:-}
if [[ -z $binary ]]; then
    for candidate in "$script_dir/victory.exe" \
        "$target_dir/x86_64-pc-windows-gnullvm/release/victory.exe" \
        "$target_dir/x86_64-pc-windows-msvc/release/victory.exe"; do
        if [[ -f $candidate ]]; then
            binary=$candidate
            break
        fi
    done
fi
if [[ ! -f $binary ]]; then
    echo "Missing Windows build: ${binary:-set VICTORY_EXE or see docs/proton-launcher.md}" >&2
    exit 1
fi
if [[ ! -f $1 ]]; then
    echo "Missing title executable: $1" >&2
    exit 1
fi
if ! command -v umu-run >/dev/null; then
    echo 'Install umu-launcher to provide umu-run.' >&2
    exit 1
fi
binary=$(realpath -- "$binary")
title=$(realpath -- "$1")
shift

# Hand Proton Windows paths on its standard Z: drive. A Windows executable
# path also lets UMU-Proton attach this CLI to the calling terminal.
export GAMEID=${GAMEID:-umu-victory}
data_home=${XDG_DATA_HOME:-$HOME/.local/share}
cache_home=${XDG_CACHE_HOME:-$HOME/.cache}
[[ $data_home == /* ]] || data_home=$HOME/.local/share
[[ $cache_home == /* ]] || cache_home=$HOME/.cache
export WINEPREFIX=${WINEPREFIX:-$data_home/victory/proton}
# Both translation layers otherwise write derived data to the working directory.
export VKD3D_SHADER_CACHE_PATH=${VKD3D_SHADER_CACHE_PATH:-$cache_home/victory/vkd3d}
export DXVK_STATE_CACHE_PATH=${DXVK_STATE_CACHE_PATH:-$cache_home/victory/dxvk}
# VKD3D reserves 0 for disabling its cache.
if [[ $VKD3D_SHADER_CACHE_PATH != 0 ]]; then
    mkdir -p -- "$VKD3D_SHADER_CACHE_PATH"
fi
mkdir -p -- "$DXVK_STATE_CACHE_PATH"
# NVIDIA's own cache of compiled pipelines, in a folder of its own: under
# umu nothing sets one (Steam does, for its games), and vkd3d-proton's cache
# above keeps only SPIR-V, so without it every run compiles every pipeline
# again (run 44: NVIDIA's compiler was 46 % of the CPU three minutes in).
# NVIDIA's updater, which Streamline 2.10's interposer starts whatever the
# preferences say (`-api bootstrap`, `-api update -type dll`, a pair per
# plugin) and which Proton puts in system32: not started, so nothing is
# fetched; DLSS runs from the folder's own files (2.10.3 checked, 11-29).
export WINEDLLOVERRIDES="${WINEDLLOVERRIDES:+$WINEDLLOVERRIDES;}nvngx_update.exe=d"
export __GL_SHADER_DISK_CACHE=${__GL_SHADER_DISK_CACHE:-1}
export __GL_SHADER_DISK_CACHE_PATH=${__GL_SHADER_DISK_CACHE_PATH:-$cache_home/victory/nvidia}
# As large as the driver takes (it reads the size into 32 bits: run 44's 2^34 left
# the cache unwritten, as if 0) and never cleaned up, as kc-run.sh sets it.
export __GL_SHADER_DISK_CACHE_SIZE=${__GL_SHADER_DISK_CACHE_SIZE:-4294967295}
export __GL_SHADER_DISK_CACHE_SKIP_CLEANUP=${__GL_SHADER_DISK_CACHE_SKIP_CLEANUP:-1}
mkdir -p -- "$__GL_SHADER_DISK_CACHE_PATH"
# DXC for the helper shaders Wine's compiler refuses (docs/kc-linux-status.md):
# a Linux path to dxcompiler.dll or its folder is handed over on Z:.
if [[ ${VICTORY_BCPACK_TABLES:-} == /* ]]; then
    tables=$(realpath -m -- "$VICTORY_BCPACK_TABLES")
    export VICTORY_BCPACK_TABLES="Z:${tables//\//\\}"
fi
if [[ ${VICTORY_DXC:-} == /* ]]; then
    dxc=$(realpath -m -- "$VICTORY_DXC")
    export VICTORY_DXC="Z:${dxc//\//\\}"
fi
windows_title=${title//\//\\}
windows_binary=${binary//\//\\}
export STEAM_COMPAT_INSTALL_PATH=${STEAM_COMPAT_INSTALL_PATH:-$(dirname -- "$binary")}
# `VICTORY_SUBCOMMAND=replay`: another of victory's commands with the same
# prefix and caches, given what follows the title (the title is still named,
# for STEAM_COMPAT_INSTALL_PATH and kc-run's run folder): `kc-run.sh --dry ...
# TITLE.exe 'Z:\path\to\capture' --timing detailed` runs a recorded frame.
if [[ -n ${VICTORY_SUBCOMMAND:-} ]]; then
    exec umu-run "Z:$windows_binary" "$VICTORY_SUBCOMMAND" "$@"
fi
exec umu-run "Z:$windows_binary" run "Z:$windows_title" "$@"
