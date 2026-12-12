# SPEC-0007: in-process type tables preview

## Contract

`AnalysisResult.types` stores plain arrays copied from the compiler's own
semantic tables. Function rows contain name spans, return type IDs and a
`static` flag. Parameter rows contain name spans, type IDs and owning function
indexes. Field and local rows contain name spans and type IDs; locals include
declared and emission-inferred types. Rows keep source order where available.

Type IDs are meaningful only within one result. `AnalysisTypes.typeTextBytes`
returns a deterministic UTF-8 byte array for primitives, arrays, type
parameters, generic instances and named types. Invalid or unknown IDs use
`?`. Named types currently use their source spelling without package
qualification.

This is an in-process preview; CLI schema 4 is unchanged. A standalone
`AnalysisTypes.typeAt(offset)` returns a proven type for selected literals,
unique prior bindings, simple fields and direct calls; an incomplete `value.`
receiver is typed only when its binding is unique and in scope. It returns
zero when proof is unavailable. It does not yet satisfy the requested stable
type graph, `typeText(typeId): string`, result-level `typeAt(offset)` or
`membersOf(typeId)`. A runtime conversion from bytes to
string is needed for the string API without temporary files. The predecessor
also cannot call a method through the nested `AnalysisResult.types` field;
the text method is currently usable on a standalone `AnalysisTypes` object.

## Gate

`make bootstrap-analysis-types MOIL="$MOIL_PREDECESSOR"` checks signatures,
local types, unknown text and an invalid binding while preserving its
declared type. `make bootstrap-analysis-type-at MOIL="$MOIL_PREDECESSOR"`
checks known expressions, incomplete receivers, shadowing, future bindings,
duplicate structures and dots in comments. The predecessor is supplied from
an authorized Git checkout.
