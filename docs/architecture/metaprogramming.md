# Static metadata and generated conversions

Import `moilang.library.meta.Meta` for static queries. Prefer the narrow
query when only one property matters. For example, `Meta.nameOf<Box<int>>()`
emits a text constant. `Meta.typeOf<Box<int>>()` constructs a `TypeInfo<Box<int>>`
including arrays for generic arguments, public fields, methods, Macros and
contracts. Field descriptors retain the resolved type, both wire keys and
whether an initializer exists. Size reports the value representation width.
Use the existing `@Reflect` mechanism for dynamic access.

## Directional keys

```moi
package example

class User {
    @Field(produce: "name")
    public var fullName: string
}

@From(User)
@Implicit
@Codec
class UserDto {
    @Field(produce: "display", receive: "name")
    public var label: string
}

func main(): int {
    let user = User("Ana")
    let explicit = UserDto.from(user)
    let inferred: UserDto = user
    if explicit.label == inferred.label { return 42 }
    return 1
}
```

The compiler pairs the source's `produce` key with the destination's
`receive` key. Here both use `name`. JSON encoding the DTO writes
`{"display":"Ana"}`. Reading it expects `{"name":"Ana"}`. Omit either
argument to keep the declared field name for that direction. See
[typed codecs](codecs.md) for field selection and defaults.

`@From` checks a structural mapping even when there are no calls. The
generated expression evaluates the source once, reads its fields directly
and constructs the destination in declaration order. This is a shallow
mapping. Matching fields require compatible declared types. Generic
mappings such as `@From(Box<T>)` forward parameters in order. Private
source fields, ambiguous keys and custom destination constructors are
rejected. For missing destination keys use `@Default` and a scalar literal.

Use a public synchronous unary static method marked `@Convert` for custom
logic. Call it by its declared name. Implicit conversion requires a separate
`@Implicit` marker. Automatic custom conversions are restricted to a single
return of a one-field wrapper with the same parameter type and no custom
constructor. The compiler rejects external calls and additional statements.

## Library-defined Macros

```moi
macro Table(name: string, version: int = 2) on class, struct
@Processor(Table)
class TableProcessor {
 public static method process(context: MacroContext): void {
    context.requireField("id")
    context.generate(template { public method tableName(): string { return context.arguments().name } })
    context.generate(template { public method revision(): int { return context.arguments().version } })
    context.generate(template { public method identifier(): int { return id } })
 }
}
@Table(name: "users")
class User { public var id: int }
```

The compiler interprets this restricted processor syntax at compile time.
It accepts `context.requireField` and `context.generate` with a checked
template for a public, zero-argument method. The return expression can be a
public field or a typed argument of type `int`, `bool` or `string`. Processor
bodies have no access to I/O, application functions or compiler internals.
The compiler limits each declaration to 2,048 tokens and charges a shared
65,536-token expansion budget. It checks conflicting members, visibility
and return types before emitting the image. Diagnostic `MOISL4046` covers
invalid generation and unsafe conversions. General AST construction,
generation of new types and persistent processor caches remain outside
this preview.

## Inspecting a build

```sh
moil check Main.moi
moil build Main.moi --opt balanced --macro-report --codegen-report --emit-generated -o main.mlbc
```

Reports print Macro targets, retained function counts for optimized builds,
generic instance counts and MLBC size. `--emit-generated` prints expanded
processor methods. Intrinsic mappings and codecs lower directly to instructions.

| Profile | Application image |
| --- | --- |
| `debug` | Preserve all instructions, functions and constants |
| `balanced` (default) | Drop unreachable instructions, functions and unused constants |
| `speed` | Also remove unconditional jumps to the next instruction |
| `size` | Additionally eliminate discarded literals when the pop has no incoming branch |

The application linker retains runtime roots, closures and possible virtual
receivers. The native emitter consumes the linked image. The compiler
bootstrap and Wasm role tables keep their original indices. MLBC stays at
version 1. Profiles select transformations and cannot guarantee a speedup
for every workload.

Run `python scripts/test-metaprogramming.py <compiler>` for behavior,
invalid declarations, generation reports and deterministic linking.
Build `bootstrap/fixtures/projects/codecBatch/Main.moi` in each revision
to compare serialization. Use `python scripts/benchmark-codec-batch.py a b`
for native executables or add `--vm <compiler>` for MLBC images. The script
alternates execution order and includes process startup. Set
`MOIS_MEMORY_REPORT=1` for a separate native allocator check.
