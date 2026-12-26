#!/bin/sh
# Run from the compiler root with a freshly built Moil.
set -eu
compiler=${1:-moil}
dir=$(mktemp -d "${TMPDIR:-/tmp}/moil-ctor.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
mkdir "$dir/model"
cat >"$dir/model/User.moi" <<'MOI'
package demo.model
class User {
    private var id: int64
    name: string = "Guest"
    public constructor(id: int64) { this.id = id }
    public method getId(): int64 { return this.id }
}
MOI
cat >"$dir/Main.moi" <<'MOI'
package demo
import moilang.library.io.Console
import moilang.library.runtime.process.ProcessArguments
import demo.model.User

func main(): int {
    let user = User(42)
    Console.printline(user.getId())
    Console.printline(user.name)
    Console.printline(ProcessArguments.named("type"))
    return 0
}
MOI
run() {
    "$compiler" run "$dir/Main.moi" --root-package demo "$@"
}
check() {
    expected=$1
    shift
    run "$@" >"$dir/actual"
    printf '42\nGuest\n%s\n' "$expected" >"$dir/expected"
    tr -d '\r' < "$dir/actual" | cmp "$dir/expected" -
}
check ''
check algo type=algo
check algo --type=algo
check algo --type algo
check 'a b' --type 'a b'
check '' --type
check '' --type --other xyz
check '' type algo
check first --type first --type=last
check second --typeX other --type second
check algo -- type=algo
check 'ação=a' typeX=no --type=ação=a type=second
check '' type= type=other
reject() {
    sed "$1" "$dir/Main.moi" >"$dir/Invalid.moi"
    if "$compiler" build "$dir/Invalid.moi" --root-package demo -o "$dir/bad.mlbc" >"$dir/log"; then exit 1; fi
    grep -F "$2" "$dir/log"
    test ! -e "$dir/bad.mlbc"
}
reject 's/User(42)/User()/' MOISL4006
reject 's/User(42)/User("bad")/' MOISL4007
reject 's/named("type")/named(true)/' MOISL4007
sed 's/named("type")/at(0)/' "$dir/Main.moi" >"$dir/Index.moi"
"$compiler" run "$dir/Index.moi" --root-package demo first | tr -d '\r' | grep -Fx first
echo 'PASS explicit constructors and named arguments'
