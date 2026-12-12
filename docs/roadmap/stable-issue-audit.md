# Stable release issue inventory audit

Audited against the committed English drafts on 2026-12-12. Planning keys are
not GitHub issue numbers. A parent is a tracking issue; a child is a separate
GitHub issue linked with the native sub-issue relationship.

| Workstream | Parents | Subissues | Total |
| --- | ---: | ---: | ---: |
| Compiler C1–C10 | 10 | 40 | 50 |
| Analysis A1–A6 and AR | 7 | 22 | 29 |
| Release R1–R6 | 6 | 21 | 27 |
| **Remaining-work tree** | **23** | **83** | **106** |
| Retrospective work records | 5 | 0 | 5 |
| **All drafts** | **28** | **83** | **111** |

## Publication sequence

1. Create and verify every parent with its stable planning key. Publish the
   five retrospective records with the actual GitHub creation time and the
   earlier work date in title/body. Link the historical records to their
   continuation issues where useful; never treat them as release blockers.
2. Create each child through its parent’s **Create sub-issue** control, then
   verify the parent displays the linked child. Use the exact title/body from
   the English draft. Keep children in numbered order inside each parent.
3. Add cross-parent `blocked by`/`blocking` relationships only at the most
   specific child level. An epic’s summary of feature contracts is not itself
   a hard dependency on a later implementation epic. Record explicit
   prerequisites in the child body and relationship UI.
4. Fill project fields and milestone after creation; inspect available project
   values first. Keep priority, urgency, size, estimate and iteration choices
   consistent with the ordered issue map. Verify the resulting metadata and
   relationship on the issue page.
5. Close children only after their own fixtures and gates pass. Close a parent
   after every child and its integrated gate pass. R6.4 is the final release
   candidate verdict, after the selected feature, target and quality gates.

## Dependency cycles to avoid

- C2’s parent says it needs C4/C5/C7 feature rules, while C4’s parent says it
  depends on C1–C3 and C5/C7 children depend on C2/C3. A hard parent-level
  edge would create a cycle. Start C2.1–C2.3 for the current language, add
  feature-specific semantic checks when C4/C5/C7 expand the accepted subset,
  and finish C2.4 after those checks. C3.1 can inventory IR coverage early;
  C3.2–C3.4 follow the relevant checked constructs. Do not mark the entire C2
  or C3 epic as a prerequisite for every feature-design child.
- A3’s parent needs A4 for type-directed members, while A4’s parent needs A3
  for scope and member resolution. Start A3.1 and A3.4 with existing local
  facts, then A4.1/A4.2, then the member portion of A3.2 and A4.3. Add A5
  cross-file edges afterward. Avoid hard A3 ↔ A4 parent relationships.
- R1.2 (v1 scope and target matrix) is an early decision gate. Do not require
  all R1 children to close before starting selected compiler or library work.
  R1.4 (diagnostic freeze) closes after C2 and A1; R6.4 closes last.

## Scope overlaps to resolve in issue bodies

- C4.4 and R2.1 both say “migrate collections to generic APIs.” Let C4.4 own
  compiler-enabling type preservation and the first generic collection
  migration. Let R2.1 own the public collection contract, package coverage,
  ownership semantics and v1 compatibility fixtures; link it as blocked by
  C4.3/C4.4. Avoid two issues independently changing the same collection API.
- C10.2/C10.3 own the benchmark harness and thresholds; R5.2 owns CI adoption
  and the release candidate decision based on that evidence. C9 owns the DDC
  design, independent root and two-chain comparison; R5.3 owns the release
  gate that consumes C9’s recorded verdict.
- C1 owns per-file compilation and import semantics; A5 owns the in-process
  project analysis data contract. R3.2 owns the public manifest/dependency
  compatibility contract. A5.1’s in-memory text/path conversion may land
  before C1’s file-unit compilation and should not wait on the C1 parent.
- R3.3 is a consumer qualification issue and should use A1–A6 results, not
  reimplement their data model. AR is the analysis API’s integrated gate, not
  a replacement for R3.3’s editor-consumer proof.

The release scope remains conditional on R1.2. Advanced runtime and library
domains that are classified as deferred should not block the first stable
release, but their absence must be explicit in the support matrix.
