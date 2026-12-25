# Standard library comparison and qualification

See the [package inventory and mpkg review](../research/standard-library-and-mpkg.md)
for the 185 Go paths grouped by capability, Rust workspace comparison,
distribution gaps and proposed compiler and package manager responsibilities.

The review used `738c479`. Counting tracked `.moi` files under
`bootstrap/library` gives 131 files across 23 top-level domains there,
and 150 across 24 domains at `31b528b`. The latter already included
`concurrency`, typed codecs, HTTP sockets and the reactor. Counts measure
source layout. The library at `b55c1d0` had 256 files in 27 domains.
The portable testing and I/O milestones bring the total to 269 files in 27 domains.
Public behavior is tracked by the [consumer projects](../../bootstrap/fixtures/projects)
and [qualification evidence](evidence.md).

Use the [Go standard package index](https://pkg.go.dev/std) to compare
capabilities. The table below maps them to Moislang ownership, execution
and distribution boundaries. Every addition described here is preview.
The [foundation guide](../architecture/library-foundations.md) links each
implemented contract to examples.

| Area | Present at 31b528b | Added in this working tree | Still open |
| --- | --- | --- | --- |
| Language and core | Typed success and failure, propagation, matching, ownership-specific Option | Single-payload variants, contextual call inference, typed variadics, core Option and optional syntax, error callbacks and groups, comparison, equality, hashing and iteration | General references, deferred calls, full generic identity in editor queries |
| Collections and Flow | Generic collections, ordering, eager source snapshots and parallel work | Deque, iterators, replacement, slices, ranges and user-defined sources for Flow | Broader concurrent collections, ownership checks across aliases |
| Text | UTF-8 validation, regex and interpolation | UTF-8 streaming, UTF-16 code units, decimal input and output, formatting, views, split, join, search and word/line scanning | Unicode property tables, case conversion, normalization, templates |
| I/O and host | Byte streams, checked files, process and environment APIs | Mutable octets, bounded generic reads, buffered block writes, resumable copy, lexical paths, directory metadata and names | Seekable file streams, watchers, signals, permission and error parity on every host |
| Testing | Assertions | Suites, fixtures, discovery, native POSIX driver, VM instruction coverage, exact filtering, console, JSON and JUnit reports, injected-clock benchmarks and deterministic property checks with replay | Source coverage, native instrumentation, annotations, shrinking and concurrency harnesses |
| Numbers | Decimal, wide integers | Checked integer arithmetic and 32-bit bit operations | Floating point across IR, VM and native, decimal contexts, arbitrary precision and statistics |
| Time | Interval and monotonic clock | Millisecond instants, durations, wall-clock interface, Gregorian dates, times, fixed offsets and checked local now() | Additional platform providers, named zones and calendar formatting |
| Encoding and serialization | Hex, CSV, JSON tokens and typed codecs | Dynamic navigation with `Json.parse`, shared integer and scalar handling, Base64 and fixed-width binary fields | Streaming codecs, XML and further formats |
| Concurrency | Pulsar, supervised groups, channels, semaphores, locks and conditions | Local cancellation, contexts and monotonic deadlines | Cross-task propagation, atomics, scheduler and shared ownership qualification |
| Network | Address, URI, HTTP models, server sockets and readiness polling | Narrow readiness contract for the HTTP reactor | General TCP client, UDP, DNS, HTTP client, TLS providers and WebSocket |
| Hashing and security | Project-specific digest implementation | Value hash contract and incremental [CRC-32 and FNV-1a](../architecture/checksums.md) | Vetted cryptographic providers, randomness and independent qualification |
| Archives | No general standard package | Bounded [ustar reader](../architecture/archive.md) for memory buffers | Streaming compression, ZIP, archive writing and filesystem extraction |
| Observability | Logger and sink | Named levels and structured JSON delivery | Tracing, profiling, public metrics and coverage |
| Database | In-memory table | Typed provider interfaces and transactional query execution | Pools, cursor streaming and external drivers |
| Embedded | HAL contracts and deterministic simulation | Portable dependency checks extended to text, time, testing, encoding, serialization, hash, archive and database contracts | Board providers, interrupts and freestanding execution |
| Compiler tools | Existing compiler and analysis API | Correct loop syntax children, lexical binding lifetimes and recovery | Versioned frontend SDK, formatter, documentation and refactoring tools |

## Where the designs differ

- [Go iterators](https://pkg.go.dev/iter) pass values to a yield function.
  Moi calls a typed cursor. A collection can supply a distinct mutable
  capability without granting mutation to every reader. A `Slice<T>` owns
  a shallow snapshot. It does not alias the source slots.
- [Go I/O](https://pkg.go.dev/io) can return progress and an error together.
  The Moi block contracts deliver the accepted prefix first. The copy
  object keeps an unwritten suffix and the caller owns retry and flush.
- [JSON](../architecture/codecs.md) already supports `@Codec`,
  `Json.toString(value)`, `Json.from<T>(text)`, `Json.encode(value)`
  and `Json.decode<T>(bytes)`. The latter two use bytes. Runtime
  `@Reflect` lookup is unnecessary for this path.
- `Pulsar<T>` and `PulsarGroup<T>` keep their existing lifecycle.
  `LocalOnly` cancellation sources have no shared-memory guarantee.
  `Hashable` supplies a collection hash only. Credentials, signatures,
  integrity verification and TLS need vetted providers.
- The compiler frontend remains in `mois.compiler`. Package installation,
  external database and device drivers, ORMs, cloud clients and application
  frameworks belong to the [mpkg ecosystem](https://github.com/moislang/mpkg).
  Library imports must remain usable without a browser or an embedded OS.

## Release checks

Run `make library-architecture` and `make library-contracts` with a matching
self-hosted CLI. The native driver also supports
`make library-contracts LIBRARY_NATIVE=--native` on supported hosts.
Check API consumers, negative diagnostics, retained allocation counts and
bootstrap fixed points before promoting a package. The Windows CLI runs
the VM and can emit Linux assembly. Executing that assembly requires the
corresponding Linux target. Embedded examples use simulation.

The repository tracks library qualification in [#78](https://github.com/moislang/moil/issues/78),
API references in [#86](https://github.com/moislang/moil/issues/86), platform
selection in [#81](https://github.com/moislang/moil/issues/81) and domain
boundaries in [#163](https://github.com/moislang/moil/issues/163).
