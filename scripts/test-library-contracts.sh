#!/bin/sh
# Run real Moi consumers against the selected library, including installed builds.
# Assertions and test registration live in each project. Only the compiler can
# check deliberately ill-typed programs, which never reach a Moi test runner.
set -eu
cli=$1
shift
library=bootstrap/library
native=false
selected=
projects='genericCollections typedCollections decimalContracts portableLibrary jsonReader
codec applications resultMatch telemetry collectionIteration forIteration
foundation streamBlocks textFoundation binaryEncoding integerMath
cancellationContext structuredLogging calendar databaseContracts jsonNavigation
hashContracts tarContracts inference dequeContracts errorContracts libraryErrors
streamErrors dateTimeNow optionContracts varargs propertyChecks
suiteContracts portableBlocks portableText'
while [ "$#" -gt 0 ]; do
    case "$1" in
        --library) library=$2; shift ;;
        --native) native=true ;;
        --case)
            found=false
            for candidate in $projects; do
                if [ "$candidate" = "$2" ]; then found=true; break; fi
            done
            "$found" || { echo "Unknown project $2" >&2; exit 2; }
            selected="$selected $2"
            shift ;;
        *) echo "Unknown option $1" >&2; exit 2 ;;
    esac
    shift
done
test -f "$library/moislang.properties" || { echo "Missing library at $library" >&2; exit 1; }
# The Windows bootstrap text bridge shares a scratch file within TEMP.
absolute() {
    (cd "$1" && (pwd -W 2>/dev/null || pwd -P))
}
library=$(absolute "$library")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
TEMP=$(absolute "$work")
TMP=$TEMP
export TEMP TMP

run_consumer() {
    status=0
    "$@" || status=$?
    if [ "$status" -ne 42 ]; then
        echo "$name failed (exit $status)" >&2
        return 1
    fi
}

for name in ${selected:-$projects}; do
    dir="$work/$name"
    mkdir -p "$dir"
    fixture="bootstrap/fixtures/projects/$name"
    entry=Main.moi
    if [ -f "$fixture/$name.test.moi" ]; then entry="$name.test.moi"; fi
    cp "$fixture/$entry" "$dir/$entry"
    {
        grep -v '^library.paths *=' "$fixture/moislang.properties"
        printf 'library.paths = %s\n' "$library"
    } > "$dir/moislang.properties"
    run_consumer "$cli" run "$dir/$entry" > "$dir/vm.out" || { cat "$dir/vm.out"; exit 1; }
    if "$native"; then
        "$cli" build "$dir/$entry" --native -o "$dir/program"
        MOIS_MEMORY_REPORT=1 run_consumer "$dir/program" > "$dir/native.out" 2> "$dir/report" || {
            cat "$dir/report" "$dir/native.out"; exit 1
        }
        cmp "$dir/vm.out" "$dir/native.out"
        grep -q 'live blocks 0, live bytes 0' "$dir/report" || { cat "$dir/report"; exit 1; }
    fi
    echo "$name passed"
done

# A rejection must identify both the expected diagnostic and the source line.
rejections=0
reject() {
    code=$1
    line=$2
    shift 2
    printf '%s\n' 'package example' "$@" > "$dir/Main.moi"
    status=0
    "$cli" run "$dir/Main.moi" > "$dir/diagnostic" 2>&1 || status=$?
    if [ "$status" -ne 1 ] || ! grep -Fq "MOISL$code" "$dir/diagnostic" ||
        ! grep -Fq "Main.moi:$line:" "$dir/diagnostic"; then
        echo "Expected MOISL$code at line $line" >&2
        cat "$dir/Main.moi" "$dir/diagnostic" >&2
        exit 1
    fi
    rejections=$((rejections + 1))
}
main='func main(): int { return 0 }'
array='import moilang.library.collections.array.Array'
dir="$work/inference"
if [ -d "$dir" ]; then
    while IFS='|' read -r code statement; do
        reject "$code" 5 "$array" \
            'class Factory { public static method empty<T>(): Array<T> { return Array<T>() } }' \
            'func same<T>(a: T, b: T): T { return a }' \
            "func main(): int { $statement return 0 }"
    done <<'CASES'
4031|let xs = Array()
4031|let xs = Factory.empty()
4001|let xs: Array<int> = Array<string>()
4001|let xs: Array<int> = Factory.empty<string>()
4007|let pair = same(42, "bad")
CASES
fi
dir="$work/streamBlocks"
if [ -d "$dir" ]; then
    reject 4001 4 'import moilang.library.io.stream.Reader' 'import moilang.library.io.stream.MemoryStream' \
        'func main(): int { let invalid: Reader<string> = MemoryStream(1) return 0 }'
fi
dir="$work/forIteration"
if [ -d "$dir" ]; then
    while IFS='|' read -r code declaration header operation; do
        reject "$code" 4 "$array" "$declaration" "func main(): int { for $header { $operation } return 0 }"
    done <<'CASES'
4012|class Missing {}|item in Missing()|
4012|class Hidden { private method iterator(): int { return 0 } }|item in Hidden()|
4012|class Bad { public method iterator(): Bad { return this } public method advance(): int { return 1 } public method value(): int { return 1 } }|item in Bad()|
4005||item in [1, 2]|item = 3
4001||item: int in Array<string>()|
4001||item: bool in ["s"]|
4007|func integer(n: int): void {}|item in ["s"]|integer(item)
4007|func integer(n: int): void {}|item in Array<string>()|integer(item)
CASES
fi
dir="$work/resultMatch"
if [ -d "$dir" ]; then
    while IFS='|' read -r code declaration; do
        reject "$code" 7 'import moilang.library.core.Error' 'import moilang.library.core.Result' \
            'import moilang.library.core.Success' 'import moilang.library.core.Failure' \
            'import moilang.library.encoding.HexError' "$declaration" "$main"
    done <<'CASES'
1003|func f(): Result<void, HexError> { return Failure<HexError>(null) }
1003|async func f(): void {}
1003|func f(): void { await work() }
1003|func f(): void { let mut x = 42 }
1003|func async(): void {}
1003|func f(await: int): void {}
1003|class Example { public var null: int }
1003|func f(): void { let mut = 42 }
4007|func f(): Result<void, HexError> { return Success<void>(42) }
4011|func f(): Result<int, HexError> { return Success<void>() }
4011|func f(): Result<int, HexError> { return Success() }
4016|func f(): Result<int, HexError> { return Failure(1) }
3001|func f(): void { Success(42).ifError(e -> {}) }
4007|func f(r: Result<int, HexError>): void { r.ifError((e: int) -> {}) }
4037|interface Exclusive {} class Example : Exclusive { private var n: int = 0 public method watch(r: Result<int, HexError>): void { r.ifError(e -> { n = n + 1 }) } }
4007|func send(value: Error): void {} func probe<T>(value: T): void { send(value) }
4007|func send(value: Error): void {} func probe<T: Error, U>(value: U): void { send(value) }
4016|func f(): Result<void, HexError> { return Failure<void>() }
4011|func f(): Result<int, void> { return Failure<HexError>(HexError(1,0,"")) }
4016|func f(): Result<int, HexError> { return Failure<int>(1) }
4030|func f(): Result<int, HexError> { return Success<int, void>(1) }
4030|func f(): Result<void, HexError> { return Success<void, void>() }
4030|func f(): Result<int, HexError> { return Failure<void, HexError>(HexError(1,0,"")) }
4030|func f(): Result<int, HexError> { return Success<int, HexError>(1) }
4030|func f(): Result<int, HexError> { return Failure<int, HexError>(HexError(1,0,"")) }
4030|func f(value: Success<int, void>): void {}
4030|func f(value: Failure<void, HexError>): void {}
4011|func f(): Result<int, HexError> { return Failure<Error>(HexError(1,0,"")) }
4011|func f(): void { return 7 }
4027|func f(): unit { return }
1003|func f(): void { return null }
4040|func f(status: Result<void, Error>): Result<int, HexError> { status! return Success<int>(1) }
1003|func f(): Result<int, HexError> { return null }
4007|func f(): Result<void, HexError> { return Failure<HexError>(1) }
4006|func f(): Result<int, HexError> { return Success<int>() }
4006|func f(): Result<void, HexError> { return Failure<HexError>() }
CASES
fi
dir="$work/typedCollections"
if [ -d "$dir" ]; then
    while IFS='|' read -r module statement; do
        reject 4007 3 "import moilang.library.$module" "func main(): int { $statement return 0 }"
    done <<'CASES'
collections.tree.Tree|let t = Tree<int, string>((a: int, b: int) -> a < b) t.put("bad", "x")
collections.tree.Tree|let t = Tree<int, string>((a: int, b: int) -> a < b) t.put(1, 9)
collections.heap.MinHeap|let h = MinHeap<int, string>((a: int, b: int) -> a < b) h.insert(true, "x")
collections.heap.MinHeap|let h = MinHeap<int, string>((a: int, b: int) -> a < b) h.insert(2, 3)
meta.SyntaxTree|let tree = SyntaxTree<string>() tree.add(-1, 0, 1, 42)
collections.array.Array|let outer = Array<Array<string>>() outer.append(Array<int>())
collections.map.HashMap|let m = HashMap<string, int>((s: string) -> 0) m.put(7, 1)
collections.set.HashSet|let s = HashSet<string>((key: int) -> key)
algorithms.search.LinearSearch|let s = LinearSearch<string>() s.indexOf(["x"], 2)
testing.assertions.Assertions|let test = Assertions(0, 0) test.assertEqual("a", 1)
flow.Flow|let f = Flow.from(["s"]) f.map((n: int) -> n + 1)
flow.Flow|let f = Flow.from(["s"]) f.filter((n: int) -> true)
flow.Flow|let f = Flow.from(["s"]) f.sorted((a: int, b: int) -> a < b)
collections.stack.Stack|let s = Stack<string>() s.push(1)
collections.queue.Queue|let q = Queue<bool>() q.enqueue(1)
collections.queue.Deque|let d = Deque<int>(2, 0) d.offerFirst("bad")
collections.tree.Tree|let t = Tree<string, int>((a: int, b: int) -> a < b)
CASES
fi
dir="$work/genericCollections"
if [ -d "$dir" ]; then
    reject 3001 3 'import moilang.library.collections.map.Map' \
        'func write(source: Map<int, int>): void { source.put(1, 2) }' "$main"
    reject 3001 3 'import moilang.library.collections.list.List' \
        'func write(source: List<int>): void { source.add(1) }' "$main"
fi
dir="$work/varargs"
if [ -d "$dir" ]; then
    reject 2001 2 'func f(a: int..., b: int): void {}' "$main"
    reject 2001 2 'func f(a: int..., b: int...): void {}' "$main"
    reject 2001 2 'func f(a: ...): void {}' "$main"
    reject 2001 2 'func f(a: void...): void {}' "$main"
    reject 2001 2 'func f(a: int[]...): void {}' "$main"
    reject 4012 3 'interface I { method f(a: int...): void }' \
        'class C : I { public method f(a: int[]): void {} }' "$main"
    reject 4006 3 'func f(a: int, b: int...): void {}' 'func main(): int { f() return 0 }'
    reject 4007 3 'func f(a: int[]): void {}' 'func main(): int { f([1]...) return 0 }'
    reject 4031 3 'func f<T>(a: T...): void {}' 'func main(): int { f() return 0 }'
    reject 4007 3 'func f<T>(a: T...): void {}' 'func main(): int { f([1, "bad"]...) return 0 }'
    reject 4007 3 'func f<T>(a: T...): void {}' 'func main(): int { f(1, "bad") return 0 }'
    reject 4007 4 'interface Exclusive {}' 'class Item : Exclusive {} func f(a: Item...): void {}' \
        'func main(): int { let items: Item[] = [Item()] f(items...) return 0 }'
    for call in 'f(1, "bad")' 'f(1...)' 'f(["bad"]...)' 'f(Array<string>()...)'; do
        reject 4007 4 "$array" 'func f(a: int...): void {}' "func main(): int { $call return 0 }"
    done
fi
dir="$work/optionContracts"
if [ -d "$dir" ]; then
    while IFS='|' read -r code declaration; do
        reject "$code" 5 'import moilang.library.core.Option' 'import moilang.library.core.Some' \
            'import moilang.library.core.None' "$declaration" "$main"
    done <<'CASES'
4031|func f(): void { let x = None() }
4001|func f(): void { let x: int? = 42 }
4001|func f(): void { let x: int = Some(42) }
4001|func f(): void { let x: int? = Some("bad") }
4001|func f(): void { let x: int? = None<string>() }
4011|func f(): int? { return 42 }
4006|func f(): void { let x = Some<int>() }
4006|func f(): void { let x = None<int>(42) }
4016|func f(): void { let x = Option.owned(42) }
4007|func f(x: int?): void { x.ifSome((s: string) -> {}) }
4007|func f(x: int?): void { x.ifNone((n: int) -> {}) }
4007|func f(x: int?): void { x.valueOr("bad") }
4007|func f(x: int?): void { x.map<string>(n -> n) }
4007|func f(x: int?): void { x.flatMap<int>(n -> n) }
4041|func f(x: int?): int { return match x { Some(n) -> n } }
4041|func f(x: int?): int { return match x { None() -> 0 } }
4042|func f(x: int?): int { return match x { Some() -> 1, None() -> 0 } }
4042|func f(x: int?): int { return match x { Some(n) -> n, None(n) -> 0 } }
4042|func f(x: int?): int { return match x { Success(n) -> n, Failure(_) -> 0 } }
4042|func f(x: int): int { return match x { Some(n) -> n, None() -> 0 } }
2001|func f(x: void?): void {}
4039|func f(x: int?): int { return x! }
CASES
fi
if [ "$rejections" -gt 0 ]; then echo "$rejections compiler rejection checks passed"; fi
