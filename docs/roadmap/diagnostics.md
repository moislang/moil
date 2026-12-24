# Diagnostic correspondence

The seed keeps its own diagnostic namespace: `MOISL1xxx` for lexical errors,
`MOISL2xxx` for parse errors, `MOISL3xxx` for lowering, `MOISL4xxx` for semantic and
type errors, and `MOISL5xxx` for borrow and capture errors. The implemented
borrow and capture codes are `MOISL5001` (use after move; SPEC-0002,
corresponds to `MOISL0240`), `MOISL5002` (move out of a field or element;
corresponds to `MOISL0251`), `MOISL5003` (pulsar capture), `MOISL5004`
(direct calls to the appended native runtime) and `MOISL5005` (pointer loans).
`MOISW0xxx` codes are warnings. `MOISL4013` and `MOISL4014` are reserved below
and are not produced: a duplicate top-level function sets phase 16, and the
formatter prints `MOISL3001`. `MOISL6017` is produced by the project formatter.
Seed messages report a 1-based line and a byte
span in the single input buffer. `moil check` reports `MOISLnnnn` codes with
line and column.

A differential against the reference compares two things: the
correspondence in this table, and the position (same line, and the seed span
starts at the reference column's byte). The literal codes are not compared.
Established rows are backed by a fixture and a probe recorded in
[evidence.md](evidence.md). `MOISL4013` and `MOISL4014` are reserved names in
this catalog, not current formatter output. `MOISL6017` is emitted and still
needs a recorded regression probe.

| Seed code | Meaning | Reference code (`moil check` v0.3.0) | Seed position | Fixture |
|---|---|---|---|---|
| `MOISL1001` | Lexical error | Lexer diagnostics (no single code) | Whole line | `invalidLex` |
| `MOISL2001` | Parse error; names an expected delimiter or identifier when known, otherwise shows the nearby token | Parser diagnostics, e.g. `MOISL0106` | Failing token | `invalidParse` |
| `MOISL3001` | Unsupported construct or invalid lowering, with a hint to check the supported subset | No counterpart (seed subset limit) | Line and function index; project builds map the location back to a file | `invalidRuntimeArity`, `invalidStaticCall` |
| `MOISL4001` | `let`/`var` annotation does not match initializer | `MOISL0138` | Binding name | `invalidTypedLet` |
| `MOISL4002` | Assignment type does not match local binding | `MOISL0132` | Binding name | `invalidTypedAssignment` |
| `MOISL4003` | Assignment type does not match field | `MOISL0132` | Field name | `invalidFieldAssignment` |
| `MOISL4004` | Non-exhaustive `match` on an enum | `MOISL0205` | `match` keyword | `invalidMatchExpression`, `invalidMatchStatement` |
| `MOISL4005` | Assignment to an immutable binding (`let`, parameter, `for` or `match` binding) | `MOISL0047` | Binding name in the assignment | `invalidImmutableLet`, `invalidImmutableParam`, `invalidImmutableFor` |
| `MOISL4006` | Call argument count differs from the parameter count (function, static or instance method, `defer`/`pulsar` call), or a constructor receives more arguments than the class has fields | `MOISL0131` | Called name | `invalidCallArity`, `invalidMethodArity`, `invalidConstructorArity` |
| `MOISL4007` | Argument type does not match the parameter (function, static or instance method, positional constructor field, or `push` element type) | `MOISL0132` | Opening `(` of the call | `invalidArgType`, `invalidMethodArgType`, `invalidConstructorType`, `invalidPushType` |
| `MOISL4008` | Binary, comparison or logical operator applied to known incompatible operand types | `MOISL0133` | Operator token | `invalidBinaryType`, `invalidCompareType`, `invalidStringOrder`, `invalidBoolOrder`, `warnMismatch` |
| `MOISL4009` | Unary operand of a known incompatible type, or a known non-`int` index | `MOISL0134` | Operator or opening `[` | `invalidUnaryNeg`, `invalidUnaryNot`, `invalidIndexType` |
| `MOISL4010` | `if`/`while` condition of a known non-`bool` type | `MOISL0135` | Start of the condition expression | `invalidIfCondition`, `invalidWhileCondition` |
| `MOISL4011` | Returned type does not match the function's declared return type (including a value returned from `void`, or a bare `return` from a non-`void` function) | `MOISL0136` | `return` keyword (or the expression of a function shorthand) | `InvalidReturnType`, `InvalidReturnInVoid`, `InvalidBareReturn`, `InvalidMethodReturnType` |
| `MOISL4015` | Binding has neither an explicit type nor an initializer | `MOISL0100` | Binding name | `InvalidUninitializedBinding` |
| `MOISL4016` | Inferred or explicit type argument does not satisfy a declared trait bound, including an additional bound | No reference differential: the pinned `moil` rejects the generic declaration | Opening `(` of the call or the type name in an annotation | `InvalidGenericTraitBound`, `InvalidGenericExplicitBound`, `InvalidGenericMultiBound`, `InvalidGenericMultiBoundForward`, `InvalidRepeatedBounds` |
| `MOISL4030` | Wrong number of explicit type arguments in a call | Self-hosted | Call site | `InvalidGenericCallArity` |
| `MOISL4031` | Type arguments cannot be determined from inputs | Self-hosted | Opening `(` of the call | `InvalidGenericMissingType` |
| `MOISL4017` | Method call through a generic type parameter without a trait bound | No reference differential: the pinned `moil` rejects the generic declaration | Method name | `InvalidGenericUnboundMethod` |
| `MOISL4018` | Duplicate implementation of the same trait for one class, including a mixed `:`/`impl` declaration | No reference differential: the pinned `moil` does not check this compiler subset | Trait name in the later declaration | `InvalidDuplicateImpl`, `InvalidMixedImpl` |
| `MOISL4019` | A function with an explicit non-`void` return type can finish without a value; loops may run zero times and both `if` arms must return | `MOISL0142` | Function name | `InvalidMissingReturn` |
| `MOISL4020` | Duplicate method name in one type, including a class method repeated in an `impl` | No reference differential for this compiler subset | Later method name | `InvalidDuplicateGenericMethod`, `InvalidClassImplMethod` |
| `MOISL4021` | A top-level call names multiple imported functions with no local-package winner | No reference differential for package-scoped function lookup | Called name, mapped to its file | `homonyms/AmbiguousMain.moi` |
| `MOISL4022` | Method name appears in more than one trait bound of a type parameter | No reference differential for this compiler subset | Method name at the call | `InvalidGenericAmbiguousBoundMethod` |
| `MOISL4023` | Private field access from outside its type | Self-hosted subset | Field name | `PointerPrivate`, bytes 138..145 |
| `MOISL5001` | Use of a moved value | `MOISL0240` | Used binding | `InvalidUseAfterMove`, `InvalidConditionalMove` |
| `MOISL5002` | Cannot move a value out of a field or array element | `MOISL0251` | `.` of a field, or `[` of an index | `InvalidFieldMove`, `InvalidElementMove` |
| `MOISL5003` | Pulsar capture cannot be proved isolated | No reference differential | Span recorded by phase 35 | phase 35 in `DiagnosticFormatter.moi`; JSON uses the same code |
| `MOISL5004` | Direct native runtime access bypasses memory isolation | Native compilation with runtime declarations appended | Called method name, phase 36 | `InvalidPulsarAddress`, line 4, bytes 68..73 |
| `MOISL5005` | Incompatible access or escaping pointer loan | Self-hosted subset | Owner or view name | `PointerOverlap`, `PointerEscape`, `PointerOwnerWrite` |
| `MOISL4012` | Type does not satisfy its declared interface or trait contract (missing method, wrong arity or signature) | None: `moil check` v0.3.0 accepts the interface fixtures and rejects the trait fixtures earlier with `MOISL0102` | Contract name in the declaration | `InterfaceMissingMethod`, `InterfaceWrongSignature`, `TraitMissingMethod`, `TraitWrongArity` |
| `MOISL4036` | Expected `:` before a class contract | New | Obsolete declaration keyword | `test-reflection-flow.py` |
| `MOISL4038` | Invalid class or property reference, inaccessible member or missing descriptor import | New | Referenced member | `test-reflection-flow.py` |
| `MOISL4037` | Unsafe capture of an exclusive, pointer or releasable value in a lambda | New | Captured identifier | `test-reflection-flow.py` |
| `MOISL4043` | Compiler-only operation used in application code | Self-hosted | Operation token | `test-reflection-flow.py` |
| `MOISL4013` | Reserved for a missing, duplicated, or parameterized entry. Not emitted | No seed diagnostic | â€” | none |
| `MOISL4014` | Reserved for a duplicate top-level function. Not emitted: phase 16 prints `MOISL3001` | `MOISL0120` | Duplicate name | none |
| `MOISL6017` | Nested library dependencies exceed the 16-level limit | No reference diagnostic | Project properties path | nested library graph |
| `MOISL6018` | Duplicate type export with the same package-qualified name | No reference differential for the project index | Type name in the later file | `homonyms/Duplicate.moi` |
| `MOISL6019` | Invalid mod.deps or stale mod.lock | Preview package resolver | Manifest or lock | Run `mpkg update` |
| `MOISL6020` | Missing or corrupt locked source | Preview package cache | Cached file | Run `mpkg fetch` |
| `MOISL7001` | Unsupported WebAssembly signature or instruction | Preview Wasm target | Function name and optional bytecode opcode | Use the [Wasm subset](../webassembly.md) |
| `MOISW0001` | (unused) Was a warning for `==`/`!=` between known, different types; those cases are now `MOISL4008` | `MOISL0133` rejects them as errors | â€” | â€” |

In native mode the Mois runtime is appended to the user source. Line
numbers and the `invalidArgType` span stay relative to the user file
(`user_end` / `sourceLine`); the Linux gate compiles `Hello.moi` to
`.s` with `native` and rechecks that fixture in native mode.

Known divergences, all recorded in [evidence.md](evidence.md):

- `MOISL4004`: `moil check` v0.3.0 compares qualified pattern names
  (`Color.Red`) with bare member names. Because of that it also rejects
  complete qualified matches, and it accepts bare variant names, which it
  treats as bindings. The seed follows the documented rule.

## Gap inventory against `moil check` v0.3.0

Probe corpus: 41 single-function negative programs inside the seed subset,
each with a single error, checked with `moil check` (and `moil build` when check
passes) and with the seed. Recorded in [evidence.md](evidence.md) on
2026-11-21. "Seed now" is the seed's behavior on that date, including
`MOISL4004`/`MOISL4005` and statement lines for `MOISL3001`. Do not treat a
gap row as the current compiler when the correspondence table records a later
fact. Return checking is `MOISL4011`. Borrow checking is `MOISL5001` and
`MOISL5002`. The duplicate-function row below names `MOISL4014`; the current
formatter prints `MOISL3001` for phase 16.

| Case | Reference | Seed now | Gap | Priority |
|---|---|---|---|---|
| Call with the wrong argument count | `MOISL0131` | `MOISL4006` (it used to emit an invalid image) | Closed | â€” |
| Constructor with extra argument | `MOISL0131` | `MOISL4006` (it used to be accepted) | Closed | â€” |
| Argument of known wrong type (function, constructor, method, `push`) | `MOISL0132` | `MOISL4007` | Closed | â€” |
| `if`/`while` condition of known non-`bool` type | `MOISL0135` | `MOISL4010` | Closed | â€” |
| Unary `-` on `string`, `!` on `int` | `MOISL0134` | `MOISL4009` | Closed | â€” |
| Binary or ordering operator on known different types, or `<`/`>`/`<=`/`>=` on strings or bools | `MOISL0133` | `MOISL4008` (it used to warn with `MOISW0001` only for `==`/`!=`) | Closed | â€” |
| Index of known non-`int` type | `MOISL0134` | `MOISL4009` | Closed | â€” |
| `return` type mismatch, value returned from `void` function | `MOISL0136` | Accepted | Function return types are not tracked | 3 |
| Initializer from a call of known return type | `MOISL0138` | Accepted | Same: return types; also blocks `match f()` in `MOISL4004` | 3 |
| Missing return on some path | `MOISL0142` | `MOISL4019` | Closed for explicit non-`void` functions with blocks and `if` branches; loops conservatively may finish | â€” |
| Undefined name or function | `MOISL0023` | `MOISL3001` at the statement line | Generic code | 4 |
| Unknown field, method or enum member | `MOISL0028` | `MOISL3001` (field, method); enum member accepted | Generic code; enum member missing | 4 |
| Call of a non-function | `MOISL0137` | `MOISL3001` at the statement line | Generic code | 4 |
| `break`/`continue` outside a loop | `MOISL0139`/`MOISL0140` | `MOISL3001` at the statement line | Generic code | 4 |
| Duplicate top-level function | `MOISL0120` | `MOISL4014` | Closed | â€” |
| Private field read outside its class | `MOISL0143` | Accepted | Missing check | 4 |
| Unknown type in an annotation | `MOISL0027` | Accepted (unknown type) | Missing check | 4 |
| `var x` with no type and no initializer | `MOISL0100` | `MOISL4015` | Closed; seed points to the binding name | â€” |
| Array literal with mixed element types | `MOISL0149` | Accepted | Array element types not tracked | 5 |
| `for x: T` with the wrong element type | `MOISL0150` | Accepted | Same | 5 |
| Empty `while true {}` (warning) | `MOISL0216` | No warning | Warning not implemented | 5 |
| Move out of an array element (`let cell = cells[0]`) | `MOISL0251` at the index expression | `MOISL3001` on the next statement that uses `cell` (the field access on an unknown type), not on the move | Borrow checker: future `MOISL5002` (SPEC-0002) | Borrow checker |
| Method call through a local alias of a field (`let local = counter; local.bump()`) | Accepted by `moil check`; `moil build` fails with `MOISL0400` (cannot lower call to SnBC) | Accepted and lowered | Not a seed gap: `MOISL0400` is a reference back-end limit. The ownership side belongs to the borrow checker (SPEC-0002) | Borrow checker |
| Instance method called through its type | Accepted by `moil check`; `moil build` fails with `MOISL0400` | `MOISL3001` at the statement line | Seed rejects earlier; a specific code is optional | 5 |
| Duplicate `let` in one scope | Accepted | Accepted | None | â€” |

Reference borrow codes found in `moisc` `src/sema/borrow.h` (tag `v0.3.0`),
for SPEC-0002: `MOISL0240` use after move, `0241` use after drop, `0242`
exclusive borrow conflict, `0243` mutation while shared, `0244` send while
borrowed, `0245` null dereference, `0246` index out of bounds (static), `0247`
unsound `defer`, `0248` ownership-checker capacity exceeded (locals, active
borrows or task captures), `0249` reference rebound to different places across
branches, `0250` reference rebound across a loop iteration (loop-carried
borrows unsupported), `0251` move out of an array element or field.
`MOISL0400` (`src/bc/emit_bc.h`) is `SNOVA_EMIT_UNSUPPORTED`: the reference
SnBC emitter cannot lower a construct.
