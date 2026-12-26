# ADR-0012: modular compiler architecture by phase

- Status: accepted as the architecture direction; migration is incremental
- Date: 2026-12-09

## Context

The compiler is a language implementation, not a business application. It has
stable concepts (source units, syntax, symbols, types, diagnostics, IR and
target artifacts), but it does not have business aggregates or domain events.
Applying those DDD patterns literally would add ceremony without protecting a
real business invariant.

The current implementation already separates lexer, parser, semantic checks,
emission, runtime, backend, project loading and CLI into Mois modules. The
important gaps are cross-cutting mutable `CompilerState` and
`CompilerContext`, parallel integer arrays, direct lowering to SnBC, source
joining for bootstrap, and project/driver concerns mixed with compiler
services. The self-host and native builds previously maintained separate
explicit module orders.

## Decision

Use a **modular monolith organized around compiler phases**, with explicit
phase contracts as the target design. Apply **Ports and Adapters** at external
boundaries: filesystem/project input, command-line presentation, target
toolchain, and artifact output. Keep compiler algorithms and language rules in
Mois. Do not split the compiler into services.

The intended dependency direction is:

```text
Driver / Project
        ↓
Compilation orchestration
        ↓
Source → Syntax → Semantics → Validated IR → Backend
        ↓                                      ↓
Diagnostics / typed phase results        Target adapters
                                               ↓
                                  Runtime and OS/ABI boundary
```

Each phase will own its data and invariants and return an explicit result with
diagnostics. Later phases must not mutate earlier phase state. Backend
selection and host effects belong behind narrow contracts. The runtime stays
an independently understandable compiler product component. The current
bootstrap source join remains a transitional adapter until the seed supports
ordinary module resolution.

## First migration slice

`bootstrap/src/pipeline/CompilationPipeline.moi` owns the compile sequence, entry
validation and SnBC image serialization. Its root-compatible contract accepts
the source byte array and writes the image and failure line to output arrays;
the pinned `moil v0.3.x` backend cannot lower borrowed `SourceFile` values or
returned `CompileResult` structs. `DiagnosticFormatter.moi` owns compiler error
and warning presentation, while `ProjectDiagnosticFormatter.moi` owns project
diagnostic presentation. Project resolution returns a data-only `ProjectReport`.
`bootstrap/compiler-modules.list` is the ordered manifest for both self-host
and native source joins, with an explicit scope for root-only
`runtime/HostShim.moi`. The source tree is grouped by compiler phase and
aggregate ownership; Makefile staging discovers files recursively.
This is a responsibility boundary, not full phase isolation: frontend
functions still exchange `CompilerState`, `CompilerContext` and parallel
arrays, and emission still lowers directly to SnBC.

Compiler-owned diagnostics use the `MOISL` prefix and warnings use `MOISW`.
The workflow adapter maps the pinned reference compiler's historical diagnostic
prefix to `MOISL` while retaining the message and exit status.

## Evaluation

The DDD evaluator's L1-L5 maturity score is **not applicable**: each level is
defined through business entities, value objects, aggregates, domain events,
bounded contexts and business teams. None is a meaningful compiler maturity
measure, so the DDD checklist is marked N/A rather than counted as failures or
translated into a fabricated DDD level. A compiler-specific capability view is
more useful:

| Capability | Evidence-based state | Main gap |
|---|---|---|
| Phase awareness | Established: frontend, semantics, backend, runtime and project modules exist | Contracts are mostly implicit |
| Phase ownership | Transitional | Shared mutable state and parallel arrays cross phase boundaries |
| Backend independence | Early | SnBC is emitted directly; native backend consumes SnBC |
| Module/build cohesion | Improved | One scoped ordered manifest; source joining remains a bootstrap adapter |
| Architecture governance | Documented | Decisions need implementation evidence and recurring checks |

The skill's weighted fitness rubric is adapted to the compiler and scored only
where checkout evidence exists. Language/product alignment: **5/5** (Mois
implementation and self-hosting are explicit goals). Technology fit: **3/5**
(modules and interfaces exist, but the seed subset constrains typed contracts).
Evolution capability: **2/5** (shared state, joined source and direct lowering
raise change cost). Delivery efficiency: **not scored** (no delivery-cycle
data in the checkout). Team fit: **not scored** (team practice cannot be
inferred from source). A weighted total would imply evidence that is not
available, so none is reported.

Debt is prioritized rather than assigned a false numeric score because the
DDD debt formula measures business aggregates, events and domain tests that do
not map to compiler phases. **P0 structural:** replace implicit shared state
with owned phase results; **P1 design:** introduce validated IR and remove
direct SnBC lowering from frontend state; **P2 verification:** enforce
manifest/dependency boundaries and phase contracts in repeatable build gates.

## Consequences

- Compiler phases gain clear ownership and can evolve without introducing
  business-domain artifacts that do not fit.
- The first extraction is behavior-preserving in intent but still has legacy
  state and bootstrap constraints; it must not be described as full phase
  isolation.
- Source files and build order require synchronized updates until a generated
  manifest or compiler-native module graph replaces the duplicate lists.
- Changes are staged behind existing CLI and SnBC interfaces, allowing each
  slice to be reviewed and reverted independently.

## Evolution gates

1. Centralize compilation orchestration, source/diagnostic contracts and the
   shared module manifest (implemented in this slice).
2. Introduce typed syntax results while retaining a compatibility adapter for
   current parser and emitter state.
3. Introduce semantic results and symbol/type identities without parallel
   mutable arrays crossing phases.
4. Add validated, backend-independent IR; retain SnBC as a serialization or
   execution format behind an adapter.
5. Make project/module loading and artifact/toolchain effects explicit ports;
   remove source joining when the seed supports normal module resolution.
6. Enforce architecture checks and update maturity claims only from recorded
   compiler/build evidence.

No stage authorizes a C implementation of compiler or runtime logic. Native
assembly remains limited to documented ABI and OS boundaries.
