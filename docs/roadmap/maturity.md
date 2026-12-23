# Moi maturity and release criteria

Assessment updated 2026-12-23. Moi can compile itself on Darwin ARM64.
A fixed point demonstrates repeatability within that chain. Independent
bootstrap trust, language stability and platform qualification each need
separate evidence. See the [evidence log](evidence.md) and the
[implemented subset](subset.md).

## Ordered implementation gates

| Order | Current evidence | Exit criterion |
|---|---|---|
| 1 · P0 [Modules](https://github.com/moislang/moil/issues/145) | ProjectResolver supplies file identities, imports and lexical boundaries. The parser respects file boundaries. Spelling still uses shared byte storage and several tables use parallel arrays. | Resolve every declaration through file and package identity. Test reordered files, conflicting imports, missing imports and file-local UTF-8 spans. |
| 2 · P0 [Semantics](https://github.com/moislang/moil/issues/146) | Bounds on recorded type applications now run before borrowing and IR. Several expression and call checks still depend on emission. | Give every expression a checked type or a recoverable error. Reject invalid programs before emission and preserve identical first diagnostics in build, VM and native modes. |
| 3 · P0 [Typed IR](https://github.com/moislang/moil/issues/147) | All measured bodies pass through verified instruction plans. Native generation still translates SnBC. | Cover each accepted construct, verify types, control flow, layouts and ownership and feed each backend from verified IR. Run differential and fixed-point tests after each migration. |
| 4 · P0/P1 [Language contracts](https://github.com/moislang/moil/issues/148) | Generic specialization has limits. Move checks and runtime ownership cover part of the memory model. Numeric support excludes the upper half of uint64 and native 128-bit integers. | Specify aliasing, cycles, task isolation and cancellation first. Define overflow, conversions, trait coherence, inference, exhaustiveness and guarded/range patterns. Pair each rule with positive and negative tests across targets. |
| 5 · P2/P3 [Library and tooling](https://github.com/moislang/moil/issues/149) | 131 library files in 23 domains. Runtime modules include synchronous subprocesses and environment changes. Analysis offers bounded recovery. | Version public APIs and test real projects, including embedded use. Qualify incremental analysis, formatting, navigation, rename, debugging and profiling. Keep dependency resolution, publication permissions, lockfiles and offline installs in [mpkg](https://github.com/moislang/mpkg). |
| 6 · Continuous [Qualification](https://github.com/moislang/moil/issues/150) | Self-hosting and a small differential corpus provide a baseline. | Pin compiler, VM and bytecode compatibility, compare clean builds, run diverse double compilation with an independent root, publish provenance and define support and deprecation windows. |

Start platform qualification alongside steps 2 and 3. Exercise Darwin and
Linux ARM64 separately. Linux x86-64 currently translates ARM64 instructions
and needs hardware runs, full bootstrap and investigation of the intermittent
emulator failure recorded in the evidence log. Keep WebAssembly scoped to
standalone precompilation of the supported scalar subset.

Proposed release targets, pending calibration on pinned runners, are 1,000
conformance cases, 30 representative applications, complete agreement across
eligible backends, zero unexpected crashes or retained allocations in the
ownership suite, editor p95 below 100 ms for incremental edits and at most
5% regression on repeatable benchmarks. Record corpus versions, machine,
sample size and variance. Track unsupported cases separately.

## Generic bounds and diagnostic recovery

[Semantic checks](https://github.com/moislang/moil/issues/49) and
[analysis recovery](https://github.com/moislang/moil/issues/41) share
`checkTypeApplications`. A normal build stops on the first invalid recorded
application. The editor records each independent violation within its
diagnostic budget. The bound predicate still lives in MatchCheck, and
constructor inference and direct calls retain their own checks.

Run `make bootstrap-type-applications`. The UTF-8 fixture checks a rejection
without an image and both schema 2 and 3 diagnostics. In InvalidGenericClassBound
the earlier annotation now wins over the later constructor call.

## Typed IR coverage

[Coverage work](https://github.com/moislang/moil/issues/51) measures the
route taken by emitFunc for each emitted body, including repeated specialized
bodies. Bodyless declarations and editor traversal are excluded. The
[snapshot](../../bootstrap/fixtures/expected/ir-coverage.txt) includes every
accepted standalone input in `bootstrap/fixtures/*.moi`. On Darwin ARM64, the predecessor-hosted and self-hosted compilers accept
96 of 231 files independently. The other 135 include intentional failures
and inputs requiring a project context. The 274 measured bodies include
115 typed CFG bodies, nine restricted IR bodies and 150 general stack IR
bodies. None writes instructions directly to the image. The same snapshot
applies to both hosts, including InstanceReflection.

The general route records source positions, result types where known, symbolic
branches and operands. Its verifier checks stack heights and known types at
joins, local slots, argument counts and specialized parameter types. It does
not infer missing type facts or prove all ownership effects. The CFG still
provides stronger layout and ownership checks.

| Construct and examples | Observed route | Verification and remaining work |
|---|---|---|
| Integer literals, local returns, simple calls · TypedIrReturn, TypedIrLocalReturn, TypedIrCall | Single-block CFG | Check operand types, local slots, argument count and return stack. |
| Arithmetic, comparisons, branches, while, bindings · NumericFlow, TypedCfgFlow | CFG | cfgVerifyFunction checks stack types, slots, source offsets and block bounds. |
| Calls, parameters and negation · TypedCfgCallArgs, TypedCfgParameters, TypedCfgUnaryNegation | CFG | Verify argument types and unary operands in both callers and callees. |
| Boolean results and array mutation · TypedCfgStraightLine | CFG | Verify the returned value against the declared result and track array ownership across calls. |
| Integer arrays, indexing, mutation · TypedCfgArrayOwnership, TypedCfgArrayCall | CFG | Track element types and ownership on the operation stack. Extend to general elements and moves. |
| Concrete layouts, fields and resolved methods · TypedCfgObjects, FieldAssignment, AnalysisTypesSource | CFG | Verify field slots, declaring types, receiver and arguments. StaticMethods uses stack IR for the caller. |
| Variants, enum and match · VmVariantValue, VmEnumMatch, MatchExhaustive | Stack IR | Verify discriminants, payloads, arm joins and exhaustiveness. |
| Generic layouts and constructors · ClassBound, TypedCfgGenericConstructor, GenericCalls, GenericIndexedReceiver | CFG and stack IR | Check substituted fields and constructor arguments. Extend verification to inferred instances and general generic method bodies. |
| Reference fields and dispatch · TypedCfgReferences, InterfaceDispatch, TraitDispatch | CFG | Check reference ownership, declared implementations and dynamic signatures. Extend to generic contracts and reference results. |
| Moves and tasks · MoveSemantics, Pulsar | Stack IR | Verify transfer, isolation and cleanup on all exits. |
| Text, interpolation, equality and host I/O · StringInterpolation, VmEquality, NativeHostIo | Stack IR | Model ownership, effects and host signatures. |

All three routes produce SnBC here. Image validation alone cannot qualify
native ABI behavior or WebAssembly support. Imports, annotation semantics, pointer
contracts and multi-file resolution need additional coverage.

- `moil --ir-coverage bootstrap/fixtures/TypedCfgFlow.moi` compiles one
  standalone input in memory. Exit 0 means no direct body, 1 means direct
  emission, 2 means invalid invocation, compilation or image validation.
  `stack` counts general plans and is omitted when zero.
  `firstDirectStart` is the zero-based source byte offset of the first direct
  function name in emission order, or -1.
- `make bootstrap-ir-coverage` compares accepted inputs, routes and statuses with the
  reviewed snapshot and checks a rejected input. Review source offsets and
  route changes before updating the snapshot.
- `make bootstrap-ir-strict` also fails on any direct body. It passes on the
  recorded sample. Run `make bootstrap-diagnostics` for the
  regression checks during migration.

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
