---
name: compiler-frontend
description: Design or implement a lexer, parser, AST and diagnostics compatible with the Moislang language.
---

# Compiler frontend

## Principles

- The executable specification of the reference compiler is observed through fixtures, without editing `../moisc`.
- Keep lexer and parser functions separate from emission. Errors keep a code, a span, and the source position. The diagnostics and analysis gates lock that behavior.
- Keep determinism and UTF-8/byte behavior as measured in the specification.
- The parser uses a simple technique that fits the stage's subset; do not introduce a framework/generator without justification.
- Frontend source must stay inside the subset the predecessor can compile.

## Current anchors

- Code: `bootstrap/src/frontend/Lex.moi`, `Parse.moi`, `ParseDecl.moi`, `ScopeParse.moi`. Tokens and the statement/expression tree are parallel arrays on `CompilerState` in `bootstrap/src/core/Unit.moi`. Declarations are separate arrays, not nodes.
- Order: `compileScopedSource` calls `lexAll`, then `parseFile`, then `checkAmbiguousCalls`.
- Token kind numbers and analysis JSON live only in `docs/architecture/compiler-analysis-api.md`.
- Build diagnostic text lives only in `docs/roadmap/diagnostics.md` and `DiagnosticFormatter.moi`.
- SnBC emission is `emitUnit` in `bootstrap/src/codegen/EmitStmt.moi`.
- Gates: `make bootstrap-diagnostics` and `make bootstrap-analysis-recovery`. There is no lexer-only target.

## Procedure

1. Define tokens, escapes, comments, precedence, associativity, error recovery and the minimal AST.
2. Create boundary fixtures: empty input, end of file, unicode, invalid tokens, precedence and nesting.
3. Compare lex/parse/dump and diagnostics with the reference; classify differences before changing the contract.
4. Only then expand to declarations, types, patterns, modules or contextual syntax.
5. Record language changes in the subset matrix and apply the bootstrap gate.

## Review

Check escapes, numeric overflow, offsets, stable messages, recovery after errors and whether fixtures cover valid and invalid parses.
