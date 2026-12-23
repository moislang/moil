# Implementation map: compiler and analysis API

Status on 2026-12-12. This map measures the requested acceptance criteria,
not whether a class or command exists. The compiler work has ten open tracks;
the analysis API has six phases with remaining acceptance work. Phases 1 and 2
have usable implementations, but both still have specified gaps. Phases 3, 4
and 6 are partial. Phase 5 has no compliant in-process API yet.

## Shared delivery rule

Each substep should be a separate, reviewable commit. It needs a positive and
negative fixture (including incomplete source for editor work), exact expected
output where a schema changes, a phase-specific gate, and evidence. Run
`bootstrap-check`, `bootstrap-analysis-identity`, `bootstrap-fixed-point` and
`bootstrap-native-self` before closing a phase. Compare VM, native and the
reference compiler where behavior crosses backends. Use a compiler built from
an authorized Git checkout through `MOIL_PREDECESSOR`; reports and docs should
not contain a machine-specific compiler path.

## Critical path

1. Add in-memory UTF-8 conversion or byte-path runtime ABI in a predecessor
   compatible change. The current `ProjectText` uses a shared temporary file
   and `string` cannot be constructed from arbitrary UTF-8 bytes in memory.
2. Compile project files as distinct units and resolve imports and visibility
   without the source join. Preserve file-local offsets and canonical symbol
   identity.
3. Complete semantic checking before emission; unknown types and unresolved
   references must have an explicit diagnostic or a recovery type.
4. Extend the typed IR to every accepted construct, then remove direct
   emission and make native codegen consume verified IR.
5. Finish the analysis graph and public queries on top of that semantic
   boundary. The predecessor currently rejects method calls through nested
   result fields, so query entry points need a compatible representation.
6. Qualify language features and targets against the same contracts, then
   establish independent DDC and clean benchmark baselines.

## Compiler tracks

### C1 — Per-file compilation, imports and visibility (partial)

- Existing base: `ProjectSourceUnit` and `ProjectSourceBindings` retain source
  bytes, import spans and target file indexes; package-aware lookup handles
  some top-level names. The build still calls `ProjectResolver.join`.
- C1.1: Carry file identity and source spans through lexer, parser, semantic
  state and diagnostics. Gate two packages with same names and reversed file
  order.
- C1.2: Resolve type, value, method, trait and package imports with explicit
  visibility and ambiguity rules. Gate type-file and package imports,
  unresolved imports and private names.
- C1.3: Replace joined compilation with a file-unit pipeline and remove the
  transitional parallel scope tables. Gate self-build, fixed point and
  cross-file VM/native execution without joined source.

### C2 — Semantic analysis before emission (partial)

- Existing base: selected compatibility, flow, borrow and duplicate checks;
  independent errors can be collected across functions in analysis mode.
- C2.1: Resolve every accepted expression and declaration to a known,
  recovery or error type before codegen. Reject unknown names/types precisely.
- C2.2: Check assignment, calls, returns, generics and control-flow joins in
  a dedicated semantic pass; emit multiple independent errors in one function.
- C2.3: Move remaining semantic diagnostics from emitters into that pass, with
  primary/related byte spans and case-specific messages. Gate that codegen
  receives only checked input and that normal build still stops at first error.

### C3 — Complete typed IR and direct backends (partial)

- The restricted CFG handles control flow, calls, arrays, layouts and
  ownership. Other bodies lower through restricted IR or a general stack
  plan. All three use a checked serializer. Native still translates SnBC.
- C3.1: Publish a construct-by-construct coverage matrix and add verifier
  rules for layouts, methods, variants, match, generics and ownership effects.
- C3.2 tracks full typing of remaining unknown stack values and moving
  semantic checks out of the lowering pass. Keep the strict coverage gate.
- C3.3: Make SnBC, Mois executor and native backends consume the same verified
  IR. Gate absence of SnBC translation in native compilation.

### C4 — Generics and traits (partial)

- Existing base: generic functions/classes, multiple bounds and restricted
  dispatch/coherence cases.
- C4.1: Specify coherence, overlap, blanket implementations, method lookup
  and specialization or dictionary dispatch, including ABI.
- C4.2: Preserve instantiated type arguments through semantic checks, IR,
  VM/native representation and diagnostics.
- C4.3: Migrate collections to generic APIs and test nested/array types,
  conflicts, negative bounds and VM/native parity.

### C5 — Numerics and decimal (partial)

- Existing base: fixed-width integers up to 64 bits with a `uint64` VM range
  limit; library `Int128`/`UInt128` cover limited arithmetic. Decimal supports
  mixed scales and `divideToScale` with truncation.
- C5.1: Complete primitive widths and VM/native ABI, including full `uint64`
  and planned 128-bit behavior.
- C5.2: Implement floating-point types with explicit rounding, NaN and
  conversion rules across all backends.
- C5.3: Complete decimal contexts, rounding, parsing, formatting and error
  policy. Run differential boundary and precision fixtures per backend.

### C6 — Annotation processors (pending)

- C6.1: Retain annotation syntax/arguments in the AST and specify processor
  ABI, order, generated declarations and diagnostics; expression macros are
  outside the requested design.
- C6.2: Add deterministic isolation, capability limits and cache keys tied to
  source, processor version and configuration.
- C6.3: Implement built-ins and fixtures for valid output, invalid input,
  isolation, cache hits/invalidation and reproducible self-build.

### C7 — Ownership, borrow, aliasing and cycles (partial)

- C7.1: Define reference, alias and lifetime rules across branches, loops,
  closures, calls and containers, with related diagnostic spans.
- C7.2: Verify those effects in typed IR and both runtimes; retain runtime
  checks where static proof is unavailable.
- C7.3: Specify strong-cycle policy and weak references or explicit rejection;
  gate leak/invalid-alias cases in VM and native execution.

### C8 — Remaining targets, ABI and runtime (partial)

- C8.1: Qualify Darwin AArch64 and investigate the recorded Linux AArch64
  stage divergence with a reproducible fixture.
- C8.2: For each further target, implement ISA lowering, calling convention,
  object format, linker boundary, runtime and host I/O/ownership behavior.
- C8.3: Gate compile, link, execute, ABI fixtures and fixed point on each
  supported host/target pair before marking it qualified.

### C9 — Clean reproduction and independent DDC (partial)

- Existing base: two clean Git clones of one revision on one host produced
  equal SnBC and native artifacts; this is not independent DDC.
- C9.1: Make clean-clone provenance a routine gate over pinned Git revisions.
- C9.2: Specify the source/binary comparison contract and obtain a separately
  implemented, independently trusted root.
- C9.3: Run and archive both DDC chains with hashes, environment and a clear
  verdict; never infer independent DDC from fixed point alone.

### C10 — Benchmarks and differential corpus (partial)

- Existing base: 31 cases (14 runtime parity, 16 rejection, one known
  divergence), timing/RSS samples and Git provenance in the report.
- C10.1: Expand by syntax, generics, ownership, numerics, diagnostics and
  target, with expected divergences versioned explicitly.
- C10.2: Record clean revisions, host/target, warmups, samples, artifacts and
  direct/child process memory where measured.
- C10.3: Establish a clean baseline and regression thresholds; gate only
  measured metrics, with failures reproducible from Git revisions.

## Analysis API phases

### A1 — Recovery and diagnostics (usable base, incomplete acceptance)

- A1.1: Produce case-specific lexical, parse and semantic messages with
  involved names/types when known; add related declaration spans.
- A1.2: Recover independent failures within one function and preserve warnings
  alongside errors. Bound collection without infinite recovery loops.
- A1.3: Add incomplete-call, open-brace and `value.` fixtures and exact JSON;
  keep the normal build's first-error behavior.

### A2 — Syntax tree and declaration ranges (usable base, incomplete acceptance)

- A2.1: Add declaration nodes and precise full ranges to the build AST, not a
  parallel parser. Preserve doc-comment attachment.
- A2.2: Improve ranges for malformed expressions and mark recovery/orphan
  nodes explicitly.
- A2.3: Order public symbols by source while preserving canonical identity
  and schema 1 compatibility; compare schemas 1–3 byte for byte.

### A3 — Uses, scopes and trait links (partial)

- A3.1: Make `visibleAt(offset)` callable from the public result with a
  predecessor-compatible data/query boundary; the standalone method is only
  preparatory.
- A3.2: Resolve writes, calls, types, imports and members using package/type
  context; add `for`/`match` bindings and unresolved/ambiguous cases.
- A3.3: Expose trait/interface implementations and method overrides with
  deterministic identities and project-aware references.

### A4 — Types and signatures (partial)

- A4.1: Stabilize printable qualified type identity and add in-memory
  `typeText(typeId): string`; current `typeTextBytes` is a preview.
- A4.2: Complete expression types and the receiver of incomplete `value.`,
  including shadowing, generics, methods and recovery paths. The committed
  standalone `typeAt` preview is not yet a public result-level query.
- A4.3: Add `membersOf(typeId)` and full parameter/return/static signatures;
  gate hover, member completion and signature help inputs.

### A5 — Project and imports (blocked)

- A5.1: Remove `ProjectText`'s shared temporary-file conversion via an
  in-memory path ABI before exposing a project API to editor consumers.
- A5.2: Add `analyzeProject` over per-file units with path/local span on every
  symbol, use and diagnostic; surface unresolved imports precisely.
- A5.3: Resolve references across files/packages and expose the project
  symbol index, with deterministic order and canonical identities.

### A6 — Query cost and incremental replacement (partial)

- A6.1: Finish result-level access to line/token indexes and remove remaining
  repeated scans. Document memory cost and UTF-8/EOF behavior.
- A6.2: Introduce an explicit project snapshot keyed by path and content
  hash, with dependency edges and no hidden global state.
- A6.3: Reanalyze one changed file and affected dependents, reuse other
  results, and compare clean versus incremental JSON byte for byte.
