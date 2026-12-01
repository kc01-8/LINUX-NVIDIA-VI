#!/usr/bin/env bash
# The default launch works with a prebuilt executable and no compiler.
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT

# Keep the caller's environment and the checkout's local.env out of the run.
checkout=$work/checkout
mkdir -p "$work/bin" "$work/home" "$checkout"/{scripts,profiles}
cp -- "$root/scripts/"{kc-run.sh,kc-env.sh,victory-proton.sh} "$checkout/scripts/"
cp -- "$root/profiles/default.env" "$checkout/profiles/"
printf 'KC_TEST_PROFILE=selected\n' > "$checkout/profiles/test.env"
git_dir=$(git -C "$root" rev-parse --absolute-git-dir)

touch "$work/victory.exe" "$work/title.exe"
cat > "$work/bin/umu-run" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$@" > "$LAUNCH_RECORD"
printf '%s\n' "${KC_TEST_PROFILE-unset}" > "$LAUNCH_RECORD.profile"
MOCK
printf '#!/usr/bin/env bash\nexit 1\n' > "$work/bin/nvidia-smi"
cp -- "$work/bin/nvidia-smi" "$work/bin/journalctl"
chmod +x "$work/bin/"*

isolated() {
    env -i HOME="$work/home" PATH="$work/bin:$PATH" LC_ALL=C \
        XDG_DATA_HOME="$work/data" XDG_CACHE_HOME="$work/cache" \
        GIT_DIR="$git_dir" GIT_WORK_TREE="$root" GIT_OPTIONAL_LOCKS=0 \
        VICTORY_EXE="$work/victory.exe" LAUNCH_RECORD="$work/launch" "$@"
}

runner=$checkout/scripts/kc-run.sh
run_dry() {
    isolated bash "$runner" "$@" --dry "$work/title.exe" > "$work/output" 2> "$work/warnings" || {
        cat "$work/warnings" "$work/output" >&2
        return 1
    }
    sed -n '1s/^run folder: //p' "$work/output"
}

run=$(run_dry)
windows_work=${work//\//\\}
printf '%s\n' "Z:$windows_work\\victory.exe" run "Z:$windows_work\\title.exe" > "$work/expected"
diff -u "$work/expected" "$work/launch"
grep -Fxq unset "$work/launch.profile"
grep -q 'LLVM-MinGW not found' "$work/warnings"
grep -q '^profile   default ' "$run/meta.txt"
test "$(sed -n '/^## profile$/{n;p;}' "$run/meta.txt")" = '(empty)'
grep -Fxq 'exit      0' "$run/meta.txt"

run=$(run_dry --profile test)
grep -Fxq selected "$work/launch.profile"
grep -q '^profile   test ' "$run/meta.txt"

status=0
isolated env LAUNCH_RECORD="$work/invalid-launch" bash "$runner" \
    --profile missing-test-profile --dry "$work/title.exe" > "$work/invalid" 2>&1 || status=$?
test "$status" -eq 1
grep -q 'no profile .*missing-test-profile\.env' "$work/invalid"
test ! -e "$work/invalid-launch"

# Check compiler discovery without running any compiler.
old=$work/home/.local/opt/llvm-mingw-20260101-ucrt-x86_64
new=$work/home/.local/opt/llvm-mingw-20260201-ucrt-x86_64
incomplete=$work/home/.local/opt/llvm-mingw-20260301-ucrt-x86_64
explicit="$work/explicit toolchain"
for toolchain in "$old" "$new" "$explicit"; do
    mkdir -p "$toolchain/bin"
    clang=$toolchain/bin/x86_64-w64-mingw32-clang
    printf '#!/usr/bin/env bash\nexit 1\n' > "$clang"
    chmod +x "$clang"
done
mkdir -p "$incomplete"

check_toolchain() {
    local expected=$1
    shift
    isolated env "$@" bash -euo pipefail -c '
        . "$1"
        test "$LLVM_MINGW" = "$2"
        test "$(command -v x86_64-w64-mingw32-clang)" = "$2/bin/x86_64-w64-mingw32-clang"
        test "$CARGO_TARGET_X86_64_PC_WINDOWS_GNULLVM_LINKER" = x86_64-w64-mingw32-clang
    ' bash "$checkout/scripts/kc-env.sh" "$expected"
}
check_toolchain "$new" LLVM_MINGW=
check_toolchain "$explicit" LLVM_MINGW="$explicit"
echo 'Default Proton run and LLVM-MinGW discovery checks passed.'
