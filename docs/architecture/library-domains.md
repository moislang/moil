# Library domains and aggregates

The Mois library is organized by domain responsibility. A folder contains a
small cohesive package instead of acting as a flat dumping ground. Package
names follow the directory tree, so source layout and import paths stay
aligned.

```text
bootstrap/library/
├── algorithms/
│   ├── search/       BinarySearch, LinearSearch
│   └── sorting/      Sorting
├── collections/
│   ├── array/        IntArray, IntCell
│   ├── heap/         BinaryHeap
│   ├── map/          IntMap, MapEntry
│   ├── queue/        IntQueue
│   ├── set/          IntSet
│   ├── stack/        IntStack
│   └── tree/         BinaryTree, TreeNode
├── io/               FileSystem
├── meta/             MetaNames, MetaRecord, MoiSource
├── memory/           Option, Region, contracts and smart pointers
├── net/address/      Ipv4Address
├── serialization/json/ JsonFrame, JsonWriter
├── testing/assertions/ Assertions
└── text/             Regex, RegexProgram
```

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

Console and Runtime are provided by the compiler. The installed native CLI
also supplies `moilang.library.memory` sources when no project root covers
them. The retired `builtin` namespace produces MOISL4033 even for unused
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

## Domain model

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
