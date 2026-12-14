# Static reflection and integer Flow

## Specialization

Import `moilang.library.reflection.Reflection`. The compiler resolves queries
during typed lowering. No runtime registry is maintained.

```moi
package example
import moilang.library.reflection.Reflection

class User {
    public var name: string = "Ana"
    public var age: int = 42
}

func describe<T>(value: T): string {
    var result = ""
    comptime for field in Reflection.fieldsOf<T>() {
        result = result + field.name + "=" + "${field.get(value)}" + ";"
    }
    return result
}
func main(): int {
    if describe(User()) == "name=Ana;age=42;" { return 0 }
    return 1
}
```

The loop expands in a synchronous function for each public field of the
specialized type in declaration order. The body runs at runtime. Names and
`field.typeName` are constants and `field.get(value)` becomes a typed field
load. No descriptor array or string lookup is required. This preview supports
one active field binding, without nested comptime loops, a general comptime
interpreter or compile-time I/O.

| Expression | Result |
| --- | --- |
| `Reflection.typeOf<T>()` | Canonical string, including type arguments |
| `Reflection.fieldsOf<T>()` | Public field names |
| `Reflection.methodsOf<T>()` | Public method names excluding constructors |
| `Reflection.annotationsOf<T>()` | Simple annotation names without arguments |
| `Reflection.implements<T, U>()` | Boolean from the compiler's contract check |
| `Reflection.sizeOf<T>()` | Payload width in bytes. Unit is zero, bool is one, integers follow declared width and references are eight on the current 64-bit targets. Excludes tags, alignment and heap contents. |
| `Reflection.hasField<T>("name")` | Constant boolean for a literal public name |

Materialized name lists are fresh string arrays. Mutating a result cannot
change future queries. Only add `@Reflect` above a class when runtime lookup
is needed. With a string variable `key`, use `Reflection.hasField<User>(key)`
or `Reflection.get<User, int>(user, key, -1)`. The latter returns the fallback
for missing, private or differently typed fields. It accepts scalar results
including strings. The compiler emits comparisons at each lookup site for
eligible fields only. No discovery of dynamically loaded classes is provided.
A missing annotation produces MOISL4035. Invalid queries produce MOISL4034.

## Pipelines

```moi
package example
import moilang.library.flow.Flow
import moilang.library.flow.IntPredicate
import moilang.library.flow.IntMapper

class Even {}
impl IntPredicate for Even {
    method test(value: int): bool { return value % 2 == 0 }
}
class DoubleValue {}
impl IntMapper for DoubleValue {
    method apply(value: int): int { return value * 2 }
}
func main(): int {
    let values = Flow.from([1,2,3,4,5,6]).filter(Even()).map(DoubleValue())
    if values.skip(1).limit(1).sum() != 8 { return 1 }
    return 0
}
```

Flow snapshots the input once. Building a branch copies the stage list
and shares the snapshot and callbacks. Traversals use independent cursor
state. Map and filter run in order without intermediate data arrays. `firstOr` and
`anyMatch` stop early. `toArray` copies results. `count`, `sum`, `reduce` and
`forEach` are synchronous. Negative skips do nothing and nonpositive limits
yield no values.

Use pure mappers and predicates for repeatability. Synchronous callbacks can
mutate their own state. Keep a cursor local to one reader. For an IntConsumer,
`forEachAsync(sink)` submits one isolated Pulsar task. The return value of
`parallelForEach(workers, sink)` counts submitted tasks, capped at 16 per call.
Nonpositive worker counts and empty sources submit none. Skip and limit use
one task to preserve global ordering. Otherwise each chunk has its own data
and callback snapshot. Keep effects independent across chunks. Shared files
and output devices require application coordination. Captures must pass the
compiler's isolation checks. Submission provides no join, cancellation or
result channel. The runtime drains tasks at exit. Parallel execution depends
on the native host. Copying chunks may outweigh the benefit for small inputs.

Run `make test-reflection-flow` with a matching installed CLI. The fixtures
under `bootstrap/fixtures/projects` include a serializer and consumer examples.

## Collections

Use a typed factory to start a pipeline. This API specializes the streamed
elements to int. Map keys or values outside the projection can be generic.
Factories take an independent snapshot once. Do not mutate the collection
during snapshot creation. After that, the source, each traversal and the
collected output can evolve independently.

```moi
package example
import moilang.library.collections.array.Array
import moilang.library.flow.Flow
import moilang.library.flow.IntPredicate

class Positive {}
impl IntPredicate for Positive {
    method test(value: int): bool { return value > 0 }
}

func main(): int {
    let source = Array<int>()
    source.append(3)
    source.append(-1)
    source.append(2)
    source.append(3)
    let result = Flow.fromList(source).filter(Positive()).distinct().sorted().toList()
    if result.count() != 2 || result.at(0, 0) != 2 { return 1 }
    return 0
}
```

| Factory | Source | Order |
| --- | --- | --- |
| fromList / fromIntArray | Array&lt;int&gt; / IntArray | Index |
| fromSet | Set&lt;int&gt; | Insertion |
| fromQueue / fromStack | Queue&lt;int&gt; / Stack&lt;int&gt; | Dequeue / pop |
| fromHeap | MinHeap&lt;int&gt; | Removal by priority |
| fromKeys / fromValues | Map&lt;int, V&gt; / Map&lt;K, int&gt; | Key insertion |
| fromTreeKeys | Tree&lt;V&gt; | Ascending key |

`distinct()` retains the first occurrence using a traversal-local hash set.
Like skip and limit, it uses one ordered task for parallelForEach. `sorted()`
is an eager barrier that consumes the preceding stages once in O(n log n)
time and returns a reusable sorted snapshot. A heap snapshot also takes
O(n log n) time. Other source snapshots take linear time.

`toList()`, `toQueue()` and `toStack()` append, enqueue and push respectively.
`toSet()` retains insertion order. `toMap(keyMapper, valueMapper)` preserves
the first position of each key and stores its last value. Collectors write
directly to a fresh collection. The current generic Set and Map use linear
lookups, so collecting many unique keys can take quadratic time. Use distinct
when only deduplication is needed. See the executable FlowCollections fixture.
