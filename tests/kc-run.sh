#!/usr/bin/env bash
# Run the Proton harness with synthetic binaries and a fake UMU, no GPU or Wine.
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT

mkdir -p "$work/bin" "$work/first build/vkd3d" "$work/second build/vkd3d"
touch "$work/title.exe"
printf 'victory one\n' > "$work/victory.exe"
printf 'first d3d12\n' > "$work/first build/vkd3d/d3d12.dll"
printf 'second d3d12\n' > "$work/second build/vkd3d/d3d12.dll"
printf 'same core\n' > "$work/first build/vkd3d/d3d12core.dll"
cp -- "$work/first build/vkd3d/d3d12core.dll" "$work/second build/vkd3d/d3d12core.dll"

cat > "$work/bin/umu-run" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
binary=${1#Z:}
binary=${binary//\\/\/}
printf '%s\n' "$binary" > "$LAUNCH_RECORD"
MOCK
printf '#!/usr/bin/env bash\nexit 1\n' > "$work/bin/nvidia-smi"
cp -- "$work/bin/nvidia-smi" "$work/bin/journalctl"
cat > "$work/bin/date" <<'MOCK'
#!/usr/bin/env bash
if [[ $* == '-u +%Y%m%dT%H%M%SZ' ]]; then
    echo '20260101T000000Z'
else
    exec "$KC_TEST_DATE" "$@"
fi
MOCK
chmod +x "$work/bin/"*

export KC_TEST_DATE=$(command -v date)
export PATH="$work/bin:$PATH"
export XDG_DATA_HOME="$work/data" XDG_CACHE_HOME="$work/cache"
export VICTORY_EXE="$work/victory.exe"
export LLVM_MINGW="$work/missing-llvm-mingw" KC_RUST="$work/missing-rustup"

launch() {
    LAUNCH_RECORD="$work/$1" WINEPREFIX="$work/prefix-$1" \
        bash "$root/scripts/kc-run.sh" --profile linux-nvidia --dry \
        --vkd3d "$2" "$work/title.exe" > "$work/$1.out"
}

launch first "$work/first build/vkd3d"
launch second "$work/second build/vkd3d"

first=$(cat "$work/first")
second=$(cat "$work/second")
if [[ $first == "$second" ]]; then
    echo 'Different DLL builds with the same directory name used the same executable path.' >&2
    exit 1
fi
cmp -- "${first%/*}/d3d12.dll" "$work/first build/vkd3d/d3d12.dll"
cmp -- "${second%/*}/d3d12.dll" "$work/second build/vkd3d/d3d12.dll"

# Identical builds keep the same executable path for warm-up marks.
launch repeat "$work/first build/vkd3d"
cmp -- "$work/first" "$work/repeat"

# A rebuild in place must not replace the DLLs selected by the previous run.
printf 'new core\n' > "$work/first build/vkd3d/d3d12core.dll"
launch rebuilt "$work/first build/vkd3d"
rebuilt=$(cat "$work/rebuilt")
test "$rebuilt" != "$first"
cmp -- "${first%/*}/d3d12core.dll" "$work/second build/vkd3d/d3d12core.dll"
cmp -- "${rebuilt%/*}/d3d12core.dll" "$work/first build/vkd3d/d3d12core.dll"

# First use of one bundle from two runs creates one complete bundle, with
# separate run folders even if both launches start at the same second.
printf 'victory two\n' > "$work/victory.exe"
launch parallel-a "$work/first build/vkd3d" &
first_pid=$!
launch parallel-b "$work/first build/vkd3d" &
second_pid=$!
wait "$first_pid"
wait "$second_pid"
cmp -- "$work/parallel-a" "$work/parallel-b"
parallel=$(cat "$work/parallel-a")
test "$parallel" != "$rebuilt"
test "$(cat "$rebuilt")" = 'victory one'
cmp -- "$parallel" "$work/victory.exe"
cmp -- "${parallel%/*}/d3d12core.dll" "$work/first build/vkd3d/d3d12core.dll"
a_run=$(sed -n '1s/^run folder: //p' "$work/parallel-a.out")
b_run=$(sed -n '1s/^run folder: //p' "$work/parallel-b.out")
[[ -n $a_run && -n $b_run && $a_run != "$b_run" ]]
cmp -- "$a_run/bin/victory.exe" "$parallel"
cmp -- "$b_run/bin/victory.exe" "$parallel"
echo 'Proton run harness checks passed.'
