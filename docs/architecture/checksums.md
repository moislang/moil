# Incremental checksums

The preview `moilang.library.hash.Checksum<T>` contract consumes ordered
blocks of unsigned octets. Use `hash.crc32.Crc32` for accidental corruption
checks and `hash.fnv.Fnv1a32` for deterministic non-cryptographic hashing.
Neither algorithm authenticates a package, message or sender.

Both implementations expose `Checksum<int64>`. The low 32 bits hold the
digest and the upper bits are zero. Callers choose a wire byte order when
serializing the number.

| Operation | Behavior |
| --- | --- |
| `update(block: ByteBuffer): bool` | Accepts an empty block. Rejects an invalid buffer with `false` and leaves the prior digest intact. |
| `sum(): T` | Returns the current digest. Further updates continue the same stream. |
| `reset(): void` | Restores the empty input state. |

Each instance holds a mutable accumulator. Give each independent stream its
own instance. Updates read the immutable buffer without retaining it or
allocating a second copy. `ByteBuffer` itself copies and validates the input,
so callers control peak input storage by choosing a block size.

```moi
package example
import moilang.library.binary.ByteBuffer
import moilang.library.hash.crc32.Crc32

func main(): int {
    let crc = Crc32()
    if crc.update(ByteBuffer([49, 50, 51])) == false { return 1 }
    if crc.update(ByteBuffer([52, 53, 54, 55, 56, 57])) == false { return 2 }
    let high: int64 = 52212
    if crc.sum() != high * 65536 + 14630 { return 3 }
    return 42
}
```

The [CRC-32/ISO-HDLC parameters](https://reveng.sourceforge.io/crc-catalogue/17plus.htm#crc.cat.crc-32-iso-hdlc)
use a reflected polynomial of `EDB88320`, with all bits set for both the
initial accumulator and final XOR. [FNV-1a in RFC 9923](https://www.rfc-editor.org/rfc/rfc9923.html#section-2)
uses the 32-bit basis `811C9DC5` and multiplies by 16777619 after each XOR.

| Octets | CRC-32 | FNV-1a 32 |
| --- | --- | --- |
| Empty | `00000000` | `811C9DC5` |
| ASCII `123456789` | `CBF43926` | `BB86B11C` |
| Hex `00 80 FF` | `E9C0AED4` | `B0EECB36` |

Run `moil run bootstrap/fixtures/projects/hashContracts/Main.moi` from the
repository root. The [consumer](../../bootstrap/fixtures/projects/hashContracts/Main.moi)
returns 42 on success. The algorithms require 64-bit integer operations and
use no host services. The Windows x86-64 bootstrap VM has been exercised.
Native targets, embedded systems and WebAssembly need separate qualification.
