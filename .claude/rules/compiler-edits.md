# Compiler edits

- The C toolchain stays read-only. Implement the change in the Mois compiler in this checkout, as required by `.claude/rules/architecture.md`.
- Read `docs/architecture/overview.md` for directory ownership and the `compileScopedSource` order. `bootstrap/compiler-modules.list` is the file inventory.
- A new `bootstrap/src` directory needs a row in that ownership table. `python3 scripts/check-compiler-docs.py` fails when the table and the tree disagree.
- While `moil build` v0.3.0 is the root, follow ADR-0007 decision 3: constructors, methods only on locals, parameters, or siblings, no static methods, no array-builtin method names, and no array shared by two fields.
- Do not add a language feature the predecessor cannot compile. Probe `moil` and record the result in `docs/roadmap/evidence.md`.
- Build diagnostic codes live in `docs/roadmap/diagnostics.md`. Do not copy that table into a skill.
- Self-host, fixed point, reproducibility, and DDC stay separate claims. `make bootstrap-fixed-point` is SnBC equality through `moil run-mlbc`, not DDC.
