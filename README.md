# Moil

This repository develops a Moislang compiler written in Mois. The compiler is the only public piece of the project; the source of the compiler and of its runtime stays in `.moi` and evolves through bootstrap stages.

For a complete development environment, use the [Moi SDK](docs/workflows/releases.md#moi-sdk-format-v1)
when available. Extract it to a fresh directory and add `moi/bin` to PATH
to use `moil` and `mpkg` together. The [quick start](https://github.com/moislang/packaging/blob/main/sdk.md)
includes Windows PowerShell and POSIX shell examples.

For standalone Moil, extract the entire CLI archive. Keep the launcher beside its versioned
`moil-dist` directory so it can find the [standard library](docs/workflows/releases.md#using-the-bundled-library).
[Moil](https://github.com/moislang/moil) owns the compiler and library.
[Packaging](https://github.com/moislang/packaging) owns SDK assembly and
installer assets. [mpkg](https://github.com/moislang/mpkg) is the package
manager. [Registry](https://github.com/moislang/registry) serves packages
and handles reviewed publication.

See [Using mpkg with Moil](docs/package-registry.md) for workspace commands,
the preview registry, dependency lock and offline builds.

## Inspect the CLI

These commands work outside a project with a compiler built from this revision.

```sh
moil --version
moil --help
moil help build
moil check -h
moil --list-targets
```

`--version`, `-v` and `-V` print a single line such as `moil 0.0.0-dev`.
Release builds include the full version, including any preview suffix.
`help`, `-h` and `--help` show general usage. For `build`, `check`, `run`,
`test`, `index`, `analyze` and `bundle`, use `moil help <command>` or append
`--help` or `-h` to the command. The installed POSIX driver provides bundling.

`--list-targets` prints one assembly triple per line for `build --emit-asm`.
Local linking depends on the host and its tools. WebAssembly uses `--wasm`.
Help and version queries exit with 0. Invalid options exit with 2 and
compilation failures with 1. Use `./` before filenames starting with a dash.
`moil run Main.moi --version` passes `--version` to Main and returns its exit status.

## Run tests in the VM

From the checkout root, use a compiler built from this revision.

```sh
moil test
moil test --list
moil test --coverage --report json
moil test --report junit > results.xml
moil test bootstrap/fixtures/projects/portableBlocks/portableBlocks.test.moi --filter "short writes" --report json
```

See [test discovery, fixtures and reporting](docs/architecture/library-foundations.md#running-tests)
for the manifest format, exit codes and platform support.
The installed POSIX driver also supports `moil test --native`. PowerShell
uses the packaged `moil.ps1` driver for automatic discovery on Windows.

## Precompile to WebAssembly

```sh
moil build bootstrap/fixtures/WebAssemblyScalar.moi --wasm -o scalar.wasm
```

See [standalone WebAssembly](docs/webassembly.md) for the supported Moi subset
and [runtime modules](docs/runtime-modules.md) for environment, process
arguments and file access on the VM and native host.

## Build a native executable

With the self-hosted native CLI installed, run these commands from your project.

```sh
moil build Main.moi --native -o app
./app
```

Without `-o`, this creates `./Main`. The driver uses the project resolver,
including `--root-package` and `moislang.properties`, then assembles and links
in a temporary directory beside the output. A failed build preserves the
previous executable. The resulting program runs without Moil or its source tree.

- On Apple Silicon, install the Xcode command line tools for `clang`.
- On Linux AArch64 and x86-64 (preview), install GNU binutils for `as` and `ld`.
- For cross-target assembly, use
  `moil build Main.moi --emit-asm aarch64-unknown-linux-gnu -o app.s`.
- For portable bytecode, use `moil build Main.moi -o app.mlbc` and
  `moil app.mlbc run`. See `moil --help` for entry forms and options.
- To ship an existing image with the matching VM, run
  `moil bundle app.mlbc -o app-dist` and copy the entire directory.
  Start it with `./app-dist/run`. The destination needs the same OS and
  CPU architecture as the bundled VM and a POSIX shell. No installed
  Moil is needed. Older standalone VMs still reject unknown host calls.

To install this driver from a native compiler build, run
`make install-native-cli PREFIX="$HOME/.local"`. It installs the POSIX driver,
compiler core and matching runtime under the same prefix. The default core is
`build/bootstrap/compiler-native-stage2`. Override `MOIL_NATIVE_CORE` to use
another self-hosted build of this revision. Run `make test-native-cli` to
test a staged installation. The bootstrap VM archives have a separate build.

## Start here

1. [Architecture overview](docs/architecture/overview.md)
2. [Incremental roadmap](docs/roadmap/stages.md)
3. [Architecture decisions](docs/decisions/README.md)
4. [Contribution rules](.claude/rules/architecture.md)
5. Skill [bootstrap-incremental](.claude/skills/bootstrap-incremental/SKILL.md)
6. [Development workflow](docs/workflows/development.md)
7. [Compiler bibliography](docs/research/compiler-literature.md)
8. Claude Code subagents in `.claude/agents/`
9. [Current compiler subset](docs/roadmap/subset.md)
10. [Feature specifications](docs/specs/README.md)
11. [Maturity goals and measured IR coverage](docs/roadmap/maturity.md)

## Principles

- Each compiler compiles the next revision: the first seed does not have to understand the whole language.
- The compiler is written in Moislang; assembly is limited to unavoidable system interfaces and to the initial seed where the host language is not enough.
- Capabilities of the installed `moil` are assumptions to measure with reproducible probes, never facts assumed by the plan.
- Reference compiler comparisons are recorded as evidence; this checkout remains the implementation source.
- C/C++ is not used to implement the compiler in this repository. The installed `moil` is only the transitional root of the initial bootstrap.
- Self-hosting, fixed point, reproducibility and DDC are distinct claims, each with its own evidence.

## Current bootstrap

`bootstrap/src/` holds the compiler and its I/O module in Mois; `bootstrap/runtime/` holds the native runtime in Mois, one type per responsibility; `bootstrap/library/` groups algorithms and collection aggregates into domain packages. See the [library domain model](docs/architecture/library-domains.md). `make bootstrap-build` stages `bootstrap/src/` and the root-compatible library modules into `build/bootstrap/root-project/` while preserving package folders, then produces `build/bootstrap/mois-bootstrap`. Run that binary with:

Executable sources must declare exactly one top-level, zero-argument `func main`; imported files cannot declare another entry point.

- `<input.moi> <output.mlbc>` to compile;
- `<image.mlbc>` to validate an image's structure;
- `<image.mlbc> run [args...]` to execute an image on the SnBC executor written in Mois;
- `<input.moi> <output.s> --target <triple>` (or the older `native [<triple>]`, also `native --target <triple>`) to generate native assembly for the program and Mois runtime. The triple selects the executable format: `aarch64-apple-darwin` emits Mach-O (the default when no triple is given) and `aarch64-unknown-linux-gnu` emits ELF with a Linux syscall runtime. `x86_64-unknown-linux-gnu` emits static Linux ELF assembly in preview. There is no Windows native format. A malformed command line exits with status 2 and the usage text.
- In `make`, `NATIVE_TARGET=<triple>` selects the native build: `make bootstrap-native-target NATIVE_TARGET=aarch64-unknown-linux-gnu` builds and runs the native fixtures and builds the compiler itself as a native executable for that target (`build/bootstrap/native-<triple>/snl`, checked by a stage 2 = stage 3 assembly fixed point). It needs the target's `as`/`ld`, so run it on a matching host or through `make bootstrap-cli-linux-aarch64`, which emits on the host and assembles and runs in a Linux ARM64 container that has no `moil`. `make bootstrap-target-cli` checks every command-line form and format marker without assembling, so it runs on any host. In CI, `gh workflow run platform-cli.yml -f native_target=<triple|all|none>` chooses which native builds run.

Tagged releases publish `moil` CLI archives for Linux x86_64, macOS x86_64 and ARM64, and Windows x86_64 and ARM64. Extract the entire archive from GitHub Releases. New packages include the CLI, [versioned standard library and manifest](docs/workflows/releases.md#using-the-bundled-library), license, supported subset and known limitations. These packages use the bootstrap VM and do not imply native-backend support for every target. Windows x86_64 also gets an MSI, prepared for winget as `Moislang.Compiler` ([ADR-0010](docs/decisions/ADR-0010-windows-msi-and-winget.md), proposed). Once a release is published and accepted by winget, install it with `winget install Moislang.Compiler`; the MSI installs `moil.exe` in `%ProgramFiles%\Moislang\Compiler\bin` and adds it to `PATH`. `.github/workflows/release-windows.yml` builds, installs, runs and uninstalls the MSI when the pinned packaging revision changes; a `vX.Y.Z[-pre]` tag attaches it to the release and submits it to winget only when the `WINGET_TOKEN` secret is configured.

The installers select the newest published GitHub release with both the CLI archive and its SHA-256 file for your OS and architecture. They skip incomplete uploads, including releases with only an MSI. An explicit `MOIL_VERSION` pin always requests that exact version. A checksum mismatch stops installation.

```sh
curl -fsSL https://raw.githubusercontent.com/moislang/moil/master/scripts/install.sh | sh
```

On Windows PowerShell:

```powershell
irm https://raw.githubusercontent.com/moislang/moil/master/scripts/install.ps1 | iex
```

Unix installs to `~/.local/bin` by default; Windows installs to `%LOCALAPPDATA%\Moislang\bin` and adds that directory to the user `PATH`. Set `MOIL_VERSION` to pin a release or `MOIL_INSTALL_DIR` to choose another directory. Start with `moil --help`. Linux ARM64 packages are not published yet.

`make bootstrap-fixed-point` builds the multi-file project, compiles its own sources through `ProjectCommand.selfBuild`, and compares two consecutive SnBC images with `moil run-mlbc`. That comparison is not DDC. The project layer joins the resolved closure. `SourceJoin.moi` appends the native runtime for the two-file native CLI and is not the self-build path. The Mois executor runs the compiler's own image (`make bootstrap-vm-self`). `make bootstrap-native-self` builds the compiler as a native executable and checks two successive assembly fixed points. `make bootstrap-seed-fixed-point` runs the committed SnBC seed (`bootstrap/seed/compiler.mlbc`) with `moil run-mlbc` only, checks the fixed point of that chain and compares its first stage with the `moil build` path ([ADR-0009](docs/decisions/ADR-0009-committed-snbc-seed.md), proposed). The compiler CLI still comes from `moil build`, and the seed chain still runs on the `moil` C VM; native assembly and linking use the host `as`/`ld`. Implemented native emitters are `aarch64-apple-darwin` and `aarch64-unknown-linux-gnu`. The compiler is not a drop-in replacement for `moisc`. See [ADR-0005](docs/decisions/ADR-0005-native-backend.md), the [evidence log](docs/roadmap/evidence.md), and the [subset matrix](docs/roadmap/subset.md).
