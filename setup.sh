#!/usr/bin/env bash
# Verify and unpack the pinned binaries. No downloads, shell profile edits or sudo.
set -euo pipefail
export LC_ALL=C
die() { printf 'Rattle setup: %s\n' "$*" >&2; exit 1; }
usage() {
    echo 'Usage: bash setup.sh [--install]'
    echo 'With --install, also link rattle and rattlec into ~/.local/bin without replacing existing commands.'
}
install=false
case "${1:-}" in
    --install) install=true ;;
    -h|--help) usage; exit 0 ;;
    '') ;;
    *) usage >&2; exit 2 ;;
esac
if (( $# > 1 )); then usage >&2; exit 2; fi

[[ $(uname -s) == Linux && $(uname -m) == x86_64 ]] ||
    die 'This package needs x86-64 Linux. Use a compatible Linux host.'
if [[ -r /proc/cpuinfo ]]; then
    cpu_flags=$(grep -m1 '^flags[[:space:]]*:' /proc/cpuinfo || true)
    cpu_flags=" ${cpu_flags#*:} "
    for feat in avx avx2 bmi1 bmi2 cx16 f16c fma lahf_lm movbe popcnt sse4_1 sse4_2 ssse3 xsave; do
        [[ $cpu_flags == *" $feat "* ]] ||
            die "CPU feature '$feat' is missing. This build requires x86-64-v3. Check CPU exposure if using a VM."
    done
    [[ $cpu_flags == *" abm "* || $cpu_flags == *" lzcnt "* ]] ||
        die "CPU feature 'lzcnt/abm' is missing. This build requires x86-64-v3. Check CPU exposure if using a VM."
fi
for tool in realpath dirname sha256sum tar xz mktemp cmp; do
    command -v "$tool" >/dev/null || die "Missing $tool. Install GNU coreutils, diffutils, tar and xz-utils (or xz)."
done
root=$(dirname "$(realpath "$0")")
cd "$root"
[[ $root != *,* ]] || die 'Move this checkout to a path without commas.'
archive=dist/rattle-linux-x86_64.tar.xz
printf 'Checking Rattle package…\n'
sha256sum --quiet -c SHA256SUMS || die 'Package integrity check failed. Get a fresh copy.'

verified_fresh=false
if [[ ! -e rattle && ! -L rattle ]]; then
    stage=$(mktemp -d "$root/.unpack.XXXXXXXX")
    trap 'rm -rf -- "$stage"' EXIT
    xz -dc "$archive" | tar -x --no-same-owner -C "$stage"
    (cd "$stage/rattle" && sha256sum --quiet -c "$root/dist/files.sha256") ||
        die 'Unpacked files failed verification.'
    # Publish a complete directory. Only the winner of atomic publication (whose staged
    # directory was actually moved out) skips re-hashing; GNU mv -Tn returns 0 on EEXIST.
    mv -Tn "$stage/rattle" "$root/rattle" 2>/dev/null || true
    if [[ ! -e $stage/rattle ]]; then
        verified_fresh=true
    fi
fi
[[ -d rattle && ! -L rattle ]] && cmp -s dist/files.sha256 rattle/SHA256SUMS ||
    die 'Existing rattle/ differs from this release. Move it aside and retry.'
[[ -x rattle/bin/rattle && -x rattle/bin/rattlec ]] ||
    die 'Cannot execute the compiler. Check directory permissions or move the checkout off a noexec mount.'

if $verified_fresh; then
    bash verify.sh --skip-hash || die 'Toolchain check failed. Check the files, available memory and CPU support for x86-64-v3.'
else
    bash verify.sh || die 'Toolchain check failed. Check the files, available memory and CPU support for x86-64-v3.'
fi

# Some ZIP extractors lose executable permissions on the outer scripts.
chmod u+x bin/rattle bin/rattlec setup.sh verify.sh
printf 'Ready. Try ./bin/rattlec examples/hello.rt -o ./hello && ./hello\n'

if $install; then
    dest=${HOME:?Set HOME to use --install}/.local/bin
    mkdir -p "$dest"
    for tool in rattle rattlec; do
        link=$dest/$tool
        if [[ -e $link || -L $link ]]; then
            [[ -L $link && $link -ef $root/rattle/bin/$tool ]] ||
                die "Leaving existing $link alone. Use the checkout's bin/ directly."
        fi
    done
    for tool in rattle rattlec; do
        if [[ ! -L $dest/$tool ]]; then
            ln -sT "$root/rattle/bin/$tool" "$dest/$tool"
        fi
    done
    printf 'Linked rattle and rattlec in %s. Keep this checkout in place.\n' "$dest"
    if [[ :$PATH: != *":$dest:"* ]]; then
        echo 'To use them in this shell, run  export PATH="$HOME/.local/bin:$PATH"'
    fi
fi
