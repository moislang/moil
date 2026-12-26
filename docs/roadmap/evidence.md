# Evidence log

This file started with no technical results. Entries must record observed facts, not goals.

## 2026-12-26 — Contextual multiplication (#68 and #69)

On top of `a88d3ab`, the Windows x86-64 VM returned 42 for primitive64
and the expanded primitiveWide fixture. An annotated int128 product
preserved twice INT64_MAX and the unannotated control wrapped to -2.
The matrix also covers narrowing loss in floating products, unsigned
assignment, array elements, arguments and WideProducts return types.

The signed-to-unsigned wide product failed with MOISL4008. A separate
check of the failing macOS resultMatch example on Windows restored
MOISL1003 for the reserved word while retaining MOISL4047 for negative
uint and overflowing int8 literals. The analysis fixture passed the
bootstrap project type check.

## 2026-12-26 — Numeric primitives (#68 and #69)

The compiler built from the changes on top of `486fe9d` ran the
`primitive64` and `primitiveWide` fixtures on the Windows x86-64 VM
with exit 42. The Linux x86-64 assembly for the 64-bit arithmetic
fixture assembled and exited 42. The negative matrix rejected all
12 invalid programs. Eleven produced MOISL4047, including a negative
uint argument, a negative array element, int8 overflow and UINT256_MAX
plus one. The mixed integer and floating expression produced MOISL4008.
The tests run from `scripts/test-host-apis.sh`.

The contract and remaining limits are in [the numeric subset](subset.md#numeric-primitives).
The original Float64 library tests remain useful for its software kernel.
The wider floating tests check exact differences above the precision of
binary64, not exhaustive conformance or ABI interoperability.

## 2026-12-26 — Numeric library and database providers (#68, #69, #181)

The Windows VM ran `numbers64`, `databaseDrivers` and `databaseContracts`
with exit status 42. A separate local comparison checked 160 binary64
arithmetic results against JavaScript Number and DataView. The packaged
mock driver ran offline after a local mpkg install.

```moi
import moilang.library.math.Int64
import moilang.library.math.Float64

func main(): int {
    let sum = Int64.add(40, 2)
    let ratio = Float64.fromInt64(3).divide(Float64.fromInt64(2))
    if ratio.toInt64().valueOr(0) != 1 { return 1 }
    return sum.valueOr(0)
}
```

`Int64` checks arithmetic on primitive `int64`. Overflow and integer division
by zero return None. `Float64` is a software binary64 class with explicit
operations and raw bit conversion. Conversion to int64 truncates toward zero
and rejects nonfinite and out-of-range values. Native lowercase `float64`
syntax and floating literals are outside this library change.

## 2026-12-24 — Test drivers and writer compatibility ([#178](https://github.com/moislang/moil/issues/178))

The continuation of #177 used the same base revision `b55c1d0`.
Windows x86-64 ran 10 files, 42 tests and 391 successful assertions with
`moil test --coverage --report json`. The PowerShell 7 driver found the
portableBlocks suite without a manifest. It reported 3066 distinct executed
instructions out of 4473 decoded in that program and 47 passing assertions.
The CLI suite passed from source and bytecode, including XML pass and failure
cases, guest output isolation, discovery order and bytecode coverage bounds.
The library harness ran 35 projects in three batches with 107 expected
compiler rejections. All checks passed.

The installed-layout POSIX driver used an emulated ARM64 compiler with
Linux x86-64 host assembly and linking in a network-disabled container.
The exact selection in TestCommandProbe returned 0. The intentionally
failing case returned 1. Separately, Linux ARM64 executables for portableBlocks,
portableText and suiteContracts returned 42 under emulation. Their reported
peaks were 3648, 3808 and 10176 bytes respectively, all with zero live bytes
and blocks after execution. MSI installation and macOS remain CI checks.

The Windows bootstrap fixed point completed on 2026-12-25. Both stages
produced byte-identical images with SHA-256
`9d9b952d322289f1d76065e6d8480b87ff206cb6666c3bd1e0492343b8f2302c`.

## 2026-12-24 — Portable tests and streams ([#177](https://github.com/moislang/moil/issues/177))

Working tree based on `b55c1d0c3fd1dfc37344a38db72f7c44bf5b6307`.
The Windows x86-64 VM ran the [root manifest](../../tests.list) with
`moil test --report json`. All 10 files, 42 cases and 385 assertions passed.
The three new projects account for 7 cases and 74 assertions. The guide's
`math/addition` example passed with the exact filter.

The seven cases of `cliOptions.test.moi` passed from source and bytecode
via `sh scripts/test-cli-options.sh <cli> 0.0.0-dev`. They exercised a CRLF
manifest in reverse order, case selection with a failing prefix collision,
an unmatched filter, a failing assertion, malformed options, duplicate and
parent paths and a compilation error. The suite parsed JSON in Moi.
The library harness `sh scripts/test-library-contracts.sh <cli>` passed
35 consumer projects and 107 compiler rejection checks.

Windows emitted Linux ARM64 assembly for the following test programs.
Clang and ld.lld produced static executables. Under Linux ARM64 emulation
with `MOIS_MEMORY_REPORT=1`, all returned 42 with zero live blocks and bytes.

| Project | Cases | Assertions | Peak bytes |
| --- | ---: | ---: | ---: |
| portableBlocks | 3 | 42 | 2432 |
| portableText | 2 | 21 | 3296 |
| suiteContracts | 2 | 11 | 8928 |

The Linux ARM64 compiler also discovered two files without a manifest,
ran the exact selection in each and listed alpha before zeta in JSON.
The Windows bootstrap uses an explicit file or manifest. The CLI executes
test programs in its VM. Native parity was checked separately.

The final Windows build passed the staged project check and
`bootstrap-fixed-point`. Stage 1 and 2 had identical 682211-byte images
with SHA-256 `e51530139dd1806af222d6d9c12b3305bb88342a2079efe827e57a059f0b8844`.
The Python architecture checks were omitted. Test assertions ran in Moi.

## 2026-12-24 — CLI queries and command help ([#90](https://github.com/moislang/moil/issues/90))

Working tree based on `c512a77cf410a1d69c81c816c4d6675f600e56be`.
The Windows x86-64 bootstrap passed `bootstrap-check`, `bootstrap-smoke`,
`bootstrap-project` and `bootstrap-fixed-point`. The final stage 1 and 2
SnBC images both had SHA-256
`27e501a69d206fcf8fcb3ebb79c20b2924774e6fafa0a3b8452b02e773a487ca`.
An earlier comparison overlapped edits to the CLI sources and was discarded.
The three assembly selection forms produced identical output for each of
Darwin ARM64, Linux ARM64 and Linux x86-64.

The six Moi tests in `cliOptions.test.moi` passed from source and bytecode.
Run `make bootstrap-cli-options MOIL_BUILD_VERSION=1.2.3-preview.7` or
`sh scripts/test-cli-options.sh <cli> <expected-version>` for an existing build.
The tests cover version aliases, general and per-command help, target triples,
argument forwarding and the distinction between usage and compilation errors.
Passing an incorrect expected version failed the named version test.

Windows runs used a development build and a locally unpacked test ZIP.
The Linux ARM64 build used `bootstrap-native-self-emit` with
`NATIVE_TARGET=aarch64-unknown-linux-gnu`, Clang and ld.lld. The same suite
passed under emulation against the locally unpacked test tarball and the
POSIX launcher. Both test archives used `1.2.3-preview.7`. No release was
published. The installed MSI and full native linker suite remain CI checks.

## 2026-12-24 - Typed parser tokens ([#171](https://github.com/moislang/moil/issues/171))

Based on `3654096`. The parser now accepts `DeclarationToken` in
`atTok`, `expectTok` and `acceptTok`. Rest parameters, lambda syntax
and optional suffixes share one translation to the analysis token IDs.
The architecture check and numeric guard passed. The inventory fell from
2,543 to 2,319 occurrences, including 84 in the frontend. Infix binding
powers, syntax node tests, type IDs and diagnostic phases still need work.

The Windows seed compiled the staged project. The old and new compilers
emitted byte-identical images for 16 standalone fixtures covering generics,
enums, operators, interpolation, Pulsar and VM operations. All three schema 3 syntax
snapshots and the existing recovery checks passed. Four rejected programs
preserved diagnostics for invalid rest parameters, reserved identifiers,
spreads on fixed parameters and missing braces. The VM passed the Moi
`optionContracts`, `varargs`, `errorContracts` and `libraryErrors` suites.
The new nested generic and shift test also passed on emulated Linux ARM64
in `optionContracts`, with 4,800 peak bytes and zero live bytes at exit.

All 32 consumer projects listed in `scripts/test-library-contracts.sh`
returned 42 using the integrated Windows VM with the Win32 clock and
typed parser. Each compiler process received its own TEMP and TMP
directory. This run covered the executable projects only. The Windows
bootstrap also completed `--self-build` once for the parser change.

## 2026-12-24 - Option, typed rest parameters and named categories

Based on `1177402`. Two successive Windows bootstrap images matched with
SHA-256 `77b328a6fd6af25a39410350aad6cd8fa39465326d985835b8289239c3812f1f`.
The [foundation guide](../architecture/library-foundations.md)
links the executable examples. The library now has 253 modules in 27 domains.

| Tracking | Evidence |
| --- | --- |
| [#174](https://github.com/moislang/moil/issues/174) | The Windows bootstrap VM passed 31 library projects and 107 compiler rejection cases. Coverage includes optional payload transfer, mixed array spreads, reserved identifiers and one-worker Flow isolation. |
| [#62](https://github.com/moislang/moil/issues/62) and [#172](https://github.com/moislang/moil/issues/172) | The error consumers accept primary and secondary Error bounds. They check implicit receiver capture, explicit `this`, a private method and rejection of an exclusive receiver. |
| [#171](https://github.com/moislang/moil/issues/171) | The CFG migration preserved 15 images and 6 negative cases. IR coverage, schema 3 syntax snapshots, schema 4 loop references, schema 5 inference and VM image tests passed. |
| [#175](https://github.com/moislang/moil/issues/175) | TAR and JSON consumers passed. Error tests preserve the codes and messages of known and unknown channel, Pulsar, file and process failures. |

On emulated Linux ARM64, the four final consumers returned 42 and
reported zero live blocks and bytes. Peak bytes were 4,704 for
`optionContracts`, 2,368 for `varargs`, 1,984 for `errorContracts` and
3,776 for `libraryErrors`. The Windows VM passed all 29 memory manifest
cases. The joined negative inputs also produced their expected analysis codes.

The Windows seed ran an isolated enum equality probe differently on its VM
and native path. The compiler translates named variants to stable wire IDs
with `match`. The numeric inventory now rejects direct comparisons of
`kind` with integer literals even if present in an older baseline. The
inventory still counts 2,543 occurrences across other categories.
The analysis CLI reads a single source file. Run the consumer projects
through the project resolver for imports and library types.

## 2026-12-24 - Local civil time ([#173](https://github.com/moislang/moil/issues/173))

With the Windows x86-64 bridge enabled, `MOIS_TEST_CIVIL_CLOCK=1` and
`mois-bootstrap.exe run bootstrap/fixtures/projects/dateTimeNow/dateTimeNow.test.moi`
returned 42. The reported Unix millisecond 1798098982135 was within the
independent host interval [1798098975217, 1798098982175]. Windows reported
the same offset of -180 minutes at that instant. The earlier seed returned
1 in strict mode and 42 in portable mode. A separate Moi test checked the
FILETIME epoch, midnight crossings, fractional-hour offsets, the ±18-hour
limits and invalid samples. The patched toolchain preserved the body of a
same-named user function with the seed build option unset. The installer
workflow now repeats the strict check with the installed executable.
Windows ARM64 and a full MSI cycle were not exercised locally.

For [#95](https://github.com/moislang/moil/issues/95), the Windows build on
`3654096` plus the parser and clock changes initially imported
`libwinpthread-1.dll`. Linking the Windows seed bundle statically removed
that dependency. All 11 DLLs reported by `objdump -p` passed the MSI
allowlist. The clock test above ran with PATH restricted to Windows and
System32. The tested executable's SHA-256 was
`54253fbc53e282b0b05fe288f7dafe3c9acea4641547dfdb6987b35369d5f6c1`.

The Moi dateTimeNow contract returned 42 on the Windows bootstrap VM
(injected readings and unavailable host), Linux AMD64 and emulated Linux ARM64
with UTC, America/Sao_Paulo, Asia/Kathmandu and Pacific/Kiritimati.
The native suite reported zero live blocks and 67,552 peak bytes.
Darwin ARM64 assembly was assembled only.

## 2026-12-24 - Inference and typed error contracts

Working tree based on `31b528b`. All issue links below track incremental
work. The [library comparison](library-comparison.md) lists remaining gaps.

| Work | Tracking |
| --- | --- |
| Single-payload variants, failure handlers, error groups and assertions | [#169](https://github.com/moislang/moil/issues/169), [#172](https://github.com/moislang/moil/issues/172) |
| Contextual calls, explicit contracts and generic receiver dispatch | [#46](https://github.com/moislang/moil/issues/46), [#60](https://github.com/moislang/moil/issues/60), [#61](https://github.com/moislang/moil/issues/61), [#62](https://github.com/moislang/moil/issues/62), [#65](https://github.com/moislang/moil/issues/65) |
| Editor type snapshots and analysis | [#71](https://github.com/moislang/moil/issues/71), [#84](https://github.com/moislang/moil/issues/84), [#107](https://github.com/moislang/moil/issues/107) |
| Named compiler categories and wire values | [#171](https://github.com/moislang/moil/issues/171) |
| Deque, arithmetic, stream failures and library boundaries | [#68](https://github.com/moislang/moil/issues/68), [#140](https://github.com/moislang/moil/issues/140), [#142](https://github.com/moislang/moil/issues/142), [#163](https://github.com/moislang/moil/issues/163) |

The Windows x86-64 bootstrap built with `moislang/moi-toolchain`.
Two consecutive self-build images matched, with SHA-256
`fea8308beccab13a7154c5e84029d38b4b4e7394fe5ac264d3cfa72542e8e67c`.
The compiler architecture check found 91 root modules and 90 native modules.
The library check covered 240 modules in 27 domains.

`make library-errors` passed five projects on the VM. The cases cover
interface and concrete errors, callback identity and call count, successful
controls, failure predicates, propagation, ordered groups, arithmetic and
stream retries. The [contract launcher](../../scripts/test-library-contracts.sh)
ran 28 consumer projects and 59 compiler rejection cases. All 28 projects
now use Moi `TestRunner` and `Assertions`. The final grouped reruns covered
both `Main.moi` and the optional `<project>.test.moi` convention. The
three named test entries cover error contracts, groups and streams.
Neither library contract target requires a Python test runner. Each rejected
source must produce the expected code on the expected line. Examples
include calling `ifError` on a concrete `Success`, providing a callback with
an incompatible parameter, omitting an uninferable type and supplying
two type arguments to either result variant.

Linux x86-64 native execution of `integerMath` and the Windows VM both
returned 42. The native memory report showed a peak of 1,536 bytes and
zero live blocks and bytes on exit. The earlier inference consumer also
returned 42 on both targets with a 5,472-byte native peak and zero live
bytes. Full native coverage of the migrated suites remains open.

The numeric guard reported 2,890 existing occurrences and zero new ones.
It checks selected syntactic categories. Remaining compiler tags still
need named representations. Schema 5 records inferred types but does not
provide general member completion or package-qualified type identity.
Callbacks can inspect the original error and mutate captured objects.
Implicit writes to receiver fields inside a constructor callback failed
with MOISL3001. The JSON constructor uses a match and explicit methods
to handle each branch.

## 2026-12-24 - Portable library contracts and iteration

Working tree based on `31b528b`. See the [comparison](library-comparison.md)
and [consumer guide](../architecture/library-foundations.md). These results
cover preview APIs. Stable release qualification remains open.

| Work | Tracking |
| --- | --- |
| Portable boundaries, application packages, examples and qualification | [#163](https://github.com/moislang/moil/issues/163), [#86](https://github.com/moislang/moil/issues/86), [#78](https://github.com/moislang/moil/issues/78) |
| Import discovery, lexical bindings and lowering | [#28](https://github.com/moislang/moil/issues/28), [#54](https://github.com/moislang/moil/issues/54), [#55](https://github.com/moislang/moil/issues/55) |
| Iterators, Flow, array snapshots and bounded queue transfers | [#65](https://github.com/moislang/moil/issues/65), [#138](https://github.com/moislang/moil/issues/138), [#140](https://github.com/moislang/moil/issues/140) |
| Integer widths, text and shared JSON parsing | [#68](https://github.com/moislang/moil/issues/68), [#87](https://github.com/moislang/moil/issues/87), [#141](https://github.com/moislang/moil/issues/141) |
| Host directories, socket readiness and cancellation | [#142](https://github.com/moislang/moil/issues/142), [#143](https://github.com/moislang/moil/issues/143), [#144](https://github.com/moislang/moil/issues/144) |
| Native variant tests on Linux x86-64 | [#167](https://github.com/moislang/moil/issues/167) |

### Windows x86-64

The bootstrap compiler used `moislang/moi-toolchain`. Each compiler process
had an independent temporary directory. Commands below use `$cli` for the
newly built `mois-bootstrap.exe` and `$MOIL` for the predecessor.

```sh
make bootstrap-build BUILD_DIR=build/foundation-verified MOIL="$MOIL"
python3 scripts/check-library-architecture.py
python3 scripts/test-library-contracts.py "$cli"
python3 scripts/test-codecs.py "$cli"
MOIL_LIBRARY_ROOT="$PWD/bootstrap/library" python3 scripts/test-reflection-flow.py "$cli"
python3 scripts/test-pulsars.py "$cli"
make -o bootstrap-build bootstrap-library-root bootstrap-regex BUILD_DIR=build/foundation-verified
python3 scripts/test-analysis-for.py "$cli" "$TEMP"
SNL_OUTPUT=build/foundation-verified/stage1.mlbc "$cli" --self-build
CC=gcc MOIL_SELF_BUILD=1 SNL_OUTPUT=build/foundation-verified/stage2.mlbc "$MOIL" run-mlbc build/foundation-verified/stage1.mlbc
```

- The architecture check passed for 233 modules across 27 domains, including
  its negative tests for indirect host imports, cycles and missing modules.
- All 23 consumer projects exited 42, including simulated telemetry. The
  suite rejected 45 invalid programs at the expected diagnostic code and
  source line. Macro, typed JSON codec, reflection, Flow and Pulsar checks passed.
- Six historical library fixtures matched saved output and exit status both
  as projects and from MLBC images. Regex printed `regex ok`. Analysis
  covered shadowing, lifetime and recovery of loop bindings in schema 4.
- An initial comparison spanned edits to compiler sources. On unchanged
  compiler inputs both stages produced 651,781 bytes with SHA-256
  `3eae3ec9889c88b72afd8b6996dadefee8d14a8615e2b383709ad3d1500e39b8`.

### Linux x86-64

Generated assembly with `"$cli" build bootstrap/fixtures/projects/$name/Main.moi --emit-asm x86_64-unknown-linux-gnu -o "$name.s"`.
In an isolated Linux container, ran `as "$name.s" -o test.o`,
`ld -static -e _start test.o -o test` and `MOIS_MEMORY_REPORT=1 ./test`.
The following samples returned 42 as in the VM. Each reported zero live
blocks and bytes at exit. Peaks are runtime allocation counters.

| Consumer | Peak bytes |
| --- | ---: |
| forIteration | 1,344 |
| streamBlocks | 21,312 |
| binaryEncoding | 49,216 |
| jsonNavigation | 10,752 |
| textFoundation (earlier compiler build) | 150,048 |

Earlier integration builds also passed collectionIteration, foundation,
integerMath and cancellationContext on Linux. The reactor
served two clients in the isolated socket test. The VM reports unavailable
socket capabilities. The native sample does not qualify all 23 projects,
other targets, native Windows host services or physical embedded hardware.

## 2026-12-24 - Static generation and application performance

Working tree based on `e3b6547` for [#170](https://github.com/moislang/moil/issues/170).
Related work includes [#76](https://github.com/moislang/moil/issues/76),
[#83](https://github.com/moislang/moil/issues/83),
[#141](https://github.com/moislang/moil/issues/141),
[#135](https://github.com/moislang/moil/issues/135) and
[#136](https://github.com/moislang/moil/issues/136).

- Compiler and library architecture, `bootstrap-check`,
  `bootstrap-analysis-identity`, and the metaprogramming, codec, Pulsar,
  library contract and reflection/Flow scripts passed on Windows x86-64.
  Self-build stages 1 and 2 were both 649,531 bytes with SHA-256
  `04f1de48ce823cef177eabcc410d07cc2ff67b5e2ba5215f1bf1b0603edb7859`.
  Stage 1 ran the codec fixture and returned 42.
- All four profiles printed the same JSON and exited 42 for the codec
  project. MLBC sizes were 22,878 bytes (debug), 19,194 (balanced),
  19,184 (speed) and 19,176 (size). Balanced retained 103 of 143 functions.
  The ARM64 Linux executable went from 1,055,440 to 964,720 bytes.
- A separate VM and ARM64 example using a processor, a DTO mapping,
  static field descriptors and JSON returned 42 on both. The native
  allocator reported zero live blocks. The ARM64 HTTP probe also passed
  raw bytes, ByteBuffer, JSON and 8 MiB of resumed writes in isolated Linux.

### Serialization workload

`codecBatch` encodes 128 two-field objects eight times, checking the
3,073-byte output length each time. The baseline uses the previous
compiler and JSON sources. The current build uses the default profile
and the revised writer. These figures combine their effects. The same
current VM ran both images. Run `scripts/benchmark-codec-batch.py` as
described in [static metadata](../architecture/metaprogramming.md).
Timing includes startup. ARM64 Linux measurements use a Docker container
on the x86-64 host, so emulation contributes to the timings.

| Program | Bytes | Median CPU ms | Median wall ms | p95 wall ms | Median peak RSS bytes |
| --- | ---: | ---: | ---: | ---: | ---: |
| MLBC baseline | 22,029 | 23,640.63 | 24,171.26 | 25,137.11 | 12,623,872 |
| MLBC current | 7,435 | 18,109.38 | 18,391.24 | 20,242.16 | 10,203,136 |
| ARM64 baseline | 1,035,800 | 195.86 | 199.02 | 303.51 | 23,396,352 |
| ARM64 current | 662,008 | 162.33 | 164.93 | 182.52 | 23,396,352 |

The VM had one warmup and five samples per image during other tests.
Its p95 is the maximum. ARM64 had three warmups and 30 samples per
executable after other work finished. An earlier concurrent ARM64 run
had medians of 216.30 and 194.65 ms but p95 increased from 293.27 to
342.66 ms. Tail latency varied under load. The separate native runtime
memory report showed peak live allocation falling from 270,912 to
164,736 bytes and zero live blocks at exit for both versions. Process
RSS includes the execution environment. These measurements apply to this
workload only.

## 2026-12-23 - Function imports, void and Pulsar batches

Working tree based on `738c479` for [#28](https://github.com/moislang/moil/issues/28)
and [#169](https://github.com/moislang/moil/issues/169). Windows x86-64,
Git Bash and the CI-pinned `moil v0.4.2` with isolated temporary directories.

- `bootstrap-project`, `bootstrap-self-imports` and
  `scripts/test-required-imports.sh` passed. The project tests exercise
  named generic imports, package visibility, private and missing names,
  ambiguity, reversed imports and compiler-only paths. Discovery of functions
  in a differently named module needs listing support or a module manifest.
- `bootstrap-check`, `bootstrap-smoke`, `bootstrap-oop`,
  `bootstrap-library-root`, `bootstrap-regex`, `bootstrap-cfg-references`,
  `bootstrap-analysis-identity`, `bootstrap-analysis-type-at`,
  `bootstrap-analysis-recovery` and `bootstrap-analysis-syntax` passed.
  `bootstrap-diagnostics` and `bootstrap-ir-strict` passed with 97 accepted
  standalone fixtures in the IR snapshot. The only new entry was the nested
  generic type-at fixture.
  The two adapted package files changed only by explicit helper imports.
  Removing those lines reproduces their previous pinned digests.
- `scripts/test-library-contracts.py` passed for all eight projects on the
  VM. Checks cover both absent Result branches, inferred constructors,
  Error bounds, propagation and matching. The portable project also builds
  a typed syntax tree and rejects invalid parents and spans.
  `scripts/test-reflection-flow.py` passed, including checks for compiler-only
  operations in compilation and schema 4 analysis. Library architecture passed
  for 119 files across 23 domains.
- The VM ran all 15 generic fixtures and `ImplBoundTwo`. The Darwin
  `bootstrap-generics` recipe requires the Apple toolchain. On this host,
  Clang assembled the emitted ARM64 Darwin sources for the joined compiler,
  NativeHostIo, Pulsar, GenericTasks, Flow, resultMatch and InstanceReflection.
  Native linking, execution and physical worker concurrency remain unverified.
- The old committed seed failed to resolve the current Console import
  (MOISL6009). The staged root compiled the current sources. Running stage 1
  through `run-mlbc` produced a byte-identical stage 2. The refresh target
  copied the verified image to `bootstrap/seed/compiler.mlbc` (572381 bytes,
  SHA-256 `4d81d33a2a3f2e8724890c717737cec5198a7b8045e1d86528b8d01256210418`).
  `bootstrap-seed-fixed-point` then rebuilt two images from the refreshed
  seed. Both matched each other and the staged root image byte for byte.

## 2026-12-15 — Result propagation and exhaustive matching

The self-hosted parser and code generator now include postfix `!` propagation
for `Result<T, E>`, plus `Success(value)`/`Failure(error)` match patterns with
both branches required unless a catch-all is present. The Makefile centralizes
phony target declarations and runs the result consumer projects from one
fixture list. `make bootstrap-architecture` and `git diff --check` passed.
`bootstrap-toolchain-capabilities` now builds an `.mlbc` image and runs it with
the installed `moil`; that gate passed with exit 42. `make bootstrap-check`
now passes the capability probe and stops later in the root project check with
`MOISL4007` at line 254, before the new language fixtures run.

## 2026-12-14 — typed library errors and CLI statuses

The core library now defines the `Error` trait and requires `Result<T, E>` to
use an `E: Error`. Hex, CSV, JSON and network errors provide typed codes and
messages; Hex and CSV preserve byte offsets. `make library-architecture`
passed for 122 source files in 22 domains. `make library-contracts
LIBRARY_CLI=moil` passed VM and native checks for generic collections,
decimal contracts, portable binary/JSON, JSON reader, applications and
telemetry, including the new typed-error consumers. The native CLI script
passed its success, build-failure, usage-error, program-status and runtime
failure exit checks. The applications and JSON reader projects returned 42;
`Result<string, int>` was rejected with `MOISL4016`.

The broader portable project script found one existing expectation mismatch:
`tool-no-listing` emitted the `MOISL6010` span `73..93`, while the fixture
expects `57..77`. The new untyped-Result rejection passed in that run.
`make bootstrap-build` stopped at the installed-toolchain capability probe:
the current `moil build` wrote bytecode where the recipe attempted to execute
a native binary (exit 126). A self-build invocation emitted a valid SnBC
stage, but this installed CLI does not provide the `run-mlbc` command needed
to execute that stage for the fixed-point comparison. Therefore the complete
self-host fixed-point and native-self gates remain unverified in this
environment.

## 2026-12-14 — [Reflection and Flow preview](https://github.com/moislang/moil/issues/161)

On macOS ARM64 the VM and native fixtures produced matching results for two
serializer specializations, scalar lookup and pipeline terminals. Ten native
two-task runs observed both ready files and the original captured value.
The runtime reported zero live blocks and bytes at exit.

Run `python3 scripts/test-reflection-flow.py moil --native --benchmark` with
the matching CLI. For 50,000 integers, five native launches per variant,
the median elapsed time including startup was 29.07 ms (peak 2,671,744
runtime bytes) for filter/map/sum and 40.39 ms (2,951,008 bytes) with an
explicit toArray and new source snapshot between filter and map. This
comparison includes the cost of the second snapshot. It measures neither
general parallel speedup nor total process memory.

## 2026-12-13 — scalar inequality in the bundled VM ([#159](https://github.com/moislang/moil/issues/159))

[Platform CLI run 49060924221](https://github.com/moislang/moil/actions/runs/49060924221)
on `a55c410` reached fixed point on Linux and Windows x86_64, then
returned 2 from `LibraryRegex`. A Linux x86_64 reproduction under
emulation with v0.4.2 read the expected pattern and input bytes. At the
first input position the VM evaluated `-1 != 0` as false, skipping the
initial state. A separate `VmEquality` probe reproduced the wrong result.

`cellArith` now compares the underlying scalar values directly for both
operators. The Linux bundle passed `bootstrap-smoke` and
`bootstrap-regex`, printing `regex ok` on the same fixture image
(SHA-256 `ca239921986b0e5f2e591f1f991149b9f6018c83c495aec3d4348d5d2b05ff32`).
All four additional integer and boolean checks returned the expected
values. The differential corpus retains the original five results for
each executor. Darwin ARM64 native execution matched the VM and reported
zero live blocks for `VmEquality`.

The bundled Darwin route with `BOOTSTRAP_HOST=Darwin-x86_64` passed
`bootstrap-smoke bootstrap-fixed-point bootstrap-vm bootstrap-oop bootstrap-target-cli`.
Both stages matched SHA-256
`0433432f4ef65b0ce51b2d1474ecab7617ed22a7361889c4d42303957e001771`.
Windows execution requires a new CI run.

## 2026-12-13 — interpolation and regex ([#158](https://github.com/moislang/moil/issues/158), [#159](https://github.com/moislang/moil/issues/159))

Working tree based on `cde86e0d08dd1ffb646796392d2f010927fe96cd`, Darwin
ARM64 with the pinned v0.4.2 binary. The bundled bootstrap run selected
`BOOTSTRAP_HOST=Darwin-x86_64`. Both images from `bootstrap-fixed-point`
matched SHA-256
`2c777198f2b0a3b101c2a99cdc24461acf7d987aab080feb48c7286beab2a610`.

- `bootstrap-vm` compared `StringInterpolation` with the reference image
  executor and the expected output. The two calls append once each,
  printing `12:2`. Other checks cover nested quotes, escaped markers,
  UTF-8, arithmetic, boolean results, zero and signed 32-bit endpoints.
- The same five portable targets listed under #103 passed on the bundled
  Darwin route with the new features. `bootstrap-project`,
  `bootstrap-analysis-identity` and `bootstrap-analysis-recovery` passed.
  The native Darwin compiler also passed `bootstrap-vm` and
  `bootstrap-library` and `bootstrap-native`. The native interpolation output
  matched the VM with zero live blocks at exit.
  `bootstrap-native-self` produced identical assembly for three stages
  (SHA-256 `c1bb41ee1bc0edd57143fe400d9164575f40b977b1bf563b38c2c11206043e4d`).
- `bootstrap-diagnostics` checked CLI and schema 2. Empty and unfinished
  interpolations each produced only MOISL1002 at bytes 62..64. An array
  produced MOISL4024 at 64..65. The positive fixture had no diagnostics.
- `bootstrap-regex` printed `regex ok` on the self-hosted VM. The same
  joined source assembled and ran on Darwin ARM64, returning 0 with
  zero live blocks. The project fixture imported the library and printed
  `MOI-42 matches true`. The six existing `bootstrap-library-root` cases
  retained their expected outputs and statuses.
- An additional local differential probe ran 28 ASCII patterns against
  37 inputs using both full matches and searches. All 2072 native results
  agreed with Python's `re.fullmatch` and `re.search`. This sampled the
  documented intersection, including nested nullable groups. The fixture
  suite remains the reproducible gate. Regex consumes bytes, and the
  transitional source checker lacks the self-hosted `textBytes` builtin.

## 2026-12-12 — bundled self-host token offsets ([#103](https://github.com/moislang/moil/issues/103))

On `cde86e0d08dd1ffb646796392d2f010927fe96cd`, the Linux x86_64 CI
report showed smoke passing, followed by `value stack overflow` and
status 70 during `--self-build`. On Darwin ARM64 the pinned v0.4.2
toolchain reproduced both results when selecting the bundled route with
`BOOTSTRAP_HOST=Darwin-x86_64`. This selects the Makefile branch and
does not emulate an Intel CPU. Instrumenting an isolated staged copy
localized the failure to lexing. A separate 100000-element indexed
rewrite also exited 70 with the same message.

The cursor now records absolute offsets as tokens are emitted. The
portable project gate generates over 80000 tokens in an imported file.
Running that input through the old bundle exited 70 and the corrected
bundle returned 42. The split-file negative case still locates EOF at
bytes 38..38. The fixed bundled path passed bootstrap-project, and the
pinned analysis recovery, syntax and index checks passed.

With MOIL pointing at the checksummed v0.4.2 binary and isolated build
directories, the following sequence passed on the corrected Darwin
bundle, using the Makefile override above.

```sh
bash scripts/run-platform-build.sh -j1 bootstrap-smoke bootstrap-fixed-point bootstrap-vm bootstrap-oop bootstrap-target-cli
```

Both SnBC stages matched SHA-256
`de8911e48852d4c67a6c2d291e40b78ae71ef91d454d8ba345aa0b8429baa6cf`.
The same five targets passed under Linux x86_64 emulation in Ubuntu
24.04 with the pinned Linux binary. Both Linux stages had the Darwin
hash above. This run began before the interpolation and regex changes.
An extra Darwin `bootstrap-native` run forcing the transitional bundle
failed the VM half of `PulsarProgress`. The old bundle and the bundle
with both features each printed only one of the two expected lines in
three isolated reruns. The default ARM64 compiler's VM printed both
lines in all three reruns. All three generated the same fixture image
(SHA-256 `86ec184f248d3acd3384b0a25ee94a96f38566f319afe0a904e197a43a490959`).
The progress assertion remains in place.

This change removes the per-token rewrite from the compiler. It makes
no claim about arbitrary indexed writes in the external executor.

## 2026-12-12 — local Pointer contracts and project boundaries

Working tree based on `3abd287`. The [Pointer subset](../architecture/pointer-trait.md)
tracks [#157](https://github.com/moislang/moil/issues/157) under
[#89](https://github.com/moislang/moil/issues/89). No independent DDC,
clean-clone or release claim.

On Darwin ARM64, `make bootstrap-pointers` ran all 29 entries of
`bootstrap/fixtures/memory/manifest`. The VM path compiles project imports
from disk. The native path stages a single compilation buffer. Nine programs
returned 42 with matching output and zero live native blocks and bytes at
exit. Nineteen programs failed compilation with the expected diagnostic in
both modes and the recorded source range in project mode. A stale region
pointer originally produced status 0. After switching to checked slot
access, both executors reported `pop from empty array` and exited 70.
The trap path does not emit a final native heap report. The example in
the architecture document returned 42 through the project CLI.

The ten executable cases were also emitted with
`--target aarch64-unknown-linux-gnu`, assembled with GNU as, linked with
`ld -static -e _start` and run in disposable Ubuntu 24.04 ARM64 with a
ten-second timeout per program. All matched the Darwin VM statuses and
output. All nine normal exits reported zero live blocks and bytes.

The argument-transfer probe previously passed a SoloPointer through a
function returning its argument, wrote 42 through the result and observed
42 through the original. The revised checker reports MOISL5001 at bytes
248..249. Using only the result returns 42. A duplicate argument fails
at bytes 244..245. A generic container holding a local owner is rejected
at the pulsar argument with MOISL5003.

In an additional analysis check, the first run matched 112 of 116 cases.
All four JSON schemas reported 3001 for PointerBound while the compiler
reported 4016. After adding the missing generic trait diagnostic mappings
to AnalysisResult, all 29 staged inputs matched across schemas 1 through 4.
For each input, the probe checked the CLI exit status and first error code
or absence of errors. The ten executable fixtures produced byte-identical
assembly before and after the mapping fix, checked separately for Darwin
and Linux ARM64.

After the mapping fix the previous self-hosted compiler emitted the final
Darwin compiler from the ordered native manifest. With that compiler
and `-o bootstrap-build`, bootstrap-pointers, bootstrap-analysis-identity,
bootstrap-analysis-recovery, bootstrap-fixed-point, bootstrap-seed-fixed-point
and bootstrap-native-self passed. Four 404218-byte SnBC images matched at
`53f0e5a3e6c98e6a376d1ace5dde91b0c81851ed1f6e4ac75f7fef9fe25662fd`.
Three Darwin ARM64 assemblies matched at
`a3481d19476bdbda6817e32ee42ed95b41e2b2bb907ede2577b53fd2ad73329a`.
The last full VM self-build and Linux self-build below precede this
diagnostic-only change.

### Exclusive argument transfer before the JSON mapping fix

The four Darwin SnBC images and bootstrap-vm-self matched at 403981 bytes, SHA-256
`a72cdea4244eeb79d14f68fe031d72839bf595042ccc80e12755933671c0a086`.
The three Darwin assembly stages matched at
`a55764b146a2e3436a7da51eac9e5af8dd972a40ad3ff8267e97e2eaf24af346`.
The strict Linux ARM64 runner again passed 13 differentials, project listing
and three identical assembly stages at
`0886e3bc68bdcb3e3bb44480dfec73fb022f3c3e865384aa97a35ab8fa99e768`.
The project, generics, analysis, diagnostics, dispatch, VM, native, library,
self-import, project closure, target selection and shared TEMP checks passed.

### Bootstrap immediately before exclusive argument transfer

The integrated Darwin tree passed bootstrap-check, bootstrap-project,
bootstrap-generics, bootstrap-diagnostics, bootstrap-oop, bootstrap-vm,
bootstrap-native, bootstrap-library, bootstrap-library-root,
bootstrap-self-imports, bootstrap-self-project-closure, bootstrap-target-cli,
bootstrap-concurrency and the analysis identity, recovery, syntax, names,
types, visible-at, type-at and index checks. The final shared TEMP gate
passed 1,000 invocations. Target selection alone does not establish native
execution on other architectures.

- bootstrap-vm-self matched the SnBC stages below.
- bootstrap-fixed-point and bootstrap-seed-fixed-point produced four
  identical 402891-byte SnBC stages with SHA-256
  `72244f5a44b241d0ef3b11c3dc3bd24b976ebfc88e9a99ef432ce0c5349db62d`.
- bootstrap-native-self compared three identical Darwin assemblies with
  SHA-256 `4f28e732975475bb8bf85f087c8e9ec2b74e1802fee9de4ad9eb5eb203d5035e`.

The strict Linux ARM64 runner also passed all 13 differentials, project
listing and three-stage assembly comparison at
`40e2119627050906c826dc49e4c110bdbbbbb19cbba6106ead2d8991356e6562`.

### File boundaries before the pointer changes

For [#27](https://github.com/moislang/moil/issues/27),
[#28](https://github.com/moislang/moil/issues/28) and
[#29](https://github.com/moislang/moil/issues/29), splitting a function
across two files used to produce a runnable project returning 7.
The same project now fails with MOISL2001 at line 3, bytes 38..38 in
`left/Item.moi`. The source-unit and source-binding scripts passed.
File-local lexing and parsing still feed shared semantic state and a
common byte store. Separate object compilation remains pending.

Before adding the Pointer contracts, the two SnBC chains and bootstrap-vm-self
matched at `ae0f8187ca49bb9896d548f894bccb8edd2aec8b6583af0ec2ec7ee56daa2e53`.
Darwin native stages matched at
`f75042d8cd905e8d0ef1d22d88cd4b24ce2ba4abadd0dbdd401dd10921070d5b`.
The strict Linux ARM64 runner passed 13 differentials and project listing.
Three assembly stages matched at
`5a5f3a2083ba7fbdbdbf3c30e6bc9e3fbb044a2e4b7f6e790c83a6f84c1dc877`.
This Linux self-build predates the pointer changes.

## 2026-12-12 — ARM64 text, VM and worker regression checks (#118, #87, #144)

Local working tree based on `3abd287d919a2ab84c179fc3ed6f745741881b90`,
Darwin ARM64, transitional `moil v0.3.0`. No clean checkout or independent
DDC claim. Use an isolated `BUILD_DIR` and set `MOIL` to the transitional
compiler. The self-hosted CLI on the search path emits bytecode for
`build` and cannot replace that first-stage compiler.

| Probe | Before | Observed after the change |
|---|---|---|
| Four simultaneous processes alternating help and Hello | 32 mismatches in 100 with shared TEMP, 0 with individual directories | `make bootstrap-concurrency` passed 10 batches of 100 with two more commands for separate project roots exporting homonymous types, statuses 42 and 43. Shared directory remained empty. |
| `VmUtf8` | VM status 70 at byte 195 | VM and native printed `ação 🪐` and exited 0. `VmUtf8RoundTrip` checked combining characters, an embedded zero and independence of byte copies. |
| Malformed input | Surrogate encoding in a string compiled | Five malformed inputs rejected in both compilation modes. All 20 schema 1–4 probes returned 1001 at the offending leading byte after a Unicode prefix. A damaged constant in a bytecode image trapped with status 70. |
| `PulsarFailure` and `PulsarNestedFailure` | VM returned 0 and 42 respectively | VM and native returned 70 with one empty-pop message. `PulsarMainFailure` reported only division by zero. Each of the three cases passed 100 repetitions per executor. |
| `PulsarAlias` | Additional regression coverage | Interface dispatch via a static method kept the alias within the snapshot. Worker printed 42 and parent returned 7. |

Native ARM64 Linux probes ran in a disposable Ubuntu 24.04 container
with binutils. The Darwin host emitted assembly with
`--target aarch64-unknown-linux-gnu`. Each program was assembled with
`as`, linked with `ld -static -e _start` and run with a ten-second timeout.
The eight programs were Pulsar, PulsarProgress, PulsarAlias, PulsarFailure,
PulsarNestedFailure, PulsarMainFailure, VmUtf8 and VmUtf8RoundTrip.
These probes do not qualify a full Linux self-build or other platforms.

A single Darwin `/usr/bin/time -l` comparison of the VM before and after
collecting completed successful workers at spawn measured maximum RSS of
16,793,600 and 4,571,136 bytes for 256 short tasks. For a binary task tree
with six levels below the first worker the corresponding values were
9,076,736 and 8,863,744 bytes. These probes used the intermediate build
before the main-error priority fix. The VM still copies the guest arenas.
Resource saturation, large mappings after a trap and unbounded workloads
need separate qualification. Direct predecessor runs still need private
scratch space and do not implement the native completion protocol.

### Bootstrap and compatibility checks (#103, #86, #142)

The previous seed produced different code for `binOp` and `vmRun` in
`make bootstrap-seed-fixed-point`. The first stage was 162 bytes shorter.
The second stage matched both images from `make bootstrap-fixed-point`.
After `make bootstrap-seed-refresh`, the seed and both chains matched at
389873 bytes, SHA-256
`2887f87fda2f8c500f38f9804fb603b34d313cf84cab53dea2e3a03b9bca06ed`.
This seed predates the final change in `VmLoad.moi` that submits a main
failure to the completion channel.

The library test harness now puts the builtin runtime import in the header
of the combined fixture. The IntMap fixture supplies its third constructor
argument. Missing heap and tree expectations were checked against ordered
values, checksums and the reference executor. Map expectations cover
replacement, collisions and 104 distinct keys. Existing snapshots were
left intact. These are compatibility tests of the integer adapters.

## 2026-12-12 — project diagnostics and pulsar investigation (#28, #40, #144)

Local macOS ARM64 working tree based on `1a3061394b45cae6ec5abbcc1fcd0af4e3d2b8a3`.
The import changes passed `make bootstrap-fixed-point bootstrap-generics`
(both stages SHA-256 `04445e7b3cabfa8a166cbfc791792ecc4e9c0128b820cca321a85db96d70f81d`).
After adding pulsar argument checks and VM diagnostics, `make bootstrap-project
bootstrap-diagnostics bootstrap-self-imports bootstrap-analysis-identity` passed.
The fixed point and generics results predate those last changes.

An explicit type import with semicolons after both package and import now
executes. A missing import at a constructor call reports the callee and
file-local byte column. Package enumeration still requires a capable host
or a module manifest. The compiler still joins the resolved sources.

With a worker printing an integer, `pulsar work(7)` emitted SPAWN (54).
The reference `run-mlbc` executor printed the main marker then 7 and exited
successfully. This observation does not establish a scheduling order.
The Mois VM exited 70 and native emission rejected 54. A plain call to a
`pulsar func` ran synchronously. Passing a string to the integer parameter
now fails with MOISL4007 before launch. Concurrent execution remains open.

## 2026-12-12 — independent semantic recovery (A1.3, #41)

- Base revision: `5d936e3b2682afc6e6a94ffb7d7ec099d42c1496`; Windows x86_64. Changes continue [#41](https://github.com/moislang/moil/issues/41) and remove the semantic assertion blocker recorded for #39 below.
- Shared checking now resumes at statement boundaries after independent failures. Invalid bindings carry an internal error type; dependent expressions are skipped. Borrow failures are recorded before emission, and rejected statements are not emitted again. Failed-statement borrow state is restored. Build mode retains first-error behavior and no image is returned after an analysis error.
- Corrected annotation compatibility: a minimal `let answer: string = 42` was previously accepted. Explicit branches now report 4001. `AnalysisEmitMultiSource.moi` reports both 4001 and 4005, as originally required by its test.
- Six new schema 2/3 snapshots assert errors within one function, borrow/type failures across passes and suppressed dependent errors. API assertions cover caps 1/2, retention of an earlier error found by a later pass, and synthetic warning/error transport. The warning is injected into a fully initialized compiler state because the legacy warning currently has no source producer; language severities were not changed.
- The complete `bootstrap-analysis-recovery` gate passed using GCC with `-O0` for the generated host runner. The ordinary optimized host build and standalone snapshots also passed. The added macOS CI step runs identity, recovery, syntax and native self-hosting with the normal compiler configuration.
- The full `bootstrap-diagnostics`, smoke, VM differential (18 fixtures), OOP and target CLI gates also passed after applying the same compatibility correction to local/field assignments. Syntax and identity gates passed with the ordinary optimized runner. The intermediate fixed-point images matched at SHA-256 `bc865e98eb6c22147bf9086ccf50e8de09954a00a83e7b53840c37d340c81d36`; subsequent assignment-check changes require their own integrated qualification.
- Final integrated revision `fc7d8f8b5ebdc4bb9b16115774b7cd1622164b02`: `bootstrap-build bootstrap-fixed-point` passed with the ordinary GCC configuration. Both images are 372761 bytes, SHA-256 `e176975f29910c3775e071aefe5cbc85fedb458b3aa731e0675a65325257efde`. The committed revision's planning-document CI also passed.
- [Integrated platform CI](https://github.com/moislang/moil/actions/runs/48992904558) passed on that revision: Linux/Windows x86_64, macOS ARM64 and Linux ARM64 native. The macOS analysis/native step passed `bootstrap-analysis-identity bootstrap-analysis-recovery bootstrap-analysis-syntax bootstrap-native-self` with the normal configuration, completing #39's missing integrated/native qualification.
- Pre-existing runtime limit: a separate probe analyzing `AnalysisIndependentSource.moi` 32 times stops with `value stack overflow` after outputs 0 through 8, both with the pre-change parser/compiler source and this implementation. API test groups run in separate processes; this does not qualify unlimited editor-session reuse. Full C2 pre-emission semantic checking and this repeated-analysis limitation remain open, so #41 is not closed by this slice.

## 2026-12-12 — published bootstrap and recovery validation (#151, #39)

- Published revision: `5d936e3b2682afc6e6a94ffb7d7ec099d42c1496`, including the bootstrap compatibility fix and incomplete-source recovery. Integrated the concurrent roadmap documentation commit without rewriting remote history.
- [Platform CLI run](https://github.com/moislang/moil/actions/runs/48989905296) passed Linux x86_64, Windows x86_64, macOS ARM64 and Linux ARM64 native. The CLI jobs ran smoke, fixed point, VM, OOP and target CLI gates; the macOS job also ran native fixtures and native compiler stages.
- [Extended-platform run](https://github.com/moislang/moil/actions/runs/48989942463) passed both macOS Intel and Windows ARM64, including setup and the complete requested bootstrap gate sequence. This completes the pending platform matrix for #151 at the published revision.
- The additional semantic-recovery work for #41 is subsequent to this revision. These remote results do not qualify those later changes.

## 2026-12-12 — incomplete-source recovery (A1.1, #39)

- Base revision: `6ff2e643c8030afb18b6723ca58c9bd0b992ac55`, with working-tree changes for [#39](https://github.com/moislang/moil/issues/39) and the previously validated #151 work. Host: Windows x86_64, Git Bash, GNU Make and GCC.
- Parser: an unclosed block now unwinds at a declaration boundary without consuming the next function. Incomplete calls/member accesses retain later statements. Contextual async/pulsar modifiers remain distinct from expression statements. Recovery advances, exits, or returns to the enclosing parser at a synchronization boundary.
- Passed: `bootstrap-build` (including `bootstrap-check` and architecture), `bootstrap-analysis-syntax`, and the standalone `scripts/test-analysis-recovery.py` suite. Four exact schema 2/3 snapshots cover UTF-8 offsets, one-based lines and surviving functions. The suite also checks schema 1 default compatibility, deterministic output, build rejection and termination at every line-prefix plus malformed-token probes. The pre-change parser fails the new boundary snapshot.
- Direct API: diagnostic limits 1, 3 and the nonpositive default preserve all four function symbols. These new assertions pass before the existing semantic assertion in `AnalysisRecovery.moi` (the executable subsequently returns 18).
- Passed: `bootstrap-analysis-identity` and `bootstrap-fixed-point` with the already rebuilt compiler (`-o bootstrap-build`). Stage 1 and stage 2 are both 370442 bytes, SHA-256 `3f07857f8b86417a1f0df4d21db6a07eb2350a67b557cb61efa89abe9e8dbd94`. Planning-document validation and `git diff --check` also pass.
- Existing blocker: `bootstrap-analysis-recovery` still fails because `AnalysisEmitMultiSource.moi` reports only 4005 instead of both 4001 and 4005. A separately built compiler using the pre-change parser reproduces this result. This relates to independent semantic-error collection in [#41](https://github.com/moislang/moil/issues/41); the expectation was not weakened.
- Portability: snapshot comparisons normalize Windows stdout CRLF only; JSON content remains byte-exact. All added language fixtures use `.moi`; no specialized collection or `Generic`-prefixed file was introduced.
- Limits: `bootstrap-native-self` requires the macOS/ARM64 assembler/linker and was not run here. This is working-tree evidence, not clean-revision or remote-platform qualification; #39 remains open.

## 2026-12-12 — platform bootstrap root compatibility (#151)

- Base revision: `6ff2e643c8030afb18b6723ca58c9bd0b992ac55`, with the working-tree changes for [#151](https://github.com/moislang/moil/issues/151). Host: Windows x86_64, Git Bash, GNU Make and GCC.
- Cause: release and extended-platform workflows still selected the legacy public seed. `BootstrapCapabilities.moi` reproduces its indexed-assignment and local-field lowering errors; the supported toolchain already used by the main platform workflow builds the same fixture, which returns 42. It checks integer and string array writes, retained aliases and fields accessed after a call.
- Change: all active bootstrap consumers use one setup action. Existing release archives retain their checksum pins; hosts without an archive build the pinned source revision. Staging preserves `.moi` unconditionally. The architecture checker normalizes manifest paths on Windows. No specialized collection implementation was introduced.
- Passed: `bash scripts/run-platform-build.sh -j1 bootstrap-smoke bootstrap-fixed-point bootstrap-vm bootstrap-oop bootstrap-target-cli`, with `MOIL` set to the supported compiler and `CC=gcc`. Architecture reports 67 root modules and 66 native modules. Both fixed-point images contain 370210 bytes and have SHA-256 `054a580abc5603762e1f7ce472a2f20c2f585ac2380fc7210ecc9d8879e1c800`.
- Naming: twelve existing fixtures dropped the `Generic` filename prefix (including `Array.moi`, `Box.moi` and `Identity.moi`); Makefile references were updated. All twelve compile and execute in the Mois VM with their expected exit statuses (42, or 84 for `ImplBoundTwo`). These tests exercise existing generic behavior, not complete generic collection qualification.
- Validation: workflow YAML and the setup action's steps pass actionlint with optional external shell/Python linters disabled. Architecture and planning-document validation pass. The staged project contains only `.moi` files.
- Limits: macOS, Linux and Windows ARM64 execution, including the two extended-platform source builds, requires remote CI. Native generic execution was not run on this Windows host. This is local validation of a working tree, not a clean-release or independent DDC claim.

## Entry template

```text
### YYYY-MM-DD — phase/milestone
- Repository revision:
- Host and OS:
- Reference snl/moisc (version and path):
- Command(s):
- Observed result:
- Artifacts/hash:
- Limitations and unverified items:
```

## 2026-12-09 — compiler architecture boundaries

- Superseded by the 2026-12-10 entry below: the initial architecture slice introduced borrowed `SourceFile` and returned `CompileResult` contracts the pinned bootstrap backend could not lower.
- Repository state: the original architecture slice added a shared scoped module manifest, compiler/project diagnostic presentation adapters and a CI architecture gate.
- Host and tools: macOS workspace; installed `snl v0.3.0`; installed `moil` has the older single-file CLI and rejects `check` as a path.
- Commands passed: `make bootstrap-architecture`; `python3 scripts/validate-planning-docs.py`; `git diff --check`; `make MOIL=snl MOIL_SOURCE_EXT=snl LIBRARY_ROOT_SOURCES= bootstrap-check` (compiler modules only, excluding library sources).
- Observed result: final architecture validation found 59 root modules and 58 native modules; the staged `.snl` project passed reference parsing and type checking. The manifest filter order matched the Makefile's `native` scope.
- Commands not passed: default `make bootstrap-check` stops at `error: cannot read 'check'`; `make MOIL=snl MOIL_SOURCE_EXT=snl LIBRARY_ROOT_SOURCES= bootstrap-build` reaches SnBC emission but the reference backend rejects field/borrow patterns with `MOISL0400`; `make MOIL=snl bootstrap-seed-stage` stops at `SNV3001` in the existing `nativeTargetIndex` path before validating the new phase contracts.
- Limitations: no stage image, SnBC behavioral differential, fixed point or native artifact was verified for this revision. The architecture gate checks source ordering and dependency rules; it does not prove compiler runtime behavior. Repeat bootstrap and artifact gates after a compatible `moil` root/build is available.

## 2026-12-10 — bootstrap compatibility and Moislang diagnostic identifiers

- Repository revision: local changes based on `647132e` (not committed at observation time).
- Host and tools: Apple Silicon macOS; locally installed reference `snl v0.3.0`.
- Cause: the refactor changed the self-hosted compilation boundary to borrowed `SourceFile` values and returned `CompileResult` structs. The pinned v0.3.x backend cannot lower those patterns, producing `MOISL0400` and cascading root-project type failures. The committed stage seed is older and cannot be assumed to compile the current source set.
- Implementation: restored a backend-compatible byte-array compilation boundary in `CompilationPipeline.moi`; kept CLI orchestration in `Compiler.moi`/`ProjectCommand.moi` and diagnostic presentation in `DiagnosticFormatter.moi`. Removed the unsupported DTO modules and updated the scoped module manifest/architecture gate. Compiler-owned errors now use `MOISL####`, warnings use `MOISW####`. `scripts/run-platform-build.sh` translates only the pinned reference compiler's historical diagnostic prefix in workflow logs and returns the original `make` exit status.
- Commands passed: `MOIL=snl MOIL_SOURCE_EXT=snl bash scripts/run-platform-build.sh -j1 bootstrap-smoke bootstrap-fixed-point bootstrap-vm bootstrap-oop bootstrap-target-cli` with the local `snl v0.3.0` on `PATH`; same environment with `bootstrap-diagnostics`; `python3 scripts/validate-planning-docs.py`; `git diff --check`.
- Observed result: architecture gate reported 55 root modules and 54 native modules. The root project checked and built, smoke passed, stage 1 and stage 2 images compared byte-for-byte, VM differential fixtures passed, OOP/contract diagnostics passed, the target CLI reported `aarch64-apple-darwin`, `aarch64-unknown-linux-gnu`, and `x86_64-unknown-linux-gnu`, and all diagnostic fixtures matched `MOISL` identifiers.
- SHA-256: stage 1 and stage 2 `5e0cc7b7bc57b2c65617dd7c5a8512d75fe2185248f3d9c40cedc7a9c8ac6a0f`; generated `build/bootstrap/mois-bootstrap` `57c4e36a722a6b73cc9741cbb78caaad3979195ac6fb18d4afb8c18c99b1a4be`.
- Limitations: this validates the Darwin host using the pinned reference compiler and its bundled host runtime. GitHub-hosted Linux/macOS/Windows jobs and downloadable release artifacts were not run here. The wrapper's legacy-prefix translation is a logging adapter; it does not change the pinned compiler binary.

## 2026-11-21 — Mois seed and restricted fixed point

- Reference repository revision: `moisc` `2b5048aaf221527e22ea844f858b5d0f33f149c9` (local checkout; read-only).
- Host and OS: Apple Silicon, macOS; observed triple `aarch64-apple-darwin`.
- `moil`: locally installed `moil v0.3.0`.
- Observed commands: `make bootstrap-fixed-point` (chained join, check, build, self-host and compare targets).
- Observed result: check and the (then called "native") build passed; the seed compiled its own source to SnBC; the second image compared byte for byte equal to the first.
- SHA-256 of the two compared images: `2bff50e2757bd6fbd252f375832c445aa1b20a48aa9876bbe126f0da9e4482d1`.
- Limitations: a result for the subset implemented in the seed, using the `moil` runtime; it does not prove a full CLI, compilation of the `moisc` source, standalone execution without the C runtime, an independent reproducible build, DDC or general equivalence. The provenance of the imported source is in `bootstrap/README.md`.

## 2026-11-21 — seed smoke test and diagnostics

- Revision and host: same as the previous entry; `moil v0.3.0`, `aarch64-apple-darwin`.
- Commands: `make bootstrap-smoke`, `make bootstrap-diagnostics`, `make bootstrap-fixed-point`.
- Observed result: a fixture program compiled by the seed and run by the SnBC runtime printed `mois bootstrap ok`; lexically and syntactically invalid inputs failed with the expected phase and line; compiling its own source with the generated SnBC produced an image equal to the previous one.
- SHA-256 of both images of the restricted fixed point: `632aab95921a0ac749b8dca5ab575498f8a1ab004ad6636af148740f97ae1ef7`.
- Limitations: lowering diagnostics are still generic and have no span; fixtures are not a differential against `moisc`; runtime, argument CLI and standalone backend remain pending.

## 2026-11-21 — importable modules and camelCase names

- Environment: `moil v0.3.0`, `aarch64-apple-darwin`.
- Organization at that historical checkpoint: compiler modules in `bootstrap/src/`, functions and types in `camelCase`, files under 400 lines. The current convention is `PascalCase` for types and source files, and `camelCase` for functions, methods and variables. Historical module names in this entry predate the current naming convention.
- Commands: `moil check --project bootstrap/src`, `make bootstrap-smoke`, `make bootstrap-diagnostics`, `make bootstrap-fixed-point`.
- Observed result: cross-package imports and the multi-file project passed the check; smoke test and diagnostics passed; the Mois joiner generated the seed unit, which compiled the sources and reached byte-for-byte equality.
- SHA-256 of the stage 1 and 2 SnBC images: `6dab7126700e6416ade1ba2df110ea8486dc6cae989954d484330a0919c42740`.
- Limitations: the seed does not load modules/imports on its own yet; the temporary joiner strips headers to self-compile. The execution runtime is still the one from `moil`; broad compatibility and a standalone backend were not demonstrated.

## 2026-11-21 — path-based I/O and internal bootstrap assembly

- Environment: `moil v0.3.0`, `aarch64-apple-darwin`.
- Commands: `make bootstrap-fixed-point`, `make bootstrap-smoke`, `make bootstrap-diagnostics`.
- Observed result: the multi-file project binary accepted input/output paths as arguments; without arguments it compiled its own sources through `SourceJoin.moi` and used `SNL_OUTPUT`. The generated SnBC repeated the compilation without the external joiner, and the two images matched byte for byte. Smoke test and diagnostics passed with the new CLI.
- SHA-256 of the two SnBC images: `4d00222c46e427a3308bf1f7ede3935d8a6744222f7d074a2f7ac115b2482716`.
- Limitations: `Runtime.moi` wraps the argument, environment and byte calls, but those primitives and SnBC execution still come from the reference runtime. The internal assembly lists the compiler's own modules; general imports, full semantics, a Mois native backend and full compatibility with `moisc` remain pending.

## 2026-11-21 — structural SnBC reader in Mois

- Environment: `moil v0.3.0`, `aarch64-apple-darwin`.
- Commands: `make bootstrap-image-check`, `make bootstrap-fixed-point`.
- Observed result: `ImageReader.moi` accepted the image produced by the compiler, rejected a truncated image and was compiled as part of the compiler itself in the next generation. The stage 1 and 2 images matched byte for byte.
- SHA-256 of both images: `8ecf10657461d96e7033ed391ba1fdfd60400579e503e36ff7d5dd5cec4952cd`.
- Limitations: validation covers structure, sizes and the main indexes; it did not yet validate instructions/opcodes, did not execute SnBC in Mois and did not replace the reference runtime or backend.

## 2026-11-21 — SnBC instruction validation in Mois

- Environment: `moil v0.3.0`, `aarch64-apple-darwin`.
- Commands: `make bootstrap-fixed-point`, `make bootstrap-image-check`, `make bootstrap-smoke`; images derived from `stage1.mlbc` with an invalid opcode and an out-of-image jump were rejected by the Mois compiler.
- Observed result: `ImageCode.moi` checked instruction bounds, the last opcode, string/local/function indexes, arity, runtime calls, jumps and not-yet-implemented opcodes; the stage 1 and 2 images matched byte for byte.
- SHA-256 of both images: `d85c9e395f93e2b16d8156dc47589f619b8d6693f6d935b79ddbc00b8100d3ee`.
- Limitations: this validator does not execute bytecode, does not prove parity for every corpus, and still uses the previous runtime to build/run the stage images.

## 2026-11-21 — numeric SnBC executor in Mois

- Environment: `moil v0.3.0`, `aarch64-apple-darwin`.
- Commands: `make bootstrap-vm-numeric bootstrap-fixed-point bootstrap-image-check bootstrap-smoke` and `git diff --check`.
- Observed result: `vmStack.moi` and `vmNumeric.moi` executed two images generated by the seed. Both returned `48`, equal to the exit status of `moil run-snbc` for the same images. The cases cover locals, arithmetic, comparison, conditional branch and loop. The restricted fixed point stayed byte-for-byte equal; SHA-256 of both images: `ce8b1d0daf76aad72e1ffb43622d7963a6ad219e2a46e69eec0c3e0af645e724`.
- Limitations: the executor accepted only one function and numeric/boolean values; it did not execute strings, calls, objects, arrays, I/O or the compiler's own image. Native generation and I/O primitives still depended on the previous runtime. This result is not a full replacement of `moisc`.

## 2026-11-21 — probes of the SnBC runtime v0.3.0 and of `moil build`

- Environment: `moil v0.3.0`, `aarch64-apple-darwin`. Hand-assembled SnBC images (probe tool outside the repository) and programs compiled by the seed.
- Observed: `moil run-snbc` refuses an image with SET_INDEX (41) ("cannot read SnBC image"); SET_FIELD (38) expects the target on top and the value below, returning the value; `"ab" + "c" == "abc"` gives `false` and constants with the same content give `true` (string equality by identity, also in the `moil build` executable); `int + string` produces a spurious number; `bool == int` gives `false`; PRINT of unit prints an empty line; runtime calls 2/3/4 are `fileExists`, `readText` and `writeText`; the program receives no arguments (`argumentCount` = 0); depth overflow prints `error: call depth exceeded` with status 70.
- Observed: `moil build` generates SnBC and bundles the C VM ("bundled binary dependencies"; profile dominated by `run_function`); its lowering refuses `a[i].field` ("cannot lower field to SnBC"). The executables that earlier entries called a "native build" are therefore SnBC + C VM, not machine code of the program.
- Observed: `as -arch arm64` + `ld -lSystem` assemble and link an assembly `main` that returns 48; `ld` applies an ad-hoc signature (`adhoc,linker-signed`).
- Limitations: point probes; they do not cover every opcode or the full reference semantics.

## 2026-11-21 — the Mois SnBC executor runs the compiler image

- Environment: `moil v0.3.0`, `aarch64-apple-darwin`; compiler executable produced by `moil build` (SnBC + bundled C VM).
- Commands: `make bootstrap-vm bootstrap-diagnostics bootstrap-fixed-point bootstrap-image-check bootstrap-smoke`, `make bootstrap-vm-self`, `git diff --check`.
- Observed result: the stdout and exit-status differential between the Mois executor (`<image> run`) and `moil run-snbc` passed for `numericVm` (48), `numericFlow` (48), `hello` (0), `vmCalls` (16, recursion) and `vmComposite` (14, structs/arrays/strings). `vmEquality` and `vmHostText` gave the fixed expected output (value equality; arguments passed through), diverging on purpose from `run-snbc`. `vmStackOverflow` failed with `runtime error: Stack overflow` and status 70. `invalidRuntimeArity` was rejected by the seed.
- Observed result: in `bootstrap-vm-self`, the Mois executor ran `stage1.mlbc`; the guest compiler read its own sources, wrote `vm-stage.mlbc` through `SNL_OUTPUT` and exited with 0. `stage1.mlbc`, `stage2.mlbc` (through `run-snbc`) and `vm-stage.mlbc` matched byte for byte. SHA-256: `772cd2e01c2a2e7bc97ebc312d4c13679fb7e22b055d056817d6ac45d9ce563c`. Time: 3 min 08 s (185.6 s of CPU), against about 1 s for the compiler in the `moil build` executable.
- Limitations: the Mois executor runs on the C VM embedded by `moil build`, so execution still depends on the previous runtime and is not native (ADR-0005). Opcodes the compiler does not use (double, globals, variants, defer/spawn) are not executed. Errors go to stdout. Host strings use a scratch file in `/tmp` when compared (provisional boundary, ADR-0004). This is not DDC, clean-build reproducibility or a full replacement of `moisc`.

## 2026-11-21 — warning SNW0001 and a repeated executor gate

- Environment: `moil v0.3.0`, `aarch64-apple-darwin`.
- Commands: `make bootstrap-diagnostics bootstrap-vm bootstrap-fixed-point bootstrap-image-check bootstrap-smoke`, `make bootstrap-vm-self`, `git diff --check`.
- Observed result: `WarnMismatch.moi` compiled with status 0 and two `warning[SNW0001]` diagnostics, at lines 10 (`"seven" == 7`) and 13 (struct `!=` int); `WarnCompare.moi` compiled without diagnostics and returned 7 on the Mois executor. Compiling the compiler's own sources emitted no warnings. All quick gates passed.
- Observed result: the Mois executor ran the compiler image again with the current sources; `stage1.mlbc`, `stage2.mlbc` and `vm-stage.mlbc` matched byte for byte. SHA-256: `e5aa78db2ad50a0898e2eaaea287b6ac6a66a39063a6f3fbc8c259ab4ddef2dc`. Time: 3 min 09 s (187.5 s of CPU). This hash replaced the previous entry's hash as the current state.
- Observed in `moil run-snbc` v0.3.0: in `warnCompare`, `true == (1 < 2)` gives false (status 3), while the Mois executor gives true (status 7). So the gate checks that fixture only through the Mois executor.
- Limitations: the warning only covers known static types (literals, typed locals, parameters, fields); calls and indexing have an unknown type and produce no warning. The span is only the line. Address comparison (`&T`) does not exist in the subset yet.

## 2026-11-21 — native backend N1 (ADR-0005)

- Environment: `moil v0.3.0`, `aarch64-apple-darwin`; `as`/`ld` from the Command Line Tools (`-platform_version macos` = SDK version, `-lSystem`).
- Commands: `make bootstrap-native bootstrap-fixed-point bootstrap-vm bootstrap-diagnostics bootstrap-image-check bootstrap-smoke`, `make bootstrap-vm-self`, `git diff --check`.
- Observed result: the Mois compiler emitted aarch64 assembly for `numericVm`, `numericFlow` and `nativeCalls`; the assembled and linked arm64 Mach-O executables returned 48, 48 and 126, equal to the Mois executor and `moil run-snbc`. `Hello.moi` was refused with `unsupported opcode for native backend: 3`. Two emissions of the same source gave identical `.s` files (SHA-256 of `nativeCalls.s`: `62345b3011b88abbfc36cb0ac6524a5cd76a00b2c05876f6569f63518f67fe4c`).
- Observed result: with the native modules in the sources, the fixed point and the executor gate kept passing; `stage1.mlbc`, `stage2.mlbc` and `vm-stage.mlbc` matched. SHA-256: `47469d977b858b6b463acec9bce71475a3d87a7d23115e547fe5a2c939959951`.
- Limitations: N1 covered only the numeric subset (no strings, arrays, structs, printing or I/O); the compiler itself still runs in the `moil build` executable (SnBC + C VM); assembling and linking use the system `as`/`ld`; the generated code has no register allocation. There is no native fixed point and no native compiler (N3).

## 2026-11-21 — native runtime N2 with ownership (ADR-0006)

- Environment: `moil v0.3.0`, `aarch64-apple-darwin`; `as`/`ld` from the Command Line Tools.
- Commands: `make bootstrap-native`, `make bootstrap-fixed-point bootstrap-vm bootstrap-diagnostics bootstrap-image-check bootstrap-smoke`, `make bootstrap-vm-self`; `/usr/bin/time -l` on `nativeMemory.native` with 1, 8 and 32 arguments; `nm -u` on the native executables.
- Observed result: in `native` mode the compiler appended `bootstrap/runtime/*.moi` to the program and emitted assembly for both. Against the Mois executor (stdout and exit status): `hello` (0), `vmCalls` (16), `vmComposite` (14), `vmEquality` (0), `vmStackOverflow` (70, `runtime error: Stack overflow`), `nativeHostIo` (105: byte and text files, `fileExists`, arguments `alpha beta`, smallest integer, negative division, struct/array equality, `null`) and `nativeMemory` (160) matched. `vmHostText` printed `true true true`, exited with 1 and wrote `probe` to its file. The numeric fixtures still matched the Mois executor and `moil run-snbc`. `nativeUnsupported` (enum variant) was refused with `unsupported opcode for native backend: 42`.
- Observed result (memory): with `MOIS_MEMORY_REPORT=1`, every fixture that ends normally reported `live blocks 0, live bytes 0` at exit. `nativeMemory`, which allocates strings, arrays and objects every iteration and overwrites the previous ones, reported a peak of 1088 live bytes and a maximum resident set of 1 425 408 bytes for 20 000, 160 000 and 640 000 iterations (0.08 s, 0.66 s and 2.63 s). `nativeCycle` was rejected at the store that would close a cycle: `runtime error: strong reference cycle rejected for opcode 50`, status 70.
- Observed result (boundary): `nm -u` lists only `_close`, `_exit`, `_mmap`, `_munmap`, `_open`, `_read` and `_write`; `otool -L` lists only `libSystem.B.dylib`. The assembly of `vmHostText` does not mention `/tmp`. Two emissions of `nativeMemory.s` were identical (SHA-256 `eedc162d8e1fddc5135ac12f294877ce5c601b98f9fc04603ef57127d5b0ce11`).
- Observed result (self-compilation): with the N2 modules in the sources, `stage1.mlbc`, `stage2.mlbc` and `vm-stage.mlbc` matched byte for byte. SHA-256: `532917fb7347cbd90374d79b801b921eebae3e7cd4eeca1baee2d395683ce215`. `bootstrap-vm-self` took 4 min 54 s (290.9 s of CPU).
- Limitations: the compiler itself is still built by `moil build` and is not compiled natively (N3). Ownership is analyzed in the backend over SnBC stack slots; the frontend does not yet reject use-after-move or aliasing errors. Programs that end with a runtime error exit without the memory report. Byte copies and the release of locals go through runtime calls (slow paths). Cyclic data is rejected instead of supported (no weak references). Assembling and linking still use the system `as`/`ld`.

## 2026-11-21 — native compiler fixed point N3

- Environment: `moil v0.3.0`, `aarch64-apple-darwin`, macOS SDK 26.5; Command Line Tools `as`/`ld`.
- Command: `make bootstrap-native-self`.
- Observed result: the transitional `moil` seed emitted assembly for the ordered compiler modules plus the Mois native runtime. The linked native compiler compiled the same source, and the next linked native compiler repeated the build. Both assembly comparisons passed byte-for-byte.
- SHA-256 of the fixed-point compiler assembly: `796443bb0543c3f0b19b12f2b82bb80b9fd7347b90833929bcb43575a0c6cf82` (same hash for all three emissions in the direct run).
- Scope: native self-compilation and an assembly fixed point are demonstrated for this source order and host. Mach-O UUID/signature normalization, clean-environment reproducibility, independent DDC, general import resolution, and replacement of `moisc` are not demonstrated. The bootstrap still uses `moil` for its first compiler and `as`/`ld` to link every native stage.

## 2026-11-21 — stable frontend and lowering diagnostics

- Environment: `moil v0.3.0`, `aarch64-apple-darwin`.
- Commands: `make bootstrap-diagnostics bootstrap-fixed-point`, `python3 scripts/validate-planning-docs.py`, `git diff --check`.
- Observed result: lexical failures report `SNV1001` with a byte span, parser failures report `SNV2001` with the failing token span (including zero-width EOF spans), and lowering failures report `SNV3001` with line and function index. Positive warning fixtures remained unchanged. Diagnostic fixtures assert the complete output strings.
- Limitations: lowering span is not yet exact and the function index is not a stable symbol identity; semantic analysis still lacks structured diagnostics. Byte offsets are within the single input buffer, not mapped through source files because general import loading is not implemented.

## 2026-11-21 — local binding type annotations

- Environment: `moil v0.3.0`, `aarch64-apple-darwin`.
- Commands: `make bootstrap-diagnostics bootstrap-fixed-point bootstrap-native-self`, `python3 scripts/validate-planning-docs.py`, `git diff --check`.
- Observed result: the parser retains declared primitive or known struct types on `let`/`var` bindings. When both annotation and initializer types are known, a mismatch fails with `SNV4001` and the binding identifier span. The positive `typedLet` fixture returns 42; `invalidTypedLet` is rejected at byte span 54..55. Existing warning, SnBC fixed-point and native compiler fixed-point gates pass.
- Limitations: unknown expression types are not inferred or rejected; array annotations still map to the unknown type; assignment compatibility and function return types remain outside this slice.

## 2026-11-21 — local assignment type compatibility

- Environment: `moil v0.3.0`, `aarch64-apple-darwin`.
- Commands: `make bootstrap-diagnostics bootstrap-fixed-point bootstrap-native-self`, `python3 scripts/validate-planning-docs.py`, `git diff --check`.
- Observed result: assignment to a local with known type now rejects a known incompatible right-hand type using `SNV4002` and reports the binding identifier's byte span. Assignments where either side has unknown type retain the current subset behavior. Existing valid typed binding and earlier diagnostics remain gated.
- Limitations: assignment checks cover local variables only; fields, arrays, parameters, function returns and full subtype/nullable compatibility are not implemented.

## 2026-11-21 — field assignment type compatibility

- Environment: `moil v0.3.0`, `aarch64-apple-darwin`.
- Commands: `make bootstrap-diagnostics bootstrap-vm bootstrap-fixed-point bootstrap-native-self`, `python3 scripts/validate-planning-docs.py`, `git diff --check`.
- Observed result: assigning a known incompatible value to a known struct field is rejected with `SNV4003` and the field-name byte span. The positive field assignment returns 42; the negative fixture reports span 129..130. Local annotation and assignment diagnostics remain covered.
- Limitations: this check is limited to direct struct fields with known types; arrays, inherited fields, unknown expressions and other type relations remain unsupported.

## 2026-11-21 — array pop in SnBC and native backends

- Environment: `moil v0.3.0`, `aarch64-apple-darwin`.
- Commands: `make bootstrap-diagnostics bootstrap-native`, `make bootstrap-vm-self bootstrap-native-self`, `python3 scripts/validate-planning-docs.py`, `git diff --check`.
- Observed result: `ARRAY_POP` removes and returns the final element in both the Mois SnBC executor and the native backend. Integer and string fixtures pass; both backends report `runtime error: pop from empty array` with status 70. Native ownership reporting confirms zero live blocks at exit for successful pop fixtures.
- Limitations: the native backend supports the existing array layout and ownership model; this change does not add static array element typing or bounds/index assignment.

## 2026-11-21 — probe: making `bootstrap/library/` visible to the root build (SPEC-0001, before slice 6)

- Repository revision: `2fba2df` (master), in a scratch worktree; library files from `2fba2df` (static API) and from `mike/library-instance-api` (`BinarySearch`/`LinearSearch` with an instance API, snl#3). Nothing in the repository was changed by the probe.
- Host and OS: Linux 6.12, `x86_64-unknown-linux-gnu`; `moil v0.3.0` from the official Linux release (archive SHA-256 `f7d39f967407cdedc522b6bb1d21c199b188789dc27b00ba9e7100bc419ed8f8`); `MOIS_HOME` pointed at a scratch directory. Reference for project and dependency rules: `moisc` v0.3.0 `README.md` (read-only).
- Question: `make bootstrap-build` runs `moil build --project bootstrap/src`, which does not see `bootstrap/library/`. How can that build see the library without changing the self-compilation stage?
- Observed result, small probe (an `app/main.moi` with `import mois.library` that calls `BinarySearch().indexOf(...)`, and a `lib/` directory with the instance `BinarySearch.moi`):
  - `moil build --project app` alone, `--project app --project lib` and `moil build app/main.moi lib/BinarySearch.moi` all fail with ``error[MOISL0050]: package `mois.library` was not found``; the last one also prints `error: build needs a file.moi or project path`. `moil` v0.3.0 has no flag for several source roots.
  - Path dependency (in copies named `appC/` and `libC/`): `moil get ../libC` in `appC/` wrote `mod.sns` (`module appC`, `direct = ["libC@1.0.0"]`) and `mod.lock` (`module "libC" "1.0.0" path "../libC"`). `moil check --project` and `moil build --project` then passed; the executable printed `2` and exited with 3. The dependency directory needs no manifest. The build writes a dependency graph into `$MOIS_HOME/graph/`; with an empty `MOIS_HOME` it was rebuilt from `mod.lock` without `moil get`.
  - Staging directory: copying `app/*.moi` and `lib/*.moi` into one directory (flat, or with the library in a `library/` subdirectory) and running `moil build --project` on it passed with the same output and exit.
  - Symbolic link `app/library -> ../lib`: `moil build --project app` passed with the same output and exit.
- Observed result, compiler project (`bootstrap/src/` plus library files, library not called by the compiler):
  - Every library module in a `moil build` project is lowered, even when nothing calls it. With the whole `bootstrap/library/` of `2fba2df` visible (staging copy, symbolic link `bootstrap/src/library -> ../library`, or path dependency `moil get ../library`), `moil build` failed with 19 × `error[MOISL0400]: cannot lower call to SnBC`, 27 × `error[MOISL0400]: cannot lower field to SnBC` and 2 × `error[MOISL0400]: cannot lower assignment to SnBC`, then `error: failed to emit bytecode for project ...`. With only the static `BinarySearch.moi` and `LinearSearch.moi` of `2fba2df`, it failed with `error: invalid SnBC unit for native compilation` (a small project with one unused static module did build, so this is not a general rule).
  - With only the instance-API `BinarySearch.moi` and `LinearSearch.moi` of snl#3, both a staging directory (`bootstrap/src/*.moi` plus `library/`) and a path dependency (`mod.sns`/`mod.lock` in `bootstrap/src/` pointing at a directory holding those two files) built. The executable's self-compilation image (`SNL_OUTPUT=...`) had SHA-256 `8cb80e985dbf2f5d087098fa02960e184d38ac540ffc39d936201404c5f730ad`, equal to the baseline `moil build --project bootstrap/src` image.
  - Two `moil build` runs on the same unchanged inputs (baseline project and staging directory alike) produced executables that differ in one byte; the self-compiled SnBC images were identical. The `moil build` executable is not a reproducible artifact; the SnBC image is.
- Comparison:
  - Several roots or several input files: not supported by `moil` v0.3.0.
  - Path dependency: native to `moil`, relative paths, no copies; but the dependency directory must contain only modules the root can lower, so `bootstrap/library/` is usable only after SPEC-0001 slices 2–5. It adds `mod.sns`/`mod.lock` to `bootstrap/src/` and a cache in `$MOIS_HOME`. The seed and `SourceJoin.moi` ignore both files.
  - Symbolic link: works on Linux, but exposes the whole library (same restriction) and is unreliable on Windows checkouts.
  - Staging directory: works today, chooses modules by an explicit list (like `LIBRARY_ROOT_SOURCES` and the ordered list in `SourceJoin.moi`), needs no repository layout change, no global cache and no links, and uses only `mkdir`/`cp` like the rest of the Makefile.
- Conclusion: a generated staging directory under `build/`, filled from `bootstrap/src/*.moi` and an explicit list of migrated library modules, is the way for the root to see the library during SPEC-0001 slices 2–6. Adding the library leaves the self-compilation image unchanged while the compiler does not call it. Once every library module can be lowered by the root, a path dependency on `bootstrap/library/` becomes possible and should be probed again. Either way, `SourceJoin.moi` must list the same library modules when the compiler starts to use them, and the fixed point checks that.
- Not verified: a compiler module that calls the library (slice 6); `SourceJoin.moi` with library modules; Windows and macOS hosts; `moil build` with `--offline-cache`.

## 2026-11-21 — own root slice 1: committed SnBC seed (ADR-0009, proposed)

- Repository revision: branch `mike/seed-snbc-stage1` on top of `2fba2df`; `bootstrap/src/` unchanged.
- Host and OS: Linux 6.12, `x86_64-unknown-linux-gnu`.
- Reference: `moil v0.3.0` from the official `moisc-linux-x86_64.tar.gz` release (archive SHA-256 `f7d39f967407cdedc522b6bb1d21c199b188789dc27b00ba9e7100bc419ed8f8`), not on `PATH`, passed as `SNL=`.
- Commands: `make bootstrap-seed-refresh`; `make bootstrap-fixed-point bootstrap-seed-fixed-point` from an empty `build/`; `make bootstrap-seed-stage` with an `SNL` wrapper that exits with an error for `check` and `build`; `make bootstrap-seed-stage` with one byte of the seed altered; `sh scripts/hooks/validate-planning-docs.sh`; `git diff --check`.
- Observed result: the seed run by `moil run-snbc` compiled the sources into `seed-stage1.mlbc`, which compiled them into an identical `seed-stage2.mlbc`; `seed-stage1.mlbc` was byte-for-byte equal to `stage1.mlbc` from the `moil build` path, and `stage1.mlbc` equalled `stage2.mlbc`. The seed chain passed with the wrapper that forbids `moil check`/`moil build` (the same wrapper made `bootstrap-build` fail, so the wrapper works). An altered seed was rejected by the hash check before execution. Documentation validation and `git diff --check` passed.
- Probe: an image produced from `HEAD~5` of `2fba2df` (SHA-256 `b974d15434a9d01a1dd56f50b5650913b50025a5f3dd80cddf1bd4f758306ec9`), run by `moil run-snbc`, compiled the current sources into the current fixed-point image in one generation.
- Probe: the native backend, run on this host, emitted the compiler's aarch64-apple-darwin assembly (4350137 bytes, SHA-256 `a6a547e492ccae162b979e00a32a0684581e6fe1c118ff37f8f60d8fe38ee985`) identically twice. It was not assembled or run.
- Artifacts/hash: seed, `seed-stage1`, `seed-stage2`, `stage1` and `stage2` SHA-256 `8cb80e985dbf2f5d087098fa02960e184d38ac540ffc39d936201404c5f730ad` (142693 bytes).
- Also passed on this host: `bootstrap-smoke`, `bootstrap-diagnostics`, `bootstrap-image-check`, `bootstrap-vm`. Not run: `bootstrap-vm-self`; native and library gates (they need the aarch64-apple-darwin toolchain).
- Limitations: the seed chain still runs on the `moil` C VM (`run-snbc`), so this is not an own root and not DDC. The `mois-bootstrap` CLI still comes from `moil build`. Equality of the seed with the image produced on `aarch64-apple-darwin` has not been checked. This is not a clean-environment reproducibility claim.

## 2026-11-21 — seed check against the `moil` C VM boolean comparison defect

- Repository revision: branch `mike/seed-snbc-stage1` (ADR-0009 slice 1); `bootstrap/src/` unchanged from `2fba2df`.
- Host and OS: Linux 6.12, `x86_64-unknown-linux-gnu`; `moil v0.3.0` from the official Linux release.
- Context: on this host the `moil` C VM (`moil build` executables and `moil run-snbc`) gives wrong results for some comparisons of a boolean local with a boolean literal (reported in PR #2). The committed seed was produced by the compiler running on that VM.
- Probe (scratch file outside the repository): in a method of a class with a field, `let local = false` followed by `local == false` printed `false` under `moil build` and under `moil run-snbc` (image compiled by the seed), and `true` under `moil run` and under the Mois executor (`mois-bootstrap <image> run`). `local != true`, `!local`, integer comparisons and the same code in free functions gave correct results in every engine. The exact trigger was not isolated.
- Audit: the only boolean-literal comparisons in `bootstrap/src/` are in `VmLoad.moi` and `VmFast.moi` (executor) and in `NativeBackend.moi` and `NativeInstructionEmitter.moi` (native backend). None is in the lexer, parser, emitter, `SourceJoin.moi` or the SnBC writer. Comparisons between boolean expressions that are not literals were not audited.
- Command: `SNL_OUTPUT=build/bootstrap/vm-seed.mlbc build/bootstrap/mois-bootstrap bootstrap/seed/compiler.mlbc run` (the seed image run by the Mois executor, which gives the correct result in the probe).
- Observed result: exit 0 after 2 min 21 s; `vm-seed.mlbc` SHA-256 `8cb80e985dbf2f5d087098fa02960e184d38ac540ffc39d936201404c5f730ad`, byte-for-byte equal to the seed and to `stage1.mlbc` from the `moil build` path.
- Conclusion: for the current sources, the SnBC emitted by the compiler is the same whether it runs on the C VM or on the Mois executor, so the defect did not change the seed's output. The seed's own bytes come from a compiler built and run on the affected VM, and they reproduce themselves on the Mois executor.
- Limitations: the Mois executor is itself built by `moil build` and runs on the same C VM; it is a second interpreter of the compiler's SnBC, not an independent root, so this is not DDC. A later source change could reach an affected comparison in the SnBC path; `bootstrap-seed-fixed-point` does not detect that by itself, because both of its chains run on the C VM.

## 2026-11-21 — probes: enum variants, match, doubles and globals

- Environment: `moil v0.3.0` (`moisc-linux-x86_64.tar.gz` from the v0.3.0 release, SHA-256 `f7d39f967407cdedc522b6bb1d21c199b188789dc27b00ba9e7100bc419ed8f8`), host `Linux 6.12 x86_64`.
- Commands: the seed (`make bootstrap-build`) compiled `VmEnumMatch.moi`, `VmVariantValue.moi` and two scratch probes (a `1.5` literal; a top-level `var`); each was also run with `moil run` and, when it compiled, `moil run-snbc`.
- Observed result: the seed lowers unit variants to `VARIANT` (42, payload count 0) and `match` arms to `IS_VARIANT` (43), `EQ` (24), binding stores and a final trap (52). Before this change, both the Mois executor (`runtime error: unsupported opcode 42`) and the native backend (`unsupported opcode for native backend: 43`) rejected them. `moil run` compares variants by name and prints the variant name (`true false true Red Amber`); `moil run-snbc` compares them by identity and prints an empty line (`false false true` and two empty lines). Integer-only enum programs agree on stdout and exit status (147). The seed rejects the double literal (`SNV2001`) and the top-level `var` (`SNV2001`); `moil run` rejects the top-level `var` too (`MOISL0023`). `moil check` rejects a non-exhaustive `match` with `MOISL0205`; the seed accepts it and the program traps at run time.
- Limitations: doubles and globals have no frontend lowering, so no fixture can reach a backend; they stay outside this slice.

## 2026-11-21 — unit enum variants and match in the SnBC and native backends

- Environment: as in the previous entry (Linux x86_64; no aarch64-apple-darwin host). Extra tools for checks only: clang 19.1.7 (`-target arm64-apple-macos13`), `aarch64-linux-gnu-gcc` 14.2.0, `qemu-aarch64` 10.0.13.
- Commands: `make bootstrap-smoke bootstrap-diagnostics bootstrap-image-check bootstrap-fixed-point bootstrap-vm`, `make bootstrap-vm-self`, `python3 scripts/validate-planning-docs.py`, `git diff --check`.
- Observed result: all listed targets passed. The `vmEnumMatch` differential against `moil run-snbc` passed (exit 147); `vmVariantValue` printed `true false true Red Amber` with exit 3; `vmMatchNoArm` reported `runtime error: bodyless routine trapped` with status 70. SnBC stage images matched (SHA-256 `e9e0b89ec5f2792945eff6a0ee89fe52603df14dc7ef770dbaf1766701bea192`), and the Mois executor reproduced `stage1.mlbc` from the compiler image.
- Native, not executed on the qualified host: the native assembly for the 15 fixtures below assembled for `arm64-apple-macos13` with clang. It was then rewritten to ELF syntax and linked with a translation layer for `_open`/`_mmap` flags. That harness is a scratch tool outside the repository. Under `qemu-aarch64`, `vmEnumMatch` (147), `vmVariantValue` (3), `vmMatchNoArm` (70), and 12 existing fixtures (`numericVm`, `numericFlow`, `nativeCalls`, `hello`, `vmCalls`, `vmComposite`, `vmEquality`, `vmStackOverflow`, `nativeHostIo`, `staticMethods`, `vmArrayPop`, `vmArrayPopString`) matched the Mois executor's stdout and status, with zero live blocks where the gate requires it. This assembly came from the compiler image running on the Mois executor, not from `build/bootstrap/mois-bootstrap`; the next item explains why.
- Host defect found: on `linux-x86_64`, `moil v0.3.0`'s C VM (`moil build` bundles and `moil run-snbc`) gives wrong results for some `x == false` comparisons after earlier calls; `moil run` and the Mois executor give the right ones. Reproducer: a method that runs `if flag { ... }` with `true`, then `let local = false` followed by `local == false`, prints `false`. Because of this, the Linux `mois-bootstrap` binary drops ownership instrumentation and depth checks from functions with locals. Native assembly from that binary is therefore not trustworthy on this host.
- Not verified: `nativeMemory`, `vmHostText` and `nativeCycle` under the harness, `make bootstrap-native` and `make bootstrap-native-self` (they need macOS `as`/`ld`/`xcrun`), Mach-O linking and execution, and the native compiler fixed point. On qemu, the native compiler built from Mois-executor assembly reported `invalid generated SnBC image` for every input. Whether the ELF harness or the host defect causes this is not established. The aarch64-apple-darwin gates still have to run on the qualified host.

## 2026-11-21 — match exhaustiveness on enums (SNV4004)

- Environment: `moil v0.3.0` official Linux release, `x86_64-unknown-linux-gnu` (shared box); reference source read from the `moisc` tag `v0.3.0` (`semantic/check_match.c`, `src/parse/parse_type.c`).
- Probe (reference): `moil check` on enum matches. A match with a variant missing and no `_`/binding arm fails with `error[MOISL0205]: non-exhaustive match on 'Color': missing variant ...`, positioned at the `match` keyword, for statement and expression forms and for local, parameter, field and call subjects. `_` and binding arms are accepted; matches on `int` without a catch-all are not checked.
- Reference defect found: in `v0.3.0` a qualified pattern keeps its full name (`Color.Red`) while the check compares it with the bare member name (`Red`), so every enum match without a catch-all is rejected, even one that covers all variants, always naming the first variant. A bare variant name (`Red ->`) is parsed as a binding, so a match written with bare names is accepted even when a variant is missing. The seed follows the documented rule of `sn_check_match_exhaustiveness` (compare member names, report the first missing variant) and does not copy this defect.
- Correspondence: `SNV4004` corresponds to `MOISL0205` ([diagnostics.md](diagnostics.md)). Differentials compare the table row and the position, not the literal code.
- Implementation: `MatchCheck.moi` runs after the subject is lowered. When the subject's static type is a known enum and no arm is `_` or a binding, each variant must appear as a variant pattern (qualified or bare known member); otherwise `error[SNV4004]: non-exhaustive match on 'E': missing variant 'V' at line L, span a..b` (the real output quotes the names with backticks) with the `match` keyword span. `emitUnit` no longer overwrites the token of typed diagnostics with the function index.
- Commands: `make bootstrap-diagnostics bootstrap-smoke bootstrap-image-check bootstrap-fixed-point bootstrap-vm` (all pass), `make bootstrap-vm-self` (pass, 2 min 23 s), native emission of `nativeCalls`, `nativeMemory`, `nativeHostIo` plus `clang -c -target arm64-apple-macos13` on the result (pass), `sh scripts/hooks/validate-planning-docs.sh`, `git diff --check`.
- Differential on fixtures: `invalidMatchExpression` gives `SNV4004 ... missing variant 'Wait' at line 11, span 130..135`; `moil check` rejects it with `MOISL0205` at 11:12 (it names `Stop` because of the defect above). `invalidMatchStatement` (bare names, `Go` missing) gives `SNV4004 ... missing variant 'Go' at line 12, span 136..141`; `moil check` accepts it (bare names are bindings there), a recorded divergence. `matchExhaustive` (all variants, `_`, binding, `int` without catch-all, statement form) compiles and returns 42 under `moil run-snbc`; `moil check` rejects its complete qualified matches because of the defect. A probe corpus of ten cases (local, parameter, field, call, bare names, statement, complete, `_`, binding, `int`) agrees with the documented rule except the call subject, which the seed does not check yet.
- Not verified: `make bootstrap-native`, `bootstrap-native-self` and `bootstrap-library` need macOS (`xcrun`, Mach-O); the Mois VM on `master` lacks `VARIANT`/`IS_VARIANT` (added in PR #2), so the positive fixture runs on the `moil` C VM.
- Limitations: function return types are not tracked, so `match f()` is not checked; no arm guards exist in the subset; duplicate or unreachable arms are not reported.

## 2026-11-21 — immutable bindings (SNV4005)

- Environment: `moil v0.3.0` official Linux release, `x86_64-unknown-linux-gnu` (shared box).
- Probe (reference): `moil check` rejects with `MOISL0047` ("`x` is an immutable `let` binding and cannot be reassigned") an assignment to a `let` local (also when declared without an initializer), to a parameter, to a `for` binding, to a `match` binding and through `+=`. Pushing to a `let` array and assigning a field of a `let` object are accepted.
- Implementation: the parser produces node 36 for `let` and keeps node 21 for `var`. Locals carry a mutability flag (`loc_mut`): `var` locals and compiler temporaries are mutable; `let`, parameters and `for`/`match` bindings are not. Assigning to an immutable local fails with `error[SNV4005]: cannot assign to immutable binding at line L, span a..b` at the binding name in the assignment. It corresponds to `MOISL0047` ([diagnostics.md](diagnostics.md)).
- Commands: `make bootstrap-diagnostics bootstrap-smoke bootstrap-image-check bootstrap-fixed-point bootstrap-vm` (pass), `make bootstrap-vm-self` (pass, about 2 min 24 s), the Linux part of `bootstrap-library` (the five joined library fixtures compile, run in the Mois VM and emit native assembly), native emission of `nativeCalls`, `nativeMemory`, `nativeHostIo`, `nativeCycle`, `numericFlow` (pass), `sh scripts/hooks/validate-planning-docs.sh`, `git diff --check`.
- Differential: `invalidImmutableLet`, `invalidImmutableParam` and `invalidImmutableFor` are rejected by both compilers on the same line (seed lines 5, 4, 6; spans 68..69, 60..61, 97..98; reference `MOISL0047` at 5:11, 4:11, 6:14). `immutableBindings` (a `var` reassigned, a field of a `let` object assigned, a push on a `let` array) returns 42 in the Mois VM and in `moil run`.
- Not verified: `bootstrap-native`, `bootstrap-native-self` and the Mach-O half of `bootstrap-library` need macOS.
- Limitations: compound assignment (`+=`) and block arm bodies are outside the seed subset, so those reference cases are not covered.

## 2026-11-21 — semantic diagnostic gap inventory and statement lines for SNV3001

- Environment: `moil v0.3.0` official Linux release, `x86_64-unknown-linux-gnu` (shared box); `moisc` source at tag `v0.3.0` for code meanings.
- Probe: 41 negative programs (one error each) inside the seed subset, run through `moil check`, `moil build` when check passes, and the seed. The result table is the gap inventory in [diagnostics.md](diagnostics.md). Two cases came from the team: a move out of an array element (`MOISL0251` in check and build) and a method call through a local alias of a field (accepted by check, `MOISL0400` in build). The seed accepts the alias case and lowers it. On the move case it fails one statement later, with `SNV3001`, because the moved local has an unknown type.
- Finding: before this change `SNV3001` always reported the last line of the input, because `cx.line` held the lexer's final line during lowering. For example, `let cell = cells[0]` followed by a field use reported the closing line of `main`.
- Implementation: every node records the first line of the statement that created it (`nline`, set while parsing the statement). `emitStmt` makes that line current while it lowers the statement, so `SNV3001` names the failing statement. `invalidRuntimeArity` now reports line 6 (was 8) and `invalidStaticCall` line 14 (was 15), which are the failing statements. The undefined name, undefined function, unknown field, unknown method, non-callable and `break`/`continue` cases report the reference's line.
- Commands: `make bootstrap-diagnostics bootstrap-smoke bootstrap-image-check bootstrap-fixed-point bootstrap-vm` (pass), `make bootstrap-vm-self` (pass, about 2 min 28 s), `sh scripts/hooks/validate-planning-docs.sh`, `git diff --check`.
- Not verified: macOS native gates.
- Limitations: a failure outside any statement (function signature) still reports the line of the last lowered statement. The function index in `SNV3001` is unchanged.

## 2026-11-21 — call argument counts (SNV4006)

- Environment: `moil v0.3.0` official Linux release, `x86_64-unknown-linux-gnu` (shared box).
- Probe (reference): `moil check` reports `MOISL0131` ("expected N argument(s), found M") for function calls, instance method calls and constructor calls with extra arguments. Before this change the seed emitted a function call with too few arguments, and the validator then rejected the image (`invalid generated SnBC image`). A constructor with an extra argument was accepted.
- Implementation: every user call site (function, static method, instance method through a local or an implicit receiver, async call, `defer`, `pulsar`) compares the argument count with the callee's parameter count before lowering (`fn_ar` includes the receiver; messages show source counts). A positional constructor fails when it has more arguments than the class has fields; fewer arguments still take the field initializers or defaults. The diagnostic is `error[SNV4006]: expected N argument(s), found M at line L, span a..b` at the called name. It corresponds to `MOISL0131` ([diagnostics.md](diagnostics.md)).
- Differential: `invalidCallArity`, `invalidMethodArity` and `invalidConstructorArity` are rejected by both compilers with the same counts on the same line (seed lines 8, 13, 9; reference 8:15, 13:23, 9:22).
- Commands: `make bootstrap-diagnostics bootstrap-smoke bootstrap-image-check bootstrap-fixed-point bootstrap-vm` (pass), `make bootstrap-vm-self` (pass), the Linux part of `bootstrap-library` and native emission of six native fixtures (pass), `sh scripts/hooks/validate-planning-docs.sh`, `git diff --check`.
- Not verified: macOS native gates.
- Limitations: calls through `Runtime.*` keep their own `SNV3001` check. Whether the reference requires every field in a positional constructor is not probed, so the seed only rejects extra arguments.

## 2026-11-21 — seed refresh after the semantic checks (ADR-0009 update flow)

- Repository revision: branch `inhegas/seed-refresh` on top of `600ed17` (`master` after snl#4, #7, #8 and #9); only `bootstrap/seed/` and this log change.
- Host and OS: Linux, `x86_64-unknown-linux-gnu` (shared box); `moil v0.3.0` from the official Linux release.
- Reason: from snl#4 on, `make bootstrap-seed-fixed-point` failed. The seed `8cb80e985dbf2f5d087098fa02960e184d38ac540ffc39d936201404c5f730ad` stopped with `error[SNV3001]: unsupported construct or invalid lowering` while compiling the current sources, because its own source list (`ownSource()` in `SourceJoin.moi`) predates `MatchCheck.moi`. This is the refresh case of step 2 in `bootstrap/seed/README.md`.
- Commands: `make bootstrap-seed-refresh` from an empty `build/`; `make bootstrap-seed-fixed-point`; `SNL_OUTPUT=build/bootstrap/vm-seed.mlbc build/bootstrap/mois-bootstrap bootstrap/seed/compiler.mlbc run`; `python3 scripts/validate-planning-docs.py`; `git diff --check`.
- Observed result: the new seed (148729 bytes, SHA-256 `cf64d0d31cb50b124af68b7f2dc78b9788f011a149528d36bef7ee4430397706`) passed its hash check; `seed-stage1.mlbc` equalled `seed-stage2.mlbc` and `stage1.mlbc` from the `moil build` path. The seed run by the Mois executor exited with 0 and produced `vm-seed.mlbc` with the same SHA-256, as ADR-0009 requires on this host because of the `moil` C VM boolean comparison defect.
- Not verified: equality with an image produced on `aarch64-apple-darwin`; native and library gates (they need macOS).
- Limitations: same as the first seed entry: the seed chain runs on the `moil` C VM, so this is not an own root and not DDC.

## 2026-11-21 — instance API for the search library (ADR-0007, SPEC-0001 slice 1)

- Repository revision: branch `mike/library-instance-api` on top of `2fba2df`.
- Host and OS: Linux 6.12, `x86_64-unknown-linux-gnu`; `moil v0.3.0` from the official Linux release (archive SHA-256 `f7d39f967407cdedc522b6bb1d21c199b188789dc27b00ba9e7100bc419ed8f8`).
- Probes (scratch files outside the repository): a fieldless class created with `Finder()`, with instance methods, an unqualified sibling call and the object passed as a typed parameter, passed `moil check` and `moil build`; the executable, `moil run-snbc` on the Mois compiler's image and the Mois executor all printed `2 false 1` and exited with 17. The current `librarySearch` fixture joined with the static `BinarySearch`/`LinearSearch` passed `moil check` but `moil build` rejected it with `invalid SnBC unit for native compilation`.
- Probes for later slices (scratch files outside the repository, same host and `moil`): a method of class `Holder` that runs `let alias = counter` (a field) and then `alias.bump(5)` passed `moil check`, but `moil build` failed with `error[MOISL0400]: cannot lower call to SnBC` at `return alias.bump(5)`, then `error: failed to emit bytecode for 'aliasCall.moi'`; the seed compiled it and the Mois executor printed `6`. A method of class `Pool` that runs `let cell = cells[0]` on a `Cell[]` field failed `moil check` and `moil build` with ``error[MOISL0251]: cannot move a value out of an array element or field; borrow it with `&` or build a copy`` at that line; the seed rejected the program with `error[SNV3001]: unsupported construct or invalid lowering at line 23, function #0` (line 23 is the end of `main`, so the seed's location is not exact). SPEC-0001 slices 3–5 depend on both restrictions.
- Change: `BinarySearch` and `LinearSearch` use instance methods; `librarySearch` creates them with `BinarySearch()` and `LinearSearch()`. New gate `make bootstrap-library-root` joins each fixture with the instance-API modules only. It also compares stdout and exit status with `bootstrap/fixtures/expected/librarySearch.stdout` and `.status`, captured from the fixture and library of `2fba2df` (before the migration) compiled by the Mois compiler, where `moil run-snbc` and the Mois executor agreed (exit 53).
- Commands: `make bootstrap-library-root`; the SnBC half of `bootstrap-library` (check, Mois compiler, `moil run-snbc` against the Mois executor) for all five library fixtures, run by hand; `make bootstrap-fixed-point bootstrap-vm`; native emission (`<joined.moi> <out.s> native`) for `librarySearch`; `sh scripts/hooks/validate-planning-docs.sh`; `git diff --check`.
- Observed result: in `bootstrap-library-root`, the `moil build` executable, `moil run-snbc` and the Mois executor agreed on stdout and exit status 53 for `librarySearch`, and matched the committed expected files (`4 -1 1 3 7 true -1 1 3 2 4 -1`, one value per line). With one line of the expected stdout altered, and separately with the expected status set to 54, the gate failed. SHA-256 of `librarySearch.root.mlbc`: `7f90b57a8be915849b7f258bde8483fb787a699c8005b0cd9a88fba8c33830e9`. The SnBC half of `bootstrap-library` passed for all five fixtures (exits 53, 204, 73, 12, 104). The fixed point and the executor differential still pass. The native backend emitted assembly for `librarySearch` without errors.
- Not verified: the native half of `bootstrap-library` (assembly, link, run, zero live blocks) for the changed fixture, which needs the aarch64-apple-darwin host. The compiler does not use the library yet.
- Limitations: only stateless types are migrated. `Sorting`, `IntCell`/`IntArray`, `BinaryHeap`, `BinaryTree` and `IntMap` still use static methods and are not built by `moil build`; stateful types also have to respect the other root rules (no method calls on fields, no shared arrays between fields).

## 2026-11-21 — probes for the library and borrow-checker specifications

- Repository revision: `2fba2df` (master).
- Host and OS: Linux 6.12, `x86_64-unknown-linux-gnu`; `moil v0.3.0` Linux binary (SHA-256 `47bc06a3106fecf7b94d740e6b53144361153b9c7b6dfd368460396ecb8b68c5`); seed compiler built from `2fba2df` with `moil build --project bootstrap/src`.
- Commands (scratch files outside the repository): `moil check`, `moil build`, the seed (`<input.moi> <output.mlbc>`), `moil run-snbc` and the Mois executor (`<image.mlbc> run`) on small programs; each library fixture joined as in `bootstrap-library` and built with `moil build`.
- Observed result (library, SPEC-0001): every library fixture fails `moil build`. Joined only with its own modules, `librarySearch`, `librarySorting`, `libraryBinaryTree` and `libraryIntMap` fail with `invalid SnBC unit for native compilation`; `libraryBinaryHeap` fails with 19 × `MOISL0400 cannot lower call to SnBC`, all on calls through `let store = storage`. Inside a method, `let cell = cells[index]` is rejected by `moil check` with `MOISL0251`; the seed rejected that program with `SNV3001`. Passing the element to a private method with a typed parameter (`readCell(cells[index])`) instead passed `moil build`; the executable, `moil run-snbc` on the seed's image and the Mois executor all printed `11 20 2` and exited with 0. Methods named `append`, `at`, `put` and `count` were not intercepted.
- Observed result (ownership, SPEC-0002): `moil check` rejects with `MOISL0240` a use after `var b = a` for an array and for an object, a use after a move inside an `if`, and an assignment followed by a use of a moved local; it rejects `var taken = holder.items` with `MOISL0251`. It accepts a use after passing an array as a call argument, and uses after copying a string or an int. The seed accepts all of these; for the array use after move, both executors printed `3` and exited with 3. The seed rejects `total(&a)` with `SNV2001` at the `&`, which `moil check` accepts.
- Limitations: point probes on Linux; the `moil v0.3.0` Linux C VM miscompares some `x == false` expressions, so only the Mois executor is independent of that VM. Not repeated on `aarch64-apple-darwin`. The native backend was not run.

## 2026-11-21 — instance API for `Sorting` and staged first-stage project (SPEC-0001 slice 2)

- Repository revision: branch `mike/library-sorting-instance` (snl#10), first written on top of `b7d763e` (snl#3) and then merged with `master` at `a866277`, which contains snl#3 squash-merged and the seed refresh of snl#11.
- Host and OS: Linux 6.12, `x86_64-unknown-linux-gnu`; `moil v0.3.0` from the official Linux release (archive SHA-256 `f7d39f967407cdedc522b6bb1d21c199b188789dc27b00ba9e7100bc419ed8f8`).
- Probe: `librarySorting` joined with the static `Sorting.moi` failed `moil build` with `error: invalid SnBC unit for native compilation`, then `error: native build failed for '...'`.
- Expected output: `bootstrap/fixtures/expected/librarySorting.stdout` and `.status` were captured from the pre-migration fixture and library (`b7d763e`) compiled by the Mois compiler, where `moil run-snbc` and the Mois executor agreed: `-8 -3 0 1 5 5 9 12 `, `true`, `false`, `5`, `0`, `7`, exit 12.
- Change: `sorted`, `isSorted` and the private `sortRange` are instance methods; `librarySorting` creates `Sorting()`. `LIBRARY_ROOT_SOURCES` is `binarySearch linearSearch sorting` and `LIBRARY_ROOT_FIXTURES` is `librarySearch librarySorting`. `bootstrap-check` and `bootstrap-build` now run on `build/bootstrap/root-project/`, staged by the new `bootstrap-root-project` target from `bootstrap/src/*.moi` and `library/` with the modules in `LIBRARY_ROOT_SOURCES` (SPEC-0001, decision 2). `SourceJoin.moi` is unchanged because the compiler does not call the library yet. A new `.gitattributes` exempts `bootstrap/fixtures/expected/*` from whitespace checks, because the expected stdout keeps the fixture's trailing space byte for byte.
- Commands, one at a time from an empty `build/` (repeated after the merge): `make bootstrap-fixed-point`, `make bootstrap-seed-fixed-point`, `make bootstrap-library-root`, `make bootstrap-vm`, `make bootstrap-smoke`, `make bootstrap-diagnostics`; the SnBC half of `bootstrap-library` for all five fixtures by hand, with native assembly emission for each; `sh scripts/hooks/validate-planning-docs.sh`; `git diff --check`.
- Observed result: in `bootstrap-library-root`, the `moil build` executable, `moil run-snbc` and the Mois executor agreed and matched the expected files for `librarySearch` (exit 53) and `librarySorting` (exit 12). SHA-256 of the SnBC images: `librarySearch.root.mlbc` `f0996877c37677be1cfeb8a83e80ff3308b1c7b8c74d53e28e0996bae1a63749` (it differs from slice 1 because the fixture is now joined with `Sorting.moi` too), `librarySorting.root.mlbc` `2260d20a27d5d7897aae6e1c7a2c58322e0e1d47cff70f031e19a051b6c4eb87`. Before the merge with `a866277`, the staged project gave `stage1.mlbc` = `stage2.mlbc` SHA-256 `8cb80e985dbf2f5d087098fa02960e184d38ac540ffc39d936201404c5f730ad`, the value of the unstaged build at that revision. After the merge, `make bootstrap-fixed-point bootstrap-seed-fixed-point` with the staged project gave `stage1.mlbc`, `stage2.mlbc` and `seed-stage1.mlbc` SHA-256 `cf64d0d31cb50b124af68b7f2dc78b9788f011a149528d36bef7ee4430397706` (148729 bytes), equal to the committed seed of `a866277`; the staged first stage does not change the self-compilation image. The executor differential, smoke and diagnostics passed. The SnBC half of `bootstrap-library` passed for all five fixtures (exits 53, 204, 73, 12, 104), and native assembly was emitted for each.
- Not verified: the native half of `bootstrap-library` and `make bootstrap-native` (they need aarch64-apple-darwin). Only SnBC hashes are compared; `moil build` executables are not reproducible byte for byte (snl#6).

## 2026-11-21 — call argument types (SNV4007)

- Environment: `moil v0.3.0` official Linux release, `x86_64-unknown-linux-gnu` (shared box). Branch `feature/arg-types` on `dba36d4` (`master` after snl#10).
- Probe (reference): `moil check` reports `MOISL0132` ("argument 1 has the wrong type") at the opening `(` of a function call, a positional constructor, an instance method call and `xs.push` when the argument's known type does not match the parameter or element type. Before this change the seed accepted those programs.
- Implementation: when both types are known, every user call site compares each argument with the corresponding parameter (`par_ty`): functions, static methods, instance methods (through a local or the implicit receiver) and async calls. A positional constructor compares each provided argument with the field type, in field order. `push` compares the element with the receiver's element type when the receiver has a known array type. `T[]` annotations now keep that element type (a known primitive `T` becomes `T-20`; a known struct `T` becomes `T+10000`). The diagnostic is `error[SNV4007]: argument type does not match parameter at line L, span a..b` at the opening `(`. It corresponds to `MOISL0132` ([diagnostics.md](diagnostics.md)).
- Differential: `invalidArgType`, `invalidConstructorType`, `invalidMethodArgType` and `invalidPushType` are rejected by both compilers on the same line, and the seed span starts at the reference column's byte (seed spans 118..119, 97..98, 235..236 and 80..81; reference 8:17, 8:18, 13:23 and 5:12). The positive `argTypes` fixture (typed function, constructor, method and `push`) compiles and returns 42 under `moil run-snbc` and the Mois executor.
- Commands: `make bootstrap-diagnostics bootstrap-smoke bootstrap-image-check bootstrap-fixed-point bootstrap-vm` (pass), `make bootstrap-seed-fixed-point` (pass; the committed seed still compiles these sources), `make bootstrap-vm-self` (pass), the Linux half of `bootstrap-library` and `make bootstrap-library-root` (pass), `sh scripts/hooks/validate-planning-docs.sh`, `git diff --check`.
- Observed result: `stage1.mlbc` = `stage2.mlbc` = `seed-stage1.mlbc` = `seed-stage2.mlbc`, SHA-256 `cc5a81fb75e4c0d2798921870e9fb1329f9c1c628b90354181c3ecafb6b18d58`. The committed seed remains `cf64d0d31cb50b124af68b7f2dc78b9788f011a149528d36bef7ee4430397706`.
- Not verified in hosted CI: macOS, Windows and Linux runner results.
- Limitations: a call argument or `push` element of unknown type is still accepted. Array literals keep type 0, so `var xs: int[] = [1, 2]` is accepted (declared known, inferred unknown). `Runtime.*` and print builtins are unchanged. After merge, run `make bootstrap-seed-refresh` so the committed seed itself performs `SNV4007`; no new file was added to `ownSource()`, so the current seed already builds these sources.

## 2026-11-21 — native mode after SNV4007 (runtime string types)

- Environment: `moil v0.3.0` official Linux release, `x86_64-unknown-linux-gnu` (shared box). Branch `hotfix/native-arg-type` on `34dceb7` (`master` after snl#12).
- Probe: after snl#12, `mois-bootstrap <file> <out.s> native` failed for every program, including `return 3` and `Hello.moi`, with `error[SNV4007]: argument type does not match parameter at line 281, span 10095..10096` (hello: line 284, span 10166..10167). The SnBC path was unaffected. The first site was `Runtime.outputString("runtime error: ")` in the appended `bootstrap/runtime/Runtime.moi`: `appendNativeRuntime` joins the runtime after the user source, and the runtime declared `outputString(text: int)` / `outputStringTo(..., text: int)` while passing string literals (13 calls in `Runtime.moi`, plus two literals in `Value.moi`). `emitArgsChecked` → `typesClash` rejected those calls. `typeFail` counted newlines over the joined buffer, so the line number was past the end of the user file.
- Implementation: `Runtime.outputString` and `outputStringTo` now take `string`. `Runtime.address` takes `string` and still retags the payload as int for address arithmetic. `value.display` prints an already-int string handle with the new `Runtime.outputHandle(text: int)`. The language requires a type on every parameter and has no untyped or union payload, so `Primitive.tagged` keeps `payload: int` even when `address` passes a string; `checkArgType` therefore exempts calls in the appended runtime (`start >= user_end`). `sourceLine` / `user_end` count diagnostic lines in the user prefix, so a residual appendix error is not reported as a line past EOF. `bootstrap-diagnostics` now compiles `Hello.moi` to `.s` with `native` (no assemble/link) and rechecks that `invalidArgType` in native mode still reports `line 8, span 118..119`.
- Commands: `make bootstrap-diagnostics bootstrap-smoke bootstrap-image-check bootstrap-fixed-point bootstrap-vm` (pass), `make bootstrap-seed-fixed-point` (pass; the committed seed still compiles these sources), `make bootstrap-vm-self` (pass), the Linux half of `bootstrap-library` (SnBC differential plus native `.s` emission, no macOS link) and `make bootstrap-library-root` (pass), `sh scripts/hooks/validate-planning-docs.sh`, `git diff --check`.
- Observed result: `stage1.mlbc` = `stage2.mlbc` = `seed-stage1.mlbc` = `seed-stage2.mlbc`, SHA-256 `dd8b0a74dc3974dfe27d2332365fdf19746bfb7aea3a3694e605f9f39762b211`. The committed seed remains `cf64d0d31cb50b124af68b7f2dc78b9788f011a149528d36bef7ee4430397706`.
- Not verified: macOS native gates (`make bootstrap-native bootstrap-native-self` and the native half of `bootstrap-library`, which assemble and run the `.s`).
- Limitations: the SNV4007 exemption applies only to the joined native runtime, not to user code. After merge, run `make bootstrap-seed-refresh` so the committed seed itself contains this hotfix; no new file was added to `ownSource()`, so the current seed already builds these sources.
## 2026-11-21 — operator and index types (SNV4008, SNV4009)

- Environment: `moil v0.3.0` official Linux release, `x86_64-unknown-linux-gnu` (shared box). Branch `feature/operator-types`, rebased onto `hotfix/native-arg-type` (snl#17).
- Probe (reference): `moil check` reports `MOISL0133` at the operator for `1 + "x"`, `1 < "x"` and `"seven" == 7`, and `MOISL0134` at unary `-`/`!` and at the opening `[` of a non-`int` index. Before this change the seed accepted those programs; `==`/`!=` between known, different types only produced warning `SNW0001`.
- Implementation: when operand types are known, `+` accepts a pair of `int` or a pair of `string`; other arithmetic and bitwise operators require `int`; `&&`/`||` require `bool`; `==`/`!=` require equal types; `<`/`>`/`<=`/`>=` require `int` (not strings or bools). Unary `-` requires `int`, unary `!` requires `bool`, and an index expression requires `int`. The diagnostics are `error[SNV4008]: operator cannot be applied to these operand types at line L, span a..b` at the operator, and `error[SNV4009]: ...` at the unary operator or the opening `[`. They correspond to `MOISL0133` and `MOISL0134` ([diagnostics.md](diagnostics.md)). Successful operators now also set a result type (`int`, `string` or `bool`). `SNW0001` is no longer emitted; `warnMismatch` is rejected with `SNV4008`.
- Differential: `invalidBinaryType`, `invalidCompareType`, `invalidStringOrder`, `invalidBoolOrder`, `warnMismatch`, `invalidUnaryNeg`, `invalidUnaryNot` and `invalidIndexType` are rejected by both compilers on the same line, and the seed span starts at the reference column's byte (`invalidStringOrder` 57..58, `invalidBoolOrder` 58..59). The positive `operatorTypes` fixture compiles and returns 42 under `moil run-snbc` and the Mois executor.
- Commands: `make bootstrap-diagnostics bootstrap-smoke bootstrap-image-check bootstrap-fixed-point bootstrap-vm` (pass), `make bootstrap-seed-fixed-point` (pass; the committed seed still compiles these sources), `make bootstrap-vm-self` (pass), the Linux half of `bootstrap-library` and `make bootstrap-library-root` (pass), `sh scripts/hooks/validate-planning-docs.sh`, `git diff --check`.
- Observed result: `stage1.mlbc` = `stage2.mlbc` = `seed-stage1.mlbc` = `seed-stage2.mlbc`, SHA-256 `4a5e605eb7bece2828702530e4861cf48ef09f44a9d6710667dd630683ebf9dd`. The committed seed remains `cf64d0d31cb50b124af68b7f2dc78b9788f011a149528d36bef7ee4430397706`.
- Not verified: macOS native gates.
- Limitations: an operand of unknown type is still accepted, except that a known non-`int` or non-`bool` left or right side still fails for operators that require that type. After merge of this stack, run `make bootstrap-seed-refresh`; no new file was added to `ownSource()`.

## 2026-11-21 — non-bool if/while conditions (SNV4010)

- Environment: `moil v0.3.0` official Linux release, `x86_64-unknown-linux-gnu` (shared box). Branch `feature/nonbool-condition`, rebased onto `feature/operator-types` (snl#13) after the native hotfix (snl#17).
- Probe (reference): `moil check` reports `MOISL0135` ("condition must be `bool`") at the start of a known non-`bool` `if` or `while` condition. Before this change the seed accepted those programs.
- Implementation: after the condition is typed, a known non-`bool` type fails with `error[SNV4010]: condition must be bool at line L, span a..b` at the start of the condition expression. It corresponds to `MOISL0135` ([diagnostics.md](diagnostics.md)). A condition of unknown type is still accepted.
- Differential: `invalidIfCondition` and `invalidWhileCondition` are rejected by both compilers on the same line, and the seed span starts at the reference column's byte (seed spans 72..73 and 75..76; reference 5:8 and 5:11). The positive `boolConditions` fixture compiles and returns 42 under `moil run-snbc` and the Mois executor.
- Commands: `make bootstrap-diagnostics bootstrap-smoke bootstrap-image-check bootstrap-fixed-point bootstrap-vm` (pass), `make bootstrap-seed-fixed-point` (pass; the committed seed still compiles these sources), `make bootstrap-vm-self` (pass), the Linux half of `bootstrap-library` and `make bootstrap-library-root` (pass), `sh scripts/hooks/validate-planning-docs.sh`, `git diff --check`.
- Observed result: `stage1.mlbc` = `stage2.mlbc` = `seed-stage1.mlbc` = `seed-stage2.mlbc`, SHA-256 `8354ca44e7b1fe96b0137255477eb7438d3d728732b5d330f0b27543f8a31b08`. The committed seed remains `cf64d0d31cb50b124af68b7f2dc78b9788f011a149528d36bef7ee4430397706`.
- Not verified: macOS native gates.
- Limitations: only `if` and `while` are checked. After merge of this stack, run `make bootstrap-seed-refresh`; no new file was added to `ownSource()`.

## 2026-11-22 — contract diagnostic renumbered to SNV4012

- Environment: `moil v0.3.0` (`moil --version`), macOS ARM64. Branch `feat/snl-docs-linux-bootstrap`.
- Reason: `SNV5001` is reserved for use of a moved value (`MOISL0240`, SPEC-0002), which the borrow checker (#19) emits. The interface/trait contract failure now reports `SNV4012`; its internal error phase is 30.
- Probe (reference): `moil check bootstrap/fixtures/<name>.moi` reports nothing for `InterfaceMissingMethod` and `InterfaceWrongSignature`, and `error[MOISL0102]: expected a declaration, found identifier` at line 10 for `TraitMissingMethod` and `TraitWrongArity`. There is no reference code to match.
- Commands: `make bootstrap-build` then `make -j1 bootstrap-smoke bootstrap-fixed-point bootstrap-vm bootstrap-oop` (pass).
- Not verified: Windows CLI jobs (they still fail on `VmHostText` with `cannot write file`).

## 2026-11-22 — Windows VM scratch file outside /tmp

- Probe (Windows x86_64 CI, run of `355b6b0`): `VmHostText` failed with `cannot write file: No such file or directory` and no stdout for an unset `MOIS_FIXTURE_OUTPUT`, an absolute Windows path and a backslash path alike. The failing write was not the fixture's: `vmStringStart` in `VmString.moi` converts host strings to bytes through the fixed scratch file `/tmp/mois-vm-string.bin`, and a native Windows executable has no `/tmp`.
- Change: the scratch directory is `TEMP`, then `TMP`, then `TMPDIR`, then `/tmp`.
- Probe (macOS, `moil v0.3.0` bundle): with `TEMP`, `TMP` and `TMPDIR` unset the fixture passes through `/tmp`; with `TEMP` set to a directory it passes; with `TEMP=` (set but empty) the path becomes `/mois-vm-string.bin` and the write fails, because the seed compares that host string by identity, not content. An unset variable compares equal to `""`.
- Commands (macOS): `make -j1 bootstrap-smoke bootstrap-fixed-point bootstrap-vm bootstrap-oop bootstrap-target-cli bootstrap-diagnostics`, `make bootstrap-native`, `make bootstrap-native-target` (pass).
- Not verified at commit time: Windows CI with the fix, `bootstrap-vm-self`, the Linux container.

## 2026-11-22 — native target selection on the command line (`--target`)

- Environment: macOS ARM64 with `moil v0.3.0` (`moil --version`); Linux AArch64 in `ci/linux-aarch64.Dockerfile` (`mois-linux-aarch64:ci`, seed `moisc` at `2b5048aa`), run through Docker on the same Mac. Branch `feat/snl-docs-linux-bootstrap`.
- Implementation: the compiler accepts `<in.moi> <out.s> --target <triple>`, `native --target <triple>`, `native <triple>` and `native` (default `aarch64-apple-darwin`). Any other native-mode command line exits 2 with the usage text. The triple selects the format: Mach-O for `aarch64-apple-darwin`, ELF for `aarch64-unknown-linux-gnu`; `x86_64-unknown-linux-gnu` still fails with "backend is not implemented". `make` takes `NATIVE_TARGET=<triple>`; CI takes the `native_target` input of `workflow_dispatch`.
- Commands (macOS): `make -j1 bootstrap-smoke bootstrap-fixed-point bootstrap-vm bootstrap-oop bootstrap-target-cli` (pass), `make bootstrap-native-target` (pass; stage1.s = stage2.s = stage3.s for `aarch64-apple-darwin`).
- Commands (Linux AArch64): `make bootstrap-cli-linux-aarch64` (pass): `bootstrap-target-cli`, the 13 ELF fixtures against the SnBC VM, and `bootstrap-native-self-target NATIVE_TARGET=aarch64-unknown-linux-gnu`, whose native `moil` gives stage2.s = stage3.s.
- Observed divergence: on Linux AArch64, stage1.s produced by the SnBC compiler under the seed VM has 275,508 lines and 8 stack-depth checks; stage2.s produced by the native compiler has 528,181 lines and 475 checks, the same shape as the macOS stage 1 (528,164 lines, 475 checks). On macOS stage 1 and stage 2 are identical. The old Linux gate compiled only fixtures and did not compare these files. The cause is not identified; `NATIVE_STAGE1_CHECK=report` turns this comparison into a warning for the Linux target only, while stage2 = stage3 stays mandatory.
- Not verified: hosted CI runners for these targets; the Linux x86-64 and Windows native formats (no backend).

## 2026-11-24 — Mois source and image extensions

- Change: renamed compiler, runtime, library and fixture sources from `.snl` to `.moi`; the two executable utilities use `.mos`. `SourceJoin.moi`, scripts, workflows and docs now follow those extensions. Renamed the committed bootstrap image and all generated image paths from `.snbc` to `.mlbc`; the internal `SNBC` image magic and `run-snbc` command are unchanged.
- Seed: refreshed `bootstrap/seed/compiler.mlbc` from the self-hosted compiler sources. SHA-256 `5b7f884c1a8ce8544bc549b45f3251cbab0bad8008eac12778d5742a71a1a650`, 190089 bytes. Seed stage 1 equalled seed stage 2 and the ordinary stage 1 on `aarch64-apple-darwin`.
- Root compatibility: local and CI root tool is still the pinned `snl v0.3.0`, which only accepts `.snl`; `bootstrap-root-project` therefore stages temporary `.snl` copies when `MOIL_SOURCE_EXT=snl`. The checked-in sources and refreshed seed use `.moi`. Remove that setting when setup-snl points at a `.moi`-capable root compiler.
- Commands: `make bootstrap-seed-refresh`, `make bootstrap-seed-fixed-point`, `make -j1 bootstrap-smoke bootstrap-fixed-point bootstrap-vm bootstrap-oop bootstrap-target-cli` (pass; `MOIL_SOURCE_EXT=snl` with the `moil v0.3.0` seed compiler); `git diff --check`.
- Target limits: validation used the macOS ARM64 v0.3.0 root compiler. No claim is made here about the new C compiler's direct `.moi` input behavior or other OS hosts.

## 2026-11-22 — CI root is the official moil v0.3.0 binary

- Change: CI no longer compiles `moisc` from source. `.github/actions/setup-snl` downloads the official `moil` v0.3.0 release (`moislang/moisc` tag `v0.3.0`, commit `590a490d`, which contains the former pin `2b5048aa`) and checks its SHA-256: `6ddee0ca…acf8b` (darwin-aarch64), `f7d39f96…8ed8f8` (linux-x86_64), `6400c05f…b4988` (windows-x86_64). Only these platforms have an official binary, so CI runs Linux x86_64, macOS ARM64 and Windows x86_64; Windows ARM64 and macOS x86_64 left CI. Linux ARM64 runs without `moil`: the Linux x86_64 job emits the ELF fixtures, the compiler's stage 1 and the expected VM results (`make bootstrap-native-linux-aarch64-emit`), and an ARM64 runner assembles, links and runs them (`make bootstrap-native-linux-aarch64-run`). A newer push cancels the previous run of the same PR.
- Observed durations (run of `15811f5`): Linux x86_64 30 s, Windows x86_64 63 s, macOS ARM64 111 s (with the native Darwin build), Windows MSI build and install test 85 s; Windows ARM64 used to take about 27 minutes.
- Stage 1 divergence, refined: emitted on macOS ARM64 (official `moil` v0.3.0) and run on Linux AArch64, stage1.s = stage2.s = stage3.s. Emitted on Linux x86_64 (official v0.3.0, CI) or Linux AArch64 (seed built from `2b5048aa`), stage1.s differs from stage2.s from line 42 (missing stack-depth checks). The divergence follows the Linux host that runs the SnBC compiler, so code generation depends on the host; the cause is not identified. `NATIVE_STAGE1_CHECK=report` keeps it a warning for the Linux target; stage 2 = stage 3 stays mandatory.
- Line endings: `.gitattributes` checks out text as LF on every platform (see the Windows entry).
- Not verified: the local Docker targets (`bootstrap-cli-linux-*`) still build `moisc` from source; CI does not use them.
- Follow-up: macOS x86_64 and Windows ARM64 run in `.github/workflows/extended-platforms.yml`, weekly and on demand (`gh workflow run extended-platforms.yml`), with the seed built from `moisc` at `590a490d` (the v0.3.0 tag) and cached per platform. Pull requests do not run them.

## 2026-11-22 — moil binaries served from this repository (moisc is private)

- Observation: `moislang/moisc` became private (`gh repo view moislang/moisc` reports `PRIVATE`); its release URLs for `v0.3.0` return 404, so `setup-snl` failed in CI with `curl: (22) ... 404`.
- Change: the release `snl-seed-v0.3.0` of this repository holds all five archives. The official `darwin-aarch64`, `linux-x86_64` and `windows-x86_64` archives were downloaded before the change, checked against the pinned SHA-256 and uploaded unchanged as `snl-v0.3.0-<platform>`; `darwin-x86_64` (`4bea8c61…a3f7d7`) and `windows-aarch64` (`da8fcdf6…a089066`) were built by `publish-snl-seed.yml` from the commit of the official tag (`590a490d`). `setup-snl`, the Linux x86_64 Docker image and `extended-platforms.yml` download only from that release.
- Probe: all five URLs `https://github.com/moislang/moil/releases/download/snl-seed-v0.3.0/snl-v0.3.0-<platform>` return 200 without authentication; the `setup-snl` script run locally for macOS ARM64 downloads, verifies and runs `moil v0.3.0`.
- Consequence: building a new seed version needs the `SNL_SOURCE_TOKEN` secret (read access to the private source); CI does not.

## 2026-11-21 — borrow checker B1/B2 (SNV5001, SNV5002)

- Environment: `snl v0.3.0` official Linux release, `x86_64-unknown-linux-gnu` (shared box). Branch `feature/borrow-checker`, stacked on snl#18 (← #14 ← #13 ← #17).
- Probe (reference): `moil check` reports `MOISL0240` at the used binding for `var b = a` then `a.len()` (array or object), and after a move inside `if`. It reports `MOISL0251` at the `.` of `holder.items` and at the `[` of `cells[0]` when the field or element has a movable type (array or object). Ints, bools, strings and enums are copied. A call argument is not a move. Assigning to a moved `var` is also `MOISL0240`; SPEC-0002 question 1 is closed (Villa): the seed follows `moil check` v0.3.0 (`SNV5001` at the assignment). Yuri may revisit. A move inside `while` is `MOISL0240` with the message "value moved in a loop" at the initializer; the seed reports `SNV5001` at the use inside the loop (documented span divergence).
- Implementation: `bootstrap/src/BorrowCheck.moi` is a separate pass after parsing and before emission, added to `ownSource()`. The emitters are unchanged. Locals of array or object type become `moved` when bound or assigned to another local; a read of a `moved` or `maybe moved` local is `error[SNV5001]: use of a moved value at line L, span a..b`. At `if`/`else` joins and after a `while` body, a local moved on any path is `maybe moved`. Binding a movable field or array element is `error[SNV5002]: cannot move a value out of a field or array element at line L, span a..b` at the `.` or `[`. The borrow pass infers the type of an array literal (the emitters still leave those as type 0). State arrays are rewritten by copying: `snl` v0.3.0 cannot lower `xs[i] = ...`.
- Differential: `InvalidUseAfterMove` and `InvalidConditionalMove` are `SNV5001` at the same line as `MOISL0240`, and the seed span starts at the reference column (93..94 and 119..120; reference 6:12 and 8:12). `InvalidFieldMove` and `InvalidElementMove` are `SNV5002` at the `.` and `[` (156..157 and 163..164; reference 9:23 and 9:21). The positive `MoveSemantics` fixture compiles and returns 11 under `moil run-snbc` and the Mois executor.
- Images: SHA-256 of `hello.mlbc` is unchanged at `bb0bcbba3dc8d719e6f9b70c088fbc072cd47ca5dc3d6748769d945b15dd5049`, equal to the parent (#18) image, as required by SPEC-0002 (analysis only).
- Commands: `make bootstrap-diagnostics bootstrap-smoke bootstrap-image-check bootstrap-fixed-point bootstrap-vm` (pass; includes the Linux native `.s` emission gate), `make bootstrap-vm-self` (pass), the Linux half of `bootstrap-library` (SnBC differential plus native `.s` emission) and `make bootstrap-library-root` (pass), `sh scripts/hooks/validate-planning-docs.sh`, `git diff --check`. `make bootstrap-seed-fixed-point` does not pass: the committed seed's `ownSource()` does not list `borrowCheck.moi`, and compiling the current `compiler.moi` (which calls `borrowCheck()`) fails with `error[SNV3001]: unsupported construct or invalid lowering at line 5273, function #293`.
- Observed result: `stage1.mlbc` = `stage2.mlbc` = `vm-stage.mlbc`, SHA-256 `82cbd30e4759040f55ab47cd2255bd36374bfc3dd7f05399b2593fd31aa124a9`. The committed seed remains `cf64d0d31cb50b124af68b7f2dc78b9788f011a149528d36bef7ee4430397706`.
- Not verified: macOS native gates (`make bootstrap-native bootstrap-native-self` and the native half of `bootstrap-library`).
- Limitations: a value of unknown type is not treated as movable. B3–B5 and `MOISL0142` are out of scope. Open questions 2–4 in SPEC-0002 stay open. Question 1 is closed (Villa): the seed follows `moil check` v0.3.0. After merge, run `make bootstrap-seed-refresh` (it uses the `moil build` path, not the old seed) and land that image as in snl#11, so the committed seed itself contains this pass.

## 2026-11-21 — instance API for `IntCell` and `IntArray` (SPEC-0001 slice 3)

- Repository revision: branch `mike/library-intcell-intarray` on `master` at `34dceb7` (after snl#10 and snl#12).
- Host and OS: Linux 6.12, `x86_64-unknown-linux-gnu` (shared box); `moil v0.3.0` from the official Linux release (archive SHA-256 `f7d39f967407cdedc522b6bb1d21c199b188789dc27b00ba9e7100bc419ed8f8`).
- Probe: a single-file program with the instance `IntCell` (``IntCell(value)``, ``read()``, ``assign(newValue)``) and an `IntArray` that reaches cells through private ``readCell(cell: IntCell)``/``assignCell(cell: IntCell, newValue: int)`` passed `moil check`; the `moil build` executable, `moil run-snbc` and the Mois executor printed the same lines and exited 32. `count`, `isEmpty`, `at`, `put`, `append`, `removeLast`, `swap` and `values` are not intercepted as array builtins. Static methods are still rejected by `moil build` (slice 2), so `IntCell` loses its static `read`/`assign`.
- Expected output: the new fixture `libraryIntArray` (empty `isEmpty`/`removeLast`/`at`/`put`, out-of-range `at` and `put` on both sides, `swap`, reuse of a removed cell, `values`) was first written with ``IntArray { cells: cells, size: 0 }`` and joined with the pre-migration library at `34dceb7`; `moil run-snbc` and the Mois executor agreed, exit 53. That output is committed as `bootstrap/fixtures/expected/libraryIntArray.stdout` and `.status`. The same run recorded the full stdout of `libraryBinaryHeap` (exit 204) and `libraryIntMap` (exit 104).
- Change: `IntCell.read`/`assign` are instance methods; `IntArray` uses `readCell`/`assignCell` and pushes ``IntCell(newValue)``; `IntMap` uses `readHead`/`assignHead` for its bucket heads (its `MapEntry` accessors stay static until slice 5). `libraryIntArray` creates ``IntArray(cells, 0)``. `LIBRARY_ROOT_SOURCES` is `intCell intArray binarySearch linearSearch sorting` (dependency order, as in `LIBRARY_SOURCES`); `LIBRARY_ROOT_FIXTURES` and `LIBRARY_FIXTURES` gain `libraryIntArray`. `bootstrap/src/` is unchanged.
- Commands, one at a time from an empty `build/`: `make bootstrap-library-root`, `make bootstrap-fixed-point`, `make bootstrap-seed-fixed-point`, `make bootstrap-vm`, `make bootstrap-smoke`, `make bootstrap-diagnostics`; `make bootstrap-fixed-point` again on `34dceb7` without the change; the SnBC half of `bootstrap-library` for all six fixtures by hand; `sh scripts/hooks/validate-planning-docs.sh`; `git diff --check`.
- Observed result: in `bootstrap-library-root`, the `moil build` executable, `moil run-snbc` and the Mois executor agreed and matched the expected files for `librarySearch` (exit 53), `librarySorting` (exit 12) and `libraryIntArray` (exit 53). SHA-256 of the SnBC images: `librarySearch.root.mlbc` `8a4f12eaddcb5f340c93e2f20de2efea601739259d647e6f3c4570355ccc4d56`, `librarySorting.root.mlbc` `2b95a104dff055dbbdea6b53bc92c02d948cf351d470e295a5f1e53cedbe37cd` (both differ from slice 2 because the fixtures are now joined with `intCell.moi` and `intArray.moi` too), `libraryIntArray.root.mlbc` `dbd7390d92054733bc8bdc98d4f8cd31a2b638a4a64338da3e109d879e5ce174`. `stage1.mlbc` = `stage2.mlbc` = `seed-stage1.mlbc` SHA-256 `cc5a81fb75e4c0d2798921870e9fb1329f9c1c628b90354181c3ecafb6b18d58`, equal to `stage1.mlbc` of `34dceb7` without the change. The executor differential, smoke and diagnostics passed. The SnBC half of `bootstrap-library` passed for all six fixtures (exits 53, 204, 73, 12, 104, 53); `libraryBinaryHeap`, `libraryIntMap` and `libraryIntArray` printed the same stdout as before the migration.
- Not verified: the native half of `bootstrap-library` and `make bootstrap-native` (they need aarch64-apple-darwin). At `34dceb7`, with or without this change, native assembly emission (``mois-bootstrap <file> <out.s> native``) fails for every program tried, including a trivial ``return 3``, with ``error[SNV4007]: argument type does not match parameter`` at a line past the end of the input file, so the macOS native gates are expected to fail on `master` until that is fixed. Only SnBC hashes are compared (snl#6).


## 2026-11-22 — borrow checker field assignment regression

- Regression: the macOS native `NativeMemory` fixture was rejected with `SNV5001` at line 46 because `box.current = next` marked `next` moved before the following use.
- Fix and validation are recorded above: destination kind is checked before consuming the RHS; both `make bootstrap-diagnostics` and the full `make bootstrap-native-target NATIVE_TARGET=aarch64-apple-darwin` passed locally on macOS ARM64.

## 2026-12-11 — first gap-mitigation slices after b21c1f3

- Revision and host: `200e7e1` plus the uncommitted slices described here; Darwin ARM64; transitional compiler reports `moil v0.3.0`. This record is local evidence, not a release claim.
- Source/projects: the self-build join reads runtime files from a manifest, collects builtin imports from all compiler modules and rejects unresolved internal imports (`MOISL6009`) before stripping them. The project adapter remaps joined-source errors to a file path and local byte span. The analysis API exposes symbol identity as caller-supplied path, kind, start and length. A manifest fallback permits project package listing in the SnBC host, preserving manifest order. The self-build still uses an ordered source join.
- Semantics/IR/Generics: `MOISL4015` and known non-bool conditions are checked before emission. A first typed IR slice validates integer constants, integer binary expressions, direct zero-argument calls and simple return/local-return blocks before emitting SnBC from those operations; other constructs still use direct emission. Generic function/class bounds use explicit trait implementations; bound method dispatch runs in SnBC and AArch64 native. Bounds, inference failures and unbound method calls have negative fixtures. Trait coherence and general specialization remain unproven.
- Commands from the checkout, with `MOIL` set to the local `moil v0.3.0` and an isolated `BUILD_DIR`: `make bootstrap-fixed-point`, `make bootstrap-generics`, `make bootstrap-vm`, `make bootstrap-self-imports`, `make bootstrap-project`, `make bootstrap-diagnostics`, `make bootstrap-analysis-identity` and `make bootstrap-native`; also `python3 scripts/validate-planning-docs.py` and `git diff --check`. All passed sequentially. `bootstrap-native` required sandbox permission because `NativeHostIo` writes to `build/bootstrap/nativeHostIo.bin` despite the custom build directory. Stage 1 and stage 2 SHA-256: `48bd76cfaea8565987ecef5e76410e63f2395b2e01caa2524cfdffecdba576c5`.
- Limits: the committed seed's fixed-point gate was not repaired; a prior attempt still looked for pre-reorganization source paths. Clean reproducibility, cross-target and DDC gates were not run for these slices. The IR remains coupled to `CompilerState` and does not cover general control flow, layout or ownership.

## 2026-12-12 — self-build through project imports

- Revision and host: migration based on `21d71a9`, committed with the refreshed seed; Darwin ARM64; the local transitional compiler reports `moil v0.3.0`.
- Change: `Main.moi` imports its application package, and `ProjectCommand.selfBuild()` uses `ProjectResolver` with `bootstrap/compiler-modules.list` as an explicit directory-listing fallback. The same manifest fixes emission order while the seed remains source-order sensitive. `CompilerMain` no longer calls `ownSource()` for self-build.
- Differential: `scripts/test-self-project-closure.sh` builds from one frozen source copy through the self-build entrypoint and an explicit project import build, compares their SnBC images byte for byte, then recompiles the project image with `moil run-mlbc` and compares stage 2. The gate does not prove general module ordering without a manifest.
- Commands: `make bootstrap-seed-refresh` with `MOIL` set to the local `moil v0.3.0` and an isolated `BUILD_DIR` passed `bootstrap-fixed-point` and wrote the new seed. SHA-256 of stage 1, stage 2 and `bootstrap/seed/compiler.mlbc` is `44fd0e28a5595fbb9b6339b4ba45678167176c9c45dc70f57567391d18ed78b7`; seed size is 284291 bytes. The former self-build join and `ownSource()` were removed; `SourceJoin.moi` still appends the native runtime.
- Additional gates: `make bootstrap-seed-fixed-point`, `make bootstrap-self-project-closure`, `make bootstrap-generics`, `make bootstrap-vm`, `make bootstrap-diagnostics`, `make bootstrap-project`, `make bootstrap-self-imports`, `make bootstrap-analysis-identity` and `make bootstrap-native` passed sequentially on Darwin ARM64. The native gate required write access for the `NativeHostIo` fixture's fixed output path.
- Limits: the ordered manifest remains necessary on the SnBC host. The local transitional compiler is not an independent DDC root. Clean-environment reproducibility and other target gates were not run for this migration.

## 2026-12-12 — symbol identity, bounded forwarding and local-condition IR

- Revision and host: working changes based on `acde1e7`; Darwin ARM64; transitional `moil v0.3.0`.
- Symbols: the analysis API exposes a canonical byte identity from symbol kind, owner name, symbol name and arity, paired with the caller's file path. A fixture reorders declarations while keeping those identities equal. Byte offsets remain navigation data.
- Generics: forwarding a symbolic `T: HasCode` to another function requiring the same bound succeeds for two concrete classes; forwarding unbounded `T` fails with `MOISL4016`. The dispatch remains dynamic, and implication between distinct traits is not implemented.
- IR: a known local boolean can control an `if` with integer returns through the validated IR. This is still a restricted AST pattern; general CFG blocks, joins, layout and ownership effects are not implemented.
- Gates: `bootstrap-generics`, `bootstrap-vm`, `bootstrap-analysis-identity`, `bootstrap-fixed-point` and `bootstrap-seed-fixed-point` passed on the combined sources. Stage 1 and stage 2 SHA-256: `8a9bcf8d282b4b126030885a7ea0aeb3edadd07fa043d24546f02aee81d1346f`. A separate source-order probe reversed the manifest and failed with `MOISL3001` at `ProjectCommand.moi:33`; import resolution alone does not remove the current declaration-order dependency.

## 2026-12-12 — predeclared types, CFG emission and return flow

- Top-level struct, class, trait, interface and enum names are predeclared before bodies are parsed. The project-closure gate reverses the entire compiler module manifest, self-builds, and checks a second byte-identical stage. A forward enum reference succeeds; a duplicate simple type name fails. This removes the observed declaration-order failure but the project adapter still concatenates file contents and erases package headers. Two packages cannot yet own the same simple type name.
- The typed CFG is verified before emission and now emits SnBC for a restricted subset of local loads/stores, arithmetic, direct calls, `if` joins and `while` backedges. `TypedCfgFlow` returns 42 in the VM and native differential gates. The native backend still translates SnBC; most accepted syntax still uses AST emission.
- A pre-emission flow check reports `MOISL4019` for an explicit non-`unit` function that can finish without returning a value. It follows blocks and both `if` arms, treats loops as possibly skipped and exempts abstract declarations. `InvalidMissingReturn` checks the diagnostic and name span.
- Generic blanket `impl Trait for Box<T>` accepts the class's own parameter and dispatches for two concrete instantiations in VM and native (fixture exit 84). Concrete specialization, a mismatched parameter and a duplicate implementation have negative fixtures. This does not establish general coherence or static specialization.
- Integrated gates passed on Darwin ARM64 with isolated build directories: `bootstrap-diagnostics`, `bootstrap-generics`, `bootstrap-analysis-identity`, `bootstrap-vm`, `bootstrap-native` and `bootstrap-seed-fixed-point`. The seed stage hash is `e2783dcc049db27a12d141a57d00f18b364064585c9959fcdcc2b1536fc00254`. The modified project-closure gate, `bootstrap-project` and `bootstrap-fixed-point` also passed. The native `NativeHostIo` fixture requires its fixed build output directory to exist.

## 2026-12-12 — qualified project index and wider typed CFG

- `ProjectIndexer` records top-level type exports by qualified package and name, with kind and source path as provenance. `moil index <entry.moi>` follows explicit imports and prints exports in qualified order. Project fixtures verify two packages with a same-named type, invariant output under reversed imports, duplicate qualified type rejection (`MOISL6018`) with a file-local span, and an import path containing `class`. Project builds still join file bodies into a global parser namespace, so the same-named types cannot yet compile together.
- The typed CFG now covers scalar parameters, integer and boolean comparisons and boolean negation in selected control-flow functions. Its verifier checks stack and local slot types as well as block edges and return types. `TypedCfgParameters` returns 42 through the CFG emitter in both VM and native tests.
- Generic instance and static method calls with inferred type arguments now apply method bounds in the covered cases. Previously the static call failed with `MOISL4007`; `StaticMethodBound` now returns 42 in VM and native, while the wrong type fails with `MOISL4016`. Instance method counterparts have positive and negative fixtures. This remains dynamic dispatch without general specialization.
- On a frozen source snapshot, `bootstrap-build`, `bootstrap-vm`, `bootstrap-native`, `bootstrap-fixed-point`, `bootstrap-generics`, the portable project gate and `git diff --check` passed. No clean-environment or cross-target claim follows from these local gates.

## 2026-12-12 — package-scoped type lookup and checked CFG calls

- Project compilation now carries file starts, package names and explicit imports into the compiler pipeline. Type lookup first searches the reference's package, then visible imports. A project with `demo.left.Item` and `demo.right.Item` builds and runs with distinct methods, returning 42. The joined source buffer remains; top-level functions still use a global name table. This is an intermediate step toward compiling files separately.
- The transitional `moil v0.3.0` rejects a nested scope object stored in `CompilerState` (`MOISL0400`) and moving or borrowing that field (`MOISL0251`/`MOISL0400`). The current bridge stores scope bytes and offsets in flat arrays in `CompilerState`. Those arrays should converge into a module object when the bootstrap root supports it.
- The typed CFG now emits direct calls with scalar arguments and validates their arity and types; `TypedCfgCallArgs` returns 42 in VM and native gates. Method name validation rejects a duplicate in one owner, including a class/`impl` pair, as `MOISL4020`; duplicate implementations of the same trait/class pair still report `MOISL4018`.
- With a frozen source snapshot, `bootstrap-build`, `bootstrap-vm`, `bootstrap-native`, `bootstrap-fixed-point`, `bootstrap-generics`, `bootstrap-self-project-closure` and the portable project gate passed. The remaining project gap is demonstrated by global top-level function names and the joined source buffer, not hidden by these gates.
- The previous committed seed failed `bootstrap-seed-fixed-point`: the seed-produced stages differed at byte 64219 after the package-scope change. `make bootstrap-seed-refresh` from a passing transitional fixed point produced a 314847-byte image with SHA-256 `90f6c64b6b51ec074ccb91debc3b4e236efe8ac5a9d2217692e6ca4d6f1d46ee`. The refreshed `bootstrap-seed-fixed-point` passed: seed stages and the transitional stage were byte-identical. This refresh remains rooted in local `moil v0.3.0`, not independent DDC.

## 2026-12-12 — package-scoped function lookup

- `SymbolResolve.moi` in core now owns type and top-level function lookup. Both prefer the reference's package, then its explicit imports. `parseFunc` rejects same-named top-level functions only within one package. In the portable project gate, `demo.left` and `demo.right` each define `value()` and `Item`; their local callers resolve distinct definitions and the program exits 42. The SnBC host uses the fixture's explicit listing manifest for the two package imports.
- A call to `value()` from a file that imports both packages is rejected before IR/codegen with `MOISL4021` and a file-local name span. The typed IR direct-call checks use the same core lookup; previously they selected the first same-named function and this fixture exited 80.
- The project adapter still joins file contents. A type-file import does not yet expose other declarations from that file, and remaining symbol categories, visibility and ambiguity cases need per-file semantic resolution. The scope is stored in flat compiler arrays as a bootstrap bridge: local `moil v0.3.0` returned `MOISL0400` for a method call through a nested scope object, and moving or borrowing the field failed with `MOISL0251`/`MOISL0400`. The arrays should converge into a module object when the root supports it.
- The CFG now verifies and emits owned `int[]` allocation, local borrow, indexed reads and indexed writes in its restricted subset. `TypedCfgArrayOwnership` returns 42 in VM and native execution, and native ownership reporting ends with zero live blocks. Function lookups inside the IR now use core `findFunc`, so the homonym gate chooses the intended target.
- Generic bounds may require two traits (`T: A + B`); positive VM/native execution returns 42, and a missing second bound or insufficient forwarded bounds reports `MOISL4016`. A method name supplied by both traits reports `MOISL4022` with a name span. General trait coherence and specialization remain open.
- With sources frozen, the portable project gate, `bootstrap-build`, `bootstrap-fixed-point`, VM and native gates, `bootstrap-generics`, `bootstrap-self-project-closure`, `bootstrap-analysis-identity`, and the refreshed seed fixed-point passed on Darwin ARM64. The closure gate also passed with the full manifest reversed. These local gates do not establish clean reproducibility or independent DDC.

## 2026-12-12 — analysis schema 2 recovery slice (worktree)

- Checkout: Git revision `2a3cf9c` with uncommitted analysis changes; Darwin arm64. The predecessor was supplied through `MOIL_PREDECESSOR` from an authorized Git checkout.
- To reproduce, obtain the predecessor from the authorized Git repository and set `MOIL_PREDECESSOR` to its built compiler; the commands below use `MOIL="$MOIL_PREDECESSOR"` without a machine-specific path.
- `make bootstrap-check MOIL="$MOIL_PREDECESSOR" BUILD_DIR=build/bootstrap/analysis-docs-check` passed (`compiler architecture ok: 63 root modules, 62 native modules`; project check exited 0).
- `make bootstrap-analysis-identity MOIL="$MOIL_PREDECESSOR" BUILD_DIR=build/bootstrap/analysis-docs-check` passed; both fixture project builds completed and returned the expected exit status 42.
- `make bootstrap-analysis-recovery MOIL="$MOIL_PREDECESSOR"` passed; the fixture returned 42 for bounded parser diagnostics, lexical diagnostics, unfinished EOF input, independent borrow errors and accepted input. The gate also built the CLI and compared schema 2 JSON byte for byte with `AnalysisLexMinimal.schema2.json`.
- A locally built compiler produced schema 2 JSON for bytes `#\n@\n`: two `MOISL1001` entries at byte spans `0..1` and `2..3`, EOF token at byte 4 and an empty `relatedDiagnostics` table. Schema 1 remained the CLI default and reported only the first error from the multi-error parser fixture.
- `make bootstrap-fixed-point MOIL="$MOIL_PREDECESSOR"` passed on the frozen worktree: `cmp stage1.mlbc stage2.mlbc` succeeded, and both images have SHA-256 `3cc7f1862b68442a5b2abc8442acdb68740ddebe2e77d44ec8aab96376ded953`.
- `make bootstrap-native-self MOIL="$MOIL_PREDECESSOR"` passed: the predecessor, stage 2 and stage 3 assembly comparisons succeeded; all three assemblies have SHA-256 `160e01bebf9631ea0fbd2301b3633eed7c6a8e9919b7deb9fa69103812a0c6a1`.
- Schema 2 does not yet expose syntax nodes or collect all semantic failures.

## 2026-12-12 — initial differential corpus and timing samples

- `python3 scripts/differential-corpus.py --candidate-repo "$MOIL_REPO" --candidate "$MOIL_CANDIDATE" --reference-repo "$REFERENCE_REPO" --reference "$MOIL_REFERENCE" --output-dir "$REPORT_DIR" --warmups 1 --samples 3` completed all 11 manifest cases: eight runtime parity checks, two declared diagnostic-code differences and one explicitly versioned equality divergence.
- The JSON report records Git revisions, dirty state, source/compiler/manifest hashes, artifact sizes and hashes, and compile/runtime timing samples. It contains no local compiler paths or private remote URL. The run used dirty development checkouts; `--require-clean` remains the gate for publishable benchmark results.
- The corpus is an initial sample, not broad language compatibility. Process startup is included in timings and peak RSS is not instrumented.

## 2026-12-12 — per-file source snapshots and further analysis diagnostics

- `ProjectResolver.sourceOrder` and `sourceUnit` now expose exact source bytes, path, package and import spans for each resolved file without joining buffers. `scripts/test-project-source-units.sh "$MOIL_PREDECESSOR"` built the fixture and returned `project source units ok` (fixture status 42).
- `make bootstrap-analysis-recovery MOIL="$MOIL_PREDECESSOR"` passed with an additional fixture that reports independent `MOISL4001` and `MOISL4005` errors from separate functions; the build path still reports its first error. `bootstrap-check` passed with 64 root and 63 native modules.
- On the integrated frozen sources, `make bootstrap-fixed-point MOIL="$MOIL_PREDECESSOR"` compared identical stage images (SHA-256 `115df26744672211ad7a44fe2b33b875385b88727d30d8ba73daf05907da17a8`), and `make bootstrap-native-self MOIL="$MOIL_PREDECESSOR"` compared three identical assemblies (SHA-256 `c0bb7f3df1db2cabcd548d79e182500d39eff219eb0905758d70ba79d78f0928`).
- The source-unit API is preparatory: the project build still compiles a joined buffer. Analysis can collect one emission-time error per function; semantic failures within a function and related spans remain open.

## 2026-12-12 — decimal mixed-scale alignment

- `Decimal` and `UnsignedDecimal` store coefficient digits least significant first. Aligning a coefficient to a larger scale now inserts zero digits before the coefficient, so mixed-scale addition, subtraction and comparison preserve value.
- `make bootstrap-decimal-scale MOIL="$MOIL_PREDECESSOR"` passed on Darwin arm64. The fixture covers signed and unsigned mixed-scale operations, cancellation and unsigned underflow; its executable returned the required status 42. The compiler is obtained from a pinned Git checkout and supplied through `MOIL_PREDECESSOR`.
- This gate does not cover division, rounding contexts, parsing or formatting.

## 2026-12-12 — expanded differential corpus

- `python3 scripts/differential-corpus.py --candidate-repo "$MOIL_REPO" --candidate "$MOIL_CANDIDATE" --reference-repo "$REFERENCE_REPO" --reference "$MOIL_REFERENCE" --output-dir "$REPORT_DIR" --warmups 1 --samples 3` completed 31 cases: 14 runtime parities, 16 rejection checks and one versioned known divergence.
- Report schema 2 records host and target metadata plus direct-process peak RSS samples alongside timing and artifact provenance. `python3 -m py_compile scripts/differential-corpus.py` passed.
- This run used development checkouts. It does not establish a clean benchmark baseline or a regression threshold; `--require-clean` remains available for publishable measurements.

## 2026-12-12 — typed CFG unary negation

- The CFG lowers signed integer unary negation to a typed operation, verifies its stack type and emits SnBC negation. A boolean operand is rejected with `MOISL4009`.
- The fixture gate compared VM, reference and native execution; all returned status 42. In an isolated Git snapshot containing only this compiler slice, `bootstrap-fixed-point` and `bootstrap-native-self` passed their stage comparisons.
- The shared checkout was undergoing separate analysis changes during this verification. Full integrated fixed point and native self-host are pending after those changes settle.

## 2026-12-12 — clean Git clone comparison

- `scripts/bootstrap-clean-git.py` checked out commit `101e91075dd90de951c08b713aaacab5d85c9186` twice from a Git repository into detached clean clones on Darwin arm64. Both passed `bootstrap-check`, `bootstrap-fixed-point` and `bootstrap-native-self`.
- The SnBC stages matched within and across clones (SHA-256 `44eaa5e760fe2f0da03ae2b6bc91fb4389c486d9372df0741236818096cf53c0`). The three native assemblies matched within and across clones (SHA-256 `63b9d9154fa4be3dc14a9aaf26de5b50bca85b2c0814c2438a3a3a2b11c5e8c3`). The report records hashes and Git revision without a repository URL or compiler path.
- This establishes repeatability for one Git revision, one predecessor and one host. The report explicitly marks independent DDC as unproven.

## 2026-12-12 — analysis schema 3 syntax tables

- `make bootstrap-analysis-syntax MOIL="$MOIL_PREDECESSOR"` passed on Darwin arm64. Its CLI build succeeded and `cmp` matched the three schema 3 fixtures byte for byte: nested declarations and doc comments, array/match syntax, and an incomplete source with two diagnostics and error nodes.
- `bootstrap-check`, `bootstrap-analysis-identity`, `bootstrap-analysis-recovery`, `bootstrap-fixed-point` and `bootstrap-native-self` passed on the schema 3 source snapshot. The fixed point compared `stage1.mlbc` with `stage2.mlbc` (both SHA-256 `46e1fa7a08a4b3af6c91d6c07a5bdc3e1b4a52c6872d3f5d21d45b01247286c7`); native self-host compared three assemblies (all SHA-256 `ee7d1cddeefee1e77dff7a36af5f68ef450e85a86ae3f10f319e6cbe8c6e3bc1`).
- The direct result exposes 10 integer arrays in `AnalysisSyntax`. Schema 3 adds full declaration ranges and raw doc spans while retaining schema 1 and 2 CLI output. Declaration nodes, precise ranges for all malformed constructs, name uses and types remain outside this slice.

## 2026-12-12 — file-local import bindings

- `ProjectResolver.sourceBindings` maps source-order imports to resolved file indexes while retaining the import span in its own file. Builtin imports have zero file targets; after an unresolved import, target arrays remain aligned with later imports.
- `scripts/test-project-source-bindings.sh "$MOIL_PREDECESSOR"` passed in an isolated Git snapshot containing this project slice (`project source bindings ok`, fixture status 42). The fixture checks a resolved type import, a builtin import, a package import with two ordered targets and a missing import with its local diagnostic span. A manifest supplies the package listing for portability.
- The project build still calls `join`; full per-file semantic compilation remains pending.

## 2026-12-12 — decimal division to a requested scale

- `Decimal.divideToScale` and `UnsignedDecimal.divideToScale` use decimal long division, truncate discarded digits toward zero and return an invalid value for zero divisors. The fixture covers signs, mixed and negative scales, repeating fractions, multiple coefficient digits and invalid division.
- In an isolated Git snapshot containing only the decimal slice, `scripts/test-decimal-divide-to-scale.sh "$MOIL_PREDECESSOR"` passed both fixtures (status 42), `bootstrap-check` passed, `bootstrap-fixed-point` matched stage images (SHA-256 `46e1fa7a08a4b3af6c91d6c07a5bdc3e1b4a52c6872d3f5d21d45b01247286c7`), and `bootstrap-native-self` matched three assemblies (SHA-256 `ee7d1cddeefee1e77dff7a36af5f68ef450e85a86ae3f10f319e6cbe8c6e3bc1`).
- Rounding modes, contexts, parsing and formatting are still absent. The tests do not establish performance for very large coefficients.

## 2026-12-12 — source-local name tables (analysis schema 4)

- `make bootstrap-analysis-names MOIL="$MOIL_PREDECESSOR"` passed: the in-process fixture returned status 42 for nested scopes, parameters, `let`/`var`, shadowing and direct read/write/call uses; the CLI schema 4 JSON matched its expected file byte for byte. Schemas 1 through 3 remain selectable.
- `bootstrap-check`, `bootstrap-analysis-identity`, `bootstrap-analysis-recovery`, `bootstrap-analysis-syntax`, `bootstrap-fixed-point` and `bootstrap-native-self` passed on the final schema 4 source snapshot. The two SnBC stages share SHA-256 `9c3e1dd32d745286d4bcf9866ecff25a997a94efcc4945d51b25dbfd9adc88d6`; the three native assemblies share SHA-256 `b6af374bb4f862fd800b8b4d20d83c654011f49bc894bfa5ebe0fbc5816ba0e0`.
- This is a partial Fase 3 result. `visibleAt`, member/type/import uses, `for`/`match` bindings and trait/interface links are pending. Ambiguous global names resolve to `-1` rather than an arbitrary target.

## 2026-12-12 — integrated clean Git comparison after schema 4

- `scripts/bootstrap-clean-git.py` compared two detached clean clones of commit `967777cdb5f70f60749f4a3840f44d02fe22e390` on Darwin arm64. Each passed `bootstrap-check`, `bootstrap-fixed-point` and `bootstrap-native-self`; the script compared five artifacts within and across clones.
- Both SnBC stages in both clones have SHA-256 `9c3e1dd32d745286d4bcf9866ecff25a997a94efcc4945d51b25dbfd9adc88d6`. All three native assemblies in both clones have SHA-256 `b6af374bb4f862fd800b8b4d20d83c654011f49bc894bfa5ebe0fbc5816ba0e0`.
- The JSON provenance records `independentDdc: false`. This comparison establishes same-host repeatability for the committed tree, not an independent trusted root.

## 2026-12-12 — standalone visibility query and in-process type preview

- `make bootstrap-analysis-visible-at MOIL="$MOIL_PREDECESSOR"` passed: a standalone `AnalysisNames` query returned source-local visible targets in stable order, respected shadowing and rejected offsets outside the source. It is not yet callable through `AnalysisResult.names` on the predecessor.
- `make bootstrap-analysis-types MOIL="$MOIL_PREDECESSOR"` passed three fixtures (each status 42): type text bytes including generic instances, function/parameter/field/local tables, and an invalid binding whose declared type remains available. The preview does not provide expression type lookup or `typeText` as `string`.
- On the integrated source snapshot, `bootstrap-check`, `bootstrap-analysis-identity`, `bootstrap-analysis-recovery`, `bootstrap-analysis-syntax` and `bootstrap-analysis-names` passed. `bootstrap-fixed-point` compared identical SnBC stages (SHA-256 `691dbe2a431d53ccf01c8c5d1bddf06510ac8eb764d082cfc5d78226924e8885`); `bootstrap-native-self` compared three identical assemblies (SHA-256 `61c2381a6a3ce9a8875dc9392ed42473bb45fbdf64a8d64465e38d6751ed6b30`).
- A project-analysis prototype mapped joined offsets back to files and passed isolated fixtures, but was not integrated: `ProjectLoader`/`ProjectResolver` still use a shared temporary file through `ProjectText`, violating the in-process API contract. Removing that dependency requires an in-memory path conversion or byte-path ABI before this entry can be published.

## 2026-12-12 — source line and token indexes

- `AnalysisSyntax` now builds line starts and offset-to-token entries once per source; legacy warning spans use binary search over ordered token lines. `scripts/test-analysis-index.sh "$MOIL_PREDECESSOR"` passed its UTF-8, whitespace, EOF and boundary fixture with status 42 in a snapshot containing only this slice.
- In that isolated Git snapshot, `bootstrap-check`, analysis identity/recovery/syntax/names, `bootstrap-fixed-point` and `bootstrap-native-self` passed. SnBC stages shared SHA-256 `b87caf37302b26559997755326a32875c31ed50cfaae8918c735032355f7a911`; three native assemblies shared SHA-256 `c1d5cc6de6930f540109c858f3f9cab7f735d8779026f22da02ac47ea4cd3704`.
- This is a query-cost slice only. Result-level query methods remain blocked by nested-field lowering in the predecessor; project caching and one-file reanalysis are pending.

## 2026-12-12 — conservative expression type query

- `make bootstrap-analysis-type-at MOIL="$MOIL_PREDECESSOR"` passed. The fixture checks selected typed expressions, a uniquely bound incomplete receiver, and unknown results for shadowing, a future binding, a different scope, duplicate structure names and a dot inside a comment. A standalone `AnalysisTypes` object is required because the predecessor cannot call methods through `AnalysisResult.types`.
- `bootstrap-check`, `bootstrap-analysis-identity`, `bootstrap-analysis-recovery`, `bootstrap-analysis-syntax`, `bootstrap-analysis-names` and `bootstrap-fixed-point` passed on the integrated source. Both SnBC stages have SHA-256 `054a580abc5603762e1f7ce472a2f20c2f585ac2380fc7210ecc9d8879e1c800`. `bootstrap-native-self` passed with three identical assemblies at SHA-256 `c43b8afb5bdd31a109f692746d6d652f50256681c0104e7b9c701e7bc64242d6`.
- This is not full Fase 4: methods, generic expressions, all accepted operators, result-level `typeAt`, stable qualified names and `membersOf` remain open.

### Required imports (#28, partial)

Validated on the working tree based on cb7691f, Darwin arm64. Project builds
retain builtin imports per source file. Single-file builds and analysis
collect imports from the parsed header. Console output requires
`import builtin.io.console` (MOISL4025), Runtime calls require
`import builtin.runtime`, and unknown annotated types now fail
with MOISL4027. Types and functions in the same package retain normal scope.
Compiler primitives such as `textBytes` remain intrinsic.

- `sh scripts/test-required-imports.sh <compiler>` passed for projects,
  single-file compilation and schema 4. The test covers transitive import
  isolation, local functions and explicit class, struct, interface, trait and
  function imports.
- The native compiler rebuilt its ordered source and produced identical
  stage 1 and stage 2 assembly. The console example with the required import
  printed the same output in the VM and on Darwin arm64. The version without
  the import failed before emitting assembly.
- All 81 previously compilable top-level fixtures still compiled and 15
  analysis snapshots matched. These tests do not establish complete project
  resolution for private, cyclic or ambiguous dependencies.

### Compiler imports and standard library namespace (#28)

Validated in the working tree based on `moislang/moil@cb7691f` on Darwin arm64.
Application imports of `mois.compiler` and its descendants fail with
`MOISL4028`. The self-build driver retains access to its compiler manifest.
The public library root is `moilang.library`. Projects using `library.paths`
must point at a library tree with that root.

- `sh scripts/test-required-imports.sh "$MOIL"` passed for direct compilation,
  project resolution, transitive imports, analysis and byte spans.
- `"$MOIL" run bootstrap/fixtures/projects/regex/Main.moi` printed
  `MOI-42 matches true`. An IntMap project with explicit storage returned 42.
- `python3 scripts/check-compiler-architecture.py`, the self-import negative
  test and `--self-build` passed. Two native builds of the same manifest-ordered
  compiler source yielded identical assembly. This does not validate all
  package visibility rules or other platforms.

### Class construction and argument checks (#45, #46)

Tested the working tree based on `moislang/moil@cb7691f` on Darwin arm64.
The native compiler reproduced its manifest-ordered assembly byte for
byte. `--self-build` generated an image, and the architecture and required
imports checks passed. `sh scripts/test-constructors.sh "$MOIL"` exercises
the project VM, cross-file private field initialization, named and indexed
arguments, and rejection of bad arities and types. Separate VM and Darwin
arm64 probes observed 42 then 7 for a computed constructor and setter.
Both engines agreed on eight named argument cases, including missing,
empty, repeated and UTF-8 values. Other native targets were not tested.

### Generic calls and constructor inference (#62, #46, partial)

Tested the working tree based on `moislang/moil@cb7691f` on Darwin arm64.
The native compiler regenerated byte-identical assembly from the
manifest-ordered sources. The `bootstrap-generics` target ran with that
compiler bundle and the build prerequisite skipped. All 13 positive
programs agreed on exit status in the VM and native execution. All 26
negative fixtures were rejected. `GenericCalls` returned 42 with zero
live blocks in the native memory report. It covers generic structs,
class constructors, nested type arguments, explicit methods, calls to
later declarations, chained receivers and contextual constructors.

`scripts/test-constructors.sh` passed. Separate probes checked empty
constructors, evaluation order and the three named argument forms.
The editor integration suite included generic signatures, type hovers,
incomplete constructors and missing bounds. These checks do not establish
general coherence, ABI stability or parity on other operating systems.

## 2026-12-14 — Generic calls, collection imports and coherence

Working tree based on `moislang/moil@cb7691f`. Two generations of the
native compiler produced byte-identical assembly on Darwin arm64.
`make -o bootstrap-build bootstrap-generics COMPILER_BUNDLE="$COMPILER"`
used the rebuilt compiler and a prepared build directory. Fourteen
fixtures returned 42 and `ImplBoundTwo` returned 84 in both VM and native
execution. Negative checks passed, including MOISL4032 for an orphan
implementation in a three-package project. The separate project importing
seven generic collection types returned 42 through `run`.

`GenericContext` exercises an expected generic result and contextual
construction. The bytecode contains one specialized make body and two
identity bodies for distinct types. `GenericFieldCall` exercises a method
on a field of a generic class. These tests do not measure performance
or validate other platforms.

## 2026-12-14 — Standard library contracts and host telemetry

Working tree based on `moislang/moil@351727f`, Darwin arm64, [#163](https://github.com/moislang/moil/issues/163).
Using an existing native compiler as the starting executable,
`make -o bootstrap-build bootstrap-native-self COMPILER_BUNDLE="$COMPILER"`
produced three byte-identical assembly files with SHA-256
`358ffc6aa61f6ff333215dd3707261c6cfecf0e1c0a6d683025669496360660a`.
A modular `--self-build` produced MLBC with SHA-256
`a8e400ddeec72a9714ad318f271abf5842fafb08cf80bc45a342214ee3c6dfa9`.
The callable data now belongs to core and the parser owns lambda syntax.
Only the staged predecessor project needs the legacy byte-read adapter.

`make library-architecture` checked 119 source files across 22 domains.
`make library-contracts LIBRARY_CLI="$CLI" LIBRARY_ROOT="$LIBRARY"`
used the installed library in temporary consumer projects. The generic
collections, decimal, portable binary/JSON, JSON reader, applications and telemetry
programs each returned 42 on the VM and native host. Native memory reports
showed zero live blocks and bytes at exit. Both attempted writes through
read-only contracts were rejected on line 3 with MOISL3001. The diagnostic
is generic. Host simulation does not establish allocation-free execution
or firmware support.

The pinned v0.4.2 predecessor failed `bootstrap-check` with MOISL0050
for the Runtime import. It also rejected the generated MLBC image.
The native compiler supplied via
`COMPILER_BUNDLE` allowed the remaining tests to run with
`make -o bootstrap-build`. The generics suite and all 29 pointer fixtures
passed. The pointer expectations were relocated to the same bytes after
the namespace change from `builtin.memory` to `moilang.library.memory`.
The reference copies of the six joined library fixtures use the original
intrinsic imports only for the predecessor. The self-hosted compiler sees
the public Mois imports.
Both `bootstrap-library` and `bootstrap-library-root` passed with the
rebuilt compiler and the v0.4.2 reference toolchain. A separate temporary
probe compared acceptance of 45 JSON inputs to Python's JSON parser. The
VM and Darwin arm64 native run agreed with that corpus. The probe covers
valid and invalid literals, delimiters, escapes, numbers and nesting. It
does not establish complete JSON conformance.

The separate VM self-build completed after more than ten minutes. Running
the modular MLBC image with the Mois executor and `MOIL_SELF_BUILD=1`
produced the same bytes as the native compiler's `--self-build`. This
establishes a local bytecode fixed point for the self-hosted executor.
The pinned predecessor path remains blocked. The installed distribution
passed `make library-all`, including reflection, generic task capture and
partition policy, with 119 library source files.

### 2026-12-22 • Source registry preview (#165, #93)

Local working tree based on `moislang/moil@92d7456`, macOS ARM64.
`make bootstrap-check MOIL="$MOIL_PREDECESSOR" BUILD_DIR=build/pkgfinal`
passed using a compatible build of `moislang/moi-toolchain`. A different
predecessor failed the capability probe with status 4. The exact revision
of the compatible cached toolchain was unavailable. This is local evidence.

Reproduce the package contract checks with an authorized predecessor build.

```sh
make bootstrap-root-project BUILD_DIR=build/pkgtest
cp bootstrap/fixtures/PackageContracts.moi build/pkgtest/root-project/Main.moi
"$MOIL_PREDECESSOR" build --project build/pkgtest/root-project -o build/pkgtest/check
result=0
TEMP="$PWD/build/pkgtest" build/pkgtest/check || result=$?
test "$result" -eq 42
```

The fixture returned 42 for three SHA-256 vectors, numeric ordering,
backtracking, incompatible constraints, a cycle and malformed input.
The installed native preview passed `sh scripts/test-projects.sh portable
"$CLI" build/pkg/portable` and `sh scripts/test-native-cli.sh "$CLI"`.
The package guide example was extended with a second library importing
the first. Publish, search, add, update and locked offline fetch succeeded.
The consumer returned 42 under run, compiled bytecode and native execution.
A clean consumer with a copied lock fetched the same sources after yank.
Both bytecode files had SHA-256
`c6afc4aa648157ca888cb2ff72bf20097002cc91b161ea3442ca0c221898df31`.
Duplicate publish, fresh resolution after withdrawal, offline cache miss,
altered cache (MOISL6020), stale lock (MOISL6019), corrupt remote bytes and
malformed registry metadata all failed as expected. No HTTP, multi-writer,
Linux, Windows or full stable-release qualification was performed.

Re-emitting the same joined native compiler input with the resulting
compiler produced byte-identical assembly (`cmp`, SHA-256
`3be59b6c12f58961b7894db6d0e9d2710c2d860aef38fa6874a732625e44e7e4`).

### 2026-12-23 • Registry HTTP, bucket and multi-file preview (#165, #143)

Working changes based on `moislang/moil@92d7456`. The HTTP client and CGI
server are in Moi. The native boundary runs the OS curl executable for TLS
and SigV4. The Linux service runs behind Apache. SnBC guest execution and
the predecessor shim return an unavailable result for host call 14.

- `make bootstrap-check` and predecessor project compilation passed.
  `PackageContracts.moi` returned 42, including paired names and digests,
  malformed paths, duplicate exports and invalid hex. The installed Darwin
  ARM64 driver passed the portable project and native CLI gates. An earlier
  single-source lock still ran offline with status 42.
- Built Darwin and Linux ARM64 assembly from the same joined compiler input.
  SHA-256 values were
  `456fac702a6d278b5af5fd2724ffc4d9574d7958894d05246cf80f071da66a50`
  and `6e01f5a0722a7c08cddd536430e81770ae6ed347fec43d13d29a4ae8c8abf1fd`.
  This follow-up did not repeat the full clean bootstrap or fixed-point gates.
- Ran the Linux ARM64 server image with a read-only root and disposable
  registry volume. The guide's two-source package published via authenticated
  HTTP, downloaded anonymously and returned 42 offline. Anonymous writes
  returned 401. Wrong tokens and grants for another root failed. Six
  simultaneous publishers targeting four different versions produced four
  releases and two duplicate rejections. Withdrawal removed one search result.
- Ran the same six-publisher scenario against an isolated RustFS S3 endpoint
  with `MOIL_BKTREGISTRY_ENDPOINT`, `MOIL_BKTREGISTRY_ACCESS_KEY_ID` and
  `MOIL_BKTREGISTRY_SECRET_ACCESS_KEY`. Four versions survived concurrent
  updates, two duplicates failed, and withdrawal succeeded.
- Provisioned the dedicated Cloudflare bucket and initialized an empty
  `v1/index`. HTTPS GET returned 200 and `moil pkg search` exited 0 on the
  managed development domain. No project source was uploaded. Signed writes
  against Cloudflare itself remain unverified without scoped S3 credentials.

### 2026-12-23 • WebAssembly and runtime modules (#166, #142)

Working changes based on `moislang/moil@92d7456`, Darwin ARM64.
`make bootstrap-check`, `make bootstrap-analysis-identity`, predecessor
project compilation and `make library-architecture` passed. The installed
driver passed `scripts/test-native-cli.sh`, the portable project gate and
`sh scripts/test-web-runtime.sh "$CLI"` outside the source tree.

- The seed-built and self-hosted native compilers produced identical
  713-byte focus planner modules, SHA-256
  `9c89721dd9a1a254ab6e106ad4ba2f426a668886a29eff70c48dc3b65095fc92`.
  Node validated and executed the module. Chrome headless loaded the local
  HTML and exercised decrement and increment through both limits, checking
  counts, minutes, UTF-8 labels, disabled buttons and the hidden message.
- The scalar module returned 42 with loops, short-circuit control flow and
  direct calls. Only the public handler and main were exported as functions.
  Console output and a wide local produced MOISL7001. A missing template
  failed before output.
- VM and native runtime fixtures returned 42 with named and positional
  arguments, UTF-8 environment, missing variables, invalid names, missing
  paths and text/binary round trips. Permission errors, partial writes,
  handle lifetime under stress and other hosts remain unqualified in #142.
- `make bootstrap-fixed-point bootstrap-native-self` passed. Both MlBC
  stages matched (SHA-256
  `aebf567f2ba77cd9e24ab3bc07f3b0b3ad1d8dc1f1158896be1672a629d9ad08`).
  All three native assembly stages matched (SHA-256
  `33d747d6591fe4ce51fbbe0a8998f547624ababc725032f1a919976eccde639e`).
  The native stage 2 compiler reproduced the tested HTML byte for byte.

### 2026-12-23 • Standalone WebAssembly only (#166)

This revision supersedes the browser preview above. Based on
`moislang/moil@92d7456` on Darwin ARM64, the compiler now emits only standalone
Wasm for this target. The installed driver rejected the retired HTML option.
The seed-built and self-hosted compilers produced identical 757-byte modules
for WebAssemblyScalar.moi (SHA-256
`6e5eefe191cb0388411b9b09ac9843413076911ac49a97ca1b15bd13e41e9ebd`).
Node validated the module, found zero imports and exactly two exports,
and returned 42 from main and 7 from sum(4).

`make bootstrap-check`, seed project compilation, `make library-architecture`,
`sh scripts/test-wasm-runtime.sh "$CLI"`, portable projects, native CLI
and `git diff --check` passed. The earlier fixed-point results apply only
to the previous revision.

### 2026-12-23 • Package management in moislang/mpkg (#165, moislang/mpkg#1)

Working changes based on `moislang/moil@92d7456` and
`moislang/mpkg@4ce6125`. This intermediate driver forwarded package commands
to the separate mpkg executable. Only read-only lock validation, project root
integration and host primitives remain in the compiler. The resolver, lock
and digest snapshot is content-pinned in `bootstrap/mpkg.sha256`.

- On Darwin ARM64, `make mpkg-sync`, `make mpkg-check`, bootstrap-check,
  seed project compilation, analysis identity, portable projects, native CLI
  and Wasm/runtime checks passed. The resulting self-hosted compiler built
  the separate mpkg binary. Both repositories passed `git diff --check`.
- In mpkg, `make test` passed VM and native contracts and local integration.
  Tested both CLI spellings, multi-file and transitive publication, a
  duplicate rejection, locked fetch after withdrawal and byte-identical
  clean builds. The application returned 42 on VM and native. A damaged
  cache and stale lock produced MOISL6020 and MOISL6019 respectively.
- CGI invocation returned 200 for index reads and 401 for anonymous writes.
  Linux ARM64 assembly emission passed. No new deployment, live bucket
  writes or Linux execution was performed for this extraction.

### 2026-12-23 • Standalone mpkg CLI (#165, moislang/mpkg#1)

Removed forwarding from the Moil driver. The native CLI test passed with
mpkg installed beside moil. A separate driver with mpkg available only on
PATH also rejected the retired command. Direct `mpkg --help` and the mpkg
`make test` suite passed, including offline consumption in the VM and a
native build. The compiler's read-only lock integration is unchanged.

### 2026-12-23 • Checked file operations (#142)

Working changes on `moislang/moil@92d7456`. The self-hosted VM and native
runtime recognize host call 15 with one string operand. It returns an owned
integer array with a trailing status word, zero on success. A failed read
returns only the status. CheckedFiles removes this word and returns a typed
Result. The transitional seed VM returned code 5 (unavailable) in a separate
probe. Packages using checked reads need a matching executor.

- `sh scripts/test-checked-files.sh "$CLI"` passed on Darwin ARM64 in the
  VM and natively. The fixture exercised missing, denied, invalid and empty
  paths or files, directory reads, UTF-8 failures, embedded zero bytes,
  invalid octets and a 65,539-byte round trip. Both executions produced
  identical bytes. Eighty success and failure iterations ran with a limit of
  48 descriptors. The native report ended with zero live blocks and bytes.
- The same fixture assembled and linked with GNU binutils in a Debian
  ARM64 container and exited 42 as an unprivileged user, including a mode-000
  input and the /dev/full write failure. The memory report again ended with
  zero live blocks and bytes. Only the native fixture ran on Linux.
- Fixture SHA-256 values were
  `f39455fef2d9ab36f68c9c62ffee41a8d6d8e2beaedf0d38b1c73559930ba446`
  for MlBC and
  `44c00cd5dbc8d99b1e5aa61ebdc730ca04b3e809fa7e4ead737843b37d45badf`
  for Linux assembly.
- Bootstrap checks, analysis identity, library architecture, portable
  projects, native CLI, Wasm/runtime regression and mpkg integration passed.
  Forced short transfers, delayed write errors, metadata and the remaining
  host qualification matrix are still open under #142.
- `make bootstrap-fixed-point bootstrap-native-self` reproduced identical
  bytecode in two stages and identical assembly in three. SHA-256 values
  were `4cdbbb0e6979612f146f324f74910835ec8cbdac67c699ce664170b558490a12`
  and `b0f8ae163e3dae3a08df37c26254996763530eafd4fd3aa8fcece8af97876da5`.
  `make test-native-cli` also passed with the stage 2 native compiler.

### 2026-12-23 • File metadata and boolean method results (#142, #46, #80)

- Tested the working tree based on `moislang/moil@92d7456`. The installed
  CLI ran `scripts/test-checked-files.sh` on macOS ARM64 in the VM and
  natively. Both returned 42 under a 48-descriptor limit. The tests cover
  symbolic links, a dangling target, permission bits, UTC modification time,
  a 4,294,967,297-byte sparse file and a snapshot retained across truncation.
- The Linux ARM64 assembly from `moil build` with
  `--emit-asm aarch64-unknown-linux-gnu` ran in Debian as an unprivileged
  user with the same limit, a mode-000 file and `/dev/full`. It returned
  42 and reported zero live blocks. Assembly SHA-256 was
  `5f655cde431de558fd81c65cdd0fe972b0c1ed18d0937d74af014b179d26158a`.
- The isolated transfer probe limited reads to three bytes and writes to
  two, failed a read after one byte and simulated a failed close after a
  complete write. The native fixture and an experimental VM linked to the
  probe runtime returned 42 with zero live blocks. The VM probe ran before
  the parser change. No durability guarantee or host qualification beyond
  the tested configurations is implied. Process and environment contracts
  and the remaining target matrix are open under #142.
- Before the parser fix, negating a boolean method call could produce
  `MOISL3001`. `UnaryMethod.moi` returned 42 in the VM and natively.
  `InvalidUnaryMethod.moi` reports `MOISL4009` at byte range 144..145.
  `make bootstrap-diagnostics` passed using the rebuilt compiler after
  correcting the stale expected range for `InvalidMatchStatement.moi`.
  Both compiler versions reported 144..149, the actual bytes of `match`.
- `make bootstrap-check`, `make bootstrap-analysis-identity`, the portable
  project gate, native CLI and standalone WebAssembly/runtime tests passed.
- The `moislang/mpkg` integration gate passed. On the final parser and
  runtime sources, `make bootstrap-fixed-point bootstrap-native-self`
  reproduced byte-identical MlBC in two stages and assembly in three.
  Their respective SHA-256 values were
  `d71f91bc15981abe48993cafacca7af04a0d4036f7589d029cc0a76a7c203251`
  and `5774b56e6b70753239ab25e4cbd77432d6798478942f0ff08167e1133ebb2db1`.

### 2026-12-23 • Checked current-process APIs and host matrix (#142)

- Working tree based on `moislang/moil@92d7456`. The public preview
  [contract](../runtime-modules.md) covers read-only environment lookup,
  positional arguments, standard streams and validation of return codes.
  It does not expose process creation, environment mutation or handles.
- `make test-native-cli` with the rebuilt compiler passed on macOS ARM64.
  `scripts/test-checked-process.sh` verified exact stdout, stderr, empty
  and missing values, invalid UTF-8, EOF, closed descriptors and statuses
  0, 23 and 42. With a 48-descriptor limit the VM and native memory reports
  showed zero live blocks on success, failed input, failed output and
  nonzero exit. The file tests also reported zero live blocks on both.
- Cross-compiled the compiler and both fixtures for
  `aarch64-unknown-linux-gnu`. Assembled and statically linked with GNU
  binutils in Debian Bookworm ARM64. Ran the process script with `--vm`
  and `--executable` and the file script with `--artifacts` as an
  unprivileged user. All passed, including `/dev/full` and file permission
  denial. Both systems ran the same process MlBC, SHA-256
  `d52946ce82f5d37d7e820ecadd59a80406431bfedc215797194f53cff0a6612d`.
  Process and VM Linux assembly SHA-256 values respectively were
  `153de08342fe71442b22f9ca8b8f0edd3e4658500dd25f26529d7459853df40d`
  and `71e45aa19f8b414fbffff3e5e45cc57f65a20b7202a1e0d78ecba53f8b1347f4`.
- The predecessor's direct bytecode runner rejected the new process
  image. The transitional compiler executor returned unavailable (5) for
  checked lookup, stdin and stdout. Use a matching VM for calls 17–20.
  Linux x86-64 remains recognized without a native backend. Standalone
  WebAssembly has no host imports. No additional platform is qualified.
- Architecture, bootstrap check, analysis identity, console input, portable
  projects, standalone WebAssembly/runtime and mpkg integration passed.
- `make bootstrap-fixed-point bootstrap-native-self` produced identical
  bytecode across two stages and identical native assembly across three.
  SHA-256 values respectively were
  `6f58e0429fff659e675023c3cd13c5eeef3307a7123b5ec0be0111f02e4927d3`
  and `9d937abf0cf969583a8053117b09738c07b33cfc1b921cb3206957c33c28d73d`.

### 2026-12-23 • Child programs, bundled VM and Linux AMD64 (#142, #77, #167)

- Working tree based on `moislang/moil@92d7456`. The installed CLI and
  the macOS ARM64 VM and native binary passed `make test-native-cli`.
  The child program test exercised inherited and removed variables,
  Unicode, empty arguments, literal wildcards, an actual exit 127,
  invalid arguments and 18 missing programs under a 32-descriptor limit.
  The Linux ARM64 child executable returned 42 with zero live blocks in
  Debian. The mutation API updates the private Moi process environment.
  The native host does not mutate its caller or an external libc environ.
- `moil bundle` validates and copies the image and includes the host VM
  and a POSIX launcher. The relocated bundle passed the same child test
  with byte-identical input. Invalid images and existing destinations
  were rejected. The distribution is OS/architecture-specific. It avoids
  an installed VM dependency without extending old standalone decoders.
- Generated Linux x86-64 assembly for the compiler, Hello, UnaryMethod,
  checked files, checked process and child process. GNU as and ld produced
  static ELF executables. `scripts/test-linux-x64.sh --assembly DIR`
  passed as an unprivileged user on Debian AMD64 under Docker emulation.
  Closed stdin gave code 6 there, while QEMU reported EBADF and code 4
  on the same binary. The Docker run used `MOIL_LOADER_REUSES_STDIN=1`
  and verified EBADF using write-only fd 0. QEMU passed both stdin cases.
- The x86-64 VM executed the child fixture, and QEMU compared file output
  and checked zero live blocks in both VM and native execution. The AMD64
  process VM suite had one exit 139 in Docker. Its isolated reproducer,
  three subsequent full runs and QEMU passed. Cause undetermined. This
  target remains preview pending hardware and full differential testing.
  Under QEMU the AMD64 compiler itself emitted InterfaceDispatch assembly.
  The linked program returned 86 with zero live blocks.
- SHA-256 for AMD64 compiler assembly was
  `aab208b9febb587f06843429b7e075d0d3b183f7318c8e4d296ee79ad58b72a5`.
  Child assembly was
  `99f5aa09861b7eba8ae67e133a10cb4fe02eaa7b9b7e368c5b18bea45e7b6f52`.
- Bootstrap checks, architecture, analysis identity, target CLI,
  diagnostics, portable projects, WebAssembly/runtime and mpkg passed.
  On Darwin ARM64 `make bootstrap-fixed-point bootstrap-native-self`
  reproduced bytecode in two stages and assembly in three. Respective
  SHA-256 values were
  `c33ee4f0142a5dc05662513d3322ebed89488467762448d82ee40f7d94327415`
  and `6cb3d5e3ac6be2cabbdcf464c8696248513fa4b88f0e1f480eed8ad5b5f6070d`.
- In the Debian AMD64 container the installed POSIX driver and AMD64
  core compiled Hello with `--native` and printed `mois bootstrap ok`.
  A bundle assembled there ran the child fixture without an installed VM
  on the search path.

## 2026-12-23 — Generic bounds and emission coverage

Working tree based on `moislang/moil@92d7456` on Darwin ARM64, including
local changes. Related work is tracked in [#49](https://github.com/moislang/moil/issues/49),
[#41](https://github.com/moislang/moil/issues/41) and
[#51](https://github.com/moislang/moil/issues/51).

- The previous compiler returned one MOISL4016 for InvalidRepeatedBounds.
  `make bootstrap-type-applications` verified the first span 147..154 on
  line 6 for a raw build, project location and native emission. No bytecode
  or assembly was produced for the rejected input. Analysis schemas 2 and 3
  returned both 147..154 and 166..173. The API tests checked limits 1 and 2.
- `make bootstrap-check bootstrap-analysis-identity bootstrap-analysis-recovery`
  passed. Compiler architecture counted 81 root and 80 native modules.
  `make library-architecture` counted 131 files across 23 domains.
- `make bootstrap-ir-coverage` scanned 220 standalone inputs. The native
  compiler accepted 90 and reproduced the [reviewed matrix](../../bootstrap/fixtures/expected/ir-coverage.txt).
  Of 238 body emissions, 18 used CFG, 43 restricted IR and 177 direct lowering.
  `make bootstrap-ir-strict` failed on 66 files as expected. The predecessor
  host accepted 89. InstanceReflection failed there with MOISL3001 at line 9,
  function #2. The native compiler emitted eight direct bodies for that file.
  No target runtime parity follows from a successful image validation.
- An intermediate comparison spanned a source edit to recordFailure.
  Its second image matched the first image of the clean rerun byte for byte.
- On the final sources, `make bootstrap-diagnostics bootstrap-generics
  bootstrap-smoke` passed with the rebuilt compiler. The final
  `make bootstrap-fixed-point bootstrap-native-self` run reproduced both
  SnBC images and all three Darwin ARM64 assembly stages byte for byte.
  SnBC SHA-256 was
  `c36dba9f1237a872983ab198ae27aaaa48aa26c2b2b0ee3ee4ed726388ea5504`.
  Assembly SHA-256 was
  `01446a979db65fec28458d890921436a113ea1ac878f0efc0ffe5e0c68098f9b`.

## 2026-12-23 — Scalar functions in verified CFG

[Issue #55](https://github.com/moislang/moil/issues/55), working tree based
on `moislang/moil@92d7456`, Darwin ARM64. The previous local compiler is
the one recorded in the preceding entry. Both compilers processed the same
222 standalone inputs in separate output directories. The 91 accepted images
were byte-identical. The 131 rejected inputs had identical diagnostics and
exit status 1. This comparison covers raw standalone compilation.

- On the original corpus of 90 accepted inputs, 30 now use only typed
  routes, up from 24. Direct emission fell from 177 to 162 bodies.
  Of the 238 original bodies, 48 use CFG and 28 use restricted IR.
- The new TypedCfgStraightLine case adds four CFG bodies. The previous
  compiler used one CFG body and three direct bodies for the same source.
  The new case exercises mutation through an array argument, nested calls
  and boolean returns. InvalidCfgBooleanReturn still reports MOISL4011 at
  line 4, bytes 64..65, and produces no bytecode.
- `make bootstrap-cfg-straight-line bootstrap-ir-coverage` passed on
  predecessor and native hosts. The strict check still rejects 60 files
  containing direct emission. The InstanceReflection host difference remains.
- `make bootstrap-check bootstrap-analysis-identity bootstrap-analysis-recovery`
  passed. The VM matched reference output and exit status for all 22
  differential cases. Unary negation returned 42 in all three executors.
- `make bootstrap-diagnostics bootstrap-vm bootstrap-typed-cfg-unary-negation
  bootstrap-native` passed, including 38 native differential cases.
  The ownership suite reported zero live blocks at exit. NativeMemory
  peaked at 1,088 bytes for both 20,000 and 160,000 iterations.
- `make bootstrap-fixed-point bootstrap-native-self` passed. Both SnBC stages
  had SHA-256 `f5f5c3fc1183fde737c5464d7d4ff70bd443f341d756aef767b85f18edfe1ffb`.
  All three ARM64 assembly stages had SHA-256
  `157f002548aba872724e4a77f184b4e3c5734a7c36bd65a142248083a9de0917`.

## 2026-12-23 — Concrete object layouts and method calls

Working tree based on `moislang/moil@92d7456`, Darwin ARM64. Scope and
remaining work are tracked in [#55](https://github.com/moislang/moil/issues/55)
and [#56](https://github.com/moislang/moil/issues/56). The comparison used
the local compiler from the preceding scalar CFG entry.

- Compared raw builds of 224 standalone inputs with separate output trees.
  All 91 previously accepted programs produced identical bytecode. The 132
  rejected inputs, including the new private-field case, had matching exit
  codes and diagnostics. The new TypedCfgObjects case went from four direct
  bodies and one restricted body to five verified CFG bodies. Four explicit
  jumps across CFG blocks increased this image from 449 to 469 bytes. Both
  images returned 42. A separate project probe with the model in an imported
  package and an explicit module manifest also returned 42 on both compilers.
- `make bootstrap-cfg-objects bootstrap-ir-coverage` passed with both
  bootstrap hosts. Of the 242 original bodies, CFG now accounts for 79,
  restricted IR for 10 and direct emission for 153. With TypedCfgObjects
  included, the native matrix contains 84 CFG bodies. The strict gate still
  fails on 58 files. FieldAssignment and AnalysisTypesSource now use typed
  routes exclusively. Generic layouts and dynamic dispatch remain open.
- `make bootstrap-analysis-identity bootstrap-analysis-recovery` passed.
  Synthetic checks exercised interleaved declarations, a corrupted slot,
  a missing initializer, the wrong field owner and a mismatched write.
  The editor and CLI reported MOISL4023 at bytes 180..185 of line 10 in
  InvalidCfgPrivateField. `make bootstrap-check` and the architecture check
  passed with 82 root and 81 native modules.
- `make bootstrap-diagnostics bootstrap-vm bootstrap-generics bootstrap-native`
  passed with 24 VM and 40 native differential cases. The ownership suite,
  including both object cases, reported zero live blocks at exit.
- `make bootstrap-fixed-point bootstrap-native-self` passed. The two SnBC
  stages shared SHA-256
  `e1ddb809115032fff4155d4194303944a48a2902a89515e04a88fc75342e2c35`.
  All three Darwin ARM64 assembly stages shared SHA-256
  `f98932d15d1c0d23baeab533d5208f6e8f6705cf677c88859e0b350527922354`.

## 2026-12-23 — Generic layouts, reference fields, constructors and dispatch

Working tree based on `moislang/moil@e78e4e2`, Darwin ARM64. Tracked in
[#55](https://github.com/moislang/moil/issues/55),
[#56](https://github.com/moislang/moil/issues/56),
[#61](https://github.com/moislang/moil/issues/61) and
[#62](https://github.com/moislang/moil/issues/62).

- Compared the base and working compilers on 228 standalone inputs,
  including the four new fixtures. The 134 rejections matched. Of the
  94 accepted inputs, 92 produced identical bytecode. InterfaceDispatch
  and TraitDispatch changed bytecode and returned 86 with both versions
  in the self-hosted VM. Native dispatch also returned 86 in both cases.
- On the original corpus, 38 files now avoid direct emission, up from 34.
  TypedCfgReferences adds five verified bodies and TypedCfgGenericConstructor
  adds four. Both return 42. Across the expanded corpus, 109 of 256 bodies
  use CFG, nine use restricted IR and 138 use direct emission.
  `bootstrap-ir-strict` still fails on 54 files.
- The predecessor-hosted compiler matches the coverage snapshot except
  for the existing InstanceReflection rejection (MOISL3001). Its legacy
  bytecode runner cannot read the dispatch images from either compiler.
  The generic constructor case also passes on that runner.
- The reference gate checks MOISL4003 for a mismatched field write and
  MOISL4007 for a missing implementation, including spans and absence of
  an output image. Analysis recovery and identity checks passed. Compiler
  architecture checks counted 83 root modules and 82 native modules.
- `bootstrap-fixed-point` and `bootstrap-native-self` passed. Both SnBC
  stages shared SHA-256
  `134d7bfd39db2f65db42869b638398e7a8268c91c3846e4b6c9b22809679cc12`.
  All three Darwin ARM64 assembly stages shared SHA-256
  `0a6ca84afe6bf300985f3ce06a1adacfee0582596508f0c9fd122739d89429ac`.
- VM differential checks covered 25 cases. Native differential checks
  covered 42 distinct cases across two runs. The last example initially
  collided with the runtime class `Value` during native source composition
  (MOISL2001). After renaming the fixture class to `StoredNumber`, the
  resumed run checked the generic constructor, host I/O and ownership.
  Native name collisions remain unresolved. All 19 ownership cases
  reported zero live blocks and bytes at exit. NativeMemory peaked at
  1,088 bytes at both 20,000 and 160,000 iterations.

## 2026-12-23 — Stack IR, indexed generic receivers and compatibility

Working tree based on `moislang/moil@e78e4e2`, Darwin ARM64. Follow-up to
the preceding entry under [#55](https://github.com/moislang/moil/issues/55),
[#56](https://github.com/moislang/moil/issues/56),
[#61](https://github.com/moislang/moil/issues/61),
[#62](https://github.com/moislang/moil/issues/62),
[#77](https://github.com/moislang/moil/issues/77) and
[#113](https://github.com/moislang/moil/issues/113).

- The previous 54 mixed or direct files now use verified plans for their
  138 formerly direct bodies. The expanded sample has 96 accepted files
  out of 231. The 274 bodies split into 115 CFG, nine restricted IR and
  150 general stack IR bodies. The general verifier tracks known types and
  stack effects. Unknown types and full ownership proofs remain open.
- Compared with the preceding working compiler on the same sources. All
  94 previously accepted inputs produced identical default bytecode and
  all 134 prior rejections matched. The original `Value` spelling in
  TypedCfgGenericConstructor was restored before comparing that input.
- GenericIndexedReceiver previously failed at line 9 with MOISL3001. The
  indexed method now returns its substituted type. The invalid receiver
  argument test produces MOISL4007 at bytes 204..205 with no output image.
- NativeRuntimeNames exercises user declarations of Value, Heap, Text
  and Primitive, including a method with the same name as a native role.
  It returned 42 with zero live blocks. InstanceReflection now compiles on
  the predecessor host after switching intrinsic recognition to source
  bytes. The host-specific snapshot exception was removed.
- The standard image retains dynamic calls. The new `--legacy-mlbc`
  option lowers declared instance dispatch for a standalone program.
  InterfaceDispatch and TraitDispatch returned 86 and TypedCfgReferences,
  BoundForward and MultiBound returned 42 on both the old runner and the
  current VM. This does not change an already installed runner.
- Portable projects, smoke, target CLI, library contracts in the VM,
  Reflection and Flow passed. The target CLI compared assembly for Darwin
  ARM64, Linux ARM64 and Linux x86-64. Linux execution was outside this run.
- `bootstrap-ir-strict` passed with both compiler hosts. The diagnostic,
  image, analysis recovery and identity suites passed. Synthetic malformed
  plans covered a stack height mismatch, incompatible join types, a
  non-boolean branch and an invalid destination before serialization.
- VM differential checks passed for 26 cases, native differential checks
  for 44 and generic VM/native checks for 16. All 21 ownership cases had
  zero live blocks at exit. NativeMemory peaked at 1,088 bytes at both
  iteration counts. The test compiler built with the previous native stage
  and the compiler built by the predecessor produced identical assembly.
- `bootstrap-fixed-point` passed with both SnBC stages at SHA-256
  `188700b53e97ac82b5714a18de848d9d21d2e6ee20b6e7126fba629acaea382e`.
  `bootstrap-native-self` passed with all three assembly stages at SHA-256
  `1cc712ba6b039a14ed2c6888210d1b7ee2466a8fc1eac2a17c919d79404bd041`.

## 2026-12-23 — Target selection on the predecessor host

Local working tree based on `e78e4e2` for [#167](https://github.com/moislang/moil/issues/167),
[#116](https://github.com/moislang/moil/issues/116) and
[#151](https://github.com/moislang/moil/issues/151).
[CI run 51407810179](https://github.com/moislang/moil/actions/runs/51407810179)
failed in `bootstrap-target-cli` on Linux and Windows x86-64.

- Reproduced the first failing invocation locally with the predecessor-built
  compiler. The gate now reports `--target x86_64-unknown-linux-gnu` and
  `unsupported target instruction` when run against that binary.
- The predecessor host compared dynamically created instruction strings by
  identity. The Moi backend now compares token bytes and renders text only
  when needed. The bootstrap dependency and its patch are unchanged.
- The predecessor-built and self-hosted compilers emitted byte-identical
  x86-64 assembly for `Hello.moi` with SHA-256
  `27850ca21e7eec92c1f00591c31fcdc14513ececbd7bca552991c135cf6836fc`.
- On macOS ARM64 with the predecessor bootstrap path selected, the following
  sequence passed, including 26 VM comparisons and all three CLI targets.
  Both bytecode stages had SHA-256
  `9895c2f8e60edbd3c85d2f1b8d9f2b66e4926eb69dbb4ebffd05a3502d0ada6c`.

```sh
bash scripts/run-platform-build.sh -j1 bootstrap-smoke bootstrap-fixed-point \
  bootstrap-vm bootstrap-oop bootstrap-project bootstrap-target-cli BOOTSTRAP_TRIPLE=
```

The Linux x86-64 compiler ran under QEMU on Debian and passed
`bootstrap-target-cli` for all three targets. GNU as and ld assembled and
statically linked the emitted x86-64 program. It printed `mois bootstrap ok`
under QEMU and exited with status 0. Windows and hosted CI reruns are pending.

## 2026-12-23 — Independent platform checks

At [`b525982`](https://github.com/moislang/moil/commit/b525982),
[run 51421092565](https://github.com/moislang/moil/actions/runs/51421092565)
passed Windows x86-64 and Linux x86-64, including all three assembly selection
forms. The hosted macOS ARM64 runner was unavailable on both attempts.
The matrix dependency skipped Linux ARM64 despite successful Linux emission.

For [#116](https://github.com/moislang/moil/issues/116), the Linux ARM64 job
now waits only for the Linux x86-64 producer. A producer failure still blocks
consumption. Windows and macOS retain their own required tests. The macOS
job requests the ARM64 macOS 26 image. Local validation used actionlint
1.7.12 and checked the shared steps and artifact dependency.

## 2026-12-23 — Hosted macOS allocation retry

[Platform run 51453056150](https://github.com/moislang/moil/actions/runs/51453056150)
at `67c8f2a` passed Windows and both Linux jobs on the first attempt.
macOS passed after a manual rerun. The first attempt recorded a cancelled
macOS job with runner ID zero, no steps and a hosted runner acquisition
failure annotation.

For [#168](https://github.com/moislang/moil/issues/168), the completion workflow
requests only that job again, at most twice. Manual reruns also count toward
the limit. It checks the latest branch run and attempt before requesting a
rerun. It does not check out code or download artifacts. A changed diagnostic
or runner label requires review before automatic retries resume.

Local validation used actionlint and a replay of the GitHub API responses for
attempt 1 with the POST intercepted. Two eligible cases requested attempts
2 and 3. Eleven controls, including a stale run, a newer attempt, cancellation,
compiler failure and exhausted budget, requested no rerun. The replay did
not exercise a live automatic rerun.

## 2026-12-23 - Generic collections and object model review

Working tree based on `738c4795dd536c09da46633774c8c006fe35fb80`,
Windows x86-64, bootstrap input from `moislang/moi-toolchain`.
See [the review](../research/moi-object-model.md) for the 200 comparison
cases on that base ([#64](https://github.com/moislang/moil/issues/64)).
The [migration guide](../architecture/library-domains.md#generic-collections-and-algorithms)
covers the changes for [#65](https://github.com/moislang/moil/issues/65),
[#138](https://github.com/moislang/moil/issues/138),
[#139](https://github.com/moislang/moil/issues/139) and
[#140](https://github.com/moislang/moil/issues/140).
The nested type and callable checks also exercise
[#62](https://github.com/moislang/moil/issues/62) and
[#162](https://github.com/moislang/moil/issues/162).

Reproduction uses the pinned predecessor as `$MOIL`, the self-hosted
bundle as `$compiler` and a separate output folder `$out`. Use UTF-8 for
Python on Windows. Give concurrent bootstrap processes separate temporary
directories. Run from the repository root.

```sh
make MOIL="$MOIL" BUILD_DIR="$out" bootstrap-check bootstrap-analysis-identity
make MOIL="$MOIL" BUILD_DIR="$out" bootstrap-build
sh scripts/test-analysis-type-at.sh "$MOIL" "$out/type-at"
make -o bootstrap-build MOIL="$MOIL" BUILD_DIR="$out" bootstrap-library-root bootstrap-regex bootstrap-cfg-references bootstrap-oop
python3 scripts/check-library-architecture.py
export MOIL_LIBRARY_ROOT="$PWD/bootstrap/library"
export MOIL_COLLECTIONS_ROOT="$MOIL_LIBRARY_ROOT/collections"
export MOIL_FLOW_ROOT="$MOIL_LIBRARY_ROOT/flow"
export MOIL_MEMORY_ROOT="$MOIL_LIBRARY_ROOT/memory"
export MOIL_REFLECTION_ROOT="$MOIL_LIBRARY_ROOT/reflection"
python3 scripts/test-library-contracts.py "$compiler"
python3 scripts/test-reflection-flow.py "$compiler"
SNL_OUTPUT="$out/stage1.mlbc" "$compiler" --self-build
MOIL_SELF_BUILD=1 SNL_OUTPUT="$out/stage2.mlbc" "$MOIL" run-mlbc "$out/stage1.mlbc"
cmp "$out/stage1.mlbc" "$out/stage2.mlbc"
```

- The staged bootstrap built successfully. Both stages were 564818 bytes,
  SHA-256 `73746b99ee3d29312b50844f737b2ed6812d9a80129ac404bc5b7218658bf6d1`.
  Compiler architecture counted 85 root modules and 84 native modules.
  Library architecture counted 118 modules in 23 domains.
- Identity, nested constructor and field types, regex, dispatch and OOP
  checks passed. Eight consumer projects returned 42. Fifteen mismatched
  argument cases reported MOISL4007 on the consumer line. Both read-only
  mutation tests, reflection and Flow passed.
- The six projects and saved images matched the historical stdout and
  exit codes for Search (53), Sorting (12), Array (53), Heap (204),
  Tree (73) and Map (104). The predecessor cannot consume these generic
  sources or load the resulting library images. The saved baselines
  and native comparison remain independent checks.
- The VM portions of `bootstrap-generics` passed independently for 16
  programs, instance counts and 26 negative cases. The full target stopped
  at the macOS assembler on Windows. Each of the six library fixtures
  emitted assembly with `"$compiler" build "$source" --emit-asm aarch64-apple-darwin -o "$assembly"`.
  Native execution, allocation checks and native self-build remain unverified.
  An exploratory x86-64 Linux emission for the larger typed collections
  project on an intermediate build was stopped before completion.

## 2026-12-24 ? Pulsar VM and low-level Linux HTTP transport (#143, #144)

- The Windows bootstrap project built against the CI-pinned root. After the
  compiler edits were frozen, the final self-build and the stage-one image
  produced identical 592510-byte images with SHA-256
  `d63cd17aa348b6570f1545db98959b4c574ebcfa2c59124789556a1015e7f3ac`.
  The earlier comparison while the VM sources were changing was discarded.
  No additional seed refresh was performed for this preview.
- Both compiler and library architecture checks passed. The five Pulsar
  project fixtures each returned 42 through both the Windows bootstrap
  and the stage-one compiler. The CLI regression script also verified
  VM isolation, cancellation, typed results, configuration errors,
  same-file conflicts and rejection of captured HTTP sockets.
- Linux ARM64 and AMD64 transport fixtures ran on isolated Docker loopback.
  The ARM64 reactor served 1000 interleaved responses across two clients,
  including an incomplete first request. The runtime reported zero live
  blocks and bytes at exit. The synchronous transport tests and the
  [variance study](../research/pulsar-http.md) use a known request size
  and fixed responses. Production HTTP parsing, native typed tasks, and
  multicore pool scheduling remain outstanding.

## 2026-12-24 • Compile-time Macros, typed JSON and socket writes (#83, #141, #143)

Tested the working tree based on `738c4795dd536c09da46633774c8c006fe35fb80`
with `moislang/moi-toolchain` v0.4.2. See [the API and limits](../architecture/codecs.md).

- On Windows x64, `make bootstrap-check bootstrap-analysis-identity` passed
  along with both architecture checks. The bootstrap compiler and its
  stage-one image each ran the codec project, printed
  `{"id":42,"full_name":"Yuri"}` and returned 42.
- The Windows equivalent of `bootstrap-fixed-point` used `--self-build`
  followed by `MOIL_SELF_BUILD=1` and `run-mlbc` on stage one. Both stages
  produced SHA-256
  `6418d895c3bebd2a13d0ec5c65e10b3a102d30df9f91fbc6756f6251e03c226a`.
- `scripts/test-codecs.py` exercises typed Macro arguments, direction and
  field policies, a factory, an adapter, nesting, collections, code generation
  for closed types, malformed inputs, integer bounds and a string containing
  a surrogate pair and an embedded zero. The VM now uses the exact byte span
  when converting guest text to bytes. The 9 consumer projects in
  `scripts/test-library-contracts.py` passed, as did the regression suite
  in `scripts/test-pulsars.py`.
- Linux x86-64 and emulated ARM64 returned 42 for `codec` in isolated
  containers. On both targets the `httpCodec` transport fixture with
  `scripts/test-http-sockets.py --codec` verified exact JSON, raw bytes,
  a ByteBuffer and 8 MiB across forced short writes. All four runs reported
  zero live blocks and bytes at exit. The ARM64 reactor completed 1,000
  responses on two interleaved connections with `--two-clients`.
- The single-file analyzer checks local Macro syntax and targets. It does
  not load imported project definitions. Use a project build for checking
  typed codec calls. The preview does not run custom executable processors.
  The macOS ARM64 native self-build gate was not run on Windows. The
  committed seed was not refreshed for this feature.

## Deterministic property checks (#176)

The `propertyChecks` consumer passed on the Windows VM and Linux ARM64
under emulation using the compiler from `3654096`. Both returned 42.
The native report showed 1,376 peak bytes and zero live blocks and bytes.
The two named tests cover generic strings and integers, invalid counts and
indices, early exit, typed failure handling and deterministic replay.
Run `sh scripts/test-library-contracts.sh "$cli" --case propertyChecks`
on a configured checkout. The native comparison used `build` with
`--emit-asm aarch64-unknown-linux-gnu`, Clang and ld.lld.

## Standard library and locked imports review (#163, #165, #93)

Reviewed [Moil a8d185b](https://github.com/moislang/moil/tree/a8d185b36b9b000e439f75b9e6660d298ef0ad82)
with [mpkg 4ce6125](https://github.com/moislang/mpkg/tree/4ce6125282fe217a41f5e44d3693d6c15b6129ce).
See the [comparison and migration proposal](../research/standard-library-and-mpkg.md).
Windows x86-64 probes used an existing local development VM CLI reporting
`moil 0.0.0-dev`, SHA-256
`0abe8af172c9b7295ddb47f9b4083e44b92ed9564c34877e46d0a4c38dc1217d`.
The executable was not rebuilt for this review. The CLI on PATH rejected
`--version`, so the commands below use `$cli` for the explicit development
executable.

- `python scripts/check-library-architecture.py` passed for 269 files and
  27 domains. Counting distinct package declarations gave 76.
- `bash scripts/test-library-contracts.sh "$cli" --library bootstrap/library`
  passed all 35 consumer projects in the VM and 107 compiler rejection checks.
- `make mpkg-check SHA256=sha256sum` passed all three local hashes.
  Applying `sed -f bootstrap/mpkg-adapt.sed` to upstream `PackageCatalog.moi`
  reproduced the local file byte for byte. In a separate directory with
  the two upstream Moi files and their properties, `"$cli" run Contracts.moi`
  exited 0. The published tree lacks the other two inputs to `mpkg-sync`.

### Offline dependency probe

In a temporary project with no mpkg on PATH, set `root.package = example`,
`source.dir = src`, `project.name = demo` and `project.version = 0.1.0`.
Use the following three sources, separated here by blank lines. Put the first
in `src/Main.moi`. Store each other source as
`.moil-<digest>-<class>.moipkg` beside `moislang.properties`, using the
lowercase SHA-256 of its exact bytes.

```moi
package example
import demo.math.Answer
func main(): int { return Answer().value() }

package demo.math
import demo.lib.Base
public class Answer { public constructor() {} public method value(): int { return Base().value() + 2 } }

package demo.lib
public class Base { public constructor() {} public method value(): int { return 40 } }
```

Set `mod.deps` to `demo.math ^1.0.0`. Write these two LF-terminated lines
to `mod.lock`, substituting the respective digests.

```text
demo.math 1.0.0 Answer <answerDigest> demo.lib ^1.0.0
demo.lib 1.0.0 Base <baseDigest>
```

- `check src/Main.moi` succeeded. `run src/Main.moi` returned 42. Two
  `build src/Main.moi -o <output>` invocations produced identical bytes.
  `index src/Main.moi` listed both exports without a module manifest.
  `index .` returned `MOISL6010` because this VM lacks directory listing.
- Omitting the lock, requesting `demo.math ^2.0.0` with the original lock,
  or requesting `moilang.library.example 1.0.0` produced `MOISL6019`.
  Restoring the request and replacing the Base source with `corrupt`
  produced `MOISL6020`. The cache and lock were prepared manually.

### Library discovery probe

Copy the development executable alone into a temporary bin directory.
From a separate empty directory, clear Moil root overrides and run
`"$cli" run Main.moi` with this source.

```moi
package example
import moilang.library.core.Some
import moilang.library.core.Option
func main(): int { let answer: Option<int> = Some(42) return answer.valueOr(0) }
```

The import failed with `MOISL6010`. Setting `MOIL_LIBRARY_ROOT` to the
absolute path of the reviewed `bootstrap/library` tree yielded exit 42.
This simulated a compiler-only installation. Native execution, release
archive installation and registry publication were outside these probes.

## mpkg client and bundled library

Follow-up to the [comparison](../research/standard-library-and-mpkg.md).
The working tree was tested with the `moislang/mpkg` commit
`e10491a7ab69db5fa44eab39f7943b6f937f6950` on `feature/project-client`.
This revision is available from [GitHub](https://github.com/moislang/mpkg/commit/e10491a7ab69db5fa44eab39f7943b6f937f6950)
and the local Git bundle. The original
resolver-only revision cannot reproduce this integration.

### Compiler and project inputs

- `make mpkg-compare` checked the Git pin, clean shared sources, adapted
  hashes and byte equality. Offline `make mpkg-check` also passed.
  With `moislang/moi-toolchain@40c9ed59` and the bootstrap patch,
  `make bootstrap-fixed-point` produced two identical 685181-byte images.
  Both have SHA-256
  `f7faac03da42fe65903d48e1f3bf05447d97f7ad6b6fb154c55e8adc6a023694`.
- The portable project suite and [locked import test](../../scripts/test-locked-packages.sh)
  passed. Valid transitive imports reached check, index, two identical
  builds and exit 42. Missing and invalid graphs, duplicates and corrupted
  content retained diagnostics 6019, 6012 and 6020. The lock was unchanged.
- The Windows VM passed 35 library consumers and 107 compiler rejection
  checks. Compiler and library architecture checks passed. The source
  inventory covers 269 library files in 27 domains. It identifies direct
  intrinsic calls in 43 modules. Removing the clock call from the manifest
  made the distribution test fail as expected.

### Client and native host

- The mpkg VM suite covered resolution, locks, injected HTTP transport,
  client and project contracts. On Windows the PowerShell driver created a
  project, checked it offline with a locked graph, built the release
  profile, emitted metadata v1, propagated exit 42 and ran one test.
- In an isolated Linux ARM64 container under emulation, the cross-compiled
  native client ran project and local registry tests. Six simultaneous
  publications of four distinct versions produced four successes and two
  duplicate refusals. A caret request selected 1.0.4. After withdrawal,
  locked offline fetch preserved that version and update selected 1.0.3.
  Client, project and transport contract programs reported zero live blocks.
  Native client SHA-256
  `3e04dc7ebb02f1fadf8bad4c4f4aa4a008e10b0756e7fc45966201c73bd7cef2`.
- The [capture fixture](../../bootstrap/fixtures/projects/hostCapture/Main.moi)
  exercised 196608 bytes of simultaneous input and output, bounded reads,
  child failures, process locking and atomic replacement on Linux ARM64
  and x86_64. Both returned 42 with zero live blocks and peak usage of
  5702880 bytes. The final x86_64 run used the rebuilt compiler and a
  network-isolated container. The VM checked the unavailable-provider branch.

### Distribution coverage

The local Windows x86_64 preview ZIP contained 284 files including the
client image and drivers. The extracted CLI passed the source and bytecode
option suites, locked imports and an isolated consumer importing generic
options, maps and JSON without a checkout library override. The PowerShell
project test also passed with only Windows tools on PATH. Rebuilding the
client from a fresh bundle clone against the extracted compiler produced
the same image, SHA-256
`bce13ba708478f450a8ca3b666591eff1740837eae68a62ef0319ca817f0cc79`.
The combined preview ZIP is a local convenience. The Moil release workflow
packages the compiler and library independently of mpkg.

WiX built an MSI with a prior development compiler. Inspection found all 269 Moi
sources. Eleven release workflow tests and lint on the four edited
workflows passed. The local runs did not install the MSI, run the hosted
platform matrix, contact a live HTTPS registry or publish a release.

## Moi SDK format v1 preview

For [#97](https://github.com/moislang/moil/issues/97) and
[#104](https://github.com/moislang/moil/issues/104), the
[SDK procedure](../workflows/releases.md#moi-sdk-format-v1) was exercised
on the packaging working tree based on Moil `a68ed8d3d480866033f53a40757591dce6e1081b`
with library 0.1.0 and mpkg `70a729d70346f7d2647e49a6012ad412ec4b2923`.
The compiler used the existing patched `moislang/moi-toolchain@40c9ed59`
bootstrap. The Windows run reused the staged compiler from the preceding
check. Linux used a fresh x86_64 compiler built in Ubuntu 26.04.

| Local preview | Bytes | SHA-256 |
| --- | ---: | --- |
| `moi-0.0.0-dev-windows-x86_64.zip` | 493931 | `3200c33b9ef1bd7da46fd5d2b045d1111b41c3f8197bcab2e96f74bb94b5e74f` |
| `moi-0.0.0-dev-linux-x86_64.tar.gz` | 348582 | `89e8c89451a27f3c36a377c739f67f1aabe137d38bca137adf53ecd6335c32b7` |

- `moil run packaging/sdk/Tests.moi` passed on both hosts. Two Linux
  builds produced identical archives. Appending one byte caused verification
  to fail. Git text conversion is disabled on the temporary archive tree.
- Both SDKs contain only YAML manifests. An independent YAML reader
  matched all 270 library inventory entries and all 43 direct intrinsic
  groups to the staged inputs. Neither archive contained .py or .json files.
- `sh scripts/test-sdk.sh <directory> 0.0.0-dev <host>` passed on Windows
  and network-isolated Linux x86_64. `bash scripts/moi-sdk.sh index build/moi-yaml 0.0.0-dev linux-x86_64 windows-x86_64`
  verified both archives and generated the combined YAML catalog. Each
  catalog size and hash matched its archive. All three sidecars passed
  `sha256sum -c`.
- For [mpkg#1](https://github.com/moislang/mpkg/issues/1), `make test`
  passed on the Windows VM. New projects used mpkg.yaml. Legacy projects
  were readable and conflicting manual properties were preserved.
  The tests rejected duplicate keys, unsupported versions and parent
  traversal. Metadata and command plans parsed as YAML. The Windows driver
  ran one test and the Linux launcher preserved spaces, wildcards, empty
  arguments, backslashes and newlines in a project returning 42.
- `make mpkg-compare` passed from a clean clone of the local Git bundle.
  The pinned client needs publication before a remote build can fetch it.
  Actionlint checked both edited workflows.
- Other hosts used format fixtures only. No hosted release, signing,
  independent DDC verdict or stable platform qualification was attempted.

## Moi Registry and SDK downloads

The local previews for [Moil #165](https://github.com/moislang/moil/issues/165)
and [mpkg #1](https://github.com/moislang/mpkg/issues/1) used the packaging
working tree based on `a68ed8d3` and client
`048ebbe347d49f4b4b420331d003cb697a9c77cc`. The client revision is local.
The compiler snapshot comparison passed from a fresh clone of its bundle.

- Linux x86_64 passed the resolver, lock, transport, project and package
  fixtures. Versionless add chose 1.10.0 over 1.2.0 after 2.0.0 was
  withdrawn. Duplicate YAML declarations, conflicting legacy requirements
  and a stale lock failed as expected.
- The packaged Linux client and BusyBox 1.37.0 ran the [HTTP test](https://github.com/moislang/registry/blob/c0deba648e17ee1b02844d9e907a85efeae63a21/test.sh)
  with external networking disabled. Two exports compared equal. The
  archive checksum passed. Duplicate publication and a damaged blob were
  rejected. The CGI search returned matching and empty YAML results, 400
  for an invalid query and 405 for POST. Fetch restored a deleted cache.
  With the server stopped, locked check passed and the consumer returned 42.
- The Windows VM adapter read the public preview index over HTTPS and
  downloaded demo.math from a loopback-only HTTP fixture. The generated
  YAML selected ^1.0.0. Locked offline fetch and check passed.
- Actionlint checked the registry workflow. The offline R2 transport
  fixture covered retry, stale ETag, immutable object conflict and removal
  of a prior version. No signed write, hosted Actions run or production
  deployment was performed. The public preview index was a single byte.

### Repository separation

The SDK and launcher sources moved to
[moislang/packaging#1](https://github.com/moislang/packaging/issues/1).
The service and publication workflow moved to
[moislang/registry#1](https://github.com/moislang/registry/issues/1).
The client revision 048ebbe is published on feature/project-client.
Using Moil a68ed8d and the split SDK scripts produced the same Linux
archive digest a963ed5dafa24ed19fb77e6288d0f29fc0f68106de24c771546a9ec7607a9172.
The archive smoke passed. The standalone registry also passed the
offline Linux HTTP consumer test with the published preview.10 CLI
and the separate library checkout. No DNS records changed.

### Serverless read path for #165

The [Cloudflare Worker](https://github.com/moislang/registry/blob/c0deba648e17ee1b02844d9e907a85efeae63a21/worker/README.md) was built on
Windows x86_64 with Moi SDK 0.0.0-dev, Node 26.13.1 and cf 1.4.0.
The compiler produced the scalar WebAssembly policy. Miniflare exercised
the actual bundled module with ephemeral R2 and a catalog generated by
the Linux exporter. Both tests passed with the optional fixture enabled.
The client added demo.math, recorded ^1.0.0, fetched offline under the
lock and checked the importing project. Tests covered filtered YAML,
malformed queries, conditional GET, HEAD, rejected writes, unavailable
indexes, object restrictions and binary downloads.

The extracted archive passed a fresh npm install using the lockfile.
The local server returned HTTP 200 for the index, search and tarball.
The prebuilt deploy dry run identified the intended R2 binding, and
actionlint passed. No account traffic changed. Hosted CI, signed R2
publication, external ingress and production availability remain unverified.

## Host APIs and scope · #28, #142, #143, #179, #180

The Windows bootstrap compiled the checked I/O, TCP and UDP, HTTPS and
database projects with `build --emit-asm x86_64-unknown-linux-gnu`.
GNU as and ld produced static executables. All four exited 42 in an
isolated Linux x86-64 container. The fixtures exercise binary and UTF-8
files, CRLF, ordered headers, nonblocking TCP reads, datagram boundaries,
empty datagrams, certificate hostname mismatch, HTTP 200 and 404, batch
rollback and ordered cleanup. One intermediate assembly output mixed
instruction sets. Isolated recompilation passed. The Windows preview VM
reported unavailable for the checked reader. The database fixture also
exited 42 in the VM. These results do not qualify other targets or drivers.

See [host APIs](../architecture/host-apis.md) and `scripts/test-host-apis.sh`
for the fixtures and conditions. The project import and index tests cover
file-private types, functions, instance and static methods, and the
application boundary for host intrinsics. Full bootstrap and cross-target
qualification remain separate gates.

A library-local helper was callable by its public class. Both named
and package imports of the public class returned 42 in the consumer.
An explicit import of either the helper or the host declaration
failed with MOISL6009. Only the public class appeared as an export.
The offline lock fixture also rejected a non-public dependency with
a valid digest, then built two identical images from the public sources.

The ARM64 differential harness uses project builds so memory tests can
resolve ProcessArguments. With the Linux preview SDK, current library
sources and GNU cross-binutils, 13 ELF programs matched their VM exit
status and stdout under QEMU. This checks the fixture path, not native
hardware. The Windows bootstrap still passed the accented CLI argument
as single-byte characters, as did the previous Windows SDK. The Linux
SDK passed the UTF-8 argument test.
