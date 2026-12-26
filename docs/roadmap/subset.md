# Compiler subset

This matrix separates implemented capability from compatibility with
`moisc`. A row only advances after compiler Mois source uses the feature and
a previous stage can compile it.

| Area               | Current seed                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         | Next gate                                                                                                                                                                                                                                |
| ------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Compiler sources   | camelCase `.moi` modules; per-file lexer and parser boundaries                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        | Independent checking and emission without shared byte offsets                                                                                                                                                               |
| Frontend           | Subset lexer/parser with stable `MOISL1001` lexical and `MOISL2001` parse diagnostics carrying byte spans; `MOISL3001` identifies lowering failures by the failing statement's line and the function index; classes with fields, instance methods, positional constructors, `static` methods and skipped `@Annotation`s (ADR-0007)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   | Precise lowering spans, phase-specific messages, semantic diagnostics and a versioned differential against the reference                                                                                                                 |
| Semantics          | Local resolution needed by the subset; static types of literals, locals, parameters and fields; `let`/`var` initializer annotations, local assignments and field assignments checked when both types are known (`MOISL4001`–`MOISL4003` on mismatch); call argument counts checked against the callee (`MOISL4006`); argument types checked when both the parameter (or constructor field, or `push` element) type and the argument type are known (`MOISL4007`); `T[]` annotations now keep a known element type; binary, logical and equality operators reject known incompatible operands, and `<`/`>`/`<=`/`>=` require `int` (`MOISL4008`); unary `-`/`!` and a known non-`int` index are rejected (`MOISL4009`); `if`/`while` conditions of a known non-`bool` type are rejected (`MOISL4010`); assignment to `let` locals, parameters and `for`/`match` bindings rejected (`MOISL4005`); `match` on a subject whose static type is a known enum must have a `_`/binding arm or cover every variant (`MOISL4004`, the rule of moisc `sn_check_match_exhaustiveness`/`MOISL0205`, including a call subject whose return type is a known enum); declared function return types are tracked and a known mismatch is rejected (`MOISL4011`); a `let`/`var` initializer that is a call of known return type is checked by `MOISL4001`; use after moving an array or object local is rejected (`MOISL5001`), and moving a movable value out of a field or array element is rejected (`MOISL5002`); codes map to `moil check` codes in [diagnostics.md](diagnostics.md)); `==`/`!=` between known, different types is an error (`MOISL4008`), not warning `MOISW0001` | Complete type compatibility and diagnostics by milestones; full spans; address comparison `&T == &E` once references enter the subset                                                                                                    |
| IR and backend     | Lowering to SnBC; the transitional `moil build` binary is SnBC + bundled C VM; native backend in Mois (`native`): SnBC → aarch64 assembly, assembled by `as`/`ld`. N1 covers numeric operations; N2 covers strings, arrays, structs, printing, files, arguments and environment through the Mois runtime; N3 compiles the ordered compiler modules natively and reaches repeated assembly equality (`make bootstrap-native-self`); unit enum variants (`VARIANT` 42 without payload) and `match` (`IS_VARIANT` 43, literal, binding and wildcard arms, trap 52) run in the Mois executor and the native backend as tag 7 values                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      | General imports and source-order independence; enum payloads, async/spawn and globals remain outside the native subset; N4 toolchain independence remains optional |
| Runtime            | Mois facade for arguments, environment and I/O; SnBC validator; iterative SnBC executor in Mois that runs the compiler image; **native runtime in Mois** (`bootstrap/runtime/`, types `Primitive`, `System`, `Heap`, `Runtime`, `Text`, `Container`, `Ownership`, `Value`, `Host`): size-class heap with immediate release and `munmap`, ownership counts with static borrow elision, strong-cycle rejection, byte strings, arrays, objects, value equality, printing, files, arguments and environment; assembly only in the native `Primitive`/`System` stubs (ADR-0006)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           | Weak references (the frontend borrow pass exists as `MOISL5001` and `MOISL5002` and does not check aliasing); faster copies for N3; the predecessor-only HostShim needs a private scratch directory (ADR-0004)                                                                      |
| Library            | Domain packages separate algorithms (`algorithms.search`, `algorithms.sorting`) from collection aggregates (`collections.array`, `collections.heap`, `collections.tree`, `collections.map`). Public APIs use instances and positional constructors; tree and map aggregates own their entity arenas. Root-compatible modules are staged with package-matching folders.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               | Run and record the full SnBC, Mois executor, native, and root-build gates for the reorganized instance APIs; then choose a compiler module as the first library client (ADR-0007; SPEC-0001).                                            |
| CLI                | Input and output paths as arguments; internal bootstrap mode through `SNL_OUTPUT`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    | Flags, diagnostics and projects compatible with `moisc`                                                                                                                                                                                  |
| Self-compilation   | The Mois seed compiles its source to SnBC; the Mois VM runs it to the same image; the native compiler repeats compilation to an identical assembly fixed point on the current host                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   | Repeat the cycle after each extension and record hashes; clean-build reproducibility, Mach-O normalization and independent DDC remain separate gates                                                                                     |
| Full compatibility | Not demonstrated                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     | `moisc` corpus with differential results and explicit gaps                                                                                                                                                                               |
| Analysis API | Schema 2 collects bounded lexical, parse, borrow and independent emission diagnostics. Schema 3 adds AST node relationships, declaration ranges and doc spans. Schema 4 adds source-local scopes, `let`/`var`/parameter symbols and direct identifier uses. The CLI defaults to schema 1. | Complete semantic diagnostics before emission, full name resolution, types, project analysis and incremental indexes. |

## Console and byte input

```moi
package demo
import moilang.library.io.Console

func main(): int {
    Console.printline("Name?")
    let name = Console.readln()
    Console.println("Hello, " + name)
    return 0
}
```

In the native CLI and its VM, `Console.readln(): string` reads through
the next LF on standard input. It removes LF or CRLF, preserves spaces
and leaves the next line unread. A final unterminated line is returned
once. EOF without data, a blank line and a read failure without data all
produce the empty string. The transitional bootstrap shim has no interactive
input. Images using runtime call 13 require an updated executor.

Use `readBytes(path)` for whole-file byte arrays. The legacy spelling
is limited to the predecessor adapter. Run
`python3 scripts/test-console-input.py <moil> [native-fixture]` with
the native executable built from `bootstrap/fixtures/ConsoleInput.moi`.

## String interpolation (preview)

The self-hosted compiler accepts expressions between `${` and `}` inside
double quotes. Each expression runs once in source order. Strings retain
their bytes, booleans render as `true` or `false` and integers use decimal
notation. Escape the dollar with a backslash to keep the marker literal.

```moi
let name = "Moi"
Console.printline("Olá, ${name}! ${6 * 7} ${true}")
Console.printline("\${name}")
```

The lines print `Olá, Moi! 42 true` and `${name}`. The ordinary expression
grammar handles calls, nested strings and comments. The lexer limits
interpolation nesting to 32. Empty or unterminated markers report
`MOISL1002`. Unsupported values such as arrays report `MOISL4024`.
There are no format specifiers or implicit object conversions.
Decimal conversion uses four temporary local slots within the existing
256-slot limit. The compiler emits existing image operations.

## Boolean negation

Prefix `!` applies to the result of a postfix chain before binary operators.
For example, `!snapshot.isFile() || snapshot.isDirectory()` negates only
the first method's result. The same rule applies to `!flag.enabled` and
`!flags[index]`. A known non-boolean operand produces `MOISL4009` at the
prefix operator. Postfix `!` still propagates failures from a result.

## Experimental pointer contracts

The [Pointer trait subset](../architecture/pointer-trait.md) is available
through the self-hosted project CLI and tested by `make bootstrap-pointers`.
The reference compiler does not participate in these library tests.

## Concrete objects in typed control flow

The [object lowering pass](../../bootstrap/src/ir/ObjectIr.moi) builds a
declaration-order list of field IDs per type and a reverse map from each
field ID to its slot. A slot is an index in the SnBC object, independent of
native byte offsets. Each field operation retains its source byte position.

| Operation | Checked contract |
|---|---|
| Allocate | Supply all supported fields or call a checked constructor. Named initializers are evaluated in declaration order. Positional arguments keep source order. |
| Read | The declaring type must match the receiver, with private access restricted to the declaring type. A local shadows an implicit field. |
| Write | Evaluate the value before the receiver. Verify the field type and preserve the assigned value until the statement discards it. |
| Call | A resolved instance method has a receiver in local slot zero. A static method receives only its explicit arguments. The verifier checks arity, receiver type and parameter types. |

Explicit generic instances share their declaration's slot map. Each access
substitutes the receiver's type arguments, so the same slot can hold an
integer in `Box<int>` and a reference in `Box<Pair>`. The verifier tracks
owned and borrowed references for objects, strings, integer arrays and
supported contracts. Locals with `Releasable` retain the general cleanup path.

A custom constructor reserves a receiver before evaluating arguments.
Only a matching constructor call can finish the pending receiver. For
`this.item = item` with an open type parameter, the verifier checks the
source parameter slot, declaring type and symbolic field type before
specialization. Constructors with explicit field initializers, omitted
arguments and more complex generic bodies use the general stack plan.

Conversion to a non-generic interface or trait requires a declared
implementation and preserves object identity. The verifier checks the
contract method signature. The VM and native backend select the method by
name and arity using SnBC opcode 59. The typed route covers synchronous
dispatch with scalar results. Generic contracts, asynchronous calls and
reference results remain outside this route.

`make bootstrap-cfg-references` checks both reference and generic constructor
examples for exclusive CFG coverage and exit 42. It also checks rejection of
a mismatched generic write and an undeclared implementation.

`make bootstrap-cfg-objects` checks all five bodies in TypedCfgObjects,
the result 42 and the private-field diagnostic. The analysis recovery
target also tests malformed layouts, field ownership and write types with
a synthetic compiler state.

## Implementation rule

The [scalar CFG lowering pass](https://github.com/moislang/moil/issues/55)
keeps fully lowered functions even when they have a single block. It accepts
synchronous free functions with supported integer or boolean returns.
Every reachable exit must return the declared type. The verifier checks
the operand stack, locals, call signatures and array ownership before emission.
Asynchronous bodies and unsupported operations retain other routes.
`make bootstrap-cfg-straight-line` checks the selected route, the result of a
nested call that mutates an array and rejection of an integer returned as
`bool`. See the [coverage matrix](maturity.md#typed-ir-coverage).

The restricted typed CFG supports signed integer unary negation, verifies its
operand type and emits the corresponding SnBC instruction. The
`bootstrap-typed-cfg-unary-negation` gate compares VM, reference and native
execution. Other accepted expressions pass through the checked stack plan.

`scripts/bootstrap-clean-git.py` compares bootstrap artifacts from two clean
Git clones of one commit on one host. Its report records provenance and marks
independent DDC as unproven.

Project source units now expose import-to-file bindings with file-local spans
and deterministic target indexes. The build parses each file through its own EOF.
Per-file semantic compilation is a later step.

A standalone `AnalysisNames` object can compute visible names with shadowing;
the predecessor cannot call that method through `AnalysisResult.names`, so the
result-level `visibleAt` contract is still pending. `AnalysisResult.types`
previews function signatures and field/local types. Its `typeTextBytes` method
prints UTF-8 bytes on a standalone type object; `typeText` as `string`,
full expression typing and member lookup remain future work. A standalone
`AnalysisTypes.typeAt` now proves selected expression and incomplete receiver
types, returning unknown on ambiguous or out-of-scope names.

`AnalysisSyntax` now builds line starts and a byte-to-token map once, and
warning lookup uses binary search. Project cache and one-file reanalysis are
still pending.

The semantic pass now reports `MOISL4019` before emission when an explicit
non-`void` function can finish without returning a value. It follows block
order and requires both `if` arms to return; loops are treated as possibly
skipped. Abstract declarations without a body are exempt.

## Numeric primitives

Signed and unsigned integer widths are 8, 16, 32, 64, 128 and 256 bits.
`int` and `uint` denote the 32-bit types. Decimal integer literals are
checked against their destination before narrowing. Negative unsigned
literals, including `let n: uint = -12`, and out-of-range literals such
as `let n: int8 = 2182718217` produce MOISL4047. A destination is required
for integers above UINT64_MAX. Use explicit conversions for changes of
representation. These checks do not prove bounds on arbitrary expressions.

```moi
let limit: uint128 = 340282366920938463463374607431768211455
let carry: uint256 = 1
let upper = carry << 192
let fraction: float64 = 1.5
let exact: float256 = 340282366920938463463374607431768211456.0
```

### Contextual multiplication

A wider numeric destination promotes the operands before multiplication.
The compiler reads the destination from an annotated binding, assignment,
function parameter, return type or array element. Each operand is evaluated
once, left to right. An unannotated product still uses the operand types.

```moi
let a: int64 = 9223372036854775807
let b: int64 = 2
let product: int128 = a * b   // 18446744073709551614
let wrapped = a * b           // -2
```

Use int64 for int32 products, int128 for int64 products and int256 for
int128 products. The unsigned widths follow the same progression. For
floating-point inputs, float128 can retain a float64 product and float256
can retain a float128 product. A value already rounded or wrapped in a
previous statement cannot recover those lost bits through promotion.

Existing calls to `moilang.library.math.integer.WideProducts` use the same
rule through the declared method return types.

### Representation and conversions

Explicit conversions from int128 to int256, uint128 to
uint256 and float128 to float256 preserve the source value. Converting
a wide integer to int64 or uint64 keeps the low 64 bits.

The VM and native compiler pass int64, uint64 and float64 as single
words. Signedness controls comparison, division, remainder and right shift.
Wide integers use private, immutable sequences of 16-bit limbs. Addition,
subtraction and multiplication wrap modulo the width. Signed division
truncates toward zero. Shift counts are masked to the width. The existing
mutable Int128 and UInt128 classes remain available.

The floating formats use 53, 113 and 237 significant binary digits for
`float64`, `float128` and `float256`, with exponent widths 11, 15 and 19.
The 256-bit layout is a Moi convention. Unannotated decimal literals
default to float64. A wide annotation or explicit construction retains
the original digits. Use operands of the same type. The portable kernels
implement arithmetic, ordered comparisons, signed zero, subnormals,
infinities and unordered NaNs. They round to nearest with ties to even.
Large decimal exponents in wide literals use bounded guard precision.
No correctly-rounded guarantee is made for every decimal conversion.
The wide representation is internal and does not specify a C ABI.
The i32-only WebAssembly backend is outside this preview.
Console output and interpolation use decimal digits. Floating display
rounds to 16, 34 or 72 significant digits. Very large binary exponents
use a coefficient and explicit power of two. This display is intended
for diagnostics, not a round-trip serialization format.

`moilang.library.math.Decimal` and `UnsignedDecimal` store arbitrary-length
base-10 coefficients with an explicit scale. They provide addition,
subtraction, multiplication, comparison, scale and precision. Mixed-scale
alignment is covered by `bootstrap-decimal-scale`. `divideToScale` performs
decimal long division to a requested scale, truncating toward zero, and is
covered by `bootstrap-decimal-divide-to-scale`. Rounding contexts, parsing and
formatting remain future work; these classes
are a decimal arithmetic subset inspired by `BigDecimal`, not a complete API
clone.

All new compiler, runtime and development tool code must be written in Mois,
in the compiler in this checkout. C/C++ is not an alternative implementation,
and the C toolchain (`moislang/moisc` and the installed `moil`) is not modified.
The installed `moil` seed is only
the transitional root used to obtain the first artifact; the chain advances
when the generated Mois compiler can compile its own revision and produce the
same artifact. Indispensable system calls stay behind small ABI contracts,
with no compiler logic outside Mois.

The compiler is the only product/publication piece of this project. Build
scripts and documentation are development support, not public toolchain
components.


### ARM64 text conversion and task completion (preview)

The native compiler and its VM copy strings to byte arrays and back in
memory. Runtime calls 10 and 11 return owned copies. Byte arrays use values
0 through 255. Source and VM constant decoding reject malformed UTF-8,
including surrogate encodings and overlong sequences. Spans count bytes.
The first invalid scalar is reported at its leading byte. Conversion itself
does not normalize text. Paths and arbitrary binary file data are byte
sequences and are not subject to source validation.

Each worker owns its argument snapshot and completion record. After joining
its children, it publishes completion. At the next launch the parent may
reap completed successes. It retains failures for the final join. The
parent's own failure takes precedence, followed recursively by the earliest
launched failing child. A task failure yields status 70. This ordering
applies to the primary error, not to ordinary concurrent output. External
files and other process resources remain shared. The native runtime still
allocates one OS thread per active task. The VM snapshots the guest arenas.

The transitional executor uses `HostShim.moi` instead of these host calls.
The Makefile creates private temporary directories for the seed compiler
and fixed-point commands. Direct invocations of the transitional executable
still require an isolated temporary directory and lack the ARM64 worker
completion protocol.

## Project visibility

An import loads source files. Only a `public class` can be named by a
consumer in another project. An unmarked class is visible within the
declaring project through normal package and import lookup. A
`private class` or `private func` is local to its source file. Private fields
and methods are accessible only within their declaring type. A public
member cannot export its owner.

For example, the library in `bootstrap/fixtures/projects/visibilityLib`
exports `samplelib.PublicApi`. Its implementation imports `samplelib.Helper`
from another file in the same project. A client can use the public API
through a source dependency in `library.paths` or a locked package.
Importing the helper directly produces the ordinary unresolved import
diagnostic (MOISL6009). Importing the entire package does not make the
helper visible. The export list from `moil index` omits it as well.

## Class constructors and program arguments

A class can declare one instance constructor with a block body. Its
parameters define the arguments of the class call. Field initializers and
defaults run before the constructor body. A class without an explicit
constructor retains positional field initialization. A method named
`new` is an ordinary method.

```mois
package demo
import moilang.library.runtime.process.ProcessArguments
import moilang.library.io.Console

class User {
    id: int64
    public constructor(id: int64) {
        this.id = id
    }
    public method getId(): int64 { return this.id }
}

func main(): int {
    let user = User(42)
    Console.printline(user.getId())
    Console.printline(ProcessArguments.named("type"))
    return 0
}
```

Inside a constructor or instance method, `this` refers to the current
instance. A parameter or local with the same name takes precedence.
Use `this.id` to distinguish a field from a parameter named `id`.
Static methods have no implicit receiver. Constructor overloading and
private constructors are unsupported.

`ProcessArguments.at(0)` reads the first program argument. With a string
key, `ProcessArguments.named("type")` returns the first exact match for
`type=value`, `--type=value` or `--type value`, keeping any further equals
signs. A separate value cannot begin with `--`. An empty or absent value
yields an empty string. Known invalid key types report MOISL4007.

## Generic classes, structs and functions

```mois
package demo

struct Pair<K, V> {
    var key: K
    var value: V
}

class Box<T> {
    value: T
    public constructor(value: T) { this.value = value }
    public method get(): T { return this.value }
}

func identity<T>(value: T): T { return value }

func main(): int {
    let pair = Pair("id", 42)
    let box = Box(pair)
    let copy = identity<Box<Pair<string, int>>>(box)
    let result = copy.get()
    return result.value
}
```

`Pair("id", 42)` infers its two parameters from positional fields.
`Box(pair)` infers its parameter from the constructor signature. Type
arguments can also be supplied explicitly to functions and methods.
A binding or return type can supply a constructor's missing arguments,
as in `let e: Empty<int> = Empty()` for `class Empty<T> {}`.

An explicit type argument must satisfy all declared bounds, including
those on nested types. Repeated occurrences of the same inferred
parameter must agree. Use explicit arguments if the inputs do not
determine every parameter. MOISL4030 indicates a type argument count
mismatch in a call. MOISL4031 indicates missing inference information.

A result annotation can determine the missing argument of a generic
function such as `make<T>(): Empty<T>` in `let a: Empty<string> = make()`.
A parameter of type `Empty<int>` can supply the argument in `consume(Empty())`.
Member calls accept projected receivers such as `root.child.answer()`.

Declare an implementation in the package that defines the trait or the
implementing type. An unrelated package receives MOISL4032.

For collection imports and executable examples, see
[`genericCollections`](../../bootstrap/fixtures/projects/genericCollections/Main.moi).

## General stack IR and older executors

The general lowering path preserves expression types and source offsets.
Jumps use instruction indices until the serializer computes byte offsets.
It verifies the operand count, branch targets, local slots, stack effects,
joins and known operand types before writing a function. The same checks
apply to closures and generated property accessors. A zero type still
denotes an unavailable fact. Some semantic checks run during lowering.

Generic methods may be called on indexed receivers. In
`GenericIndexedReceiver`, indexing `Cell<T>[]` yields `Cell<T>` and the
method returns `T`. The test combines this with inferred constructors,
nested `Cell<Cell<int>>` and a method with its own type parameter.
A mismatched argument in `InvalidGenericIndexedReceiver` fails with MOISL4007.

For a standalone source targeting the predecessor runner, compile a separate
image with the current compiler.

```sh
moil --legacy-mlbc bootstrap/fixtures/InterfaceDispatch.moi interface.mlbc
"$PREDECESSOR" run-mlbc interface.mlbc
```

The expected exit status is 86. The compatibility pass reserves field zero
for the concrete type, shifts field operations and evaluates arguments once
before selecting a matching method by type, name and arity. It remaps jump
targets and verifies the expanded plan again. The normal image keeps
opcodes 59 and 60. Existing images need recompilation for the old runner.
The adapter targets declared instance methods in a closed program. It does
not backport newer host APIs, array pop, or dynamic closure dispatch.
Temporary slots count toward the 256-local limit.
