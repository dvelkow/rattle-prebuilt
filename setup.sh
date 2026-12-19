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
if [[ -r /proc/cpuinfo ]] && ! grep -qw avx2 /proc/cpuinfo; then
    die 'AVX2 is missing. This build requires x86-64-v3. Check CPU exposure if using a VM.'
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
if [[ ! -e rattle && ! -L rattle ]]; then
    stage=$(mktemp -d "$root/.unpack.XXXXXXXX")
    trap 'rm -rf -- "$stage"' EXIT
    tar -xJf "$archive" --no-same-owner -C "$stage"
    (cd "$stage/rattle" && sha256sum --quiet -c "$root/dist/files.sha256") ||
        die 'Unpacked files failed verification.'
    # Publish a complete directory. Another first run may have finished first.
    mv -Tn "$stage/rattle" "$root/rattle"
fi
[[ -d rattle && ! -L rattle ]] && cmp -s dist/files.sha256 rattle/SHA256SUMS ||
    die 'Existing rattle/ differs from this release. Move it aside and retry.'
[[ -x rattle/bin/rattle && -x rattle/bin/rattlec ]] ||
    die 'Cannot execute the compiler. Check directory permissions or move the checkout off a noexec mount.'
bash verify.sh || die 'Toolchain check failed. Check the files, available memory and CPU support for x86-64-v3.'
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
