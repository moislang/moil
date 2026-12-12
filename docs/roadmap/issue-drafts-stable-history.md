# Historical GitHub issue drafts: verified work on 2026-12-12

Each heading below is a separate GitHub issue title, followed by its complete
draft body. These issues record work performed on 2026-12-12 and must not be
presented as if GitHub issues existed on that date. GitHub assigns the real
`created_at` timestamp when an issue is published; it cannot be backdated.
The referenced commits are local and had not been pushed when these drafts
were prepared. Keep the issues open until those commits are published and the
corresponding remote checks have passed. Later work remains tracked in the
stable release parent and subissues.

## [history: 2026-12-12] Add schema 2 recovery and multiple diagnostics

**Work date:** 2026-12-12. This issue is a retrospective work record. Its
GitHub creation timestamp will be the actual publication time.

### Completed locally

- Analysis recovers lexical and syntax errors and exposes schema 2 diagnostic
  code, severity, message, UTF-8 byte start/end, one-based line and a related
  diagnostic table, with a configurable result limit.
- Independent errors in different functions can be collected during analysis;
  the ordinary build still stops at its first error.
- The CLI defaults to schema 1 and accepts explicit schema 2 selection.

### Verification

- Local commits: `08d7fb3`, `15510aa`.
- `bootstrap-check`, `bootstrap-analysis-identity`,
  `bootstrap-analysis-recovery`, `bootstrap-fixed-point` and
  `bootstrap-native-self` passed in the documented local snapshot.
- The lexical fixture with source bytes `#\n@\n` produced two `MOISL1001`
  diagnostics at `0..1` and `2..3`; expected schema 2 JSON was compared byte
  for byte. A separate fixture collected `MOISL4001` and `MOISL4005` from
  different functions.

### Remaining work

- Populate secondary locations, replace generic messages where case facts
  exist, report warnings alongside errors, and collect independent semantic
  errors within one function. Track these in A1 and its subissues.
- Close this historical issue only after the commits are published and remote
  gates pass.

## [history: 2026-12-12] Expose schema 3 syntax ranges and documentation

**Work date:** 2026-12-12. This issue is retrospective; GitHub will show the
actual creation date.

### Completed locally

- `AnalysisSyntax` exposes node kind, start, end, parent, first child and next
  sibling in parallel arrays.
- Declaration symbols expose full ranges as well as name spans; adjacent doc
  comments expose raw text spans.
- Schema 3 builds on schema 2 while the CLI retains the older schemas.
- Fixtures cover nested declarations and docs, array/match syntax and
  incomplete source with two diagnostics and recovery nodes.

### Verification

- Local commit: `adbfeb0`.
- `bootstrap-analysis-syntax` compared three complete JSON results byte for
  byte. `bootstrap-check`, `bootstrap-analysis-identity`,
  `bootstrap-analysis-recovery`, `bootstrap-fixed-point` and
  `bootstrap-native-self` passed in the recorded snapshot.
- SnBC fixed-point SHA-256:
  `46e1fa7a08a4b3af6c91d6c07a5bdc3e1b4a52c6872d3f5d21d45b01247286c7`.
  Three native assemblies matched SHA-256
  `ee7d1cddeefee1e77dff7a36af5f68ef450e85a86ae3f10f319e6cbe8c6e3bc1`.

### Remaining work

- Add declaration nodes and precise malformed-source ranges. Complete A2
  before treating selection and folding support as stable.
- Close this historical issue only after the commit is published and remote
  gates pass.

## [history: 2026-12-12] Preview schema 4 names, types and source indexes

**Work date:** 2026-12-12. GitHub `created_at` will be the real publication
timestamp.

### Completed locally

- Schema 4 exposes lexical scopes, `let`/`var` and parameter symbols, and
  direct read/write/call uses. Ambiguous global uses have target `-1`.
- A standalone `AnalysisNames.visibleAt` query handles shadowing and source
  order. A type preview captures functions, parameters, fields and locals;
  `typeTextBytes` returns UTF-8 bytes on a standalone type object.
- A conservative standalone `AnalysisTypes.typeAt` proves selected expression
  and incomplete receiver types and returns unknown when binding proof fails.
  It is not yet a result-level public query.
- Line starts and offset-to-token indexes are built once; warning span lookup
  uses binary search over ordered token lines.

### Verification

- Local commits: `967777c`, `285ac0e`, `0c8eb95`, `9f54d3b`, `40e47ca`.
- `bootstrap-analysis-names`, `bootstrap-analysis-visible-at`,
  `bootstrap-analysis-types`, `bootstrap-analysis-type-at` and
  `bootstrap-analysis-index` passed with in-process fixtures; legacy schema
  gates also passed in the documented snapshots.
- The integrated standalone `typeAt` snapshot passed `bootstrap-check`,
  `bootstrap-analysis-identity`, `bootstrap-analysis-recovery`,
  `bootstrap-analysis-syntax`, `bootstrap-analysis-names`,
  `bootstrap-fixed-point` and `bootstrap-native-self`. SnBC stages matched
  SHA-256 `054a580abc5603762e1f7ce472a2f20c2f585ac2380fc7210ecc9d8879e1c800`;
  three native assemblies matched SHA-256
  `c43b8afb5bdd31a109f692746d6d652f50256681c0104e7b9c701e7bc64242d6`.

### Remaining work

- A3, A4 and A6 remain partial: type/member/import uses, `for`/`match`
  bindings, trait/interface links, public result-level queries, complete
  expression typing, `membersOf`, project caching and single-file
  reanalysis are open.
- Close this historical issue only after the commits are published and remote
  gates pass.

## [history: 2026-12-12] Prepare file units, typed negation and decimal arithmetic

**Work date:** 2026-12-12. This issue will retain the actual GitHub creation
timestamp.

### Completed locally

- `ProjectResolver` exposes per-file units with exact bytes, path, package
  and import spans; import bindings refer to target file indexes in source
  order.
- Typed CFG represents signed integer negation with operand validation and
  SnBC emission. A boolean operand produces `MOISL4009`.
- `Decimal` and `UnsignedDecimal` align coefficients at mixed scales and
  support `divideToScale` with truncation toward zero and invalid zero divisor.

### Verification

- Local commits: `44343ab`, `2f8991c`, `101e910`, `bdead51`, `9834be1`.
- Unit/binding, typed negation and decimal fixtures returned expected status
  42. The isolated snapshots documented in `docs/roadmap/evidence.md` passed
  `bootstrap-check`, `bootstrap-fixed-point` and `bootstrap-native-self` where
  applicable. The negation fixture compared VM, reference compiler and native
  execution.

### Remaining work

- The project build still joins source units. An in-process `analyzeProject`
  requires removal of temporary-file path conversion. Typed IR still has a
  direct-emission fallback; native codegen still translates SnBC. Decimal
  needs rounding contexts, parsing and formatting. Track these in C1, C3,
  C5 and A5.
- Close this historical issue only after publication and remote validation.

## [history: 2026-12-12] Add differential corpus and clean-clone comparison

**Work date:** 2026-12-12. The GitHub issue must show its real creation time.

### Completed locally

- A versioned differential harness records Git provenance, source/compiler/
  artifact hashes, sizes, timing samples and peak RSS of the direct process.
- The corpus has 31 cases: 14 execution parity cases, 16 rejection cases and
  one versioned known divergence.
- A clean-clone script builds two detached clones of one Git revision, runs
  bootstrap, fixed-point and native self-host gates in each, and compares
  five artifacts within and between clones.

### Verification

- Local commits: `9dd8c73`, `72cae67`, `04eb009`, `290105c`.
- Two clean clones of `967777c` produced identical SnBC SHA-256
  `9c3e1dd32d745286d4bcf9866ecff25a997a94efcc4945d51b25dbfd9adc88d6`
  and native assembly SHA-256
  `b6af374bb4f862fd800b8b4d20d83c654011f49bc894bfa5ebe0fbc5816ba0e0`.
- The report explicitly records `independentDdc: false`.

### Remaining work

- The measured corpus used development checkouts and does not establish a
  clean baseline or regression thresholds. The corpus needs broad language
  coverage. The two clones used the same host and predecessor; an independent
  DDC root remains to be established. Track these in C9 and C10.
- Close this historical issue only after the commits are published and the
  remote validation is recorded.
