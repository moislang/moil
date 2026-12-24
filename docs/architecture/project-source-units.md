# Project source units

`ProjectResolver` exposes the resolved project as file-local data for project
inspection. After `visit` has validated package declarations and
built the import closure, `sourceOrder(model, text)` returns file indexes in
deterministic emission order. `sourceUnit(model, text, order, position)` returns
one `ProjectSourceUnit` for an index in that order.

Each unit owns its exact source bytes, byte path, package name and import
positions. `importAt(index)` returns the import name, its zero-based UTF-8 byte
span in that file, and its one-based line. The unit leaves the package and
import header intact. Consumers can distinguish files and retain local spans
without reversing offsets from a joined buffer.

`sourceBindings(model, text, order, position, report)` resolves each unit's
imports after the closure has been visited. `ProjectSourceBindings` stores a
file index and parallel `targetStarts`/`targetCounts` arrays, aligned with the
unit's source-order imports. `targetFiles` holds the resolved file indexes; a
package import can have several targets in deterministic order. Builtin imports have zero file
targets. On resolution failure, `report` keeps the file-local import span and
the remaining target counts are zero, so the arrays stay aligned.

## Function visibility

A call across packages requires the full function import. For example,
`import demo.math.identity` makes only `identity` callable from that package.
`import demo.math` can bring types into scope. Declarations in the same package
remain visible locally. A private function belongs to its declaring file.

The resolver tries the matching source file and package directory first.
When a function lives in a differently named file it looks for a top-level
declaration in the parent package. Hosts without directory listing need
`MOIS_MODULE_MANIFEST` for this search. Multiple visible functions of the same
name produce `MOISL4021`.

Inside the compiler, a consumer of the stack emitter imports
`mois.compiler.codegen.stackOp`. Applications cannot import that function,
compiler state or backend types. Use the public reflection queries, library
collections and runtime APIs. The compiler driver sets the internal build
mode during self-hosting. Declaring a package or supplying a module manifest
does not enable it.

## Diagnostics

The scanner consumes optional semicolons after package and import names.
CLI import failures identify the unresolved qualified name and point to the
import declaration's file, line and UTF-8 byte span. `MOISL6009` suggests
checking the import name and project package/source-directory settings;
`MOISL6010` explains that package imports need directory listing and suggests
checking the explicit file path or setting `MOIS_MODULE_MANIFEST`. Compiler errors
found during parsing retain a note mapping the unit line and byte span back to
their source file. The CLI shows the source line and one-based byte column.
When only a line is known, the marker points to its first nonblank byte.

The project build uses `ProjectResolver.compilerScope`. Each `CompilerFile`
retains its file index, path, original bytes, header boundary and half-open
token range. The resolver passes the same snapshot to the import scope and
lexer. Each lexer cursor stops at its own end of input. The parser predeclares
types across the closure, parses declarations through each EOF, then checks
implementations. A closing brace in a second file cannot close a function in
the first. At a shared byte boundary the EOF token belongs to the preceding
file. The split declaration fixture in `make bootstrap-project` checks that
the error points to byte 38 of `left/Item.moi`.

The cursor reads each file with a local index. It adds the file's starting
byte when recording token and documentation spans, including the EOF offset.
This keeps name lookup and code generation in common coordinates without an
indexed rewrite of every token. The portable project gate exercises an
imported file with over 80,000 tokens and a call from the following file.
A common byte store preserves original spelling, including package headers.
Type checking and emission share compiler state. Independent object emission,
file-local spans throughout the syntax and symbol tables, and multi-file
AnalysisApi results remain open.

The fixture `ProjectSourceUnits.moi` checks order, path, package, source bytes
and an import span. `ProjectSourceBindings.moi` checks type, builtin and package
imports and an unresolved import's local diagnostic span. Run the corresponding
`scripts/test-project-source-units.sh` and
`scripts/test-project-source-bindings.sh` with a compiler built from an
authorized Git checkout as their first argument.
