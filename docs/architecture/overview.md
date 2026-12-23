# Architecture overview

The library package boundaries and aggregate model are described in
[`library-domains.md`](library-domains.md).

The compiler architecture decision and its staged migration are recorded in
[`ADR-0012`](../decisions/ADR-0012-modular-compiler-architecture.md). This is
a modular compiler design organized by phase, with ports and adapters for
external effects; business aggregates and events do not apply to this domain.
Editor tooling consumes the shared analysis contract in
[`compiler-analysis-api.md`](compiler-analysis-api.md).

## Goal

Build a compiler that compiles its own source code, keeping Moislang as the implementation language. Reference compiler comparisons are recorded as migration evidence; this repository is the implementation source.

The compiler is the only public product. Its frontend, semantics, backend,
runtime and driver must be developed in Mois. The installed `moil` root is
temporary; C/C++ will not be a parallel implementation. The current code is in
importable `.moi` modules in the `bootstrap/src/` project, with small public
APIs, and the native runtime is in `bootstrap/runtime/`. `moil build` uses
these modules directly and produces an executable that bundles SnBC with the
`moil` C VM (not machine code of the program; see ADR-0005). The native backend
emits AArch64 assembly text for the program plus the Mois runtime.
`aarch64-apple-darwin` links only against `libSystem`. `aarch64-unknown-linux-gnu`
uses Linux `svc` stubs in the same emitter. `x86_64-unknown-linux-gnu` is
recognized and is not emitted (ADR-0006).

Self-build reads `bootstrap/compiler-modules.list` through
`ProjectCommand.selfBuild`. The project layer resolves imports and passes
[file-local units](project-source-units.md) to the lexer and parser. Each
file has its own EOF token. Name lookup and emission still share a byte
store and compiler state. The remaining language gaps are in
`docs/roadmap/subset.md`.

The own-root milestone is proposed in
[ADR-0009](../decisions/ADR-0009-committed-snbc-seed.md). Its first slice is a
committed SnBC seed (`bootstrap/seed/`) that compiles the sources through
`moil run-mlbc` without `moil check` or `moil build`. That chain still uses the
`moil` C VM and does not replace the `moil build` CLI.

## Strategy: bootstrap through cumulative subsets

The seed and the compiler share a common subset. Each milestone extends the language that the previous compiler can accept. The compiler source only uses features already supported by the immediately previous compiler. This avoids an arbitrary boundary between a simple dialect K and a language S that the seed cannot compile.

```mermaid
flowchart LR
  H[installed and probed moil] --> K[Minimal seed in subset K]
  K --> C1[Compiler 1: subset 0]
  C1 --> C2[Compiler 2: subset 1]
  C2 --> C3[Compiler N: agreed complete subset]
  C3 --> SH[Compiles its own code]
  SH --> FP[Successive builds compared]
  FP --> DDC[Independent DDC, once an independent root exists]
```

```mermaid
flowchart TB
  D[Driver and projects] --> SRC[Source and module loading]
  SRC --> L[Lexer]
  L --> P[Parser and AST]
  P --> S[Resolution and semantics]
  S --> IR[Explicit, validated IR]
  IR --> B[Target backend]
  B --> OBJ[Assembly/object/executable]
  R[Moislang runtime] --> B
  A[OS boundary assembly] --> R
```

The Mermaid versions used in these diagrams must be supported by the GitHub renderer. The `.mmd` files in `docs/diagrams/` are the editable sources.

## Proposed components

- **Seed**: small, auditable, deterministic and limited to the subset confirmed by probes. It generates the next compiler; it does not try to implement the whole language.
- **Frontend**: lexer, parser, AST, names, types and diagnostics compatible with the documented reference behavior.
- **IR**: a backend-independent representation with explicit invariants and validation.
- **Backend**: initially a single host target. Other targets come only after the first vertical path is stable.
- **Runtime**: implemented in Moislang whenever possible; assembly only for the ABI, system calls and primitives with no equivalent language API. The native runtime follows this rule: memory, strings, arrays, objects, printing and files are Mois, and assembly is limited to stubs for memory primitives and six libSystem calls (ADR-0006).
- **Driver**: minimal CLI first; compatibility with existing commands and flags grows in stages.
- **Conformance harness**: compares the new compiler's results with the reference `moil`/`moisc` without modifying the reference checkout.

The physical organization follows compiler phases and domain ownership. Source
files live in directories such as `frontend/`, `semantic/`, `codegen/`,
`backend/`, `vm/` and `project/`; the ordered manifest keeps the bootstrap join
deterministic. The full migration and evidence gates are listed in
[ADR-0012](../decisions/ADR-0012-modular-compiler-architecture.md).

As the frontend grows, replace shared byte offsets and parallel state arrays
with typed phase contracts: source files and spans → tokens and syntax trees →
resolved symbols and checked types → validated IR → target artifacts. Keep
each phase's input/output explicit so it can be tested and reused without
sharing mutable compiler-wide state. Classes or structs should own cohesive
state; interfaces should represent behavior that varies at runtime, such as a
target backend; traits and `impl` should express statically checked shared
behavior; generics should preserve concrete input/output types. This is the
direction of travel, not a claim that the current subset already supports all
these mechanisms. See the [maturity assessment](../roadmap/maturity.md) and
[multi-target decision](../decisions/ADR-0008-multi-target-backend.md).

## Boundaries and contracts

1. Each phase receives explicit data and returns results/diagnostics; errors do not stop the process through exceptions before validated support exists.
2. Serialization and ordering of symbols, strings, diagnostics and artifacts are deterministic.
3. No language feature is added without a probe, a subset specification and positive/negative cases.
4. The seed, compiler, runtime and validation tools have documented responsibility boundaries.
5. Assembly does not become a general implementation language: every assembly function has an ABI, platform, ownership and call-test contract.

## Current source ownership

[`bootstrap/compiler-modules.list`](../../bootstrap/compiler-modules.list) is the ordered file inventory. `scripts/check-compiler-docs.py` requires the table below to name every `bootstrap/src` directory that contains `.moi` sources. The package column is `mois.compiler` plus that directory.

| Directory | Package | Responsibility |
|---|---|---|
| `bootstrap/src/core` | `mois.compiler.core` | `CompilerState`, `CompilerContext`, token arrays, and the statement/expression node arrays |
| `bootstrap/src/ir` | `mois.compiler.ir` | Typed expressions, object layouts and control-flow verification before emission |
| `bootstrap/src/frontend` | `mois.compiler.frontend` | `lexAll`, `parseFile`, and the ambiguous-call check. This directory does not emit SnBC |
| `bootstrap/src/semantic` | `mois.compiler.semantic` | `checkTypeApplications` validates recorded bounds before IR. `borrowCheck` covers moves, plus the uninitialized-binding, condition, and missing-return checks in that pass |
| `bootstrap/src/codegen` | `mois.compiler.codegen` | `emitUnit` writes SnBC. Match exhaustiveness and many type checks run during emission. `ScopeMatch.moi`, `ScopeEmit.moi`, and `MatchCheck.moi` live here |
| `bootstrap/src/diagnostics` | `mois.compiler.diagnostics` | Build diagnostic text |
| `bootstrap/src/pipeline` | `mois.compiler.pipeline` | `compileScopedSource` and SnBC image bytes |
| `bootstrap/src/analysis/result` | `mois.compiler.analysis.result` | Analysis data objects for syntax, names, and types |
| `bootstrap/src/analysis` | `mois.compiler.analysis` | `AnalysisApi` and the `moil analyze` JSON adapter |
| `bootstrap/src/project` | `mois.compiler.project` | Load, import closure, [file-local units](project-source-units.md) and project diagnostics |
| `bootstrap/src/source` | `mois.compiler.source` | Reads `bootstrap/runtime-modules.list` when the native CLI appends the runtime |
| `bootstrap/src/runtime` | `mois.compiler.runtime` | Image read and write. `HostShim.moi` is root-only and is omitted from the native scope |
| `bootstrap/src/vm` | `mois.compiler.vm` | In-process SnBC executor |
| `bootstrap/src/backend` | `mois.compiler.backend` | Target identity and calling-convention records |
| `bootstrap/src/backend/native` | `mois.compiler.backend.native` | AArch64 assembly text, including the ABI stubs |
| `bootstrap/src/app` | `mois.compiler.app` | CLI dispatch |

`compileScopedSource` in `pipeline/CompilationPipeline.moi` runs `lexAll`, `parseFile`, `checkAmbiguousCalls`, `checkTypeApplications`, `borrowCheck`, `buildTypedIr`, `inferFunctionErrorEffects`, `emitUnit`, then `writeImage`. Analysis mode fills the analysis tables and returns before `writeImage`.

Recoverable library failures use `Result<T, E>` with `E: Error`; errors carry a
numeric code and a human-readable message and remain ordinary values until a
caller chooses to handle or report them. Exceptions differ by transferring
control to a handler and unwinding active frames. That requires defined cleanup
and ownership behavior across the parser, SnBC executor and native backend;
the current self-hosted subset does not implement that mechanism, so it uses
typed Results and explicit compiler diagnostics instead.

`Result<T, E>` supports postfix propagation (`load()!`). The success payload
continues as the expression value; a failure returns from the current
Result-returning function when its error type accepts `E`. At `main`, an
unhandled failure becomes status 1. A `match` over Result uses
`Success(value)` and `Failure(error)` patterns; both cases are required unless
the arms include a catch-all. The payload bindings retain `T` and `E`.

Parsing, semantic checks and IR verification share type substitution, bounds and implementation lookup through [TypeContracts.moi](../../bootstrap/src/core/TypeContracts.moi). Syntax and semantic facts still share mutable `CompilerState` arrays. `buildTypedIr` records integer literals, some integer arithmetic, resolved calls, object layouts, field operations and a restricted CFG. `emitUnit` lowers those tables or the remaining checked expressions into [StackPlan](../../bootstrap/src/codegen/StackPlan.moi). Only the serializer assigns byte offsets. Native code generation still reads SnBC, so [ADR-0013](../decisions/ADR-0013-typed-ir.md) remains open.

The frontend qualifies colliding runtime type tokens after lexing, leaving program declarations unchanged. The image writer marks runtime method owners with an internal dollar prefix. Only marked owners can supply [native runtime roles](../../bootstrap/src/backend/native/NativeRoles.moi).

`ProjectCommand.selfBuild` and the native Makefile target consume the manifest. Makefile staging discovers compiler sources recursively instead of naming each file. `source/SourceJoin.moi` reads the runtime manifest for the native CLI; it is not the self-build path.

## Definition of self-hosted

Self-hosted means that a compiler version, built by an identified bootstrap, compiles the sources of the next compiler. A fixed point requires successive builds to produce comparable artifacts that are equal under a defined policy. Reproducibility requires repeated clean builds with recorded inputs and toolchains. DDC requires an independent root of trust and is reported separately; two builds produced by the same root are not DDC.

See [ADR-0001](../decisions/ADR-0001-incremental-subsets.md), [ADR-0002](../decisions/ADR-0002-evidence-and-fixed-point.md) and the [roadmap](../roadmap/stages.md).
