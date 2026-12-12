# Stable-release compiler issue drafts

These are English issue bodies for `moislang/moil`, prepared on 2026-12-12. They
have **not** been published. Create each epic as a GitHub issue, then create
each numbered child as a separate issue and link it through GitHub sub-issues.
Keep the child identifier in its title so the dependency graph survives an
export. This inventory covers the ten compiler tracks in the implementation
map; analysis API and release governance have separate inventories. A stable
release requires the closure criteria in every epic, not merely a passing
compiler build.

**Common completion contract for every child:** implement compiler and runtime
logic in Mois, keep new properties, variables, arguments and method parameters
in camelCase, add a valid and an invalid fixture, document accepted limits,
pass the predecessor build and the relevant feature gate, and record the exact
Git revision and observed output in `docs/roadmap/evidence.md`. Before closing
an epic, pass `make bootstrap-check`, `make bootstrap-analysis-identity`,
`make bootstrap-fixed-point` and `make bootstrap-native-self` on its integrated
head. Obtain the predecessor from an authorized Git checkout; do not put a
machine-specific path or private toolchain detail in an issue.

## Epic C1 — Compile source files as separate units

**Issue title:** `[stable/C1] Compile each source file independently and resolve imports`

**Current state:** Source units and import-to-file bindings retain local bytes
and spans, but project compilation still joins source buffers. **Done when:**
the build and analysis pipelines use file units, resolve imports and visibility
independently of file order, preserve canonical symbol identity, and no longer
call `ProjectResolver.join` for compilation. **Dependencies:** C1.1 before
C1.2–C1.4; C1.3 before C1.4. Blocks C2, C3 and A5.

### C1.1 — `[stable/C1.1] Carry file identity through frontend and diagnostics`

**Work:** Add a file ID and file-local UTF-8 span to token, syntax, symbol and
diagnostic data. Preserve source order and deterministic IDs without relying on
hash-table iteration. **Acceptance:** A two-file project with equal symbol
spellings yields distinct paths and exact local spans; reversing discovery
order leaves canonical identities and diagnostics unchanged. Add a focused
project-file gate.

### C1.2 — `[stable/C1.2] Resolve imports and visibility across packages`

**Work:** Resolve explicit, package and type imports for functions, types,
members, traits and interfaces. Specify absent, private, cyclic and ambiguous
imports, with related spans. **Acceptance:** Positive and negative fixtures
cover each category and report the import's file-local span; VM and native
execution agree for valid cross-file calls. Depends on C1.1.

### C1.3 — `[stable/C1.3] Replace joined project compilation with file units`

**Work:** Parse and check each file once, link declarations through resolved
imports, and remove source-join offsets from build artifacts. **Acceptance:**
No project build invokes the join path; the compiler builds itself, reaches
SnBC and native fixed points, and produces the same behavior when file order
is reversed. Depends on C1.1 and C1.2.

### C1.4 — `[stable/C1.4] Consolidate frontend symbol and scope tables`

**Work:** Give each phase one authoritative owner for symbols and scopes and
remove transitional parallel tables after all consumers use the file-unit
result. **Acceptance:** Parser, semantics, analysis API and emitters agree on
one symbol identity; tests catch duplicate and stale entries. Depends on C1.3.

## Epic C2 — Check semantics before emission

**Issue title:** `[stable/C2] Complete name, type and flow checking before codegen`

**Current state:** Checks exist in several phases; some errors still originate
in emitters. **Done when:** every accepted program reaches emission with
resolved names, known or explicitly recovered types and valid flow facts, while
all provable rejection happens beforehand. **Dependencies:** C1 for project
names; C4, C5 and C7 provide feature-specific rules. Blocks C3 and A4.

### C2.1 — `[stable/C2.1] Resolve names and represent unknown or error types explicitly`

**Work:** Resolve all declarations and expressions before emission; distinguish
unresolved, ambiguous, unknown for recovery and valid types. **Acceptance:**
Unresolved names or types have precise source spans; no emitter silently
assumes a type. Include nested imports and incomplete editor source.

### C2.2 — `[stable/C2.2] Specify and check expression compatibility`

**Work:** Check assignments, arguments, returns, operators, fields, methods,
conversions and instantiated generic types in one semantic pass. **Acceptance:**
Valid coercions and rejected mismatches match the published type rules across
VM and native; diagnostics name the expected and actual types.

### C2.3 — `[stable/C2.3] Prove control-flow and initialization facts`

**Work:** Model branches, joins, loops, early returns, reachability and local
initialization by function. **Acceptance:** Fixtures include missing return,
read-before-initialization, unreachable code and valid joins; the check runs
before IR generation and does not mistake a loop for guaranteed execution.

### C2.4 — `[stable/C2.4] Move semantic diagnostics out of emitters`

**Work:** Make codegen require a checked semantic result. Collect independent
errors within a function for analysis mode, with related spans and warnings
alongside errors; retain first-error build behavior. **Acceptance:** A fixture
with multiple independent errors emits no artifact and reports each expected
diagnostic before codegen. Depends on C2.1–C2.3.

## Epic C3 — Use verified typed IR for all backends

**Issue title:** `[stable/C3] Cover the accepted language in typed IR and feed every backend`

**Current state:** Typed CFG covers a subset and native codegen translates
SnBC. **Done when:** every accepted construct lowers to verified IR and SnBC,
the Mois executor and native generation consume that IR directly. Depends on
C2 and feature contracts in C4, C5 and C7.

### C3.1 — `[stable/C3.1] Publish a source-to-IR coverage matrix`

**Work:** Enumerate each accepted expression, statement and declaration in
`subset.md`, its IR form, verifier rule and backend support. **Acceptance:** A
machine-checked gate fails if an accepted fixture uses a direct-emission path;
the matrix identifies unsupported constructs explicitly.

### C3.2 — `[stable/C3.2] Lower all accepted constructs to typed IR`

**Work:** Add layouts, method calls, variants, match, generics, numeric forms
and ownership effects with file-local spans and symbol IDs. **Acceptance:**
Every accepted fixture produces IR and preserves behavior; no construct takes
the frontend's direct SnBC fallback. Depends on C3.1.

### C3.3 — `[stable/C3.3] Verify typed IR before every backend`

**Work:** Check operand and result types, block edges, terminators, layouts,
return types and ownership effects. **Acceptance:** Malformed-IR fixtures are
rejected deterministically with a useful source link; valid fixtures reach
each backend only after verification. Depends on C3.2.

### C3.4 — `[stable/C3.4] Generate SnBC and native code directly from IR`

**Work:** Remove native compiler dependence on decoded SnBC and make both
backends consume the same verified IR. Keep SnBC decoding only where execution
of a bytecode artifact requires it. **Acceptance:** A gate proves the native
compile path does not build or translate a SnBC image; VM/native differential
fixtures and fixed point pass. Depends on C3.3.

## Epic C4 — Complete generics, traits and generic collections

**Issue title:** `[stable/C4] Define coherent generics and trait dispatch across backends`

**Current state:** Generic functions/classes and restricted bounds/dispatch
work, while general coherence and collections remain open. **Done when:**
instantiation, method lookup, trait implementations and generic library APIs
have stable semantics, ABI and VM/native parity. Depends on C1–C3.

### C4.1 — `[stable/C4.1] Specify trait coherence and method lookup`

**Work:** Define overlap, orphan rules, blanket implementations, bounds,
ambiguity and resolution order across packages. **Acceptance:** Equivalent
projects with different file order accept/reject identically, with related
spans for conflicting implementations.

### C4.2 — `[stable/C4.2] Select and implement a generic dispatch strategy`

**Work:** Specify specialization, dictionary dispatch or a documented hybrid;
define instantiated identity, layout, recursion limits and ABI. **Acceptance:**
Multiple instantiations, generic methods and trait calls execute identically
in VM and native, with no erased-type guess in the emitter. Depends on C4.1.

### C4.3 — `[stable/C4.3] Preserve type arguments through semantics and IR`

**Work:** Carry substitutions and bound proofs through calls, fields, arrays,
diagnostics and backend layout. **Acceptance:** Nested generic types retain
their arguments in errors and analysis results; invalid bounds fail before
codegen. Depends on C4.2 and C3.2.

### C4.4 — `[stable/C4.4] Migrate library collections to generic APIs`

**Work:** Provide typed collection interfaces and migrate compiler consumers
incrementally under the predecessor subset. **Acceptance:** Existing bootstrap
fixtures pass, generic collection fixtures cover nested values, mutation,
ownership and invalid element types. Depends on C4.3.

## Epic C5 — Complete numeric types and decimal API

**Issue title:** `[stable/C5] Qualify integer, floating-point and decimal semantics`

**Current state:** Fixed-width integers have a high-`uint64` VM gap; 128-bit
values are library subsets; decimal lacks contexts and formatting. **Done
when:** documented numeric types have complete operations, ABI and equal
cross-backend results or explicitly documented target-independent limits.

### C5.1 — `[stable/C5.1] Close integer width, overflow and conversion rules`

**Work:** Specify all planned widths, literal inference, signed/unsigned
conversions, overflow and division behavior. Implement full `uint64` range and
planned 128-bit representation across semantic, IR, VM and native. **Acceptance:**
Boundary matrix includes min/max, overflows, shifts and mixed widths and runs
against the reference where semantics overlap. Depends on C2 and C3.

### C5.2 — `[stable/C5.2] Implement floating-point types across backends`

**Work:** Add type checking, literals, arithmetic, comparison, conversion and
ABI; specify rounding, NaN, infinities and signed zero. **Acceptance:**
Differential fixtures cover bit patterns and edge cases with intentional
tolerances recorded; VM and native follow the same published contract. Depends
on C3.2 and C8 target ABI.

### C5.3 — `[stable/C5.3] Complete decimal contexts and rounding`

**Work:** Add precision, scale policy, rounding modes, divide error handling,
large-coefficient limits and consistent signed/unsigned behavior. **Acceptance:**
Every rounding mode has positive, negative and halfway fixtures; mixed-scale
and divide-to-scale gates remain green.

### C5.4 — `[stable/C5.4] Add decimal parsing, formatting and conversions`

**Work:** Define canonical text, invalid input, exponent/scale bounds and
conversion to numeric types. **Acceptance:** Round-trip and malformed-input
fixtures are deterministic across backends and expose useful diagnostics.
Depends on C5.3.

## Epic C6 — Add deterministic annotation processors

**Issue title:** `[stable/C6] Implement annotation processor ABI, isolation and cache`

**Current state:** Annotation syntax is recognized but processor behavior is
not implemented. **Done when:** documented processors run deterministically
with isolation, cache invalidation, diagnostics and built-ins; no expression
macro feature is implied. Depends on C1–C3.

### C6.1 — `[stable/C6.1] Specify annotation targets and processor ABI`

**Work:** Define syntax/arguments, valid declaration targets, processor input
and output tables, versioning, execution order and generated-symbol identity.
**Acceptance:** ADR or SPEC includes valid/invalid examples and schema/ABI
compatibility rules.

### C6.2 — `[stable/C6.2] Retain and validate annotations before codegen`

**Work:** Keep annotation nodes and spans in the shared parser result; check
arguments and provable constraints in semantics. **Acceptance:** Invalid
target, duplicate and malformed annotations produce precise diagnostics
before emission. Depends on C6.1.

### C6.3 — `[stable/C6.3] Isolate processor execution and bound capabilities`

**Work:** Add resource/time limits, deterministic inputs, declared file access
and safe failure handling; attribute diagnostics to annotation and processor.
**Acceptance:** Fixtures for crash, timeout, undeclared input and invalid
generated declaration do not corrupt compiler state. Depends on C6.2.

### C6.4 — `[stable/C6.4] Cache processors and ship built-ins`

**Work:** Key cache by source, processor version, configuration and declared
dependencies; implement initial documented built-ins. **Acceptance:** Repeated
builds are byte-identical, cache hits are observable, edits invalidate only
affected work, and clean self-build still passes. Depends on C6.3.

## Epic C7 — Prove ownership and define cycle behavior

**Issue title:** `[stable/C7] Complete borrow, alias and cycle rules`

**Current state:** Ownership and borrow checks cover selected cases, without
full path-sensitive proof or a closed cycle policy. **Done when:** static rules,
IR effects and runtime fallback checks have one documented contract.

### C7.1 — `[stable/C7.1] Define aliasing and lifetime semantics`

**Work:** Specify moves, shared/mutable borrows, reborrows, captures, returns,
containers, branches, loops and calls. **Acceptance:** ADR gives valid and
invalid examples, including related spans for conflicting aliases.

### C7.2 — `[stable/C7.2] Extend path-sensitive borrow checking`

**Work:** Track ownership state across control-flow joins and function
boundaries, with recovery after errors. **Acceptance:** Use-after-move and
overlapping mutable alias fixtures reject before codegen; non-overlapping
borrows and valid joins execute in both backends. Depends on C7.1.

### C7.3 — `[stable/C7.3] Verify ownership effects in IR and runtime`

**Work:** Encode move, borrow and release effects in typed IR and verify them;
keep runtime checks where static proof is unavailable. **Acceptance:** VM and
native agree on accepted ownership cases and reject or trap the same invalid
dynamic cases without memory corruption. Depends on C7.2 and C3.3.

### C7.4 — `[stable/C7.4] Specify and implement the reference-cycle policy`

**Work:** Choose weak references, explicit cycle rejection or another bounded
policy consistent with deterministic release. **Acceptance:** Cycle and leak
fixtures show predictable object lifetimes and resource usage on VM/native;
the public language guide states the limit. Depends on C7.1.

## Epic C8 — Qualify target ABI, codegen and runtime

**Issue title:** `[stable/C8] Qualify every advertised target end to end`

**Current state:** Darwin AArch64 native self-build exists; other host/target
pairs need complete qualification. **Done when:** each target listed as stable
passes compile, link, run, ABI and fixed-point gates on a clean runner. Do not
advertise an unqualified target as stable. Depends on C3–C7.

### C8.1 — `[stable/C8.1] Close Darwin AArch64 ABI and runtime conformance`

**Work:** Test calling convention, values, errors, I/O, ownership and numeric
layout across public/library boundaries. **Acceptance:** ABI fixtures and the
full accepted corpus compile and execute natively with fixed-point evidence.

### C8.2 — `[stable/C8.2] Reproduce and fix Linux AArch64 stage divergence`

**Work:** Minimize the recorded divergence, identify the first differing
artifact, and fix backend or runtime contract. **Acceptance:** A regression
fixture fails on the old behavior, passes on Linux AArch64 and records hashes
for repeated self-build stages. Depends on C3.4.

### C8.3 — `[stable/C8.3] Implement each additional target behind an ABI contract`

**Work:** For each planned target, specify ISA lowering, calling convention,
object format, linking, runtime, I/O and ownership. Split one child issue per
target when the target matrix is approved. **Acceptance:** Compile/link/run and
ABI fixtures pass on that host/target; cross-compilation alone is not enough.
Depends on C3.4 and target-specific C5/C7 contracts.

### C8.4 — `[stable/C8.4] Gate supported-target parity in CI`

**Work:** Pin clean runners and compare diagnostics, exit codes and observable
behavior for all stable targets; archive binaries and hashes. **Acceptance:**
The release matrix is machine-readable and CI rejects a target that fails its
native execution or bootstrap gate. Depends on C8.1–C8.3 for advertised targets.

## Epic C9 — Establish reproducibility and independent DDC

**Issue title:** `[stable/C9] Prove clean reproducibility and independent DDC`

**Current state:** Two clean clones on one host produced matching artifacts;
that is not independent DDC. **Done when:** pinned clean builds reproduce and
an independently implemented root provides a documented DDC verdict.

### C9.1 — `[stable/C9.1] Automate pinned clean-clone provenance`

**Work:** Compare artifacts from isolated Git clones with pinned revisions,
environment and predecessor provenance; normalize only documented
nondeterministic fields. **Acceptance:** CI stores source revision, tool
identity, commands, artifact hashes and equality verdict for SnBC/native.

### C9.2 — `[stable/C9.2] Specify the DDC comparison contract`

**Work:** Define trusted source, binary equivalence, artifact normalization,
stage chain and what a mismatch means. **Acceptance:** SPEC distinguishes
self-hosting, fixed point, reproducibility and DDC, with executable checks.

### C9.3 — `[stable/C9.3] Obtain an independent trusted compiler root`

**Work:** Build or identify a separately implemented root capable of compiling
the agreed subset; record its Git origin and trust assumptions without
publishing private implementation details. **Acceptance:** Its provenance and
independence are reviewed, and it compiles a small conformance corpus.
Depends on C9.2.

### C9.4 — `[stable/C9.4] Run and archive both DDC chains`

**Work:** Execute the diverse double-compiling chains and compare the final
artifacts according to C9.2. **Acceptance:** Report includes revisions,
environments, every intermediate hash, equality result and explicit caveats;
no claim of independent DDC precedes this evidence. Depends on C9.1–C9.3.

## Epic C10 — Qualify differential coverage and performance

**Issue title:** `[stable/C10] Build reproducible differential and benchmark gates`

**Current state:** A versioned 31-case corpus and timing/RSS harness exist,
but do not cover the accepted language or establish a clean baseline. **Done
when:** every accepted feature and advertised target has differential coverage
and measured performance thresholds from reproducible revisions.

### C10.1 — `[stable/C10.1] Expand the differential corpus by language feature`

**Work:** Add positive/negative fixtures for parser recovery, project imports,
types, generics, numerics, ownership, annotations, IR and diagnostics. Mark
known reference divergences explicitly. **Acceptance:** A coverage matrix maps
each accepted construct to at least one valid and one invalid case and records
reference/VM/native outcomes.

### C10.2 — `[stable/C10.2] Make benchmark runs reproducible`

**Work:** Record clean Git revisions, host/target, warmups, samples, commands,
artifact hashes, wall time and direct/child RSS only where measured.
**Acceptance:** Independent runs from the same revision reproduce the report
schema and expose variance; unmeasured values are labeled as such.

### C10.3 — `[stable/C10.3] Set baselines and regression policy`

**Work:** Establish clean baselines for compile, self-build, runtime and memory
on representative programs; choose thresholds based on observed variance.
**Acceptance:** CI catches a seeded regression and allows a documented
baseline update with new evidence. Depends on C10.2.

### C10.4 — `[stable/C10.4] Gate release conformance on all supported targets`

**Work:** Run the versioned corpus and benchmark policy across the stable
target matrix, publishing pass/fail and known divergences. **Acceptance:** A
release cannot be tagged with an untriaged language regression, target mismatch
or missing required measurement. Depends on C8.4 and C10.1–C10.3.
