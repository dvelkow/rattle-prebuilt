# Rattle prebuilt for Linux x86-64

Compile a `.rt` file without building the compiler. This unofficial package includes [Anthropic's Rattle preview](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56) and all seven precompiled standard library crates. After the download, setup and compilation work offline.

**For trusted experiments only.** The `rattlec` helper skips proofs, including memory safety. Anthropic [warns against deployment and untrusted code](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/README.md#security-considerations).

## Quick start

Use **x86-64 Linux with x86-64-v3 (AVX2, BMI1/2, FMA, F16C, MOVBE, POPCNT)**, Bash, GNU coreutils, grep, cmp, tar and xz. Allow about 200 MiB for a Git checkout and the unpacked files. No Rust, Cargo, Bazel, C compiler, Git LFS or administrator access is needed.

```bash
git clone --depth 1 https://github.com/dvelkow/rattle-prebuilt.git
cd rattle-prebuilt
bash setup.sh
```

Setup checks the archive and extracted files, then compiles and runs [hello.rt](examples/hello.rt) in both development and release modes. Look for both lines below. The compiler's message about skipping proofs is expected.

```text
Development OK — Hello from Rattle. Sum of squares = 55
Release OK — Hello from Rattle. Sum of squares = 55
```

To use this checkout from another project, add its tools to the current shell or use their absolute paths.

```bash
export PATH="$PWD/bin:$PATH"
rattlec --release examples/hello.rt -o ./hello
./hello
```

For persistent commands, run `bash setup.sh --install` from the checkout. This creates links in `~/.local/bin` without replacing existing commands or editing shell configuration. Keep the checkout in place and make sure that directory is on your PATH.

## Without Git

Download the [portable archive](https://github.com/dvelkow/rattle-prebuilt/releases/download/preview-3237c149/rattle-linux-x86_64.tar.xz) and its [checksum](https://github.com/dvelkow/rattle-prebuilt/releases/download/preview-3237c149/rattle-linux-x86_64.tar.xz.sha256) into an empty directory.

```bash
sha256sum -c rattle-linux-x86_64.tar.xz.sha256
tar -xJf rattle-linux-x86_64.tar.xz
cd rattle
bash verify.sh
export PATH="$PWD/bin:$PATH"
```

## Write a program

Start with a copy of `examples/hello.rt`. Keep your own sources outside the extracted `rattle/` directory. From a project with `main.rt`, choose a mode.

| Command | Behavior |
| --- | --- |
| `rattlec main.rt -o ./app` | Development build. Run it with `./app`. |
| `rattlec --release main.rt -o ./app` | Optimize with `-O3`. |
| `rattlec --release --whole-program main.rt -o ./app` | Optimize all crates as one unit with `-O3`. |
| `rattlec --watch main.rt -o ./app` | Rebuild on saved changes. Wait for `ok` before running. |
| `rattlec --incremental main.rt -o ./app` | Rebuild on Enter. Ctrl-D ends the session. |
| `rattlec --help` | Show all driver options (`--threads`, `--fuel`, `--no-fallback`, `--no-debug-assertions`). |
| `rattle --help` | Show the raw compiler interface. |

The [driver](bin/rattlec) handles a single application crate named `app` with direct dependencies on `core` and `std`. It supplies the other library inputs automatically. Use a separate output path. Avoid commas in paths because the compiler uses them as separators. For multiple crates, use the raw compiler with the [upstream syntax](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/README.md#building-without-proofs) and the bundled interfaces in `rattle/lib/` (or `lib/` inside the portable distribution).

The [language guide](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/GUIDE.md) and [reference](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/docs/REFERENCE.md) match this build. Proof workflows require additional files from the upstream tree. This package provides the compiler and libraries for ordinary builds.

## If setup fails

- **Missing x86-64-v3 feature or illegal instruction** — Use an x86-64-v3 Linux machine. If running in a VM, check the guest CPU features.
- **Permission denied** — Run `bash setup.sh` from a writable checkout on a filesystem that permits executables.
- **Missing xz or cmp** — The usual package names are `xz-utils` (or `xz`) and `diffutils`.
- **Checksum mismatch** — Stop. Get a fresh copy in a new directory. If you have an older `rattle/` directory, preserve it separately before unpacking a new version.

## Build and attribution

This is an independent distribution of upstream revision [3237c149](https://github.com/anthropics/rattle/commit/3237c1496bb7566637d2bacf51c67d8c984d4e56) with unmodified upstream Rattle and AnTT sources (`tracked_source_diff: false`). The foreign AnTT/musl image is built with the pinned Rust nightly (`1.99.0-nightly`, `d453bdd8f`), `-C target-cpu=x86-64-v3`, fat LTO, safe ICF, upstream LLVM pass exclusions and safety checks preserved, `-Os` for cold elaborator/tactics crates, `-O3` for hot kernel/runtime crates, and stripped before `rattle link --image`. The Rattle compiler crates are compiled at `-O3` with the upstream profile across two consecutive self-hosted stages that match byte-for-byte across all 838 files. The installer, convenience driver, test and example are packaging additions.

[bootstrap.json](bootstrap.json) records the exact build flags and hashes. [SHA256SUMS](SHA256SUMS) checks the package and [dist/files.sha256](dist/files.sha256) lists the extracted files. These checks detect file changes. They do not prove compiler correctness or authenticate an untrusted download. To build independently, see the [pinned bootstrap instructions](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/rattle/README.md#building-from-source).

Rattle is copyright Anthropic PBC. See [LICENSE](LICENSE), [NOTICE](NOTICE) and the [third-party license and credit files](third-party-notices.tar.xz). This package is independent of Anthropic.
