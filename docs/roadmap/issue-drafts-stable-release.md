# Stable release issue drafts: language contract and delivery

These are proposed GitHub issue bodies, written in English for the first stable
Mois language release. Each `R` heading is a parent issue; each numbered `R.x`
heading is a separate subissue to link to that parent after publication. The
current evidence is taken from `docs/roadmap/{subset,maturity,stages,evidence}.md`,
`docs/specs/SPEC-0003-standard-library-domains.md`, and the existing release
workflows. A draft is not a claim that a feature works or that an issue exists
on GitHub. All changes to compiler, runtime and library code must be written in
Mois and be accepted by the previous compiler stage. New properties, variables,
arguments and method parameters use camelCase. A release gate must record the
Git revision, command, result, artifact hashes and known limits.

## R1 parent — Define and freeze the first stable language contract

**Title:** `[stable] Define the first stable Mois language and compatibility contract`

**Current evidence:** `subset.md` lists an implemented bootstrap subset and
explicit gaps; `stages.md` calls full compatibility unproven. There is no
single versioned stable-language specification or declared compatibility
boundary for a first stable release.

**Scope:** Make stability a testable claim about syntax, semantics, standard
library, CLI and supported targets. The parent closes when R1.1–R1.4 are
complete and the release candidate matches the frozen contract.

### R1.1 subissue — Publish a normative, versioned language specification

**Title:** `[stable][spec] Publish the normative Mois v1 language specification`

**Implementation:** Inventory every accepted lexical, syntactic and semantic
construct; define grammar, evaluation order, scoping, imports, overloads,
generics, traits, numeric behavior, ownership and error behavior. Link each
rule to positive and negative fixtures and identify implementation-defined
limits. Assign a version to the specification and record decisions in ADRs
when behavior changes. Coordinate with compiler tracks C1–C7.

**Acceptance:** A reviewer can map every construct advertised as stable to a
normative rule, at least one positive and one negative fixture, and a gate. No
accepted construct is left with unspecified observable behavior. Changes to
the frozen v1 behavior require the documented compatibility process.

### R1.2 subissue — Decide which planned features ship in v1

**Title:** `[stable][scope] Freeze the v1 feature and target support matrix`

**Implementation:** Classify planned features and library domains as stable,
preview or deferred. Explicitly decide whether executable async/await,
threads/atomics, socket/HTTP APIs, exceptions and each native target belong
to v1; these are currently gated or incomplete in the roadmap. Distinguish
availability of the packaged CLI from support for native code generation on
that host. Publish the matrix in the user documentation and release archives.

**Acceptance:** Each public command, language construct, package and target
has one status and a testable minimum capability. Deferred features have a
diagnostic or documented absence and cannot be mistaken for stable support.

### R1.3 subissue — Define source and binary compatibility policy

**Title:** `[stable][compatibility] Define source, package, artifact and ABI compatibility`

**Implementation:** State which source programs and public library imports
must continue to compile within the v1 line; define versioning of SnBC,
native object/runtime ABI, project manifests, analysis schemas and diagnostic
codes. Specify the handling of old artifacts, unsupported future features and
minor/patch release changes. Keep compiler implementation details outside the
language compatibility promise.

**Acceptance:** Compatibility fixtures built by the first v1 candidate run or
fail with a specified diagnostic under the next candidate. The policy names
which formats are stable, versioned or explicitly internal and has migration
rules for each public breaking change.

### R1.4 subissue — Freeze diagnostics and error recovery contracts

**Title:** `[stable][diagnostics] Stabilize diagnostic codes, spans and build behavior`

**Implementation:** Complete compiler track C2 and analysis phase A1; define
code ownership, severity, primary/related spans, UTF-8 offset rules and
deterministic ordering. Preserve the normal build's first-error behavior and
the analysis API's bounded multi-diagnostic behavior. Publish expected
diagnostics for the rejection corpus.

**Acceptance:** All stable-language rejection fixtures report the specified
code and meaningful byte span; messages include relevant names/types where
known. The same invalid source produces deterministic output across repeated
runs and eligible targets. No semantic rejection first appears in codegen.

## R2 parent — Qualify the standard library for v1

**Title:** `[stable][library] Deliver a versioned and tested Mois standard library`

**Current evidence:** `bootstrap/library/` has algorithms, integer collection
aggregates, file I/O, a JSON writer, address helpers and assertions. SPEC-0003
gates generic collections on compiler support, JSON decoding on a token and
Unicode contract, and async/concurrency/network I/O on runtime primitives.
The currently staged root-compatible modules do not establish a complete
package import or API stability contract.

**Scope:** Close R2.1–R2.4 for packages selected by R1.2. A deferred package
need not be implemented for v1, but it must not appear as a stable API.

### R2.1 subissue — Migrate collections to typed generic APIs

**Title:** `[stable][library] Replace integer-only collections with generic collection contracts`

**Implementation:** After C4 establishes generic type identity, hash/equality
and dispatch rules, specify and implement type-safe array, map, set, queue,
stack, heap and tree APIs. Define ownership of elements, iteration, empty
results, mutation during iteration and key equality. Keep each public type in
its package-matching source file; migrate compiler clients through package
imports after C1.

**Acceptance:** Fixtures cover primitive and user-defined elements, nested
generic collections, duplicate keys, empty boundaries and ownership cases.
They pass SnBC, Mois executor and each qualified native target, with the same
observable behavior. No v1 API erases element types into an untyped value.

### R2.2 subissue — Specify and qualify text, Unicode and serialization

**Title:** `[stable][library] Specify UTF-8 text and complete the selected JSON API`

**Implementation:** Define byte/text conversion, invalid UTF-8 handling,
escaping and Unicode scalar behavior. Keep `JsonWriter`'s current encoder as
the starting slice; add a parser/decoder only if R1.2 includes it and its
token/result contract is specified. Test deterministic serialization order
where public APIs promise it, and enforce bounded handling of malformed
input.

**Acceptance:** Round-trip and rejection fixtures cover ASCII, multibyte
Unicode, escapes, control bytes, malformed UTF-8/JSON, large inputs and
deterministic output. The API documents whether it works in bytes or text.

### R2.3 subissue — Qualify files and host-facing APIs

**Title:** `[stable][library] Qualify file, process, environment and network boundaries`

**Implementation:** Specify error results, path encoding, binary/text modes,
resource ownership and deterministic test seams for FileSystem and host I/O.
If R1.2 includes sockets, HTTP, async or concurrency, first deliver and
qualify the corresponding runtime primitives, cancellation and safety rules;
otherwise mark these packages deferred and exclude them from stable exports.

**Acceptance:** Selected v1 APIs have positive and failure fixtures on every
supported host, including missing files, permission errors, empty/large
payloads and resource cleanup. Deferred packages are absent from the stable
API index and support matrix.

### R2.4 subissue — Publish the library API reference and compatibility suite

**Title:** `[stable][library] Publish versioned package API docs and compatibility fixtures`

**Implementation:** Generate or maintain a package index with public
signatures, ownership and error contracts, examples and version introduction.
Compile consumers against real project imports rather than a joined source.
Keep a fixture corpus of public imports and calls to catch accidental API
changes in release candidates.

**Acceptance:** Every stable public symbol is documented and exercised by at
least one external-package fixture. The package import suite and bootstrap
library gates pass on clean Git revisions and all qualified hosts.

## R3 parent — Finish the stable command-line and project experience

**Title:** `[stable][cli] Stabilize the Moil CLI, project format and user-facing errors`

**Current evidence:** README documents basic compilation, native target
selection and `moil analyze`; `subset.md` still calls full reference CLI and
project compatibility open. Compiler track C1 and analysis phase A5 have not
yet eliminated source joining or provided the intended in-process project
analysis API.

### R3.1 subissue — Specify CLI commands and exit status

**Title:** `[stable][cli] Specify command syntax, output, exit status and diagnostics`

**Implementation:** Inventory `build`, `check`, `analyze`, indexing and native
output forms. Define flags, input/output precedence, stdout/stderr behavior,
exit codes, version/help output, invalid option diagnostics and target errors.
Compare promised behavior with the reference compiler where relevant; record
intentional differences. Add fixtures for paths with spaces and UTF-8 names.

**Acceptance:** A versioned CLI contract and machine-checkable command matrix
cover successful and failing invocations. Every stable command works from an
installed release archive and returns the documented status/output.

### R3.2 subissue — Stabilize project manifest and package resolution

**Title:** `[stable][project] Freeze project layout, dependency and import resolution`

**Implementation:** After C1, specify manifest keys, source discovery,
dependency/version resolution, package visibility, ambiguous imports, cycles
and deterministic file order. Avoid machine-local absolute path dependence in
diagnostics/artifacts where the contract does not require it. Ensure CLI and
in-process analysis use the same resolver.

**Acceptance:** Multi-package fixtures build identically after file-order
reversal and clean checkout. Invalid manifests/imports fail with file-local
spans and stable codes. The user guide contains one minimal project and one
dependency example that work with an installed archive.

### R3.3 subissue — Qualify editor integration on the public analysis API

**Title:** `[stable][tooling] Validate an in-process editor consumer of analysis schemas`

**Implementation:** After A1–A6, build a small Mois consumer exercising
diagnostics, hover type/doc, scoped completion and `value.` members, go to
definition, references, rename, signature help, symbols and incremental
replacement. Keep UTF-8 byte positions in the compiler API and define the
consumer conversion boundary for UTF-16 clients. Avoid CLI and temporary
files in the analysis path.

**Acceptance:** An in-process fixture suite obtains every promised answer for
valid, incomplete and multi-file sources, with deterministic result tables.
Schema 1 CLI output remains compatible until its documented retirement.

## R4 parent — Make release artifacts installable and reproducible

**Title:** `[stable][distribution] Qualify versioned Moil artifacts and installers`

**Current evidence:** `release-cli.yml` packages archives for Linux x86_64,
macOS x86_64/AArch64 and Windows x86_64/ARM64; installer scripts verify an
archive checksum. README says Linux ARM64 CLI archives are absent. ADR-0010
describes a prepared Windows MSI/winget flow and explicitly says its runner
validation and public acceptance were not yet verified there. These are
distribution mechanisms, not proof of a stable language release.

### R4.1 subissue — Test release archives on every announced host

**Title:** `[stable][distribution] Build, install and smoke-test every announced CLI archive`

**Implementation:** Run each release artifact in a clean host environment,
outside the source checkout. Verify archive contents, executable bits,
license/notices, version and subset documents, checksum, compiler self-check,
sample project build and uninstall/remove path. Keep the CLI host matrix
separate from the native backend target matrix C8.

**Acceptance:** Every platform named in the stable release matrix has a
published archive with SHA-256 and a green install/build/run smoke log for
that exact archive. Platforms not qualified are not advertised as supported.

### R4.2 subissue — Qualify installer upgrade and rollback behavior

**Title:** `[stable][distribution] Verify shell, PowerShell and Windows MSI installation paths`

**Implementation:** Exercise version pinning, checksum failure, PATH setup,
existing installation, upgrade, preview-to-final transition and uninstall.
For MSI/winget, validate manifests and record actual CI and marketplace
outcomes before claiming availability. Do not require a marketplace listing
to claim the archive works unless R1.2 makes that an explicit release gate.

**Acceptance:** Installer tests use the exact release candidate artifacts.
The documented commands install a working `moil` with the expected version;
failed downloads/checksums leave no partial usable installation. Installer
availability statements match observed publication status.

### R4.3 subissue — Record artifact provenance and release checksums

**Title:** `[stable][supply-chain] Publish source-to-artifact provenance for the stable tag`

**Implementation:** Pin the Git revision and inputs used for each artifact;
record source, predecessor and output hashes without disclosing unrelated
private implementation details. Publish checksums and a reproducible build
procedure. Require compiler track C9's independent DDC verdict before making
an independent-trust claim; fixed point and two same-root builds have distinct
meanings.

**Acceptance:** Each release artifact maps to the stable tag, a build log,
host/target, inputs and SHA-256. A clean independent reviewer can reproduce
or explain differences using the published procedure. DDC is explicitly
marked proven or unproven based on its own evidence.

## R5 parent — Enforce compatibility and quality gates in CI

**Title:** `[stable][quality] Gate release candidates on language, platform and regression evidence`

**Current evidence:** Existing Make targets and workflows cover self-host,
fixed point, VM, selected native paths, planning docs and packaging. The
roadmap still requests a broader differential corpus, target qualification,
clean baseline and independent DDC.

### R5.1 subissue — Create the release candidate gate manifest

**Title:** `[stable][quality] Define one auditable gate manifest for v1 candidates`

**Implementation:** Map R1's support matrix to exact Make/CI gates and fixture
sets: bootstrap check, analysis identity and phase gates, fixed point, native
self-host, library, project, differential, target ABI, packaging and clean Git
reproduction. Record which gates run on each host and why any are inapplicable.
Make a failed required gate block the candidate.

**Acceptance:** A single report for a candidate tag lists every required
gate, command, revision, status and artifact hash. No manual interpretation of
an omitted gate is needed to decide whether a candidate passed.

### R5.2 subissue — Establish differential and performance baselines

**Title:** `[stable][quality] Version the compatibility corpus and measured regression limits`

**Implementation:** Complete C10 with representative accepted/rejected cases
per stable construct and backend, version known differences against the
reference compiler, and measure time and memory under pinned clean inputs.
Set thresholds only for metrics actually collected; investigate variance and
record hardware/host conditions.

**Acceptance:** A release candidate reproduces the corpus and benchmark
report from its Git tag. Every stable feature has coverage; unexpected
differentials and measured regressions beyond the adopted policy fail CI.

### R5.3 subissue — Exercise clean bootstrap and independent trust gates

**Title:** `[stable][quality] Verify clean self-host, fixed point and DDC evidence`

**Implementation:** Run the required bootstrap chain from a clean Git
checkout with pinned inputs; archive logs and SnBC/native hashes. Complete
C9's separately implemented root and two-chain comparison before asserting
DDC. Keep the stable release decision explicit if the independent root is
not yet available.

**Acceptance:** A clean candidate has green fixed-point and target self-host
results with reproducible hashes. The release report states the DDC verdict
and its exact scope, without treating same-root equality as independent proof.

## R6 parent — Publish and maintain the stable release

**Title:** `[stable][release] Prepare documentation, migration and maintenance for Mois v1`

**Current evidence:** README, roadmap, ADRs and architecture docs describe the
bootstrap and known limits. `release-cli.yml` can attach tagged archives, but
the repository does not yet have a stable-v1 acceptance record or a complete
user-facing migration/support policy.

### R6.1 subissue — Write a user guide from packaged artifacts

**Title:** `[stable][docs] Publish a tested Mois v1 getting-started and language guide`

**Implementation:** Document installation, first program, project setup,
imports, library use, diagnostics, targets and troubleshooting using only
published Git release artifacts. Build every code example under the candidate
compiler. State UTF-8/source conventions and platform limitations in the
same place users encounter them.

**Acceptance:** A new user can install, compile and run the documented
examples without a source checkout or private toolchain. A docs gate compiles
all snippets and catches stale command output.

### R6.2 subissue — Publish migration and compatibility notes

**Title:** `[stable][docs] Document migration from preview and reference behavior`

**Implementation:** List changes in syntax, diagnostics, project layout,
library APIs, artifact formats and CLI behavior from previews and the
reference compiler. Provide mechanical migration steps where possible and
document unsupported behavior with alternatives or planned issues. Do not
promise binary or source compatibility beyond R1.3.

**Acceptance:** Each intentionally changed public behavior has a migration
entry and fixture; release notes link to the stable support matrix and known
limitations. Examples migrate successfully under the candidate.

### R6.3 subissue — Define release, patch and deprecation workflow

**Title:** `[stable][governance] Define versioning, security fixes and deprecation policy`

**Implementation:** Define SemVer interpretation for language, compiler,
library and schemas; select supported v1 branches/platforms; specify triage,
patch verification, deprecation periods and rollback. Establish how a future
preview feature is clearly kept outside the stable contract. Link policy to
CI and release-tag checks.

**Acceptance:** Maintainers can answer whether a change requires patch, minor
or major version and which compatibility fixtures it must pass. The policy
names an owner/process for critical fixes and release withdrawal.

### R6.4 subissue — Run a final v1 release candidate and publish the verdict

**Title:** `[stable][release] Execute the v1 candidate checklist and publish evidence`

**Implementation:** Freeze the R1.2 support matrix, run R5's gate manifest on
the exact candidate tag, test R4's artifacts and R6's documentation, reconcile
all open blockers, and publish release notes with hashes, supported targets,
known limits and the DDC status. Publish only after the documented blockers
are closed or explicitly removed from v1 scope by a recorded decision.

**Acceptance:** The candidate report links each stable promise to a passing
gate and records all platform/archive hashes. The final tag uses exactly the
reviewed revision and attached artifacts. No unqualified feature or target is
presented as stable.
