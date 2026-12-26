#!/bin/sh
# Exercise the compiler's read-only project adapter without a registry or client.
set -eu
cli=$(command -v "$1")
case "$cli" in /*|?:/*) ;; *) cli="$PWD/$cli" ;; esac
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
mkdir src
printf 'root.package = example\nsource.dir = src\n' >moislang.properties
printf 'demo.math ^1.0.0\n' >mod.deps
cat >src/Main.moi <<'MOI'
package example
import demo.math.Answer
func main(): int { return Answer().value() }
MOI
blob() {
    if command -v sha256sum >/dev/null 2>&1; then hash=$(sha256sum "$1.moi")
    else hash=$(shasum -a 256 "$1.moi"); fi
    digest=${hash%% *}
    cp "$1.moi" ".moil-$digest-$1.moipkg"
    printf '%s' "$digest"
}
cat >Answer.moi <<'MOI'
package demo.math
import demo.lib.Base
public class Answer { public constructor() {} public method value(): int { return Base().value() + 2 } }
MOI
cat >Base.moi <<'MOI'
package demo.lib
public class Base { public constructor() {} public method value(): int { return 40 } }
MOI
answer=$(blob Answer)
base=$(blob Base)
first="demo.math 1.0.0 Answer $answer demo.lib ^1.0.0"
second="demo.lib 1.0.0 Base $base"
reject() {
    status=0
    "$cli" check src/Main.moi >diagnostic 2>&1 || status=$?
    if [ "$status" != 1 ] || ! grep -Fq "MOISL$1" diagnostic; then
        cat diagnostic >&2
        echo "expected MOISL$1" >&2
        exit 1
    fi
}
reject 6019
printf '%s\n' "$second" "$first" >mod.lock
reject 6019
printf '%s\n' "$first" "$second" "$second" >mod.lock
reject 6012
printf '%s\n' "$first" "$second demo.math 1.0.0" >mod.lock
reject 6019
printf '%s\n' "$first" "demo.lib 2.0.0 Base $base" >mod.lock
reject 6019
printf '%s\n' "$first" "$second" "unused 1.0.0 Base $base" >mod.lock
reject 6019
printf '%s\n' "$first" "$second" >mod.lock
# A digest-valid dependency can still be internal to its own project.
sed 's/^public class Base/class Base/' Base.moi > Internal.moi
cp Internal.moi Base.moi
internal=$(blob Base)
printf '%s\n' "$first" "demo.lib 1.0.0 Base $internal" >mod.lock
reject 6009
printf '%s\n' "$first" "$second" >mod.lock
cp mod.lock expected
"$cli" check src/Main.moi
"$cli" index src/Main.moi >exports
grep -Fq 'export demo.lib.Base ' exports
grep -Fq 'export demo.math.Answer ' exports
"$cli" build src/Main.moi -o first.mlbc
"$cli" build src/Main.moi -o second.mlbc
cmp first.mlbc second.mlbc
status=0
"$cli" run src/Main.moi || status=$?
test "$status" = 42
printf 'corrupt' >".moil-$base-Base.moipkg"
reject 6020
cmp mod.lock expected
echo 'offline locked imports passed'
