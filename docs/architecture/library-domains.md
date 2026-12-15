# Library domains and aggregates

The Mois library is organized by domain responsibility. A folder contains a
small cohesive package instead of acting as a flat dumping ground. Package
names follow the directory tree, so source layout and import paths stay
aligned.

## Preview packages and migration

The table lists the self-hosted preview contracts. The predecessor compiles
a smaller subset for the original bootstrap fixtures. Stable inclusion is
tracked separately in [#81](https://github.com/moislang/moil/issues/81).

| Domain | Contract and migration | Executable project |
| --- | --- | --- |
| Core | `Result<T, E>` requires `E: Error`, where `Error` exposes `code(): int` and `message(): string`. Construct `Success<T, E>(value)` or `Failure<T, E>(reason)`; inspect the branch with `isSuccess()` and retrieve payloads with `valueOr`/`errorOr`. Use `load()!` to propagate a compatible error, or exhaustively match `Success(value)` and `Failure(error)`. Errors are returned values, not exceptions. | [applications](../../bootstrap/fixtures/projects/applications/Main.moi), [resultMatch](../../bootstrap/fixtures/projects/resultMatch/Main.moi) |
| Core errors | `HexError` codes: 1 invalid buffer, 2 invalid digit, 3 missing digit. `CsvError` codes: 1 invalid UTF-8, 2 unterminated quoted field, 3 malformed field. Both expose a zero-based byte `offset`; JSON errors expose their parser offset and one-based line. | [applications](../../bootstrap/fixtures/projects/applications/Main.moi), [jsonReader](../../bootstrap/fixtures/projects/jsonReader/Main.moi) |
| CLI status | Compiler success returns 0, build failure 1, usage error 2. `run` returns the program status; runtime traps return 70. | [CLI status checks](../../scripts/test-native-cli.sh) |
| Collections | Construct `LinearMap<K,V>()` instead of `Map<K,V>()`. Use `Map` and `List` for read-only parameters and `MutableMap` and `MutableList` for mutation. The concrete implementations implement both contracts. Read-only views do not freeze elements. | [PolymorphicCollections](../../bootstrap/fixtures/PolymorphicCollections.moi) |
| Ordering and sets | `Ordering<T>(less)` uses the same strict ordering for a stable sorted copy and both binary bounds. Only search an array ordered by that comparator. `Set` uses insertion order. `HashSet` requires stable hashes consistent with equality. | [genericCollections](../../bootstrap/fixtures/projects/genericCollections/Main.moi) |
| Math | Construct `Int128()` or `UInt128()` then call `initialize` with eight 16-bit limbs, least significant first. Both wrap modulo 2^128. Signed comparison uses bit 127. Decimal division truncates toward zero. | [decimalContracts](../../bootstrap/fixtures/projects/decimalContracts/Main.moi) |
| Binary and network | Replace `net.bytes.ByteBuffer` with `binary.ByteBuffer(values)`. An invalid octet makes the whole copy invalid. `at` returns -1 outside bounds. Use `Octet.fromSigned` to convert legacy signed bytes first. | [portableLibrary](../../bootstrap/fixtures/projects/portableLibrary/Main.moi) |
| Text and JSON | `Utf8.errorOffset` gives -1 on success or a zero-based byte offset. Truncation reports the missing byte. Invalid keys and strings invalidate the writer until reinitialization. | [portableLibrary](../../bootstrap/fixtures/projects/portableLibrary/Main.moi) |
| JSON reader | `JsonReader(maxBytes, maxDepth).parse(bytes)` returns `Result<JsonToken[], JsonError>`. It preserves duplicate keys and exact number spellings as spans into the original bytes. | [jsonReader](../../bootstrap/fixtures/projects/jsonReader/Main.moi) |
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

### JSON token contract

The preview reader validates the complete UTF-8 array, then parses one root
with an explicit stack. The input size is checked before UTF-8 scanning.
Depth counts open containers, so a depth limit of zero allows scalars only.
The scanner validates escapes, paired UTF-16 surrogates and number grammar.
Tokens identify `object`, `endObject`, `array`, `endArray`, `key`, `string`,
`number`, `true`, `false` and `null`. A span includes any surrounding quotes
and excludes the byte at its end. Keep the source bytes unchanged while
using spans. An error carries an offset, a one-based line and a reason.
Typed decoding and a stable v1 API remain open under
[#141](https://github.com/moislang/moil/issues/141).

## Running the contracts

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
import moilang.library.runtime.Runtime

func main() {
    Console.println(Runtime.argument(0))
}
```

Console and Runtime are provided by the compiler. The installed CLI discovers memory, reflection, flow and collections
automatically. For the other packages set `library.paths` to the installed
`libexec/moil/bootstrap/library` directory or a source library root. The retired `builtin` namespace produces MOISL4033 even for unused
imports. Replace `builtin.io.console` and `builtin.runtime` with the imports
above. For memory types replace the prefix `builtin.memory` with
`moilang.library.memory` and keep the rest of the path.

## Metaprogramming (preview)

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

## Original bootstrap aggregates

- `BinarySearch`, `LinearSearch`, and `Sorting` are stateless domain services
  with instance APIs.
- `IntArray` owns its logical size and its cell storage. `IntCell` encapsulates
  each mutable integer slot.
- `BinaryHeap` is a collection aggregate that owns an `IntArray` and enforces
  the heap ordering through its public operations.
- `BinaryTree` is the tree aggregate root. It owns a node arena, while
  `TreeNode` encapsulates node state. Links are arena indexes, which keeps the
  structure acyclic and avoids nullable object references.
- `IntMap` is the map aggregate root. It owns bucket heads and an entry arena;
  `MapEntry` encapsulates each chain entry. Keys and payloads are integer
  values in this first library slice.
- `IntStack` and `IntQueue` are LIFO/FIFO integer structures. `IntSet` builds
  on `IntMap` and supports insertion, lookup and removal.
- `JsonWriter` emits JSON into byte arrays. `FileSystem` wraps the runtime's
  current byte/text file operations. `Assertions` records outcomes for test
  programs. `Ipv4Address` validates and packs octets; it does not open sockets.

Clients create aggregates with positional constructors and call their public
methods. Mutable state is held in non-public fields, and the internal entities
are not shared between aggregates. The transitional
root cannot invoke methods directly on fields or array elements, so aggregate
methods pass an entity or owned collaborator to a private helper with a typed
parameter. That constraint stays at the implementation boundary; it does not
change the domain API.

Package examples:

- `moilang.library.algorithms.search.BinarySearch`
- `moilang.library.collections.tree.BinaryTree`
- `moilang.library.collections.map.IntMap`
- `moilang.library.serialization.json.JsonWriter`
- `moilang.library.testing.assertions.Assertions`
- `moilang.library.io.FileSystem`
- `moilang.library.net.address.Ipv4Address`

[Static reflection and Flow](reflection-flow.md) describes the compiler
intrinsics and integer pipelines. Pulsar provides isolated task submission.
General thread, atomic, async/await and socket APIs remain separate work.

The source assembly lists in `Makefile` preserve dependency order for the
bootstrap compiler and fixtures. Once project imports are the normal library
consumption path, clients should import the package or type they use instead
of relying on a generated joined source unit.
