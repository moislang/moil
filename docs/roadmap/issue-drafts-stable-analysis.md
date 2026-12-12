# Stable release issue tree: compiler analysis API

These are English GitHub issue drafts for `moislang/moil`. Each `Parent` and
`Subissue` heading represents a separate issue to create. Add the resulting
subissues to their parent through GitHub's issue relationship after creation.
The IDs below are planning keys, not GitHub issue numbers. Do not mark a parent
complete until every child and the parent acceptance gate passes on a clean Git
revision. This plan extends the current schema 2 recovery, schema 3 syntax,
schema 4 local names, and in-process type/index previews. It does not describe
the whole language release by itself; it is the editor analysis workstream.

## Parent A1 — Finish parser recovery and multiple diagnostics

**GitHub title:** `[analysis][A1] Finish recovery and multi-diagnostic analysis`

**Current state:** Analysis recovers several lexical and syntactic errors and
collects independent semantic errors across functions. Related diagnostic
entries have no producers; several messages are generic, and multiple
independent semantic errors within one function remain incomplete.

**Release acceptance:** An unsaved, incomplete buffer produces bounded,
source-ordered diagnostics and useful surviving declarations. The normal build
still fails on its first error. Warnings remain visible beside errors.

**Dependencies:** The full semantic error work depends on compiler track C2.
Complete A1.1 and A1.2 without waiting for that track.

### Subissue A1.1 — Recover incomplete calls, receivers and blocks

**GitHub title:** `[analysis][A1.1] Synchronize incomplete calls, member access and blocks`

Use the build parser's recovery nodes and synchronization points for a call
without `)`, a trailing `value.`, an open `{`, and a later declaration or
statement. Prove that every recovery loop advances or exits and that a second
valid declaration survives the first error. Add exact schema 2/3 JSON fixtures
with UTF-8 byte spans and a configurable diagnostic cap. Extend
`bootstrap-analysis-recovery` and `bootstrap-analysis-syntax`.

### Subissue A1.2 — Produce case-specific messages and related spans

**GitHub title:** `[analysis][A1.2] Report precise diagnostic messages and related locations`

Replace fixed messages where the lexer, parser and semantic passes know the
expected token, identifier, type or conflicting declaration. Fill
`relatedDiagnostics` for duplicate declarations, unresolved or conflicting
imports, and type conflicts when a secondary span is available. Test message,
primary/secondary byte ranges, one-based line and source order with exact
expected JSON. Preserve stable diagnostic codes.

### Subissue A1.3 — Collect independent errors and warnings in one function

**GitHub title:** `[analysis][A1.3] Collect independent semantic errors and warnings together`

Carry recoverable error types through one function so unrelated statements can
be checked without cascading diagnostics. Keep warnings in the result even
when an error exists. Stop at `maxDiagnostics` deterministically and keep build
first-error behavior. Fixtures need two unrelated errors in one function, a
warning beside an error, and a malformed dependent expression that emits no
false follow-on errors. Gate with `bootstrap-analysis-recovery` and C2's
semantic gate.

## Parent A2 — Complete the exposed syntax tree

**GitHub title:** `[analysis][A2] Complete declaration nodes, ranges and documentation`

**Current state:** Schema 3 exposes parser node relations, symbol ranges and
documentation spans. Declaration nodes are absent; some recovered ranges are
approximate; legacy symbol ordering can differ from source order.

**Release acceptance:** Every accepted declaration and recoverable region has
a useful half-open range and a consistent parent/child relationship. Folding
and selection ranges can be derived from the data without parsing again.

**Dependencies:** A1 recovery rules; keep schema 1 output unchanged.

### Subissue A2.1 — Add declaration nodes in the build parser

**GitHub title:** `[analysis][A2.1] Capture declaration nodes in the shared parser`

Capture function, class, struct, enum, trait, interface, method, field and
variant nodes where the build parser recognizes them. Include bodies and link
the existing expression and statement nodes. Do not add an editor parser.
Assert node kind, start/end, parent, first child and next sibling in fixtures
with interleaved declarations. Extend `bootstrap-analysis-syntax`.

### Subissue A2.2 — Define exact recovery and documentation ranges

**GitHub title:** `[analysis][A2.2] Stabilize malformed-node and doc-comment ranges`

Define half-open ranges at EOF, missing delimiters and orphan recovery nodes.
Attach consecutive `///` and `/** ... */` comments only under the documented
adjacency rule. Test open blocks, incomplete calls, `value.`, UTF-8 names and
blank lines between doc text and declarations. Record both name and full body
ranges in exact schema fixtures.

### Subissue A2.3 — Make source order and canonical identities coexist

**GitHub title:** `[analysis][A2.3] Order public declarations by source without identity drift`

Specify how schema 3+ declaration indexes, owner indexes and use targets are
rebased when declarations of different kinds are interleaved. Preserve the
existing canonical symbol identity and the exact default schema 1 output.
Test shuffled source order, nested members and repeat analysis byte for byte.
Version the public schema if index meanings change.

## Parent A3 — Resolve uses, scopes and implementation links

**GitHub title:** `[analysis][A3] Resolve editor-visible names and implementation links`

**Current state:** Schema 4 has source-local scopes, `let`/`var` and parameter
symbols, and direct read/write/call uses. `visibleAt` works only on a standalone
`AnalysisNames` object. Member, type, import, `for`/`match` and trait links are
unfinished.

**Release acceptance:** Definition, references, rename, scoped completion,
implementations and overrides use stable resolved targets with explicit `-1`
for unresolved/ambiguous names.

**Dependencies:** C1 for imports; A4 for type-directed members; A5 for
cross-file targets. Local bindings can land first.

### Subissue A3.1 — Capture all local bindings and lexical scopes

**GitHub title:** `[analysis][A3.1] Index for/match bindings and all lexical scopes`

Record `for` and `match` bindings, parameters and locals from the shared
parser/semantic result. Apply declaration order, shadowing and scope boundaries
to incomplete code. Add fixtures for nested scopes, same-name bindings,
missing braces and uninitialized declarations. Extend
`bootstrap-analysis-names`.

### Subissue A3.2 — Resolve every accepted identifier use kind

**GitHub title:** `[analysis][A3.2] Resolve type, import, member and value uses`

Emit use kind and target for reads, writes, calls, type references, imports and
members. Use package and receiver type context; give ambiguous or unresolved
uses `-1` with a diagnostic when appropriate. Check that token spans refer to
the identifier only. Test definitions, references and rename sets across
shadowing, overloads, private names and incomplete member access.

### Subissue A3.3 — Expose implementation and override edges

**GitHub title:** `[analysis][A3.3] Expose trait/interface implementations and overrides`

Record trait/interface declaration to implementation edges and method to
override edges with canonical identities and path-qualified targets. Define
ordering and behavior for conflicting or incomplete implementations. Gate
multiple implementations across files, inherited members and ambiguity with
exact serialized expected results.

### Subissue A3.4 — Provide a callable public visibleAt query

**GitHub title:** `[analysis][A3.4] Expose visibleAt on the in-process API`

Provide a predecessor-compatible, data-only entry point usable from
`AnalysisResult` without copying the graph or depending on nested-field method
calls. Return symbols in deterministic completion order with shadowed names
removed. Test offsets at boundaries, nested scopes, malformed code and repeat
calls against the same result. Gate with `bootstrap-analysis-visible-at`.

## Parent A4 — Complete types, signatures and members

**GitHub title:** `[analysis][A4] Complete typed editor queries`

**Current state:** `AnalysisResult.types` previews function, parameter, field
and local types. `typeTextBytes` and a conservative `typeAt` are callable on a
standalone `AnalysisTypes` object. The result-level queries, fully qualified
type identities, all expression types and `membersOf` remain open.

**Release acceptance:** Hover, member completion, signature help and type
inlay hints can derive their facts from checked semantic results, including
well-defined unknown values on incomplete code.

**Dependencies:** C2 semantic typing; C4 generic instantiation; A3 scope and
member resolution. String conversion must stay in memory for editor use.

### Subissue A4.1 — Stabilize a printable type graph

**GitHub title:** `[analysis][A4.1] Define stable qualified type IDs and typeText`

Specify primitive, named, package-qualified, generic, function, unknown and
error types. Define type ID lifetime and canonical formatting, and provide
`typeText(typeId): string` through an in-memory UTF-8 conversion. Test nested
generic spelling, same names in different packages, invalid IDs and repeated
analysis. Keep the API data-only. Extend `bootstrap-analysis-types`.

### Subissue A4.2 — Type every accepted expression and incomplete receiver

**GitHub title:** `[analysis][A4.2] Complete expression type capture and public typeAt`

Use checked semantic facts for literals, operators, calls, fields, methods,
match/flow joins, generics and bindings. Expose `typeAt(offset)` through the
public result and return unknown where proof is unavailable. Extend the
standalone preview's fixtures for shadowing, future bindings, duplicate names,
comments, generics and nested expressions. Verify the smallest relevant
expression at overlapping offsets. Extend `bootstrap-analysis-type-at`.

### Subissue A4.3 — Expose full signatures and type members

**GitHub title:** `[analysis][A4.3] Expose signatures and membersOf by type`

Include parameter name, type and order, return type, receiver and `static`
status in every callable signature. Return fields, methods and enum variants
from `membersOf(typeId)` in stable source order, filtered by visibility and
generic substitution where relevant. Gate instance/static calls, overloads,
inherited members and incomplete `value.` completion in VM/native-backed
fixtures.

### Subissue A4.4 — Publish versioned type tables and examples

**GitHub title:** `[analysis][A4.4] Version and document complete type schema`

Add a new schema version for type tables and expression spans while keeping
`moil analyze` schema 1 as default. Document ID invariants, UTF-8 offsets,
unknown/error semantics and complete JSON examples. Compare old schemas byte
for byte and new schema output across repeated runs and source order changes.

## Parent A5 — Analyze projects and imports in process

**GitHub title:** `[analysis][A5] Provide a file-aware in-process project API`

**Current state:** The public API analyzes one buffer. Project units and import
bindings are preparatory. The build still joins sources; project text
conversion relies on a shared temporary file, which violates the editor API
contract. The project index is available through a command, not this API.

**Release acceptance:** One call analyzes multiple files/packages without a
CLI or temporary files, and every symbol, use and diagnostic carries its file
identity and local UTF-8 span.

**Dependencies:** C1 file-unit compilation; in-memory path conversion; A3/A4
for cross-file semantic links.

### Subissue A5.1 — Remove temporary-file path conversion

**GitHub title:** `[analysis][A5.1] Convert project paths and source text in memory`

Provide a predecessor-compatible UTF-8 byte/string or byte-path runtime ABI
and remove the shared scratch file from project loading and resolution. Test
Unicode paths, concurrent analyses, embedded invalid bytes and deterministic
failure behavior. Gate clean self-build and native execution.

### Subissue A5.2 — Define analyzeProject and file identity

**GitHub title:** `[analysis][A5.2] Add analyzeProject over distinct source units`

Use `ProjectLoader`/`ProjectResolver` and the C1 file-unit frontend. Specify
input buffers, paths, package identity, result ownership and diagnostics for
missing files. Retain per-file spans on all tables and preserve canonical
symbol IDs. Test reordered files and packages with identical names.

### Subissue A5.3 — Resolve cross-file uses and import diagnostics

**GitHub title:** `[analysis][A5.3] Resolve project references and imports`

Link uses to declarations across files/packages, enforce visibility and
attach unresolved import diagnostics to their exact source spans. Expose a
project symbol index with deterministic document/workspace ordering. Gate
missing, ambiguous, cyclic and private imports, along with cross-file
definition, references and rename. Create `bootstrap-analysis-project`.

### Subissue A5.4 — Version the project schema and preserve legacy output

**GitHub title:** `[analysis][A5.4] Version file-aware analysis results`

Add path and file identity to new schema tables without changing the default
schema 1 CLI output. Document path normalization, ordering, canonical identity
and project-level error limits. Compare project JSON byte for byte across
repeated calls and file-order permutations.

## Parent A6 — Bound query cost and support incremental analysis

**GitHub title:** `[analysis][A6] Add indexed and incremental project queries`

**Current state:** `AnalysisSyntax` builds line and token indexes, but its
methods are standalone. Other queries still scan repeatedly; there is no
explicit project snapshot or changed-file reanalysis.

**Release acceptance:** Frequent editor queries have documented cost, and an
incremental result is byte-identical to a clean result for the same project
contents. Unchanged files are demonstrably reused.

**Dependencies:** A5 project graph; C1 import dependencies.

### Subissue A6.1 — Expose indexed offset queries through the result

**GitHub title:** `[analysis][A6.1] Provide public token and line offset queries`

Make `tokenAt`, `lineStartOffset` and `lineEndOffset` callable through a
predecessor-compatible public entry point. Preserve UTF-8 byte offsets and
one-based line numbers. Test multibyte text, gaps, EOF, final empty line and
invalid offsets. Extend `bootstrap-analysis-index`.

### Subissue A6.2 — Index nodes, scopes and symbol lookups

**GitHub title:** `[analysis][A6.2] Remove repeated scans from editor queries`

Build scope/interval and name indexes once per snapshot. Define complexity
and memory budgets for syntax lookup, `visibleAt`, `typeAt`, symbols and
references. Compare answers with a simple exhaustive fixture oracle and
measure construction/query time on small and large files. Document the
per-byte token map's memory cost and fallback policy.

### Subissue A6.3 — Create explicit content-addressed project snapshots

**GitHub title:** `[analysis][A6.3] Cache file analysis by path and content hash`

Keep cache state in a caller-owned project snapshot, with path, content hash,
compiler/schema version and import dependency edges. Define invalidation for
file edits, deletion, import changes and configuration. Avoid hidden global
state, file-system scratch data and hash-order-dependent serialization.

### Subissue A6.4 — Reanalyze only changed files and affected dependents

**GitHub title:** `[analysis][A6.4] Prove incremental and clean analysis equivalence`

Reuse unchanged file results, update affected dependents, and rebuild global
indexes in canonical order. Test edits to implementation and public API,
renames, import changes, deletions and UTF-8 shifts. Compare complete clean
and incremental JSON byte for byte and expose reuse counters only as test
instrumentation. Create `bootstrap-analysis-incremental`.

## Parent AR — Qualify the API for the first stable language release

**GitHub title:** `[analysis][release] Qualify the in-process editor contract`

**Dependencies:** A1–A6, compiler tracks C1–C4, and the stable release gate.

**Release acceptance:** A Mois Language Server can consume an unsaved buffer
and a project in process, with no CLI or temporary files, to implement
multi-diagnostics, hover with type/docs, scoped and member completion,
definition/references/rename, signature help, implementations, call hierarchy,
type inlay hints, document/workspace symbols, folding and selection ranges.
Every query is deterministic and has a documented unknown/incomplete-source
behavior. Add a consumer fixture or integration test for each capability.

**Common closure gates for each phase:** Add positive/negative/incomplete
fixtures and exact expected output; preserve camelCase for new props,
variables, arguments and method parameters; reuse the build lexer/parser and
semantic passes; run `make bootstrap-check`,
`make bootstrap-analysis-identity`, the phase gate,
`make bootstrap-fixed-point` and `make bootstrap-native-self`; update
`docs/architecture/compiler-analysis-api.md`, `docs/roadmap/subset.md`,
`docs/roadmap/evidence.md` and a SPEC or ADR for public contract changes.
Obtain any predecessor from an authorized Git checkout and record its revision,
without machine-specific paths in documentation.
