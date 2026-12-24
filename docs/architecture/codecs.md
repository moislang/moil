# Typed codecs and Macros (preview)

Import `moilang.library.serialization.json.Json`. The type argument to
`toString` comes from its value. For `from`, specify the desired type or
declare a local with its complete result type.

```moi
package example
import moilang.library.serialization.json.Json

@Codec
class User {
    public var id: int
    @Field(produce: "full_name", receive: "full_name")
    public var name: string
    private var password: string = ""
}

func main(): int {
    let user = User(42, "Yuri")
    let encoded = Json.toString(user)
    if encoded.isSuccess() == false { return 1 }
    let text = encoded.valueOr("")
    let decoded = Json.from<User>(text)
    if decoded.isSuccess() == false { return 2 }
    let restored = decoded.valueOr(User(0, ""))
    return restored.id
}
```

The text is `{"id":42,"full_name":"Yuri"}`. There is no implicit conversion
to a string. The caller can inspect failures before using the value.

| Call | Result |
| --- | --- |
| `Json.toString(value)` | `Result<string, EncodingError>` |
| `Json.from<User>(text)` | `Result<User, DecodingError>` |
| `Json.encode(value)` | `Result<int[], EncodingError>` |
| `Json.decode<User>(bytes)` | `Result<User, DecodingError>` |

Import the result from `moilang.library.core.Result` and either error from
`moilang.library.serialization`. For example, a typed local can use
`let result: Result<User, DecodingError> = Json.from(text)`. A decoding
error includes a zero-based byte offset, a one-based line and a reason.
The low-level token reader preserves duplicate keys. The typed decoder
rejects them after unescaping, including keys inside skipped objects.

## Defining a schema

- `@Codec` enables both directions. Choose `@Encode` or `@Decode` for one.
- Public fields appear in declaration order. Use `@Include` for a private
  field. Use `@Ignore`, `@IgnoreEncode` or `@IgnoreDecode` to omit fields.
- `@Field(produce: "name", receive: "full_name")` writes `name` and reads
  `full_name`. An omitted direction uses the declared field name. Keys
  must be unique per direction. Replace an old `@Name` with both keys set
  to the old wire name.
- Fields are required by default. `@Default` uses the field initializer
  when the key is absent. `@Strict` on the model rejects extra keys.
- An explicit constructor must accept every decoded field by its Moi name
  and type. The compiler calls this constructor directly.
- `@Use(Change)` selects a field adapter. For an integer field, provide
  public static methods `encode(writer: Writer, data: int): void` and
  `decode(reader: Reader): int` for the enabled directions.

The format-independent entry points are `Codec.write(writer, value)` and
`Codec.read<T>(reader)`. They traverse fields using the Reader and Writer
interfaces. Check `reader.canBuild()` or `writer.isValid()` after traversal
when using these APIs directly. The compiler specializes closed types in
its existing instance cache. Generated code accesses fields directly.
The JSON encoder reuses a frame per nesting level. `Json.encode` takes
ownership of the completed output buffer. Low-level users can choose
`writer.bytes()` for a snapshot or `writer.takeBytes()` to transfer the
buffer and invalidate the writer until `initialize()`.

Library authors can declare typed metadata in Moi. For example,
`macro Table(name: string, archived: bool = false) on class, struct`
allows `@Table("users")` on a model. Arguments are named or positional
constants of type string, int or bool. A declaration ends at the end of
its line. See [static metadata](metaprogramming.md) for typed processors,
mapping and generated method inspection.
Legacy bare markers still work. Diagnostic `MOISL4044` covers malformed
Macros, targets and duplicates. `MOISL4045` covers missing directions,
incompatible fields, adapters and constructors. Single-file analysis
validates local Macro definitions and applications. Use a project build to
check imported types and generated codecs.

## Preview boundaries

The JSON implementation handles strings, booleans, integers, simple enums,
annotated records, closed generic models, arrays, `Array<T>` and
`LinearMap<string, T>`. The integer reader checks the requested width and
sign with a signed 64-bit upper bound. Fractional and exponential notation
cannot populate integer fields. JSON null has no implicit default.
The codec limits input and output to 1 MiB and nesting to 64 levels.
Typed input allows up to 1,024 keys per object. Recursive values fail at
the nesting limit. Object identity is not preserved.

[HttpSockets](../research/pulsar-http.md) uses the same encoding for models.
Strings and byte buffers are sent raw. Use `Json.toString` first to send
a quoted JSON string. A socket write adds no HTTP headers or delimiters.

Run `python scripts/test-codecs.py <compiler>` and
`python scripts/test-library-contracts.py <compiler> --case codec`.
On Linux run `python scripts/test-http-sockets.py <httpCodec-binary> --codec`
in an isolated network namespace for the backpressure test.
