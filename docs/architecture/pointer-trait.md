# Pointer and local ownership

[Implementation issue #157](https://github.com/moislang/moil/issues/157)
tracks this experimental self-hosted subset. Run the project CLI from the
repository root. The project resolver loads `moilang.library.memory` from
`bootstrap/library/memory`. The installed CLI also includes these sources.

## Membership and access

`moilang.library.memory.contract.Pointer` is a marker trait. A function may require
`P: Pointer` without requiring a payload operation. The implementing class
carries the type parameter. Each public smart pointer has a PascalCase name
ending in `Pointer` and a matching file. Contracts, regions and option types
keep their own names. Native pointer and reference type spellings remain
separate language features.

```moi
package memory

import moilang.library.memory.contract.Pointer
import moilang.library.memory.pointer.SoloPointer

func accept<P: Pointer>(pointer: P): int { return 1 }

func main(): int {
    var number = SoloPointer.new(40)
    *number = *number + 2
    return *number + accept(number) - 1
}
```

The expression `*number` requires both `Pointer` and `Readable<T>`.
The assignment `*number = value` requires `Pointer` and `Writable<T>`.
The initial lowering uses the ordinary instance methods `read(): T` and
`write(next: T): void`. A generic blanket implementation uses
`impl Readable for MyPointer<T> {}`. The parser pairs trait and class
parameters by position and verifies the resulting method signatures.
The [custom pointer](../../bootstrap/fixtures/memory/PointerCustom.moi)
counts every read. The [marker-only case](../../bootstrap/fixtures/memory/PointerMarker.moi)
declares a method named read and still fails dereference.

## Implemented subset

| Implementation | Behavior covered by fixtures |
|---|---|
| `CorePointer<T>` | Managed cell, read, write and rejection of a null factory argument |
| `SoloPointer<T>` | Factory, replacement, swap, transfer to a new local, take, intoValue and checked loans |
| `LensPointer<T>` | Shared local read of the owner's cell |
| `LensMutPointer<T>` | Exclusive local read and write through the same cell |
| `OrbitPointer<T>` | Explicit share, per-handle release, non-atomic owner and observer counts |
| `EchoPointer<T>` | Local observation and promotion to `Option<OrbitPointer<T>>` while the payload is live |
| `RegionPointer<T>` | Individual slots invalidated by restore or reset, including after reuse of the same allocation depth |

For local loans, bind `owner.borrow()` or `owner.borrowMut()` directly
to a local. The loan lasts to the end of that block. The checker tracks
the owner's local slot and the view's declaration. An exclusive loan
blocks access to the owner. Shared loans permit other shared loans and
reads. Returning a tracked view directly or passing it as an ordinary
argument is rejected. See [the block examples](../../bootstrap/fixtures/memory/PointerLoans.moi).

Passing a named `Exclusive` handle such as `SoloPointer<T>` by value
moves it. Arguments are checked in evaluation order. The direct
`swap` method exchanges two values and keeps both handles live.
[The duplicate argument fixture](../../bootstrap/fixtures/memory/SoloPointerDuplicate.moi)
checks the diagnostic at the second use.

A named local implementing `moilang.library.core.Releasable` receives a release call on ordinary
scope exit, return, break and continue, in reverse declaration order.
A direct local move clears the source slot. Returning a named handle
transfers it to the caller. Library release methods tolerate repeated
cleanup. The local observer retains the control data after the last owner
empties the payload slot. Taking a promoted value transfers cleanup from
the option to the receiving local. `LocalOnly` rejects direct task captures
of the local owner and observer. No capability grants atomicity.

Use `Region<int>([])` to construct the current region. Checkpoints are
allocation depths. Restore rejects depths outside the active range and
releases slots in reverse order. Reading a stale slot traps with the
underlying empty-array error. Each slot is a separate managed allocation.

## Limits

- The subset uses managed classes and arrays. It has no raw address API,
  stable-address proof, allocator policy, or guarantee of zero overhead.
  It does not yet provide general reference syntax or lifetime inference.
- Calls returning views, aliases through aggregate storage, construction
  through positional fields, reassignment, shadowing, unnamed temporaries,
  exceptional exits and generic payloads with their own ownership require
  further analysis. Direct field visibility checks do not seal constructors.
  A lexical loan check does not prove uniqueness for arbitrary programs.
- Access resolution currently recognizes contract names and selected
  method names. Qualified symbol identity, general borrowing through
  user-defined methods and verified Typed IR effects remain open.
- Concurrent observation, atomic ownership, pinning, volatile operations,
  synchronized guards and safe atomic publication require runtime and type
  system work. `StellarPointer`, `AnchorPointer`, `VaultPointer`,
  `PrismPointer`, `FluxPointer`, `BeaconPointer` and
  `StellarBeaconPointer` remain planned. Task snapshots cannot implement a
  shared counter or a concurrent weak upgrade.
