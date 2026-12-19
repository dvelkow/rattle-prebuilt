#!/usr/bin/env bash
# Run from this repository or from the extracted portable distribution.
set -euo pipefail
export LC_ALL=C
root=$(dirname "$(realpath "$0")")
if [[ -f "$root/dist/rattle-linux-x86_64.tar.xz" ]]; then
    root="$root/rattle"
fi
cd "$root"
sha256sum --quiet -c SHA256SUMS
tmp=$(mktemp -d "$root/.smoke.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
expected="Hello from Rattle. Sum of squares = 55"
check_build() {
    local mode=$1 output
    shift
    ./bin/rattlec "$@" examples/hello.rt -o "$tmp/$mode"
    output=$("$tmp/$mode")
    if [[ $output != "$expected" ]]; then
        printf 'Unexpected %s output: %s\n' "$mode" "$output" >&2
        exit 1
    fi
    printf '%s OK — %s\n' "$mode" "$output"
}
./bin/rattlec --version
check_build Development
check_build Release --release
