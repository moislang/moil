# SPEC-0005: analysis syntax ranges

## Contract

Schema 3 extends the data-only `AnalysisResult` with `syntax`, a simple object
of parallel integer arrays. Its node arrays have equal length and describe
kind, half-open UTF-8 byte range, parent, first child and next sibling.
Indexes are zero-based; `-1` is the absent relationship. The node table is
ordered by source start, with larger end first when starts tie. The result
also contains four arrays aligned by index with the declaration symbol table:
full range start/end and raw doc-comment start/length.

The CLI `--schema-version 3` serializes these arrays as a `nodes` table and
four extra fields on each symbol. Versions 1 and 2 keep their existing JSON
shape. Canonical declaration identity remains unchanged.

The compiler lexer owns doc-comment recognition. Consecutive `///` lines and
`/** ... */` comments attach only if the final comment line is immediately
above the declaration. A missing doc has start `-1` and length `0`. Raw spans
retain delimiters. The parser supplies the AST used by the build; analysis
does not parse the source through a separate grammar.

## Limits

Declaration nodes are not present in the internal AST, so full declaration
ranges live on symbols. Recovery can leave orphan nodes and bounds a damaged
node to what the parser recognized. Node capture currently rescans tokens;
indexing is a later phase. This schema does not resolve names or types.

## Gate

`make bootstrap-analysis-syntax MOIL="$MOIL_PREDECESSOR"` compares exact JSON
for nested declarations and blocks, match/array syntax and incomplete code.
The predecessor binary is supplied from an authorized Git checkout.
