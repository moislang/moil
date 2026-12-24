# Compiler analysis API

`AnalysisApi` is the public, data-only frontend boundary for editor tooling.
It reuses the compiler lexer, parser, ownership checks, and lowering checks;
it does not maintain an editor-specific parser. The in-process Mois contract
is `AnalysisApi.analyze(source, result)`. The CLI adapter is:

```sh
moil analyze path/to/File.moi
moil analyze path/to/File.moi --schema-version 2
moil analyze path/to/File.moi --schema-version 3
moil analyze path/to/File.moi --schema-version 4
```

The command writes one JSON object to stdout and exits with `result.status`:
`0` when the pipeline accepts the source and `1` when the pipeline fails. A
diagnostic row by itself does not define the exit. A malformed invocation
exits `2` and prints usage text, not JSON. It does not write an image. The CLI accepts a
file path, so an editor can analyze an unsaved buffer by writing it to a
temporary `.moi` file. The direct in-process contract accepts source bytes and
does not require a temporary file.

## JSON schema version 1

The response has `schemaVersion`, `status`, `tokens`, `symbols`, and
`diagnostics`. Offsets and lengths are zero-based UTF-8 byte counts. Lines are
one-based. Consumers must convert byte offsets to their protocol's position
encoding (for example, LSP UTF-16 code units).

```json
{
  "schemaVersion": 1,
  "status": "ok",
  "tokens": [{"kind": 9, "start": 18, "length": 4, "line": 2}],
  "symbols": [{"kind": 1, "start": 23, "length": 4, "owner": -1, "arity": 0}],
  "diagnostics": []
}
```

Token kinds are the compiler's stable lexical ids: `0` EOF, `1` identifier,
`2` integer, `3` string, `4`/`5` booleans, `6` package, `7` import, `8` struct,
`9` func, `10` public, `11` let, `12` var, `13` return, `14` if, `15` else,
`16` while, `17`/`18` parentheses, `19`/`20` braces, `21`/`22` brackets,
`23` colon, `24` semicolon, `25` comma, `26` dot, `27` assignment, `28`/`29`
equality, `30`–`33` comparisons, `34`–`38` arithmetic, `39`–`41` bitwise,
`42` unary not, `43`/`44` logical and/or, `45`/`46` shifts, `47` break,
`48` continue, `49` retired, `50` class, `51` enum, `52` trait, `53` match,
`54` and `55` retired, `56` pulsar, `57` for, `58` defer, `59` in,
`60` method, `61` private, `62` arrow, `63` question mark, `64` static,
and `65` interface.

Symbol kinds are `1` top-level function, `2` struct, `3` field, `4` method,
`5` class, `6` trait, `7` enum, `8` interface, and `9` enum variant. `owner` is
`-1` for top-level declarations; for fields, methods, and variants it is the
zero-based type index in the parser's type list. `arity` excludes an instance
method's implicit receiver.

JSON `code` is chosen by `AnalysisResult.addFailure`, not by parsing the build
string. Phases 1, 2, 4–15, 19–21, and 30–36 map to the codes in that method.
Phases 16, 17, and 18, and any other unmapped phase, are JSON `3001` even when
the build formatter uses another `MOISL` code. Phase 16 is the duplicate
top-level function and is one of those `3001` cases. Phase 34 is JSON `4022`
with the fixed message `compiler analysis error`; the build formatter prints
a specific `MOISL4022` sentence. Phase 35 is JSON `5003`. Phase 36 maps to `5004`
when a call resolves to a method in the appended native runtime. Single-buffer
analysis does not append that runtime. A warning would be
encoded as `8000` plus its warning code, severity `2`. No compiler path
produces `MOISW0001` today. Severity `1` is an error. Each diagnostic has a
`message`, byte `start` and `end`, and one-based `line`. The default CLI
output preserves the version 1 shape and reports only the first error;
warnings would be returned together when there is no error.

## JSON schema version 2

Pass `--schema-version 2` to `moil analyze`. The direct API exposes the same
tables through `AnalysisResult` and supports
`analyzeAtPathWithLimit(source, path, maxDiagnostics, result)`. A nonpositive
limit uses the default of 100 diagnostics. `status` is `error` if at least one
error was recorded. Tokens, declaration symbols and their canonical identity
retain the version 1 meanings.

Version 2 adds `relatedDiagnostics` and can return multiple diagnostics in
source order. After lexical errors, analysis still parses the valid token
stream and retains declarations it can recover. Each related entry contains
`diagnostic` (an index into
`diagnostics`), `message`, byte `start` and byte `end`. The table is currently
empty: producers for secondary spans are still pending. Lexical recovery
continues after invalid bytes; parser recovery synchronizes at statement and
declaration boundaries, `;`, `}` and EOF. The build still stops at its first
error. Analysis collects independent borrow and emission-time semantic errors
at statement boundaries within a function and continues into later functions.
Invalid initializers produce an analysis-only error type, distinct from an
unknown type, so dependent expressions do not add cascading errors. Statements
already rejected by borrow checking are not checked again during emission.
No image is exposed when an error was recorded. Malformed syntax still prevents
dependent semantic checks.

Diagnostics retain a bounded set of the earliest known byte spans even when a
later pass discovers an earlier error. Revisited semantic failures at the same
span and phase are deduplicated. Existing warning entries remain visible beside
errors when the cap allows them; the legacy comparison warning has no current
source producer (incompatible comparisons remain errors). Full pre-emission
semantic qualification is still tracked by C2; unresolved-name diagnostics may
still use the transitional lowering code.

Incomplete calls and member accesses produce recovery nodes while preserving
later valid statements. A declaration encountered inside an unclosed block
unwinds the enclosing blocks without consuming that declaration; file parsing
then resumes at its first token. `pulsar` starts a declaration only in modifier position.
The reserved words `async`, `await`, `null` and `mut` produce MOISL1003 outside literals and comments. Recovery either advances the token cursor, exits at
EOF, or returns to the enclosing parser at a synchronization boundary. The
diagnostic cap limits reporting, not parsing or discovery of later declarations.
Schema 2/3 snapshots cover UTF-8 byte offsets and one-based lines; schema 1 keeps
its existing default shape and first-error behavior.

For the four UTF-8 bytes `#\n@\n`, the current CLI produces:

```json
{
  "schemaVersion": 2,
  "status": "error",
  "tokens": [{"kind": 0, "start": 4, "length": 0, "line": 3}],
  "symbols": [],
  "diagnostics": [
    {"code": 1001, "severity": 1, "message": "lexical error", "start": 0, "end": 1, "line": 1},
    {"code": 1001, "severity": 1, "message": "lexical error", "start": 2, "end": 3, "line": 2}
  ],
  "relatedDiagnostics": []
}
```

The compiler currently reports specific expected-token messages for some
parse errors; other parser, lexical and semantic messages still use fixed text.
Recovery is bounded by `maxDiagnostics` for returned entries. Schema 3 exposes
recovery nodes (kind `37`). One function can contribute more than one
diagnostic; `AnalysisIndependentSource.moi` is the fixture. Source
offsets and lines use the same UTF-8 byte and one-based conventions as
version 1.

## JSON schema version 3

Pass `--schema-version 3` to expose the syntax captured by the build parser.
The in-process `AnalysisResult.syntax` is a simple `AnalysisSyntax` object with
parallel arrays. It contains `nodeKinds`, `nodeStarts`, `nodeEnds`,
`nodeParents`, `nodeFirstChildren`, `nodeNextSiblings`, and four arrays aligned
with `symbols`: `symbolRangeStarts`, `symbolRangeEnds`, `symbolDocStarts`,
`symbolDocLengths`. Node and symbol ranges use half-open UTF-8 byte offsets.
The parent, first-child and next-sibling values are indexes into the node
table; `-1` means absent. Nodes are ordered by start offset, with longer nodes
first at equal starts. A node kind is the parser's internal kind, including
list and recovery nodes; declaration ranges are carried by symbols.

Schema 3 keeps every version 2 field. Each symbol gains `rangeStart`,
`rangeEnd`, `docStart` and `docLength`; the response also gains `nodes`:

```json
{
  "schemaVersion": 3,
  "status": "ok",
  "tokens": [],
  "symbols": [{"kind": 1, "start": 5, "length": 4, "owner": -1, "arity": 0,
    "rangeStart": 0, "rangeEnd": 25, "docStart": -1, "docLength": 0}],
  "diagnostics": [],
  "relatedDiagnostics": [],
  "nodes": [{"kind": 26, "start": 12, "end": 25, "parent": -1,
    "firstChild": -1, "nextSibling": -1}]
}
```

`docStart`/`docLength` identify a raw source span, including comment markers;
`-1`/`0` means no attached doc. Consecutive `///` lines or a `/** ... */`
comment attach when the final comment line immediately precedes the
declaration. The schema 3 fixture JSON files under `bootstrap/fixtures/expected`
are exact examples for nested, match and incomplete source.

The AST still has no declaration nodes. Symbols therefore carry full
declaration ranges separately from expression and statement nodes. Malformed
code has ranges for the recognized prefix or synchronized span, and an orphan
node can remain when recovery replaces an expression. `captureIndexes` fills
`lineStarts` and `offsetTokens`. `captureNodes` still rescans tokens for some
leaves. The symbol table retains its version 1 ordering, which can differ
from source order when declaration categories are interleaved. Node kinds are
the parser's `nk` values, not a separately versioned enum.

## JSON schema version 4

Pass `--schema-version 4` for source-local lexical name data. The in-process
`AnalysisResult.names` is a simple `AnalysisNames` object. Its parallel arrays
record scopes (`scopeStarts`, `scopeEnds`, `scopeParents`), local declarations
(`localKinds`, `localStarts`, `localLengths`, `localScopes`) and identifier uses
(`useStarts`, `useLengths`, `useKinds`, `useTargets`). Scope and use spans use
half-open UTF-8 byte offsets. Parent and target indexes are zero-based; `-1`
means absent or unresolved. Scopes, locals and uses are ordered by source
start. The root scope covers `0..sourceLength`.

The CLI retains schema 3 data and adds `scopes`, `locals` and `uses`. This
fragment shows the new fields; `symbols` and the other unchanged fields are
omitted here. The exact complete JSON is in
`bootstrap/fixtures/expected/AnalysisNamesSource.schema4.json`.

```json
{
  "scopes": [{"start": 0, "end": 248, "parent": -1}],
  "locals": [{"kind": 12, "start": 39, "length": 5, "scope": 1}],
  "uses": [{"start": 69, "length": 5, "kind": 1, "target": 2}]
}
```

Local kinds are `10` immutable binding (including a `for` item), `11` mutable
binding and `12` parameter. A loop item enters scope at the opening brace of
its body. In `for item in item {}` the expression reads the outer `item`.
The loop syntax node has the source expression and body as children.
Use kinds are `1` read, `2` write and `3` call. A use target below
`symbols.len()` indexes a declaration symbol; a larger target is
`symbols.len() + localIndex`. The caller can recover a local's source span and
scope from that index. Unresolved and ambiguous globals use `-1`.

This first name slice resolves direct identifiers within one source file.
Members, type names, imports, `match` bindings, trait/interface links
and overrides are not resolved here. A standalone `AnalysisNames` object can
compute `visibleAt(offset, globalKinds, globalStarts, globalLengths)` with
shadowing. It keeps symbol kinds `1`, `2`, `5`, `6`, `7`, and `8`, and drops
fields, methods, and variants. The predecessor cannot call that method through
`AnalysisResult.names`; the result does not yet expose a usable wrapper.
Consumers can inspect the scope and local arrays. The
current matching is lexical and does not establish type or package aware
resolution.

## JSON schema version 5

Pass `--schema-version 5` to include inferred types. The default remains 1.
Schema 5 preserves schema 4 fields and adds three arrays.

* `types` maps dense one-based `id` values to display `text`, including
  nested arguments such as `Box<Pair<string, int32>>`.
* `typedLocals` links a binding's name to its `typeId`.
* `expressions` links recorded expression spans to their `typeId`.

Both span tables use half-open UTF-8 byte offsets `[start, end)`. ID 0
means unknown. Resolve IDs in the same response and discard them when
the source changes. Display names can coincide across packages. A
diagnostic response can contain partial tables.

## In-process type preview

`AnalysisResult.types` holds an `AnalysisTypes` data object with parallel
tables for function names, return type IDs and `static` flags; parameter
names, types and owning function indexes; field names and types; and local
names and declared or emission-inferred types. `typeTextBytes(typeId)` on a
standalone `AnalysisTypes` object returns a UTF-8 spelling as `int[]`.
Unknown or invalid IDs print `?`. IDs are local to one analysis result; named
types currently print their source spelling without a package qualifier.
`structureTypeAtName(start, length)` returns the unique structure id, or `0`.

This preview does not change CLI schema 4. A standalone `AnalysisTypes`
object now provides a conservative `typeAt(offset)` for selected expressions,
including a uniquely bound receiver before an incomplete `value.`. A local
binding counts only when its spelling is unique among locals and parameters
and it is declared earlier in the same scope. Parameters alone, and an
outer-scope local used from an inner block, return `0`. It also returns
`0` when the type is not proved, including forward or shadowed bindings,
duplicate structure names and dots inside comments. It does not yet provide
the planned `typeText(typeId): string` or `membersOf(typeId)`.
`AnalysisResult.typeAt(offset)` and `AnalysisResult.typeTextBytes(id)`
delegate to the snapshot. Use the IDs returned by that snapshot for
in-process queries, independently of the dense JSON IDs.
The current predecessor cannot convert arbitrary UTF-8 bytes to `string` in
memory, and calling a method through the nested `result.types` field is not
supported by that stage. A separately constructed `AnalysisTypes` object can
perform the text and offset queries. `for`/`match` binding types and full
expression types remain outside this slice.

## In-process source indexes

`AnalysisResult.syntax` also stores `lineStarts` and `offsetTokens`.
`lineStarts[line - 1]` is the UTF-8 byte start of a one-based line; a trailing
LF creates an empty final line. `offsetTokens[offset]` is the covering token
index, or `-1` in whitespace and gaps. The last entry maps the EOF offset to
the EOF token. A standalone `AnalysisSyntax` object provides
`lineStartOffset(line)`, `lineEndOffset(line)` (end excludes LF) and
`tokenAt(offset)` in constant time; invalid offsets return `-1`.

The result uses binary search over its token-line table for legacy warning
spans. Constructing the per-byte token map costs memory proportional to
source bytes. The predecessor cannot invoke these methods through the nested
`AnalysisResult.syntax` field, so a result-level query facade is still
pending. Project-level cache and one-file reanalysis are also pending.

## Current boundary

The API reports the compiler's current accepted subset. Project import
resolution and a full checked-type/symbol graph are not exposed yet. The
in-process result stores syntax, names, and an `AnalysisTypes` preview,
including declared types and emission-inferred local types. Schema 3 returns
syntax nodes, schema 4 adds direct identifier uses and schema 5 includes
the inferred type tables. A trailing variadic parameter contributes one
array to the declaration arity. For example, the local initialized by
`collect(1, [2, 3]..., 4)` has type `int32[]` when `collect<T>` returns
its parameter `values: T...`. The CLI adapter is one-shot. The direct Mois API
is the intended in-process boundary for future compiler consumers. Schema
changes require a new `schemaVersion`.
