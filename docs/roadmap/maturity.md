# Compiler maturity assessment

This assessment summarizes bootstrap evidence recorded through 2026-11-22 and
architecture evidence reviewed on 2026-12-09. The current checkout is newer
than the bootstrap evidence, so source and gate changes must be revalidated
before they can update a bootstrap maturity claim. “Self-hosted”
refers to the measured bootstrap cycle, not to full language compatibility,
release readiness, or an independent chain of trust. See
[`evidence.md`](evidence.md) for the commands and limits of each recorded gate.

## Current maturity

| Area | Current state | Work required for a mature compiler |
|---|---|---|
| Bootstrap | The restricted compiler source compiles itself to SnBC; its Mois executor reproduces that image. The native AArch64 Darwin compiler also reaches repeated assembly equality from the transitional `moil` root. `make bootstrap-reproducible` automates two builds from the same frozen source tree into separate clean output trees and writes source, toolchain and artifact hashes; this new gate still needs a complete run before it is evidence. | Record the run, preserve its outputs/logs, and establish an independent DDC root. The current gate compares SnBC and assembly, not signed Mach-O executables or different machines. |
| Frontend | Lexer, parser and lowering are split into source modules, but core data is held in parallel integer arrays and mutable `CompilerState`/`CompilerContext`. The self-build resolves imports through `ProjectResolver`; a manifest supplies module listings on the SnBC host, and a reversed manifest passes the self-build fixed point. Resolved files still form one joined compilation unit. Project errors map back to file-local spans. `SymbolResolve` resolves same-named types and top-level functions by local package and explicit imports; ambiguous imported function calls fail before emission with `MOISL4021`. Type-file imports do not yet expose every declaration in that file. Analysis exposes symbol identity from path, kind, owner name, symbol name and arity, independent of table order and byte offset. | Introduce typed tokens, AST nodes and phase-owned results; make every symbol category package-aware, complete import visibility, remove the joined compilation unit and replace temporary parallel scope arrays. |
| Semantics | A small subset checks known local and field types and reports a few diagnostics; unknown expression types often pass through. | Build explicit name resolution and type checking with complete type compatibility, scopes, visibility, generics, traits, `impl` conformance and stable semantic diagnostics. |
| Object model | Class interfaces and `trait`/`impl Trait for Type` are parsed; `MOISL4012` checks required method names, arity, parameter types and return types. SnBC interface/trait values dispatch through an O(log F) index; native values store concrete type ids and dispatch through O(1) tables. `make bootstrap-oop` and `make bootstrap-oop-native` cover dispatch and invalid contracts. | Add inheritance and inherited member resolution, generic traits, full type variance/coercion and compile-time generic dispatch. |
| Intermediate representation | A validated typed IR emits SnBC for a restricted set of expressions and calls. A typed CFG with checked block edges, stack/local types and terminators emits SnBC for selected assignments, scalar parameters, comparisons, boolean negation, direct calls with scalar arguments, `if` joins and `while` loops. It also covers owned `int[]` allocation, local borrowing and indexed reads/writes in a fixture that ends with zero live native blocks. Other constructs still emit SnBC directly, and the native backend still decodes SnBC. | Extend verified CFG lowering to all accepted constructs with layouts and ownership effects, then make both backends consume the IR. |
| Backend architecture | Target metadata contracts now describe AArch64/Darwin and x86-64/Linux. The backend uses a target-kind selector for AArch64 symbols/sections, the driver emits `aarch64-apple-darwin` by default and `aarch64-unknown-linux-gnu` when asked; `x86_64-unknown-linux-gnu` is recognized and is not emitted; the seed compares strings by identity and cannot lower virtual interface calls to SnBC. | Add content-based target parsing and a typed target context after seed support exists; then implement x86-64 instructions, SysV ABI, ELF/Linux entry/runtime, GNU toolchain selection and per-target qualification. |
| Generics and traits | Partial generic support includes `identity<T>`, a `T[]` function parameter, a `Box<T>` field and `<T: Trait>` bounds on functions and classes checked against an explicit `impl`. Multiple bounds such as `<T: A + B>` are checked for concrete arguments and bound forwarding; calls to methods supplied by either bound run in SnBC and AArch64 native, while a method name shared by both bounds is rejected as ambiguous. Class and struct constructors infer parameters from fields, constructor arguments, a binding or a declared return type. Functions and methods accept explicit type arguments, including calls to later functions. Bounds are checked on nested annotations and unused signatures. See the generic validation notes below. A blanket `impl Trait for Box<T>` is accepted for the class's own type parameter; concrete specialization is rejected. Duplicate `impl` for the same type/trait pair is rejected. General coherence, a general typed collection model and a reliable specialization strategy remain open. | Specify complete inference, bounds, coherence, specialization or dictionary dispatch, diagnostics and ABI rules; add accepted/rejected cases at seed, SnBC and native levels. |
| Runtime and safety | The native runtime has explicit ownership and detects strong cycles, The frontend borrow pass rejects use-after-move (`MOISL5001`) and a move out of a field or element (`MOISL5002`). It does not check aliasing. Weak references are absent. | Add a language-level ownership/borrowing model, aliasing checks, weak references or a documented cycle policy, and runtime conformance across targets. |
| Compatibility and diagnostics | Existing evidence covers a limited subset; full `moisc` corpus differentials and precise lowering spans are absent. | Version the language subset, build a categorized differential corpus, stabilize diagnostic codes/spans, and publish unsupported behavior explicitly. |
| Delivery | The current build depends on installed `moil`, Apple assembler/linker and SDK. Multi-target qualification, clean-environment reproducibility and independent DDC are not shown. | Add pinned toolchain/bootstrap automation, CI gates per target, release packaging, artifact provenance and maintenance/versioning policy. |

## Complexity changes and limits

| Operation | Current complexity | Reason |
|---|---|---|
| Resolve an interface/trait method | `O(log F × L)` lookup after `O(F log F × L)` image-load indexing; `F` is function count and `L` is qualified-name length | A deterministic merge sort builds the index once, then binary search compares the requested concrete type and method against stored name bytes without allocating a joined string. |
| Native interface/trait call | `O(1)` runtime dispatch; `O(P × F × L)` table generation per call site, where `P` is string-pool size | The image pool offsets are indexed once, and each call site gets a type-indexed table of resolved function addresses. |
| Remove the final element from a guest array in the Mois VM | `O(n)` | `moil v0.3.0` cannot lower `array.pop()` in compiler source, so the current implementation copies the prefix. O(1) removal requires a predecessor capability or a different array representation. |
| Resolve frontend locals, fields and declarations | `O(n)` scans in several tables | The subset uses source-order parallel arrays and has no writable indexed table abstraction. Hash indexing can follow typed symbol tables and mutable collection support. |

## Architecture direction

The compiler-specific architecture assessment is in
[`ADR-0012`](../decisions/ADR-0012-modular-compiler-architecture.md). The
first architecture slice moved pipeline orchestration and SnBC image writing
out of `Compiler.moi`, centralized compiler and project diagnostic
presentation in dedicated adapters, and replaced separate source-order lists
with a scoped manifest. The compile boundary uses byte arrays and output arrays
because the pinned root compiler cannot lower borrowed source objects or
returned result structs. This improves responsibility locality; it does not
establish typed syntax/semantic phase ownership or remove shared mutable state.
`make bootstrap-architecture` validates module scopes and package boundaries;
the platform CLI and self-host fixed-point gates verify the executable path.

Organize source by compiler phase and stable contracts rather than by growing
procedural state arrays:

1. **Source** owns file identities, byte buffers, spans and diagnostics.
2. **Syntax** owns tokens, AST declarations and expressions.
3. **Frontend** owns lexing and parsing behind typed input/output contracts.
4. **Semantics** owns module loading, symbol tables, type checking, trait
   solving and explicit implementation validation.
5. **IR** owns typed operations and verifiable invariants independent of any
   target.
6. **Backend** owns target resolution, ABI/layout, instruction selection,
   object writing and tool invocation behind narrow interfaces.
7. **Driver** owns projects, flags, diagnostics presentation and output
   artifacts.

Use classes/structs for state with a clear owner and lifecycle. Use interfaces
for services that must vary at runtime, such as the requested target's
instruction set or toolchain. Use traits and `impl` for compile-time behavior
reuse and conformance. Use generics for operations that preserve their input
and output types; do not erase types into `any` or use dynamic dispatch where
the concrete type is known. Keep each declaration in its own PascalCase source
file where this improves locality, and keep file names aligned with their
primary declaration.

## Ordered implementation gates

1. Complete interface and trait dispatch across the reference contract,
   SnBC executor and native backend; preserve concrete type identity.
2. Add inheritance and generic constraints to the language, seed, SnBC
   executor and diagnostics before using them in core compiler code.
3. Replace source joining and parallel frontend arrays with typed source,
   syntax and semantic contracts in small bootstrap-compatible slices.
4. Insert and verify typed IR before adding backend abstraction; keep the
   current Darwin backend as the first implementation behind those contracts.
5. Extend seed string equality and interface-call lowering so the driver can
   parse an explicit target triple and dispatch through target contracts.
   Verify the same fixture on SnBC and native output before enabling
   Linux/x86-64 emission.
6. Close the differential, clean-bootstrap, reproducibility and provenance
   gates before claiming general maturity or independent trust.

These gates extend [`stages.md`](stages.md), [`subset.md`](subset.md) and
[`ADR-0008`](../decisions/ADR-0008-multi-target-backend.md); they do not claim
that the proposed language features or targets already work.

## Generic validation and remaining work (C4)

1. **Inference and diagnostics.** Expected types now reach nested
   constructors in positional calls and assignments. A known result
   can supply missing type arguments for a generic function. General
   reverse inference across control flow and ambiguous constraints
   still needs coverage.
2. **Traits and collections.** A package must own the trait or the
   implementing type. Duplicate implementations and methods remain
   errors. General overlap resolution and related diagnostic spans
   remain open. The seven generic collection APIs have a project test.
   Map and Set use linear equality search. Tree is unbalanced and uses
   integer keys. MinHeap orders values by integer priority.
3. **Representation and execution.** The typed instance table records
   concrete receivers, arguments, parameter types and results. Closed
   synchronous direct calls can use specialized bodies with the existing
   tagged ABI. Open and asynchronous calls retain shared bodies. The
   compiler limits specialization to 512 instances and a type depth of
   32. The native backend still consumes bytecode. Whole-program typed
   lowering, layout specialization and cross-platform validation remain open.
