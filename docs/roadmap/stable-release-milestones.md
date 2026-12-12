# Proposed GitHub milestones for the first stable Mois release

This is a planning map for the issue trees in
[compiler](issue-drafts-stable-compiler.md),
[analysis](issue-drafts-stable-analysis.md) and
[release qualification](issue-drafts-stable-release.md). The names below are
proposed GitHub milestones, not claims that they already exist. The ordering
records dependencies. It does not set calendar dates or promise a release date;
the development roadmap requires measurements before estimates or dates become
release commitments. Historical work issues record local evidence and do not
close a milestone by themselves.

| Order | Proposed milestone | Issue groups | Exit evidence |
| --- | --- | --- | --- |
| 1 | `Mois v1 / 1 — Contract and scope` | R1; contract children C4.1, C5.1, C6.1, C7.1, C9.2; A1/A2 contract decisions | Normative v1 language and target matrix, public compatibility policy, diagnostic rules, explicit stable/preview/deferred status for every planned feature. |
| 2 | `Mois v1 / 2 — File and semantic foundation` | C1, C2; A1, A2, A3 local bindings, A5.1–A5.2 | Per-file compilation without source join; imports and visibility; semantic errors before emission; source-local spans and usable recovery. |
| 3 | `Mois v1 / 3 — Typed execution and runtime` | C3, C4, C5, C6, C7; R2 implementation children | Every advertised stable construct reaches verified typed IR and qualified backends; generics/traits, numerics, annotation processors and ownership obey their frozen v1 contracts; selected library domains pass cross-backend fixtures. |
| 4 | `Mois v1 / 4 — Editor and project contract` | A3–A6, AR; R3 | In-process file-aware analysis, resolved uses and types, incremental equivalence, stable CLI/project formats, and a consumer-driven editor API gate. |
| 5 | `Mois v1 / 5 — Platforms and trust` | C8–C10; R4; R5 | Every advertised target compiles, links and runs the published matrix; reproducible clean builds, independent DDC verdict, differential corpus and measured benchmark baseline; installable artifacts with provenance. |
| 6 | `Mois v1 / 6 — Release candidate` | R6 and remaining R1–R5 parent gates | User guide, migration and maintenance policy, tagged candidate, complete gate manifest, hashes and a written pass/fail verdict. |

## Assigning issues

- Put each child in the milestone where its acceptance gate first becomes
  mandatory. A parent may span several milestones: assign it to the last
  milestone required for its own closure and keep its earlier children in their
  earlier milestones. For example C4.1 belongs to milestone 1, while C4 and
  C4.2–C4.4 belong to milestone 3.
- R1.2 freezes what is stable in v1 before final assignment. If it explicitly
  defers a planned feature, keep its issue visible outside the v1 milestone and
  exclude it from stable exports and claims; do not silently mark it complete.
- Put the five retrospective work issues outside these release milestones.
  Their work date is in each issue; GitHub's actual creation date remains real.

## Iteration proposal

Use the project's Iteration field for near-term, bounded execution only. The
sequence below is a suggested work order if matching iterations are available;
it is not a schedule. Do not create dates or assign an issue to an unavailable
iteration by guesswork.

| Iteration order | First actionable work | Dependency gate |
| --- | --- | --- |
| I1 — Contracts and unblockers | R1.1–R1.3, A5.1, C1.1, C4.1, C5.1, C6.1, C7.1, C9.2 | Freeze v1 status and remove the in-memory path/text blocker. |
| I2 — Project and semantics | C1.2–C1.4, C2.1–C2.4, A1.1–A1.3, A2.1–A2.3 | Per-file self-build and semantics before emission. |
| I3 — Typed execution | C3, C4.2–C4.4, C5.2–C5.4, C6.2–C6.4, C7.2–C7.4, R2 | Verified IR and selected v1 runtime/library behavior. |
| I4 — Tooling and projects | A3–A6, AR, R3 | Editor consumer and clean/incremental analysis equivalence. |
| I5 — Qualification | C8–C10, R4–R5 | Target, reproducibility, benchmark and artifact gates. |
| I6 — Candidate | R6 | Publish the complete candidate verdict. |

The actual Iteration field may have fixed date ranges. Assign only an issue
whose planned work fits an existing range and whose prerequisites are ready;
leave later issues unassigned until the project schedule is set.

## Completion rule

A milestone closes only after every stable-scope child assigned to it has its
positive and negative fixtures, required integrated gates, exact Git revision,
observed output and limitations in `evidence.md`. A parent closes only after
all of its required children and its own integrated gate pass. A local commit,
an issue check box, a passing isolated fixture or a self-hosted fixed point
alone does not establish the stable release. The final candidate requires the
whole frozen v1 support matrix and explicit independent DDC verdict, with
unsupported or deferred capabilities labelled as such.
