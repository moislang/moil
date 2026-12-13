# SPEC-0004: Compiler analysis recovery and diagnostic tables

- Status: Accepted, partially implemented; further semantic collection and related
  span producers remain open.
- Contract: schema 2 of `mois.compiler.analysis` for editor consumers.

## Data contract

`AnalysisResult` preserves the version 1 token, declaration symbol and
canonical identity tables. Its diagnostic arrays have one entry per reported
error or warning: code, severity, message, UTF-8 byte start and exclusive end,
and one-based line. `relatedDiagnosticIndexes`, `relatedMessages`,
`relatedStarts` and `relatedEnds` are parallel arrays for optional secondary
spans. Schema 2 serializes them as `relatedDiagnostics`.

`AnalysisApi.analyzeAtPathWithLimit` accepts a positive maximum; a
nonpositive value selects 100. The collector preserves source order and
returns at most that many entries. A result has error status when any error is
present. `moil analyze` keeps schema 1 as its default; `--schema-version 2`
selects the expanded response. The build path retains its first-error exit.

## Recovery

Analysis uses the compiler lexer and parser. On an invalid lexical byte, it
records the error and resumes scanning, then parses the valid tokens to retain
recoverable declarations. On parser failure, it records an
internal error node, then seeks `;`, `}`, EOF or the next declaration or
statement start at the current brace depth. The loop must consume input or
stop at EOF. Code depending on an incomplete node is not checked; intact
later declarations remain available to analysis. Independent borrow and
emission-time semantic errors in separate functions can be collected without
aborting the whole pass. Partial bytecode for a failed function is discarded
in analysis mode.

Schema 2 does not expose AST nodes. Schema 3 does, including recovery node
kind `37`. This spec does not yet collect all
semantic errors, and `relatedDiagnostics` is empty until checks provide
secondary spans. More specific parser messages are available for expected
identifiers and selected delimiters; other diagnostic text remains generic.
A warning does not set error status.

## Acceptance

- `bootstrap-analysis-recovery` checks two parser errors with a limit of two,
  two lexical errors, an unfinished expression and block at EOF, two
  independent borrow errors, two independent emission-time semantic errors,
  and an accepted source. It compares CLI schema 2
  output byte for byte with a checked-in expected JSON fixture.
- `bootstrap-analysis-identity` continues to check canonical symbol identity.
- The predecessor and self-host gates must be reported individually; a syntax
  check alone does not prove self-host or native fixed point.
