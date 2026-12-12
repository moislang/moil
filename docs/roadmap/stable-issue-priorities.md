# Stable release issue order and project field proposal

Planning snapshot: 2026-12-12. IDs refer to the English issue drafts in this
directory, not GitHub numbers. `Estimate` is a **relative point estimate** for
planning; it is not a duration or a delivery promise. `Size` is an epic-level
rough cut. Replace these values with the project's actual field options when
publishing. All entries start in Backlog until implementation begins.

## Ordering rules

- **P0 / Urgent:** unlocks the critical path or defines the release contract.
  Work in the first available iteration.
- **P1 / High:** required for v1 after its prerequisites; schedule once the
  preceding gate is green.
- **P2 / Normal:** release qualification or a feature whose inclusion still
  depends on R1.2. It does not mean optional once selected for v1.
- Set a child issue's priority and urgency from its own dependency position.
  The first unblocker within a parent may be P0 even when the parent is P1.
  Do not put every child into one iteration just because its parent belongs to
  that iteration.
- A GitHub “blocked by” relationship means the predecessor's **acceptance
  gate** must pass before the dependent can close. Preparatory work may run in
  parallel. Add the inverse “blocking” relationship on the predecessor.
- Avoid parent-level A3/A5 and C2/C4 cycles. Use the child-level edges below
  for those crossings.

## Parent issues

| Order | ID | Priority | Urgency | Size | Estimate | Earliest wave | Blocked by (for closure) | Directly blocks |
|---:|---|---|---|---|---:|---|---|---|
| 1 | R1 | P0 | Urgent | L | 13 | W0 | C2/A1 diagnostics for R1.4 | R1.2 scope gate unblocks selected feature contracts |
| 2 | C1 | P0 | Urgent | XL | 21 | W1 | R1.2, C1.1→C1.4 internal | C2, A5, C3 |
| 3 | A1 | P0 | High | L | 13 | W1 | C2.4 for full semantic diagnostics | A2, AR |
| 4 | A2 | P1 | High | M | 8 | W1 | A1.1 | A3, AR |
| 5 | C2 | P0 | Urgent | XL | 21 | W2 | C1; C4.1/C5.1/C7.1 only for corresponding feature rules | C3, A4, C4, C5, C7 |
| 6 | A5 | P0 | High | XL | 21 | W2 | C1, A5.1 | A3, A6, AR |
| 7 | C4 | P1 | High | XL | 21 | W3 | C2 core, C4.1 before dispatch | C3, A4, R2 |
| 8 | C5 | P1 | High | XL | 21 | W3 | C2 core for typing; C3 core for lowering | C3, C8, R2 |
| 9 | C7 | P1 | High | XL | 21 | W3 | C2 core; C3 verifier for runtime effects | C3, C8 |
| 10 | C3 | P0 | High | XL | 34 | W3 | C2, C4/C5/C7 feature contracts | C8, C6, C9 |
| 11 | A4 | P1 | High | XL | 21 | W3 | C2 typing, C4 generics, A3.1 local scopes | A3 member resolution, AR |
| 12 | A3 | P1 | High | XL | 21 | W3 | A4 member types, A5 project imports for final cross-file resolution | AR |
| 13 | C6 | P2 | Normal | L | 13 | W4 | R1.2 v1 inclusion, C2, C3 | R5 if selected for v1 |
| 14 | C8 | P1 | High | XL | 21 | W4 | C3, C5 numeric ABI, C7 ownership effects | C9, C10, R4 |
| 15 | R2 | P1 | High | XL | 21 | W4 | R1.2, C1, C4; C5/C6 as selected | R3, R5, R6 |
| 16 | R3 | P1 | High | L | 13 | W4 | C1, A5, R1 compatibility contract | R4, R5, R6 |
| 17 | A6 | P1 | Normal | L | 13 | W4 | A5 project graph, A3/A4 query data | AR, R3 |
| 18 | C10 | P1 | High | L | 13 | W4 | C3 and supported C8 targets for release baseline | R5 |
| 19 | C9 | P1 | High | L | 13 | W5 | C3, supported C8 target artifacts, clean revision | R5, R4 provenance |
| 20 | AR | P1 | High | L | 13 | W5 | A1–A6 and C1–C4 contracts | R3.3, R5 |
| 21 | R4 | P1 | High | L | 13 | W5 | R1 target matrix, R3 CLI, C8 qualified targets | R6 |
| 22 | R5 | P0 | High | XL | 21 | W5 | C9, C10, AR, R2–R4, selected C6 | R6.4 |
| 23 | R6 | P1 | High | L | 13 | W6 | R1–R5 and v1 candidate evidence | Stable tag |

These estimates are deliberately coarse. Sum of parent estimates must not be
interpreted as a calendar forecast: several tracks can proceed in parallel,
and R1.2 can defer selected features without claiming them stable.

## Visual release roadmap

The waves are ordering buckets, not release dates. The first issue in each
wave supplies the contract or evidence needed by later work. Preparation can
overlap; a native GitHub `blocked by` edge applies to the acceptance gate of
the specific child issue. The Project's two-week iterations can display these
waves without treating the dates as delivery commitments.

```mermaid
flowchart LR
    W0["W0 · Scope\nR1.2 support matrix"]
    W1["W1 · Files and recovery\nC1 · A1 · A2"]
    W2["W2 · Semantics and projects\nC2 · A5"]
    W3["W3 · Language and typed IR\nC4 · C5 · C7 · C3 · A3 · A4"]
    W4["W4 · Libraries and targets\nC6 if selected · C8 · R2 · R3 · A6 · C10"]
    W5["W5 · Proof and qualification\nC9 · AR · R4 · R5"]
    W6["W6 · Release decision\nR6"]
    W0 --> W1 --> W2 --> W3 --> W4 --> W5 --> W6
```

The six GitHub coordination issues connect this summary to every epic and its
native subissue tree. `Priority` below is the planning rank; the GitHub issue
Priority field records the separate urgency value. Sizes are relative scopes,
not durations.

| Order | Coordination issue | Priority | Urgency | Size | Main iteration |
| ---: | --- | --- | --- | --- | --- |
| 1 | [File units, imports and visibility](https://github.com/moislang/moil/issues/145) | P0 | Urgent | XL | I2; C1.1 starts in I1 |
| 2 | [Semantics and diagnostics](https://github.com/moislang/moil/issues/146) | P0 | Urgent | XL | I2 |
| 3 | [Verified typed IR](https://github.com/moislang/moil/issues/147) | P0 | Urgent | XL | I3; C3.1 starts in I1 |
| 4 | [Selected v1 language contracts](https://github.com/moislang/moil/issues/148) | P1 | High | XL | I3; contract work starts in I1 |
| 5 | [Libraries, project, CLI and editor API](https://github.com/moislang/moil/issues/149) | P1 | High | XL | I4; selected library work starts in I3 |
| 6 | [Portability, reproducibility and release quality](https://github.com/moislang/moil/issues/150) | P0 | High | XL | I5; candidate verdict is I6 |

All 23 C/A/R epics have exactly one of these six coordination issues as a
native parent. The five retrospective records are attached as completed-work
context; the agent workflow issue is attached to release governance. Their
dates are evidence dates, not backdated GitHub creation timestamps.

| Wave | First closure gate | Work that can start in parallel | Exit evidence |
| --- | --- | --- | --- |
| W0 | R1.2 stable/preview/deferred matrix | R1.1 specification inventory; C3.1 IR coverage inventory | Every advertised feature and target has a status. |
| W1 | C1.1 file identity; A1.1 recovery | C1.2 imports; A1.2 diagnostics; A2 syntax | Two-file and incomplete-source fixtures retain local spans. |
| W2 | C1.3 file-unit build; C2.1 names/types; A5.1 in-memory conversion | C2.2 compatibility; A5.2–A5.4 project API | Build and editor analysis share file and symbol identity. |
| W3 | C4.1 coherence; C5.1 numeric rules; C7.1 ownership rules | C3 typed lowering; A3/A4 editor resolution | Accepted constructs have checked semantics and verified IR. |
| W4 | C3.4 direct backend IR; C8 target ABI | Selected standard-library packages; CLI/project contract; A6 indexes; C10 corpus | Supported hosts run the same specified behavior. |
| W5 | C9 independent DDC root; AR integrated API | R4 artifacts; R5 release gates | Reproducibility, editor, artifact, and regression evidence is recorded. |
| W6 | R6.4 candidate verdict | Documentation and maintenance handoff | Stable tag only after every selected gate closes. |

Use the child-level graph below as the authoritative dependency list. Parent
issues summarize work and should not acquire blocker edges that form cycles.

## Child-level blocker edges on the critical path

The arrow means “left blocks right.” Create GitHub dependency relationships
in this direction. Parent/subissue membership is separate from blocking.

```text
R1.2 → C1.1 → C1.2 → C1.3 → C1.4
C1.2 → A5.2 → A5.3 → A6.3 → A6.4
A5.1 → A5.2
C1.3 → C2.1 → C2.2 → C2.3 → C2.4 → C3.2 → C3.3 → C3.4
C3.1 → C3.2
C4.1 → C4.2 → C4.3 → C4.4
C5.1 → C5.2; C5.1 → C5.3 → C5.4
C7.1 → C7.2 → C7.3 → C7.4
C4.3 → C3.2; C5.1 → C3.2; C7.2 → C3.3
A1.1 → A2.1 → A2.2 → A2.3
C2.4 → A1.3; C2.2 → A4.2; A3.1 → A4.2
A4.2 → A3.2; A5.3 → A3.2; A3.2 → A3.3
A4.1 → A4.2 → A4.3 → A4.4
A5.3 → A6.3; A3.2 → A6.2
C3.4 → C8.1 → C8.2 → C8.4
C9.2 → C9.1 → C9.3 → C9.4
C3.4 → C9.3
C8.4 → C10.4; C10.1 → C10.2 → C10.3 → C10.4
R1.1 → R1.3; R1.2 → R2.1; R2.4 → R3.3
AR → R3.3; R3.3 → R4.1; R4.3 → R5.1
C9.4 → R5.3; C10.4 → R5.2; R5.1 → R6.4
```

Do not create native parent-level blockers from R1 to C2 or C6: R1.4 consumes
their diagnostic evidence and would form a cycle. R1.2 is the early scope gate.
Likewise, dependencies between C2/C3 and C4/C5/C7 belong to the specific
children above, not bidirectional parent relationships.

`C5.1` supplies the numeric rules needed by the complete IR; floating-point
lowering can land in parallel slices before the full C3.2 gate. The
`C8.2 → C8.4` edge applies only if Linux AArch64 is advertised
as stable in v1; other targets follow their own `C8.3` acceptance gate. For
annotation processors, `R1.2 → C6.1 → C6.2 → C6.3 → C6.4` applies if processors
are included in v1; otherwise label the API preview/deferred and keep the
stable export surface clean.

## Suggested first iteration

1. R1.1 and R1.2: freeze the normative scope and target matrix.
2. A5.1: remove the temporary-file conversion through an in-memory ABI.
3. C1.1 and C1.2: file identity and import/visibility resolution.
4. A1.1 and A1.2: incomplete-source recovery and precise related diagnostics.
5. C3.1: publish the accepted-construct IR coverage matrix.
6. C9.1 and C10.1: start clean provenance and corpus expansion in parallel.

Do not assign a milestone until the project has a matching v1 milestone. If
the project has no configured iteration covering these tasks, leave Iteration
unset and use the wave in the issue body. Do not invent a milestone or a
project field option to satisfy the planning table.
