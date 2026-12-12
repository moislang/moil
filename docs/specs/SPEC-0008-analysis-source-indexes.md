# SPEC-0008: source indexes preview

`AnalysisSyntax` stores two parallel lookup structures built once during
analysis: `lineStarts` and `offsetTokens`. The first maps one-based source
lines to zero-based UTF-8 byte starts. The second maps each source byte to a
covering token index, with `-1` for gaps, plus an EOF entry. Standalone
queries return a line start/end or token in constant time and return `-1`
outside the indexed range.

The index does not alter CLI schemas 1 through 4. Warning span lookup inside
`AnalysisResult` now uses binary search over ordered token lines. The
predecessor cannot call methods through `AnalysisResult.syntax`; an in-process
result-level facade remains pending. Index memory grows with source bytes.
Project snapshots, content hashes and incremental one-file replacement are
outside this slice.

`make bootstrap-analysis-index MOIL="$MOIL_PREDECESSOR"` checks UTF-8 offsets,
line ends, whitespace, EOF and out-of-range queries. The predecessor is
supplied from an authorized Git checkout.
