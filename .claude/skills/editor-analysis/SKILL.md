---
name: editor-analysis
description: Change the compiler analysis API or build an editor consumer such as an LSP. Use when the task mentions moil analyze, AnalysisApi, schema versions, diagnostics for editors, go to definition, hover, completions, or a language server.
---

# Editor analysis

The schema, CLI, and in-process limits live in `docs/architecture/compiler-analysis-api.md`. Do not copy token kinds, symbol kinds, or JSON examples into another file.

## Procedure

1. Read that document and the open analysis issues it depends on (the A-series, including #96 and #127). Implement only the issue assigned for this change.
2. Call `AnalysisApi.analyze`, `analyzeAtPath`, or `analyzeAtPathWithLimit` in this checkout's Mois compiler. Do not write a second lexer or parser, and do not change the C toolchain.
3. Offsets in the API are zero-based UTF-8 bytes. Convert to the editor's encoding at the boundary. LSP positions are UTF-16.
4. While `moil build` v0.3.0 is the root, do not call a method on a field. Copy `result.syntax`, `result.names`, or `result.types` into a local before calling `tokenAt`, `visibleAt`, `typeAt`, or `typeTextBytes`.
5. A new JSON field needs a new `schemaVersion`, an update only in the analysis document, and a byte-compared fixture under `bootstrap/fixtures/expected/`.
6. Run the matching gate: `make bootstrap-analysis-recovery`, `bootstrap-analysis-syntax`, `bootstrap-analysis-names`, `bootstrap-analysis-visible-at`, `bootstrap-analysis-types`, `bootstrap-analysis-type-at`, or `bootstrap-analysis-index`.

## Do not claim

- `analyzeProject`, `membersOf`, result-level `typeAt` or `visibleAt`, or a non-empty `relatedDiagnostics` array. Those remain open.
- That every JSON diagnostic code matches the build `MOISL` text. The analysis document lists the phases JSON reports as `3001`.
- That node kinds are a stable public enum beyond the parser `nk` values named in the analysis document.
