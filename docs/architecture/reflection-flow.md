# Static reflection and generic Flow

## Specialization

Call queries directly on a value without importing a library. The compiler
uses its static type after generic specialization. A declared method of
the same name takes precedence. For queries without a value, import
`moilang.library.reflection.Reflection` and use the static form below.
No runtime registry or hidden fields are added to instances.

For example, `user.typeOf()`, `user.sizeOf()`, `user.implements<Named>()`
and `user.hasField("age")` produce constants. On a local variable,
`user.fieldsOf().len()` and `user.methodsOf()[0]` can produce the count
and name directly. The same optimization applies to `user.annotationsOf()`.
A receiver with side effects, such as `create().typeOf()`, runs once.

`user.get<int>("age", -1)` resolves the public field at compile time.
The value comes from the object at runtime. The fallback is evaluated
once and used for a missing, private or incompatible field. A dynamic
key in `user.get<int>(key, -1)` or `user.hasField(key)` requires `@Reflect`.
A local or parameter supports `comptime for field in user.fieldsOf()` as
shown below.

```moi
package example

class User {
    public var name: string = "Ana"
    public var age: int = 42
}

func describe<T>(value: T): string {
    var result = ""
    comptime for field in value.fieldsOf() {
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

## Typed member references

Import the descriptor used by each expression. The compiler resolves the
receiver and the declaration, substitutes type arguments and generates a
getter with a fixed field offset or method target. References can be saved
and passed as values. No `@Reflect` annotation or runtime name search is
required. Creating a descriptor and retaining a bound receiver have a cost.

```moi
package example
import moilang.library.reflection.Class
import moilang.library.reflection.Property0
import moilang.library.reflection.Property1
import moilang.library.reflection.Property2
import moilang.library.flow.Flow

class User {
    public var name: string = "Ana"
    public method label(suffix: string): string { return name + suffix }
}

func main(): int {
    let user = User()
    let metadata: Class<User> = User::class
    let current: Property0<string> = user::name
    let key: Property1<User, string> = User::name
    let label: Property2<User, string, string> = User::label
    user.name = "Bia"
    if current.get() != key.get(user) { return 1 }
    if label.bind(user).get("!") != "Bia!" { return 2 }
    let names = Flow.from([user]).map(key.getter())
    if names.firstOr("") != "Bia" { return 3 }
    return 0
}
```

`Class<T>` exposes `name`, `size`, `fields()` and `methods()`. The name lists
contain public declarations and each accessor returns a copy. An instance
reference uses its static type. A property retains its name. Calling `get`
reads the current value. `bind` fixes the first receiver and `getter()`
returns a callable. Computed getters are synchronous, non-generic public
instance methods with a result and at most one explicit parameter. That
parameter acts as the second receiver. They run on each read and may have
side effects. Private, missing and unsupported members report MOISL4038.
The descriptors provide read access only.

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

Flow factories copy the input sequence once. A generic stage wraps its upstream
producer and forwards values on demand. Returning false from the downstream
sink stops the traversal. Each traversal creates its own counters and sets. Map and filter run in order without intermediate data arrays. `firstOr` and
`anyMatch` stop early. `toArray` copies results. `count`, `sum`, `reduce` and
`forEach` are synchronous. Negative skips do nothing and nonpositive limits
yield no values.

Use pure mappers and predicates for repeatability. The legacy integer
adapter remains available for nominal callbacks, `sum`, `cursor` and `sorted`.

### Isolated generic terminals

`Flow<T>.forEachAsync(consumer)` accepts a `func(T) -> unit` and schedules
one task for nonempty output. `parallelForEach(workers, consumer)` returns
the task count, bounded by the output length, the requested count and 16.
Nonpositive worker counts and empty inputs submit nothing.

```moi
let plan = Flow.from(["one", "two", "three"]).limit(2)
plan.forEachAsync((word) -> { Console.println(word) })
let tasks = plan.parallelForEach(2, (word) -> { Console.println(word) })
```

The caller materializes the ordered pipeline once before submitting work.
Only the consumer runs in the workers. Each receives a snapshot of its
batch and captured environment. The compiler requires a closed element
type and checks the reachable graph, including closure captures, before
emitting an executable. This proof is conservative across callbacks with
the same signature. LocalOnly, Exclusive and Releasable data cannot travel
in a snapshot. Invalid captures report MOISL5003.

Chunk order is local. External effects such as writes to a shared file
need application coordination. Submission provides no join or result
channel. The runtime drains tasks at exit. Physical concurrency depends
on the native host. The VM checks results and the native progress fixture
requires two workers to observe each other. Snapshot and scheduling costs
can outweigh the benefit on small inputs.

Run `make test-reflection-flow` with a matching installed CLI. The fixtures
under `bootstrap/fixtures/projects` include a serializer and consumer examples.

## Collections

Use a typed factory to start a pipeline. The projected type becomes the element type of `Flow<T>`.
Factories take an independent snapshot once. Do not mutate the collection
during snapshot creation. The snapshot is shallow. Objects referenced by the elements remain shared.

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
| fromList / fromIntArray | Array&lt;T&gt; / IntArray | Index |
| fromSet | Set&lt;T&gt; | Insertion |
| fromQueue / fromStack | Queue&lt;T&gt; / Stack&lt;T&gt; | Dequeue / pop |
| fromHeap | MinHeap&lt;T&gt; | Removal by priority |
| fromKeys / fromValues | Map&lt;K, V&gt; | Implementation snapshot order |
| fromTreeKeys | Tree&lt;V&gt; | Ascending key |

`distinct()` retains the first occurrence using a traversal-local `Set<T>`.
For integer pipelines, `sorted()`
is an eager barrier that consumes the preceding stages once in O(n log n)
time and returns a reusable sorted snapshot. A heap snapshot also takes
O(n log n) time. Other source snapshots take linear time.

`toList()`, `toQueue()` and `toStack()` append, enqueue and push respectively.
`toSet()` retains insertion order. `toMap(keyMapper, valueMapper)` preserves
the first position of each key and stores its last value. Collectors write
directly to a fresh collection. The current generic Set and LinearMap use linear
lookups, so collecting many unique keys can take quadratic time. This cost also applies to generic `distinct()`. See the executable FlowCollections fixture.

## Function values and collection pipelines

Import `moilang.library.flow.Flow` alongside the collection. Calling
`.flow()` on `Array<T>`, `Set<T>`, `Stack<T>`, `Queue<T>` or `MinHeap<T>` creates
a `Flow<T>`. A `LinearMap<K, V>` produces a `Flow<V>`. Pass a read-only `Map<K, V>` parameter to `Flow.fromKeys` or `Flow.fromValues` to project either snapshot from any map implementation. An `IntArray` or the keys of a `Tree<V>` produce a `Flow<int>`.
The mapper result determines the next element type. The initial value
determines the accumulator type of `reduce<A>`.

```moi
let labels = Flow.from(["Ana", "Bob"]).map((name) -> name + "!")
let total = labels.reduce(0, (count, label) -> count + 1)
let flags = labels.map((label) -> label == "Ana!").toList()
```

```moi
package example
import moilang.library.collections.array.Array
import moilang.library.flow.Flow

func doubleIt(n: int): int { return n * 2 }
func apply(f: func(int) -> int, n: int): int { return f(n) }

func main(): int {
    let list = Array<int>()
    list.append(1)
    list.append(2)
    let f = doubleIt
    let pipeline = list.flow().map(f).limit((x) -> x < 5)
    if pipeline.count((x) -> x > 2) != 1 { return 1 }
    let sum = pipeline.reduce(0, (a, b) -> { return a + b })
    if sum != apply(f, 3) { return 2 }
    return 0
}
```

`limit(n)` takes up to n elements. `limit(predicate)` ends the traversal
before the first rejected element. `count()` counts all elements.
`filter`, `anyMatch` and `count(predicate)` use boolean predicates.
`forEach` accepts a callback returning unit. A zero-argument block such
as `() -> {}` has type `func() -> unit`. Lambda parameters take their types from the
expected signature, including type arguments inferred from earlier arguments.
Without context, binary operations with literals can constrain a parameter.
Annotate ambiguous parameters such as `(x: string) -> x` or provide a typed
binding. An unconstrained parameter produces MOISL4031.

Closures retain values including strings, arrays, objects and other functions.
Captured arrays and objects share references. Keep mutations synchronized
when sharing data. The compiler rejects direct captures of exclusive,
pointer and releasable values (MOISL4037). Pulsar has separate isolation
checks as described above.

Declare contracts with `class Car : Automobile { ... }`. Separate multiple
contracts with commas. Each required method needs a visible implementation
with the matching signature. Explicit `impl Trait for Type` blocks remain
available. The query `Reflection.implements<T, U>()` retains its method name.

## Partition policy

Both integer and generic pipelines use `FlowPartitions` to cap parallel
execution at 16 tasks and split contiguous ranges. Integer windows that
still require encounter order run on a single task. A generic pipeline
finishes ordered processing before dispatching its snapshot. The compiler
checks task captures at the launch sites in Flow.

## Polymorphic collections

Import each type from its own file under `moilang.library.collections`.
Use `list.List<T>` for reads and `list.MutableList<T>` for writes with `list.ArrayList<T>` and
`list.LinkedList<T>`. Both use zero-based indices. Reads and removals
return the caller's fallback outside the list. ArrayList offers constant-time
indexing. LinkedList walks from the nearer end and unlinks nodes without
shifting later elements.

Both `map.Map<K, V>` (read) and `map.MutableMap<K, V>` (write) accept `map.LinearMap<K, V>`,
`map.LinkedMap<K, V>` and `map.HashMap<K, V>`. LinearMap and LinkedMap use
linear key search and preserve insertion order. Replacing a key keeps its
position. Removing and reinserting it moves it to the end. HashMap grows at
75% load and resolves collisions with separate chaining. Its iteration order
can change on removal. Keys compare with `==`. Supply a stable hash that is
equal for equal keys, and keep the relevant key state immutable while stored.

```moislang
import moilang.library.collections.list.MutableList
import moilang.library.collections.list.LinkedList
import moilang.library.collections.map.MutableMap
import moilang.library.collections.map.HashMap

func namesById(): MutableMap<int, string> {
    return HashMap<int, string>((id: int) -> id)
}

func fill(items: MutableList<string>): unit {
    items.add("Ana")
}
```

Snapshots copy the sequence, retaining element references. Use
`Flow.from(items.snapshot())` for lists and `Flow.from(table.valueSnapshot())`
for values. See the executable example in `bootstrap/fixtures/PolymorphicCollections.moi`.
