# Moi standard library and the mpkg build boundary

**Recommendation.** Ship a versioned standard library with Moil. Give mpkg
ownership of selecting external dependencies and planning project builds.
Keep the compiler able to check, index and compile a prepared project offline.
The first release test should start outside both repositories.

This review uses [Moil a8d185b](https://github.com/moislang/moil/tree/a8d185b36b9b000e439f75b9e6660d298ef0ad82),
[mpkg 4ce6125](https://github.com/moislang/mpkg/tree/4ce6125282fe217a41f5e44d3693d6c15b6129ce)
and the supplied Go package list. The proposals below concern
[package ownership](https://github.com/moislang/moil/issues/165),
[project resolution](https://github.com/moislang/moil/issues/93) and
[library boundaries](https://github.com/moislang/moil/issues/163).
All library comparisons describe preview behavior.

## Implementation status

The [integration guide](../package-registry.md) describes the working
preview. The [pinned mpkg revision](../../bootstrap/mpkg.revision) extends the
[original client and project driver](https://github.com/moislang/mpkg/tree/e10491a7ab69db5fa44eab39f7943b6f937f6950)
with YAML manifests, metadata and command plans.
Moil's snapshot now verifies locked rows without
searching versions. New registry policy lives in mpkg. The
[compatibility adapter](../../bootstrap/runtime/RegistryCompatibility.moi)
preserves the old transport. Release staging includes a versioned library
and manifest. See the [local checks](../roadmap/evidence.md#mpkg-client-and-bundled-library)
for platform coverage. The comparison and migration plan below describe
the original pair of revisions and the acceptance criteria for the work.

## What a clean checkout of the original revisions can reproduce

1. **The public mpkg revision contains a resolver.** Its
   [catalog](https://github.com/moislang/mpkg/blob/4ce6125282fe217a41f5e44d3693d6c15b6129ce/PackageCatalog.moi)
   handles exact and caret constraints, one selected version per root,
   backtracking and cycle rejection. The tree includes `Contracts.moi`.
   It lacks the client entry point, Makefile, `PackageLock.moi` and
   `PackageDigest.moi` required by the [integration guide](../package-registry.md).
   The [earlier integration results](https://github.com/moislang/moil/blob/a8d185b36b9b000e439f75b9e6660d298ef0ad82/docs/roadmap/evidence.md#L1618-L1625)
   cannot be reproduced with that pair of revisions alone.
2. **Moil can consume prepared sources.** The [Makefile](../../Makefile)
   checks three local [pins](../../bootstrap/mpkg.sha256). The adapted upstream
   catalog matches the local copy. A passing `mpkg-check` proves local file
   integrity. Recreating all three via `mpkg-sync` needs the missing upstream
   files. Track the upstream revision alongside the hashes and verify both
   reproduction and offline bootstrap in CI.
3. **The installed library depends on the distribution path.**
   `install-native-cli` copies the library and the [POSIX driver](../../scripts/moil)
   sets its roots. The [release CLI job](../../.github/workflows/release-cli.yml)
   stages the VM compiler, Windows driver where applicable, notices and docs.
   It omits the library tree. Tests using an explicit checkout path can pass
   while a clean installation lacks the same imports.

## What Rust separates

At [rust-lang/rust 42147c1](https://github.com/rust-lang/rust/tree/42147c1f19b8459f735cd711d30ee698b4f19b46),
the [root workspace](https://github.com/rust-lang/rust/blob/42147c1f19b8459f735cd711d30ee698b4f19b46/Cargo.toml)
contains the compiler and tools. The [library workspace](https://github.com/rust-lang/rust/blob/42147c1f19b8459f735cd711d30ee698b4f19b46/library/Cargo.toml)
has separate tests. [alloc](https://github.com/rust-lang/rust/blob/42147c1f19b8459f735cd711d30ee698b4f19b46/library/alloc/Cargo.toml)
depends on core. [std](https://github.com/rust-lang/rust/blob/42147c1f19b8459f735cd711d30ee698b4f19b46/library/std/Cargo.toml)
uses both. [Bootstrap](https://github.com/rust-lang/rust/blob/42147c1f19b8459f735cd711d30ee698b4f19b46/src/bootstrap/src/core/build_steps/compile.rs)
builds the [sysroot](https://github.com/rust-lang/rust/blob/42147c1f19b8459f735cd711d30ee698b4f19b46/library/sysroot/Cargo.toml),
the set of libraries made available with the compiler.

Rust pins [Cargo as a submodule](https://github.com/rust-lang/rust/blob/42147c1f19b8459f735cd711d30ee698b4f19b46/.gitmodules)
at [09f5d23](https://github.com/rust-lang/cargo/tree/09f5d233d6a3eca7f7eeae6b6d637bf81bc3c00d).
Cargo [resolves the workspace](https://github.com/rust-lang/cargo/blob/09f5d233d6a3eca7f7eeae6b6d637bf81bc3c00d/src/ops/resolve.rs),
[plans compiler invocations](https://github.com/rust-lang/cargo/blob/09f5d233d6a3eca7f7eeae6b6d637bf81bc3c00d/src/ops/cargo_compile/mod.rs)
and [schedules work and caches outputs](https://github.com/rust-lang/cargo/blob/09f5d233d6a3eca7f7eeae6b6d637bf81bc3c00d/src/compiler/mod.rs).
Its [versioned metadata](https://doc.rust-lang.org/cargo/commands/cargo-metadata.html)
describes packages and dependencies. A build can require multiple invocations
for the same package. Keep these concepts separate in Moi.

## Suggested ownership

| Decision | Owner | Existing boundary and proposed change |
| --- | --- | --- |
| Which library is intrinsic or bundled? | Moil distribution and runtime | Ship the `moilang.library` sources, a versioned inventory and target capabilities with each supported distribution. Start with sources because imports consume source files. Keep bootstrap staging independent of a registry. |
| Which dependency version satisfies the workspace? | mpkg | Own `mod.deps`, catalog selection, lock writes, updates, downloads, cache population, publication and withdrawal. Preserve [reserved names](../../bootstrap/src/project/PackageCatalog.moi) and one version per root while source identity depends on qualified names. |
| Does the prepared graph match the request? | Shared read-only contract, consumed by Moil | The original validator ran the resolver over pinned rows. [PackageLock.matches](../../bootstrap/src/project/PackageLock.moi) now checks order, constraints, closure, uniqueness, cycles and canonical encoding. [LockedPackages](../../bootstrap/src/project/LockedPackages.moi) loads the sources and checks their digests through the shared contract. |
| What does an import mean? | Moil | Preserve [project discovery](../../bootstrap/src/project/ProjectLoader.moi), local `library.paths`, [file and symbol resolution](../../bootstrap/src/project/ProjectResolver.moi), visibility, generic type arguments, diagnostics and source spans. Share the same rules with analysis and indexing. |
| Which projects, profiles and targets run? | mpkg | Plan workspace operations. Initially invoke existing `moil check`, `build`, `run` and `test` for each selected entry. Moil still compiles the source closure. Separate compilation of dependencies needs a versioned artifact and generic metadata contract first. |
| How does a registry upload work? | mpkg and its transport provider | The original [host](../../bootstrap/runtime/Host.moi) built curl options, bearer authentication, S3 signing and conditional writes. New clients own provider policy and credential selection. Keep generic process, stream, file locking, replacement and socket operations in host adapters. Preserve existing wire IDs while older clients use them. |

### Migration order and acceptance tests

1. **Reproduce the documented pair.** Locate and publish the reviewed Moi client
   sources in mpkg, pin the exact revision in Moil and regenerate all three
   adapted files. From clean checkouts run the upstream contracts, snapshot
   comparison and an offline bootstrap. Keep the offline check network-free.
2. **Ship the standard library.** Consolidate `MOIL_LIBRARY_ROOT`, four
   domain overrides and the working-directory fallback behind one installed
   library lookup. Preserve explicit development overrides during migration.
   Record the library version, target, compiler compatibility, content hashes
   and required capabilities. Validate privileged intrinsics against trusted
   toolchain modules in Moil. A package manifest cannot grant host privileges.
   Unpack each release in a clean directory and compile a consumer of
   `Result<T, E>`, `HashMap<K, V>` and JSON offline with no checkout or mpkg.
3. **Separate validation from version selection.** Compare both validators
   on valid locks, reordered rows, extra or missing nodes, duplicate roots,
   incompatible transitive edges, cycles and corrupted files. Preserve
   `MOISL6012`, `MOISL6019` and `MOISL6020`. Version any changed encoding.
   Keep `moislang.properties` compatible. Its [parser](../../bootstrap/src/project/ProjectProperties.moi)
   rejects unknown keys. Put workspace-only configuration in mpkg.
4. **Add project orchestration.** Proposed `mpkg metadata --format-version 1`
   would report workspace members, package IDs, versions, origins, exports,
   hashes, dependency edges and targets. Keep paths relative to declared
   roots. Derive the plan from this graph, entry, profile, compiler, runtime,
   library version and target. Define `--locked` as forbidding lock changes
   and `--offline` as forbidding network access. Test these independently and
   together. Check that two fresh directories produce identical bytecode.
   Keep direct Moil commands and the [no-forwarding test](../../scripts/test-native-cli.sh).
5. **Retire registry-specific host calls gradually.** First supply equivalent
   generic I/O and process capabilities, then migrate the client. Check
   concurrent publication, refused writes and interrupted downloads before
   retiring the old adapter. [System.registry](../../bootstrap/runtime/System.moi)
   also serves [sockets](../../bootstrap/runtime/Sockets.moi) and child
   processes. Removing it wholesale would affect unrelated programs.

## Library capability inventory

[Library sources](../../bootstrap/library) contain 269 tracked Moi files in
76 distinct declared packages across 27 top-level domains. The
[manifest](../../bootstrap/library/moislang.properties) gives this tree a
single root, `moilang.library`, and version `0.1.0`. The 185 input paths below
are grouped by purpose. Each appears once. A row can cover a subset of the
corresponding Go behavior. File counts cannot measure API parity.

Use three checks before moving a module or changing its import path.

- **Core** must remain independent of other domains. Check the dependency
  graph of the error, result, option and comparison contracts. Record heap
  requirements separately. A portable module can still allocate.
- **Portable library** should depend on explicit capabilities. The
  [architecture check](../../scripts/check-library-architecture.py) now
  follows imports transitively and distinguishes `io.stream` and `io.path`
  from filesystem and console access. A portable archive decoder can use
  [Reader<T>](../../bootstrap/library/io/stream/Reader.moi).
- **Host integration** includes implicit operations. The
  [source scanner](../../scripts/library_intrinsics.py) records direct calls
  such as `wallClock` in [SystemClock](../../bootstrap/library/time/SystemClock.moi).
  Only the listed clock clients may reach that exception from portable code.
  This lexical inventory still needs comparison with compiler-resolved
  calls. Keep pure calendar arithmetic usable with injected time.

Moi also has [embedded simulation](../../bootstrap/library/embedded),
automation workflows, a memory table and Flow pipelines. Preserve their
consumer tests independently of the Go comparison. Simulation alone does
not qualify bare-metal execution.

| Go paths from the supplied inventory | Area or proposed owner | Moi evidence and remaining work |
| --- | --- | --- |
| `builtin`, `errors`, `cmp` | Language and core | Predeclared identifiers belong to the compiler. `core` supplies `Result<T, E>`, `Option<T>`, `Error`, error groups and comparison traits. Test type inference and propagation across imports. |
| `bytes`, `io`, `bufio` | Portable I/O | `binary` has immutable and mutable buffers. `io.stream` handles bounded reads, buffered writes and resumable copy. Test short writes and retries. Split stream contracts from host file access. |
| `io/fs`, `io/ioutil`, `os`, `os/exec`, `path`, `path/filepath` | Host and paths | `io.path`, `io.fs`, `runtime.files`, `runtime.process`, `runtime.variables` and `runtime.environment` cover lexical paths and selected operations. Qualify permissions, path rules and seekable streams per host. |
| `os/signal`, `os/user` | Host gap | Signal delivery and account lookup need explicit host contracts. |
| `container/heap`, `container/list`, `container/ring` | Collections | `MinHeap<P, T>` and `LinkedList<T>` exist. `RingBuffer<T>` is a bounded queue. A circular linked list would need different operations. |
| `maps`, `slices`, `iter`, `sort` | Collections and algorithms | `HashMap<K, V>`, `Slice<T>`, `Iterable<T>`, `flow` and `Ordering<T>` support traversal, snapshots and ordering. Check alias and comparator semantics. |
| `context`, `sync` | Concurrency | `concurrency` has local cancellation, deadlines, channels, Pulsars and synchronization. Cross-task propagation and shared memory need separate qualification. |
| `sync/atomic`, `runtime/race`, `testing/synctest` | Compiler and runtime gap | Define the memory model, atomics, scheduling controls and race instrumentation before promising concurrent test guarantees. |
| `strings`, `strconv`, `fmt`, `text/scanner` | Text | `text` provides builders, views, tokenization, scanning, integer parsing and formatting. Test malformed input and byte offsets. General numeric conversions remain incomplete. |
| `unicode`, `unicode/utf8`, `unicode/utf16` | Text | Scalar validation, UTF-8 streaming and UTF-16 code units exist. Property tables, normalization and case mapping remain open. |
| `regexp`, `regexp/syntax` | Text and tools | `text.Regex` includes an internal program. A public regular expression syntax tree would be a separate contract. |
| `math`, `math/bits`, `math/big`, `math/cmplx` | Numbers | Checked integers, 32-bit bit operations, 128-bit values and decimal arithmetic exist. General floating point, arbitrary precision and complex arithmetic remain open. |
| `math/rand`, `math/rand/v2` | Portable gap | Specify reproducible generators separately from security-sensitive randomness. A deterministic test callback alone provides no random API. |
| `time`, `time/tzdata` | Time and host | Gregorian dates, millisecond instants, fixed offsets and injected clocks exist. `SystemClock` needs a host. Named-zone data and conversion need versioned rules. |
| `encoding`, `encoding/json`, `encoding/json/jsontext`, `encoding/json/v2` | Serialization | `serialization` has generic codecs, JSON tokens, navigation and typed conversion. Test duplicate keys and limits at each layer. Keep one Moi API version policy. |
| `encoding/base64`, `encoding/binary`, `encoding/csv`, `encoding/hex` | Portable formats | Padded standard Base64, fixed-width binary fields, one CSV record and hex are available. Varints and stream-level CSV parsing remain open. |
| `encoding/ascii85`, `encoding/base32`, `encoding/asn1`, `encoding/gob`, `encoding/pem`, `encoding/xml` | Optional formats | No corresponding general packages identified. Start with external codecs and documented interoperability needs. |
| `archive/tar` | Archives | `archive.tar` reads bounded uncompressed ustar from memory. Writing, streaming and extraction require independent contracts. |
| `archive/zip`, `compress/bzip2`, `compress/flate`, `compress/gzip`, `compress/lzw`, `compress/zlib` | Optional codecs | No general ZIP or compression layer identified. Start with bounded stream providers and test truncated input and output limits. |
| `hash`, `hash/crc32`, `hash/fnv` | Checksums | `Checksum<T>`, IEEE CRC-32 and FNV-1a 32 are available. Keep checksums separate from package integrity. |
| `hash/adler32`, `hash/crc64`, `hash/maphash` | Hashing gap | Additional checksums and seeded hashing require separate APIs. Collection hash callbacks do not supply all three. |
| `crypto`, `crypto/rand`, `crypto/subtle`, `crypto/fips140`, `crypto/tls`, `crypto/x509`, `crypto/x509/pkix` | Host and providers | No general qualified provider interface identified. Define entropy, TLS and certificate provider requirements and platform evidence separately. |
| `crypto/aes`, `crypto/cipher`, `crypto/des`, `crypto/dsa`, `crypto/ecdh`, `crypto/ecdsa`, `crypto/ed25519`, `crypto/elliptic`, `crypto/hkdf`, `crypto/hmac`, `crypto/hpke`, `crypto/md5`, `crypto/mldsa`, `crypto/mlkem`, `crypto/mlkem/mlkemtest`, `crypto/pbkdf2`, `crypto/rc4`, `crypto/rsa`, `crypto/sha1`, `crypto/sha256`, `crypto/sha3`, `crypto/sha512`, `testing/cryptotest` | External providers | `PackageDigest` is internal to package verification. It supplies no public suite. Evaluate maintained providers and their conformance tests for selected use cases. Inclusion here implies no recommendation to implement a particular algorithm. |
| `database/sql`, `database/sql/driver` | Contracts and providers | `database` has generic statements, connections and transactional execution. `data.MemoryTable` is in-memory storage. Use mpkg for drivers and pools. |
| `flag`, `log`, `log/slog` | CLI and logging | `cli.Arguments`, `configuration.Settings`, `logging` and structured JSON sinks exist. Test option handling, level filtering and encoding failures. |
| `log/syslog`, `expvar`, `runtime/metrics`, `runtime/pprof`, `runtime/trace`, `net/http/pprof`, `runtime/debug` | Observability gap | Define runtime events and counters first. Use external packages for exporters, system logging and HTTP endpoints. |
| `net`, `net/netip`, `net/url`, `net/http` | Network and host | `net.address`, `net.uri`, HTTP models, server sockets and a reactor exist. Qualify TCP clients, UDP, DNS, HTTP clients and TLS separately. |
| `net/http/cgi`, `net/http/cookiejar`, `net/http/fcgi`, `net/http/httptest`, `net/http/httptrace`, `net/http/httputil` | External HTTP tools | Add optional adapters and testing utilities once transport and request contracts settle. |
| `mime`, `mime/multipart`, `mime/quotedprintable`, `net/mail`, `net/rpc`, `net/rpc/jsonrpc`, `net/smtp`, `net/textproto` | External protocols | No general equivalents identified. Keep protocol clients and parsers separately versioned. |
| `html`, `html/template`, `text/template`, `text/template/parse`, `text/tabwriter` | External text tools | Template engines, context-aware escaping and tabular output need contracts beyond string formatting. |
| `image`, `image/color`, `image/color/palette`, `image/draw`, `image/gif`, `image/jpeg`, `image/png`, `index/suffixarray`, `uuid` | External libraries | No general equivalents identified. Distribute specialized data structures, graphics, media codecs and identifiers independently. |
| `testing`, `testing/quick`, `runtime/coverage` | Testing and tools | `testing` supports suites, fixtures, benchmarks and deterministic property replay. `moil test` measures VM instruction coverage. Source and native coverage remain open. |
| `testing/fstest`, `testing/iotest`, `testing/slogtest` | Test helpers | Consumer fixtures exercise files, streams and logging. Reusable provider conformance kits would need public APIs. |
| `reflect`, `structs`, `unique`, `weak`, `unsafe` | Language and runtime | `reflection`, `meta` and `memory` expose selected descriptors and ownership contracts. Review marker semantics, interning, weak references and privileged operations as language features. |
| `runtime`, `runtime/cgo`, `runtime/secret`, `syscall`, `syscall/js`, `simd`, `simd/archsimd` | Target-specific runtime | The VM and native backends implement selected host calls. FFI, memory erasure, JS host access and SIMD each need target evidence. Wasm output alone establishes none of them. |
| `go/ast`, `go/constant`, `go/importer`, `go/parser`, `go/scanner`, `go/token`, `go/types` | Compiler | Keep syntax, constants, type checking, import bindings and semantic queries in `mois.compiler`. Expose versioned analysis data for editor clients. |
| `go/build`, `go/build/constraint`, `go/version`, `embed`, `plugin` | Build tools and compiler | Let mpkg select project targets and inputs. Moil validates target support and language semantics. Resource embedding and dynamic plugins remain separate proposals. |
| `go/doc`, `go/doc/comment`, `go/format`, `go/printer` | Developer tools | Build documentation and formatting on the shared frontend. Keep tool release cycles independent where the analysis schema permits. |
| `debug/buildinfo`, `debug/dwarf`, `debug/elf`, `debug/gosym`, `debug/macho`, `debug/pe`, `debug/plan9obj` | Artifact tools | Keep compiler provenance and target emission in the toolchain. General object readers, symbol tools and debuggers can consume published formats externally. |

## Keeping the comparison useful

For each selected public API, record the qualified name and generic signature,
introduction version, error and ownership rules, required intrinsics, supported
targets and links to one consumer and one rejection or boundary case. Tie
the record to the tested revision. Use the [contract projects](../../bootstrap/fixtures/projects)
and [foundation guide](../architecture/library-foundations.md) for examples.
Track stability under [#81](https://github.com/moislang/moil/issues/81) and
API compatibility under [#86](https://github.com/moislang/moil/issues/86).

Start with these consumer checks before expanding the package count.

| Consumer | Behavior to preserve | Next qualification |
| --- | --- | --- |
| `genericCollections`, `optionContracts`, `resultMatch` | Type arguments and value/error branches | Compare public signatures in analysis and compiled clients. |
| `portableBlocks`, `streamErrors`, `tarContracts` | Short writes, retry state, archive limits | Stream a bounded archive without a filesystem dependency. |
| `calendar`, `dateTimeNow`, `cancellationContext` | Injected time, checked wall clock and local deadlines | Repeat with a missing clock provider and across supported targets. |
| `jsonReader`, `jsonNavigation`, `codec` | Token spans, duplicate key policy and typed conversion | Compile against the shipped library outside the checkout. |
| `databaseContracts`, `telemetry` | Provider substitution and bounded queues | Validate external drivers separately from simulated adapters. |

See the [validation log](../roadmap/evidence.md#offline-dependency-probe) for the offline project
probe and the limits of the Windows VM run.
