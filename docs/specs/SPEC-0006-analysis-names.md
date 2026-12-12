# SPEC-0006: source-local analysis names

## Contract

Schema 4 adds three source-ordered tables to `AnalysisResult.names`: lexical
scopes, local declarations and identifier uses. The arrays are plain integers
and carry UTF-8 byte spans. The root scope covers the source from byte zero
through its length; nested braces create child scopes. A local records its
kind and scope. A use records its read/write/call kind and target.

Targets below the declaration symbol count index that table. A local target
equals the symbol count plus its local index. `-1` means unresolved or
ambiguous. The same indexes appear in CLI schema 4. Schemas 1 through 3 keep
their existing JSON shape and canonical symbol identities.

## Resolution boundary

This slice reads the compiler's existing tokens and AST. It resolves direct
identifier expressions against parameters and `let`/`var` declarations in
lexical scopes, then unambiguous source-local declarations. It preserves
shadowing and marks ambiguous globals unresolved. It does not infer types or
resolve member, type or import uses, `for`/`match` bindings, trait
implementations or method overrides. A standalone `AnalysisNames` object can
calculate visible targets at a byte offset, including shadowing, but the
predecessor cannot invoke the method through `AnalysisResult.names`; a usable
public result-level `visibleAt` remains pending.

## Gate

`make bootstrap-analysis-names MOIL="$MOIL_PREDECESSOR"` checks the direct
Mois API and exact schema 4 JSON. The predecessor binary is supplied from an
authorized Git checkout.
