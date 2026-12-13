# Project source units

`ProjectResolver` exposes the resolved project as file-local data before the
transitional source join. After `visit` has validated package declarations and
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

The scanner consumes optional semicolons after package and import names.
CLI import failures identify the unresolved qualified name and point to the
import declaration's file, line and UTF-8 byte span. `MOISL6009` suggests
checking the import name and project package/source-directory settings;
`MOISL6010` explains that package imports need directory listing and suggests
checking the explicit file path or setting `MOIS_MODULE_MANIFEST`. Compiler errors
found after joining retain a note mapping the unit line and byte span back to
their source file. The CLI shows the source line and one-based byte column.
When only a line is known, the marker points to its first nonblank byte.

The current project build still calls `join` and compiles one buffer. The new
unit boundary is a preparatory API; parsing, semantic resolution and emission
per file are not implemented by this slice. The compiler predecessor currently
does not lower borrowing an element of an array of these objects, so callers
request a unit by position instead of receiving an array of units.

The fixture `ProjectSourceUnits.moi` checks order, path, package, source bytes
and an import span. `ProjectSourceBindings.moi` checks type, builtin and package
imports and an unresolved import's local diagnostic span. Run the corresponding
`scripts/test-project-source-units.sh` and
`scripts/test-project-source-bindings.sh` with a compiler built from an
authorized Git checkout as their first argument.
