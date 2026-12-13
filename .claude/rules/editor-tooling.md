# Editor and LSP work

- Consume `AnalysisApi` or `moil analyze` from the Mois compiler in this checkout. Do not keep a second parser, and do not change the C toolchain.
- The JSON contract is `docs/architecture/compiler-analysis-api.md`. Follow `.claude/skills/editor-analysis/SKILL.md` before changing it.
- Spans are zero-based UTF-8 bytes. Convert to UTF-16 at an LSP boundary.
- Do not call a method on `result.syntax`, `result.names`, or `result.types`. Copy the object to a local first.
- Unimplemented queries stay on their open issues: project analysis, `membersOf`, and result-level `typeAt` / `visibleAt`.
