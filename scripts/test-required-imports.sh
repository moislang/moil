#!/bin/sh
# Exercise the installed native CLI or a freshly built compiler.
set -eu
compiler=${1:-moil}
dir=$(mktemp -d "${TMPDIR:-/tmp}/moil-imports.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
entry="$dir/Main.moi"
mkdir "$dir/lib"

reject() {
    code=$1
    if "$compiler" build "$entry" --root-package demo -o "$dir/$code.mlbc" > "$dir/diagnostic"; then
        echo "Unexpected successful build for $entry" >&2
        exit 1
    fi
    test ! -e "$dir/$code.mlbc"
    grep -F "$code" "$dir/diagnostic" || { cat "$dir/diagnostic"; exit 1; }
}

printf 'package demo\nfunc main() {\n    Console.printline("Olá!")\n}\n' > "$entry"
reject MOISL4025
if "$compiler" "$entry" "$dir/raw.mlbc" > "$dir/raw.log"; then exit 1; fi
grep -F 'MOISL4025' "$dir/raw.log"
"$compiler" analyze "$entry" --schema-version 4 > "$dir/analysis.json" || test "$?" = 1
python3 - "$dir/analysis.json" "$entry" <<'PY'
import json,sys
diagnostic, = json.load(open(sys.argv[1]))['diagnostics']
assert diagnostic['code'] == 4025 and diagnostic['line'] == 3
assert open(sys.argv[2], 'rb').read()[diagnostic['start']:diagnostic['end']] == b'Console'
PY
printf 'package demo\nimport moilang.library.io.Console\nfunc main() { Console.printline("Olá!") }\n' > "$entry"
"$compiler" run "$entry" --root-package demo | grep -Fx 'Olá!'
printf 'package demo\nfunc main(): int { return Runtime.argumentCount() }\n' > "$entry"
reject MOISL4026
printf 'package demo\nfunc main() { printline("no") }\n' > "$entry"
reject MOISL4025
printf 'package demo\nimport moilang.library.io.Console\nfunc main() { Fake.printline("no") }\n' > "$entry"
reject MOISL3001
printf 'package demo\nfunc printline(a: int): int { return a }\nfunc main(): int { return printline(0) }\n' > "$entry"
"$compiler" build "$entry" --root-package demo -o "$dir/local.mlbc"

cat > "$dir/lib/Printer.moi" <<'MOI'
package demo.lib
class Printer {
    public method show(): void { Console.printline("ok") }
}
MOI
printf 'package demo\nimport moilang.library.io.Console\nimport demo.lib.Printer\nfunc main() { let p = Printer()\n p.show() }\n' > "$entry"
reject MOISL4025
sed '1a\
import moilang.library.io.Console
' "$dir/lib/Printer.moi" > "$dir/lib/imported"
mv "$dir/lib/imported" "$dir/lib/Printer.moi"
"$compiler" run "$entry" --root-package demo | grep -Fx 'ok'

for kind in class struct interface trait; do
    printf 'package demo.lib\n%s Hidden {}\n' "$kind" > "$dir/lib/Hidden.moi"
    printf 'package demo\nfunc consume(value: Hidden): int { return 0 }\nfunc main(): int { return 0 }\n' > "$entry"
    reject MOISL4027
    printf 'package demo\nimport demo.lib.Hidden\nfunc consume(value: Hidden): int { return 0 }\nfunc main(): int { return 0 }\n' > "$entry"
    "$compiler" build "$entry" --root-package demo -o "$dir/$kind.mlbc"
done
printf 'package demo.lib\npublic func answer(): int { return 0 }\n' > "$dir/lib/answer.moi"
printf 'package demo\nfunc main(): int { return answer() }\n' > "$entry"
reject MOISL3001
printf 'package demo\nimport demo.lib.answer\nfunc main(): int { return answer() }\n' > "$entry"
"$compiler" build "$entry" --root-package demo -o "$dir/function.mlbc"
# A retired import is an error even when unused or alongside a valid import.
for name in builtin builtin.io.console builtin.runtime builtin.memory.pointer.SoloPointer builtin.unknown; do
    printf 'package demo\nimport %s\nimport moilang.library.io.Console\nfunc main(): int { return 0 }\n' "$name" > "$entry"
    reject MOISL4033
    if "$compiler" "$entry" "$dir/retired.mlbc" > "$dir/raw.log"; then exit 1; fi
    grep -F MOISL4033 "$dir/raw.log"
    "$compiler" analyze "$entry" --schema-version 4 > "$dir/analysis.json" || test "$?" = 1
    python3 - "$dir/analysis.json" "$entry" "$name" <<'CHECK'
import json, sys
issue, = json.load(open(sys.argv[1]))["diagnostics"]
assert issue["code"] == 4033 and issue["line"] == 2
assert open(sys.argv[2], "rb").read()[issue["start"]:issue["end"]] == sys.argv[3].encode()
CHECK
done
printf 'package demo\nimport builtinTools.io\nfunc main(): int { return 0 }\n' > "$entry"
"$compiler" "$entry" "$dir/near.mlbc"
# Compiler imports must fail even when the declaration is unused.
for name in mois.compiler mois.compiler.analysis mois.compiler.analysis.AnalysisApi mois.compiler.core.CompilerState mois.compiler.codegen.stackOp; do
    printf 'package demo\nimport %s\nfunc main(): int { return 0 }\n' "$name" > "$entry"
    reject MOISL4028
    if "$compiler" "$entry" "$dir/private.mlbc" > "$dir/raw.log"; then exit 1; fi
    grep -F 'MOISL4028' "$dir/raw.log"
    "$compiler" analyze "$entry" --schema-version 4 > "$dir/analysis.json" || test "$?" = 1
    python3 - "$dir/analysis.json" "$entry" "$name" <<'CHECK'
import json,sys
issue, = json.load(open(sys.argv[1]))['diagnostics']
assert issue['code'] == 4028 and issue['line'] == 2
assert open(sys.argv[2], 'rb').read()[issue['start']:issue['end']] == sys.argv[3].encode()
CHECK
done
printf 'package demo\nimport mois.compilerTools\nfunc main(): int { return 0 }\n' > "$entry"
"$compiler" "$entry" "$dir/near.mlbc"
printf 'package demo\nimport demo.lib.Printer\nfunc main(): int { return 0 }\n' > "$entry"
printf 'package demo.lib\nimport mois.compiler.core\nclass Printer {}\n' > "$dir/lib/Printer.moi"
reject MOISL4028

echo 'PASS required imports'
