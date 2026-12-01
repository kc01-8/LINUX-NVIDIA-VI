#!/usr/bin/env bash
# Exercise the Xid watchdog with a fake journal and systemd scope.
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
mkdir -p "$work/bin" "$work/repo/scripts" "$work/repo/profiles"
cp -- "$root/scripts/kc-run.sh" "$work/repo/scripts/"
touch "$work/repo/profiles/default.env" "$work/title.exe"

printf '#!%s\n' "$(command -v bash)" > "$work/bin/mock"
cat >> "$work/bin/mock" <<'EOF'
set -euo pipefail
case ${0##*/} in
    git)
        case $3 in
            rev-parse) echo synthetic ;;
            status|diff) ;;
            *) exit 2 ;;
        esac ;;
    nvidia-smi) exit 1 ;;
    journalctl)
        [[ $TEST_CAPTURE == xid ]] || exit 1
        if [[ $1 == -kf ]]; then
            echo 'Jan 01 00:00:00 host kernel: NVRM: Xid (PCI:0000:01:00): 109'
            touch "$TEST_STATE/journal-ready"
        fi ;;
    systemctl)
        case $2 in
            show)
                if [[ $TEST_CAPTURE == xid ]]; then
                    until [[ -f $TEST_STATE/journal-ready ]]; do sleep 0.01; done
                fi
                if [[ -f $TEST_STATE/first-poll ]]; then
                    touch "$TEST_STATE/second-poll"
                fi
                touch "$TEST_STATE/first-poll"
                echo / ;;
            kill) touch "$TEST_STATE/killed" ;;
            *) exit 2 ;;
        esac ;;
    systemd-run)
        # Wait for a kill or for the watchdog to complete a poll and start another.
        until [[ -f $TEST_STATE/killed || -f $TEST_STATE/second-poll ]]; do sleep 0.01; done
        [[ ! -f $TEST_STATE/killed ]] || exit 137 ;;
esac
EOF
chmod +x "$work/bin/mock"
for command in git nvidia-smi journalctl systemctl systemd-run; do
    ln -s mock "$work/bin/$command"
done

export PATH="$work/bin:$PATH"
export WINEPREFIX="$work/prefix" VICTORY_EXE='' VICTORY_DXC='C:\synthetic'
for capture in unreadable xid; do
    export TEST_CAPTURE=$capture TEST_STATE=$work/$capture XDG_DATA_HOME=$work/$capture/data
    mkdir -p "$TEST_STATE"
    status=0
    timeout 20 bash "$work/repo/scripts/kc-run.sh" --dry --watchdog "$work/title.exe" \
        > "$TEST_STATE/output" 2>&1 || status=$?
    expected=0
    if [[ $capture == xid ]]; then expected=137; fi
    if [[ $status != "$expected" ]]; then
        cat "$TEST_STATE/output" >&2
        printf 'Watchdog case %s returned %s, expected %s.\n' "$capture" "$status" "$expected" >&2
        exit 1
    fi
    if [[ $capture == unreadable ]]; then
        test -f "$TEST_STATE/second-poll"
        test ! -e "$TEST_STATE/killed"
        grep -Fxq 'kernel log not readable by this user; no Xid capture' \
            "$XDG_DATA_HOME"/victory/runs/*/xid.log
    else
        test -f "$TEST_STATE/killed"
        test ! -e "$TEST_STATE/second-poll"
        grep -Fq 'NVRM: Xid (PCI:0000:01:00): 109' "$TEST_STATE/output"
    fi
done
echo 'kc-run watchdog checks passed.'
