# Library domains and aggregates

The Mois library is organized by domain responsibility. A folder contains a
small cohesive package instead of acting as a flat dumping ground. Package
names follow the directory tree, so source layout and import paths stay
aligned.

## Preview packages and migration

The table lists the self-hosted preview contracts. The predecessor compiles
a smaller subset for the original bootstrap fixtures. Stable inclusion is
tracked separately in [#81](https://github.com/moislang/moil/issues/81).

See the [foundation API guide](library-foundations.md) for generic iteration,
text, block I/O, time, cancellation and testing, the [database contracts](database-contracts.md)
for parameterized transactions, and the [Go comparison](../roadmap/library-comparison.md)
for the implementation boundary.

| Domain | Contract and migration | Executable project |
| --- | --- | --- |
| Core | A `Result<T, E>` holds `Success<T>(value)` or `Failure<E>(reason)`. A present error implements `Error` with `code(): int` and `message(): string`. Use `load()!` to propagate a compatible error, or match `Success(value)` and `Failure(error)`. | [applications](../../bootstrap/fixtures/projects/applications/Main.moi), [resultMatch](../../bootstrap/fixtures/projects/resultMatch/Main.moi) |
| Core errors | `HexError` codes: 1 invalid buffer, 2 invalid digit, 3 missing digit. `CsvError` codes: 1 invalid UTF-8, 2 unterminated quoted field, 3 malformed field. Both expose a zero-based byte `offset`; JSON errors expose their parser offset and one-based line. | [applications](../../bootstrap/fixtures/projects/applications/Main.moi), [jsonReader](../../bootstrap/fixtures/projects/jsonReader/Main.moi) |
| CLI status | Compiler success returns 0, build failure 1, usage error 2. `run` returns the program status; runtime traps return 70. | [CLI status checks](../../scripts/test-native-cli.sh) |
| Collections | Construct `LinearMap<K,V>()` instead of `Map<K,V>()`. Use `Map` and `List` for read-only parameters and `MutableMap` and `MutableList` for mutation. The concrete implementations implement both contracts. Read-only views do not freeze elements. | [PolymorphicCollections](../../bootstrap/fixtures/PolymorphicCollections.moi) |
| Ordering and sets | `Ordering<T>(less)` uses the same strict ordering for a stable sorted copy and both binary bounds. Only search an array ordered by that comparator. `Set` uses insertion order. `HashSet` requires stable hashes consistent with equality. | [genericCollections](../../bootstrap/fixtures/projects/genericCollections/Main.moi) |
| Math | Construct `Int128()` or `UInt128()` then call `initialize` with eight 16-bit limbs, least significant first. Both wrap modulo 2^128. Signed comparison uses bit 127. Decimal division truncates toward zero. | [decimalContracts](../../bootstrap/fixtures/projects/decimalContracts/Main.moi) |
| Binary and network | Replace `net.bytes.ByteBuffer` with `binary.ByteBuffer(values)`. An invalid octet makes the whole copy invalid. `at` returns -1 outside bounds. Use `Octet.fromSigned` to convert legacy signed bytes first. | [portableLibrary](../../bootstrap/fixtures/projects/portableLibrary/Main.moi) |
| Text and JSON | `Utf8.errorOffset` gives -1 on success or a zero-based byte offset. Truncation reports the missing byte. Invalid keys and strings invalidate the writer until reinitialization. | [portableLibrary](../../bootstrap/fixtures/projects/portableLibrary/Main.moi) |
| [Typed JSON](codecs.md) | `Json.toString(value)` and `Json.from<T>(text)` use compile-time Macros and typed results. | [codec](../../bootstrap/fixtures/projects/codec/Main.moi) |
| JSON reader | `JsonReader(maxBytes, maxDepth).parse(bytes)` returns `Result<JsonToken[], JsonError>`. It preserves duplicate keys and exact number spellings as spans into the original bytes. | [jsonReader](../../bootstrap/fixtures/projects/jsonReader/Main.moi) |
| JSON values | `Json.parse(text)` returns a read-only view with field and array lookups. Like typed decoding, it rejects duplicate keys after decoding escapes. | [jsonNavigation](../../bootstrap/fixtures/projects/jsonNavigation/Main.moi) |
| [Checksums](checksums.md) | Feed a sequence of immutable byte blocks to CRC-32 or FNV-1a. | [hashContracts](../../bootstrap/fixtures/projects/hashContracts/Main.moi) |
| [Archives](archive.md) | Read bounded uncompressed ustar data and inspect detached entries. | [tarContracts](../../bootstrap/fixtures/projects/tarContracts/Main.moi) |
| Data and serialization | `CsvRecord` handles one UTF-8 record without a terminator. Empty input represents one empty field. `Hex.decode` and `CsvRecord.decode` return typed results with byte offsets. `MemoryTable` replaces a row by key and selects over an insertion-ordered snapshot. | [applications](../../bootstrap/fixtures/projects/applications/Main.moi) |
| CLI and automation | `Arguments` accepts option/value pairs. `Settings` decouples consumers from CLI parsing. `Logger` filters by minimum level before calling a sink. `Workflow<T>` executes sequential steps until a nonzero status. | [applications](../../bootstrap/fixtures/projects/applications/Main.moi) |
| Streams | `MemoryStream` reads FIFO bytes. `BufferedWriter.flush()` retains the suffix after a short write. Callers must flush explicitly and retry when the destination is ready. | [applications](../../bootstrap/fixtures/projects/applications/Main.moi) |
| Time and embedded | `Interval` consumes a monotonic clock. `Telemetry` takes an eight-bit sensor and serial writer per operation. A full queue prevents sampling. A refused write leaves the oldest byte pending. | [telemetry](../../bootstrap/fixtures/projects/telemetry/Main.moi) |

`RingBuffer<T>` and `FixedStack<T>` allocate their slots at construction.
Nonpositive capacity disables writes. A rejected write leaves contents intact.
Removing an element replaces its slot with the supplied vacant value. The
simulation uses managed arrays and an expanding serial capture. It establishes
bounded queue behavior on the host. Allocation-free execution, hardware
interrupts and bare-metal boot remain unqualified.

### Absent result branches

`Result<T, E>` keeps both type parameters. Each concrete branch takes
one type argument. When migrating older code, remove the second argument
from `Success` and the first from `Failure`. Supplying two arguments to
either branch produces diagnostic `MOISL4030`.

For a validation returning `Result<void, HexError>`, use `Success()` on
success and `Failure(reason)` on failure. The compiler infers `Success<void>`
and `Failure<HexError>` when `reason` is a `HexError`. The explicit forms
are `Success<void>()` and `Failure<HexError>(reason)`. For a value such as
`42`, `Success(42)` infers `Success<int>`. An infallible computation can
return `Result<int, void>` and the caller can extract its value with `!`
without propagating an error.

Use `result.ifError(e -> { ... })` when the caller needs the error itself.
The handler runs synchronously and receives the original instance. The
return value indicates whether it ran. The method belongs to `Result`
and `Failure`. Direct calls on `Success` are rejected.

### JSON token contract

The preview reader validates the complete UTF-8 array, then parses one root
with an explicit stack. The input size is checked before UTF-8 scanning.
Depth counts open containers, so a depth limit of zero allows scalars only.
The scanner validates escapes, paired UTF-16 surrogates and number grammar.
Tokens identify `object`, `endObject`, `array`, `endArray`, `key`, `string`,
`number`, `true`, `false` and `null`. A span includes any surrounding quotes
and excludes the byte at its end. Keep the source bytes unchanged while
using spans. An error carries an offset, a one-based line and a reason.
The separate [typed codec](codecs.md) consumes these tokens. Qualification
of the mappings, limits and stable v1 API remains open under
[#141](https://github.com/moislang/moil/issues/141).

## Running the contracts

`make library-errors LIBRARY_CLI=moil` runs focused Moi suites for results,
arithmetic, streams and error groups. Each case receives its own
`Assertions`. Use `assertFailureCode(2, result)` for a known domain or
`assertFailureWhere(result, e -> e.offset == 7)` for a typed payload.
Both reject unexpected success. A predicate runs once on a failure.

`make library-contracts` uses a shell launcher to isolate projects, select
the library distribution, run the CLI and verify compiler rejections.
The programs define their own runtime checks in Moi. To run one suite
directly, use `moil run bootstrap/fixtures/projects/libraryErrors/libraryErrors.test.moi`.
For new suites, `<project>.test.moi` is a naming convention. The launcher
also accepts `Main.moi` and prefers the named test file when both exist.
These fixtures use exit code 42 for a successful run.

Run `make library-all LIBRARY_CLI=moil` with the self-hosted CLI. The checks
include real project imports, read-only rejection cases, reflection and Flow.
On Darwin ARM64 they also link native consumers and check for live allocations
at exit. Set `LIBRARY_NATIVE=--native` on other supported native hosts.
`make library-embedded-sim` runs only the telemetry consumer.

`make library-architecture` checks package paths, primary declarations, direct
imports, domain cycles and transitive host imports from portable domains.
Its negative tests construct invalid graphs in temporary directories.
This source check cannot prove the absence of runtime calls or allocations.

`moislang.properties` declares the library root package `moilang.library`, so
applications can add this folder to `library.paths` and import its packages.

## Standard imports

Use the fully qualified class name in each file that uses an intrinsic.

```moi
package example
import moilang.library.io.Console
import moilang.library.runtime.process.ProcessArguments

func main() {
    Console.printline(ProcessArguments.at(0))
}
```

Console is intrinsic. ProcessArguments is a standard library module. For source imports,
the longest matching project or library root takes precedence. Otherwise
the CLI discovers each domain under `MOIL_LIBRARY_ROOT` (default
`bootstrap/library`). Memory, reflection, flow and collections retain their
domain overrides. An explicit `library.paths` can point at the installed
`libexec/moil/bootstrap/library` directory or a source library root.
The retired `builtin` namespace produces MOISL4033 even for unused
imports. Replace `builtin.io.console` and `builtin.runtime` with the imports
above. For memory types replace the prefix `builtin.memory` with
`moilang.library.memory` and keep the rest of the path.

## Metaprogramming (preview)

Applications can build an AST with `moilang.library.meta.SyntaxTree<T>`.
The first call to `add(-1, start, end, payload)` creates the root. Pass its
index as the parent when adding a child. Spans use UTF-8 byte offsets and
exclude the end position. An invalid child returns -1 and leaves the tree
unchanged. This tree belongs to the application and has no access to compiler
state. For timing, use `moilang.library.time.MonotonicClock` and
`moilang.library.time.Interval`.

Add the directory containing the standard library's `moislang.properties`
to your project's `library.paths`. The [generator example](../../bootstrap/fixtures/projects/meta/Main.moi)
uses these imports.

```moi
import moilang.library.meta.MetaNames
import moilang.library.meta.MetaRecord
import moilang.library.meta.MoiSource

func generate(): string {
    let fields = MetaRecord()
    if fields.addField("title", "string") == false { return "" }
    return MoiSource.emitStruct("Entry", fields)
}
```

`MetaNames.isIdentifier` checks ASCII names and excludes reserved words and
`_`. A `MetaRecord` owns its fields in insertion order. `addField` rejects
duplicates and invalid names without modifying the record. Use `count`,
`indexOf` (-1 for missing names), `fieldName` and `fieldType` (empty string
for invalid indexes) to inspect it. Types must be simple names. The compiler
checks whether they exist when compiling the generated code.

`MoiSource.emitStruct` produces public mutable fields and returns an empty
string for an invalid name or empty record. `MoiSource.quote` returns a
quoted source literal, escaping quotes, backslashes, interpolation, LF, CR
and tabs. It rejects other ASCII control bytes with an empty result.
These APIs use explicit metadata. They do not inspect live objects or run
annotation processors.

Run `make bootstrap-meta` to generate and run a second program. Its exit
status must be 42, including when its string contains literal interpolation.

## Regular expressions (preview)

Use `import moilang.library.text.Regex` with `bootstrap/library` on
`library.paths`. The [example project](../../bootstrap/fixtures/projects/regex/Main.moi)
runs with the self-hosted compiler.

```moi
let regex = Regex()
let code = regex.compile(textBytes("^MOI-\\d+$"))
let ticket = "MOI-${6 * 7}"
Console.printline("${ticket} matches ${code.matches(textBytes(ticket))}")
```

The result is `MOI-42 matches true`. Compilation copies the pattern.
Use `isValid()` or `errorOffset()` before reusing the program. The offset
is a zero-based byte index on failure and -1 on success. An invalid
program returns false for both operations. `matches` requires the whole
input and `search` accepts a match at any byte boundary, including at EOF.

- Parentheses group alternatives separated by `|`. Concatenation binds
  more tightly than alternation. Empty branches match the empty string.
- `*`, `+` and `?` repeat the preceding atom or group. Stacked quantifiers,
  unclosed groups and classes, descending ranges and dangling escapes fail.
- `^` and `$` anchor to the absolute start and end. Dot excludes LF.
  Bracket classes support ranges and leading `^` negation.
- `\d`, `\w` and `\s` use ASCII digits, word bytes and whitespace.
  Capital letters negate those classes. Use `\n`, `\r` and `\t` for
  controls. Escape punctuation with a backslash. Moi string literals
  require doubling regex backslashes.

Both arguments are byte arrays. UTF-8 literal sequences match exactly.
Dot, ranges and repetition operate on individual bytes. Group an entire
multibyte literal to repeat it. Captures, backreferences, lookaround,
Unicode categories and counted quantifiers are outside this subset.
Braces are literal. The matcher uses active states and a visit stamp per
input position. For pattern length m and input length n it uses O(m + 1)
working space and O((m + 1)(n + 1)) time, including nullable loops.

## Generic collections and algorithms

Use the [typed collections project](../../bootstrap/fixtures/projects/typedCollections/Main.moi)
for an executable example with a struct as the key and priority, class values,
nested collections and generic verification. This is a preview API change.

| Previous client | Current client |
| --- | --- |
| `IntCell`, `IntArray` | `Cell<T>(initial)`, `Array<T>()`. Use `snapshot()` for a logical copy, `swap` for checked exchange and `removeLast(missing)` for the last element. |
| `IntStack`, `IntQueue` | `Stack<T>()`, `Queue<T>()`. Use `peek(missing)`, `pop(missing)` and `dequeue(missing)`. |
| `IntMap`, `IntSet` | `HashMap<K, V>(hasher)`, `HashSet<T>(hasher)`. Read through `Map<K, V>` and write through `MutableMap<K, V>`. Use `LinearMap<K, V>` or `Set<T>` for insertion order. |
| `BinaryTree`, `Tree<V>()` | `Tree<K, V>(less)`. Use `put`, `get`, `contains`, `orderedKeys`, `minimumKey`, `maximumKey` and `height`. |
| `BinaryHeap`, `MinHeap<V>()` | `MinHeap<P, V>(less)`. Insert a priority and a value. For the same priority and value, pass the item twice. |
| `BinarySearch()`, `Sorting()` | `BinarySearch<T>(less)`, `Sorting<T>(less)` or one `Ordering<T>(less)` for both. |
| `LinearSearch()` | `LinearSearch<T>()` uses equality. Only `indexOfMinimum(values, less)` needs an ordering. |
| `IntFlow`, `IntCursor` | `Flow<T>`, `Cursor<T>`. Replace nominal callbacks with [typed functions](reflection-flow.md#pipelines). |
| `assertEqualInt`, `assertNotEqualInt` | `assertEqual<T>`, `assertNotEqual<T>`. Both arguments must agree on `T`. |

The generic containers initialize their own storage. Drop the explicit
backing arrays, bucket counts and calls to `initialize`. For maps replace
`store`, `lookup` and `containsKey` with `put`, `get` and `contains`.
For stacks use `pop` in place of `removeTop`. Tree indices are internal.
Use `contains` for membership and `orderedKeys` for traversal.

For the previous integer ordering, pass `(a: int, b: int) -> a < b`.
The comparator must define a strict weak order that stays consistent during
use. If neither key precedes the other, the tree retains the first key and
replaces its value. Binary search reports the first equivalent element or
-1. Equivalent heap priorities have unspecified relative order. Do not
mutate ordering or hash fields while a key is stored. The tree is unbalanced.
A snapshot copies the container and shares its element references.

Indices, sizes, hashes, UTF-8 bytes, instruction codes and status values
retain their numeric meaning. The six historical library fixtures now
import these same generic modules. Their saved outputs and exit codes
are unchanged. The seed project no longer stages collection or algorithm
implementations. Its [import adapter](../../bootstrap/seed/compat/imports.sed)
supplies concrete signatures for `containsValue<T>`
and `emptyArray<T>`. The self-hosted compiler builds the original generic
sources in [Unit.moi](../../bootstrap/src/core/Unit.moi).

See [reflection and Flow](reflection-flow.md) for typed traversal,
[the object model review](../research/moi-object-model.md) for proposed
language rules, and [SPEC-0001](../specs/SPEC-0001-library-instance-api.md)
for the historical bootstrap constraints.
