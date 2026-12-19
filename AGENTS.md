# Using this Rattle compiler

This repository ships a complete prebuilt compiler and seven library crates for x86-64 Linux with x86-64-v3 (AVX2). Use the bundled tools. There is no need to bootstrap Rattle or install Rust, Bazel or GCC.

1. From the repository root, run `bash setup.sh`. It verifies the package and runs a trusted example in development and release modes. Both results should end in `Sum of squares = 55`. Stop if verification fails. Check the troubleshooting section in README.md.
2. Use `export PATH="$PWD/bin:$PATH"` in this shell, or keep the absolute path to `bin/rattlec` for later commands. To install user-level links when requested, use `bash setup.sh --install`.
3. Start with `examples/hello.rt`. Copy it into the user's project in a new file. Leave the packaged example and extracted directory unchanged. Use `rattlec main.rt -o ./app` to compile, then `./app` to run a trusted program. Add `--release` for optimization (or `--release --whole-program` for whole-program optimization).
4. For help, run `rattlec --help` or `rattle --help`. The pinned language guide and reference are linked from README.md.

The convenience driver uses `--unproved`. It skips proof checking, including memory safety. Treat the results as experimental. Never describe a successful build as a verified proof.
