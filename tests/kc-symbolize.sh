#!/usr/bin/env bash
# Crash log symbolization with a synthetic log and stand-ins for LLVM.
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
symbolize=$root/scripts/kc-symbolize.sh
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work/bin" "$work/build with spaces"
exe="$work/build with spaces/victory.exe"
touch "$exe"
printf '#!%s\n' "$(command -v bash)" > "$work/bin/llvm-objdump"
cat >> "$work/bin/llvm-objdump" <<'EOF'
printf 'ImageBase               0000000140000000\n'
EOF
printf '#!%s\n' "$(command -v bash)" > "$work/bin/llvm-symbolizer"
cat >> "$work/bin/llvm-symbolizer" <<'EOF'
set -euo pipefail
[[ $# == 5 && $1 == "--obj=$TEST_EXE" && $2 == --demangle && $3 == --no-inlines ]]
[[ $4 == 0x140000010 && $5 == 0x140000020 ]]
printf 'first_frame\n/build/crates/example/src/lib.rs:10:2\n\n'
if [[ ${FAIL_SYMBOLIZER:-0} == 1 ]]; then
    echo 'synthetic symbolizer failure' >&2
    exit 42
fi
printf 'second_frame\n/build/apps/example/src/main.rs:20:4\n\n'
EOF
chmod +x "$work/bin/llvm-objdump" "$work/bin/llvm-symbolizer"
export PATH="$work/bin:$PATH" TEST_EXE="$exe"
unset FAIL_SYMBOLIZER

cat > "$work/input" <<'EOF'
victory.exe+0x20
other.dll+0x10
victory.exe+0x10
victory.exe+0x20
EOF
cat > "$work/expected" <<'EOF'
victory.exe+0x20 = second_frame (apps/example/src/main.rs:20:4)
other.dll+0x10
victory.exe+0x10 = first_frame (crates/example/src/lib.rs:10:2)
victory.exe+0x20 = second_frame (apps/example/src/main.rs:20:4)
EOF
bash "$symbolize" "$exe" < "$work/input" > "$work/output"
diff -u "$work/expected" "$work/output"

status=0
FAIL_SYMBOLIZER=1 bash "$symbolize" "$exe" < "$work/input" > "$work/output" 2> "$work/error" || status=$?
if [[ $status != 42 ]]; then
    echo "expected symbolizer exit 42, got $status" >&2
    exit 1
fi
test ! -s "$work/output"
grep -Fxq 'synthetic symbolizer failure' "$work/error"

# A log with no Victory frames can be copied without calling the symbolizer.
printf 'other.dll+0x10\n' > "$work/input"
FAIL_SYMBOLIZER=1 bash "$symbolize" "$exe" < "$work/input" > "$work/output"
diff -u "$work/input" "$work/output"
echo 'Crash log symbolizer checks passed.'
