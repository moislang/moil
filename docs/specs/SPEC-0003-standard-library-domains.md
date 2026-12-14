# SPEC-0003: Standard library package domains

- Status: partial implementation in the current seed subset; remaining
  packages are gated on compiler/runtime capabilities
- Decision: organize standard APIs by stable domain packages, following the
  discoverability of Java packages without mirroring Java class-for-class.

## Package layout

See the [domain index and migration guide](../architecture/library-domains.md)
for the self-hosted packages and runnable consumers. The source path determines
the package path. Each new public type has its own PascalCase file. Use generic
contracts for reusable operations and preserve concrete element types across
dispatch and diagnostics.

## Original bootstrap slice

- `collections.queue.IntQueue`, `collections.stack.IntStack`, and
  `collections.set.IntSet` store integers and report explicit empty/missing
  results (`dequeue`, `removeTop`). `IntMap` gains removal so the set can
  preserve its invariant.
- `serialization.json.JsonWriter` writes valid JSON tokens into UTF-8 bytes,
  escaping quotes, backslashes and control bytes.
- `testing.assertions.Assertions` records passed/failed checks without
  terminating a host process.
- `io.FileSystem` exposes the byte and text file operations already provided
  by the runtime.
- `net.address.Ipv4Address` validates and packs four octets. It does not
  provide network I/O.

## Capability gates

The self-hosted compiler supports generic collections, callable pipelines and
isolated Pulsar submissions. The integer aggregates remain in use for bootstrap
compatibility and integer cursors. General threads, atomics, async cancellation
and sockets need separate execution and ownership evidence. HTTP data models
do not provide a transport. JSON encoding checks UTF-8. A preview reader emits validated token spans.
Typed JSON decoding is tracked separately in [#141](https://github.com/moislang/moil/issues/141).

The embedded simulation runs on the host. Keep platform providers and host
imports out of the portable core. Qualify firmware independently under ADR-0008.

## Acceptance gates

1. Check the predecessor subset with the pinned bootstrap and self-hosted
   packages through external project imports. Verify package and path agreement.
2. Keep dependencies one-way. Migrate consumers alongside preview API changes.
3. Exercise collection boundary behavior, JSON escaping/structure, assertion
   accounting, file operations, and IPv4 boundaries in a later fixture slice.
4. Add `concurrency`, `async`, and socket/HTTP modules only after the compiler
   and runtime provide the required execution primitives.
