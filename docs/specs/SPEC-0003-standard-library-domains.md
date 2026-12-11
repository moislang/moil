# SPEC-0003: Standard library package domains

- Status: partial implementation in the current seed subset; remaining
  packages are gated on compiler/runtime capabilities
- Decision: organize standard APIs by stable domain packages, following the
  discoverability of Java packages without mirroring Java class-for-class.

## Package layout

```text
bootstrap/library/
├── moislang.properties
├── algorithms/{search,sorting}/
├── async/                 # gated on executable async/await support
├── collections/{array,heap,map,queue,set,stack,tree}/
├── concurrency/           # gated on threads and atomic runtime primitives
├── io/                    # byte/text file APIs
├── net/{address,http}/    # address utilities now; sockets/HTTP gated
├── serialization/json/    # byte-oriented JSON encoder now
└── testing/assertions/    # reusable assertion counters
```

The source path determines the package path. Each public type stays in its
own PascalCase `.moi` file. APIs use concrete types; generic collections are
not claimed while the compiler has no generics.

## Implemented slice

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

The current runtime has no thread creation, synchronization or atomic
primitive, so `concurrency` APIs must wait rather than present unsynchronized
state as thread-safe. The compiler parses some async syntax but does not lower
it to an executable task model, so `async` APIs wait for task scheduling,
cancellation and error propagation contracts. `net` has no socket syscalls;
HTTP/client/server APIs wait for a qualified socket runtime. These are future
package areas, not implemented promises.

Collections are concrete integer collections until generics, typed hash/equal
contracts and a compatible bootstrap are available. `JsonWriter` is a JSON
encoder; parser/decoder APIs remain a follow-up slice after the token/result
contract and Unicode handling are specified.

## Acceptance gates

1. Compile each library source with the pinned bootstrap and preserve source
   package/path agreement.
2. Keep domain dependencies one-way and public imports stable.
3. Exercise collection boundary behavior, JSON escaping/structure, assertion
   accounting, file operations, and IPv4 boundaries in a later fixture slice.
4. Add `concurrency`, `async`, and socket/HTTP modules only after the compiler
   and runtime provide the required execution primitives.
