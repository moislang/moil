# Bounded double-ended queue

`moilang.library.collections.queue.Deque<T>` is a preview collection for
applications that need a fixed number of slots and access to both ends.
It implements `Iterable<T>` and shares circular storage with `RingBuffer<T>`.
The ring owns indexing, capacity checks and clearing of removed slots.

```moi
package example
import moilang.library.collections.queue.Deque

func main(): int {
    let pending = Deque<int>(2, 0)
    if !pending.offerLast(40) || !pending.offerFirst(2) { return 1 }
    var total = 0
    for value in pending { total = total + value }
    return total
}
```

## Contract

| Operation | Behavior |
| --- | --- |
| `Deque<T>(limit: int, vacant: T)` | Reserve the slots and fill them with `vacant`. A nonpositive limit produces capacity zero. |
| `capacity(): int`, `count(): int`, `remaining(): int` | Report the number of slots, occupied slots and free slots respectively. |
| `isEmpty(): bool`, `isFull(): bool` | A zero-capacity deque is both empty and full. |
| `offerFirst(value: T): bool`, `offerLast(value: T): bool` | Insert at the requested end. At capacity, return false and preserve all pending entries. |
| `peekFirst(missing: T): T`, `peekLast(missing: T): T` | Read the selected end without removing it. Return `missing` when empty. |
| `removeFirst(missing: T): T`, `removeLast(missing: T): T` | Return the removed item and clear its slot. Return `missing` without mutation when empty. |
| `snapshot(): T[]` | Copy the occupied slots in front-to-back order. |
| `iterator(): Iterator<T>` | Traverse a fresh snapshot. Call `value()` only after `advance()` returns true. |

The deque retains its vacant value for reuse. A stored value can equal
either `vacant` or `missing`. Check `isEmpty()` before removal when that
distinction matters. Clearing a slot releases the ring's reference to the
item. A returned item or a prior snapshot can still retain it.

Each traversal sees the ordering and membership at the time the iterator
was created. Later edits at either end leave that traversal intact. Snapshots
are shallow, so changes to a referenced object can still be visible through
the snapshot. The fixed slot count does not bound memory held by elements
or snapshots. The collection provides no synchronization.

## Verification

Run `moil run bootstrap/fixtures/projects/dequeContracts/Main.moi` with the
self-hosted compiler. The [consumer](../../bootstrap/fixtures/projects/dequeContracts/Main.moi)
returns 42 for disabled, singleton and full queues, wraparound, rejected
offers, mutation during traversal, nested generic elements and mixed
front insertion and block operations on the underlying ring.

For `Deque<int>`, a string passed to `offerFirst` or `removeLast` and a
boolean passed to `offerLast` produce `MOISL4007`. The VM checks exercise
the portable implementation. Native resource-release qualification remains
open under [#140](https://github.com/moislang/moil/issues/140).
