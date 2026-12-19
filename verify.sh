#!/usr/bin/env bash
# Run from this repository or from the extracted portable distribution.
set -euo pipefail
export LC_ALL=C

skip_hash=false
case "${1:-}" in
    --skip-hash) skip_hash=true ;;
    '') ;;
    *) echo 'Usage: bash verify.sh [--skip-hash]' >&2; exit 2 ;;
esac
if (( $# > 1 )); then echo 'Usage: bash verify.sh [--skip-hash]' >&2; exit 2; fi

root=$(dirname "$(realpath "$0")")
if [[ -f "$root/dist/rattle-linux-x86_64.tar.xz" ]]; then
    root="$root/rattle"
fi
cd "$root"
if ! $skip_hash; then
    sha256sum --quiet -c SHA256SUMS
fi

tmp=$(mktemp -d "$root/.smoke.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
expected="Hello from Rattle. Sum of squares = 55"

cpus=$(nproc 2>/dev/null || echo 2)
dev_threads=1
rel_threads=$(( cpus > 1 ? cpus - 1 : 1 ))

check_build() {
    local mode=$1 out_file=$2 err_file=$3 output
    shift 3
    ./bin/rattlec "$@" examples/hello.rt -o "$tmp/$mode" 2>"$err_file"
    output=$("$tmp/$mode")
    if [[ $output != "$expected" ]]; then
        printf 'Unexpected %s output: %s\n' "$mode" "$output" >&2
        return 1
    fi
    printf '%s OK — %s\n' "$mode" "$output" >"$out_file"
}

./bin/rattlec --version

check_build Development "$tmp/dev.out" "$tmp/dev.err" --threads "$dev_threads" &
pid_dev=$!
check_build Release "$tmp/rel.out" "$tmp/rel.err" --release --threads "$rel_threads" &
pid_rel=$!

rc_dev=0
rc_rel=0
wait "$pid_dev" || rc_dev=$?
wait "$pid_rel" || rc_rel=$?

[[ -s "$tmp/dev.err" ]] && cat "$tmp/dev.err" >&2
[[ -s "$tmp/dev.out" ]] && cat "$tmp/dev.out"
[[ -s "$tmp/rel.err" ]] && cat "$tmp/rel.err" >&2
[[ -s "$tmp/rel.out" ]] && cat "$tmp/rel.out"

if (( rc_dev != 0 || rc_rel != 0 )); then
    exit 1
fi
