# Portable ustar reader

The preview package `moilang.library.archive.tar` reads uncompressed archives
from an immutable `ByteBuffer`. The reader returns detached entries in archive
order. It has no filesystem operations. It never creates files or directories,
resolves links, restores permissions or runs an external tool.

## Reading an archive

The [tarContracts project](../../bootstrap/fixtures/projects/tarContracts/Main.moi)
builds deterministic archives in memory and checks both data and failures.
Applications can choose smaller limits for smaller inputs.

```moi
let reader = TarReader(3584, 3, 6)
let result = reader.read(input)
```

The constructor takes a maximum input byte count, maximum entry count and
maximum cumulative payload byte count. Here a 3,584-byte archive can contain
three entries with six payload bytes in total. Directories count as entries.
Zero limits are valid. The smallest accepted archive has two zero blocks
and occupies 1,024 bytes.

`read(input: ByteBuffer)` returns `Result<TarEntry[], TarError>`. Failure
discards partial results. Each entry exposes `path(): string`,
`isDirectory(): bool` and `content(): ByteBuffer`. Directory content is empty.
The reader checks the remaining payload budget before copying a member.
These budgets count logical bytes and entries. Heap use also includes the
caller's buffer, integer array storage, metadata and temporary copies.

## Accepted format

The [GNU tar manual's POSIX header layout](https://www.gnu.org/software/tar/manual/tar.pdf#page=214)
and [checksum description](https://www.gnu.org/software/tar/manual/tar.pdf#page=219)
describe the fields used by this reader. The preview accepts a strict subset.

- Each 512-byte header must have the `ustar` signature with a terminating
  zero, version `00` and an unsigned checksum computed with the checksum
  field filled with spaces. This sum covers the header only. It provides
  no payload integrity or authentication guarantee.
- Supported members are regular files (flag `0` or NUL) and directories
  (flag `5`) with zero size. Links, devices, sparse files, GNU long names,
  extended PAX records and other type flags fail the entire read.
- Size and checksum use terminated ASCII octal fields. Sizes must fit a
  nonnegative Moi `int`. The reader ignores user, group, mode and time fields.
- Member padding must be zero. Two zero blocks terminate the archive.
  Extra whole zero blocks are allowed. Other trailing data is rejected.

## Names and extraction

The reader joins a nonempty prefix and name with a slash. Both fields must
have zero padding after their first NUL. Names must be valid UTF-8 with
nonempty relative components. A directory may have one trailing slash.
The path policy rejects dot components, trailing dots or spaces, ASCII
control bytes, backslashes, colons, wildcard characters and common reserved
device names such as `NUL` and `COM1`.

**An accepted name is still untrusted archive metadata.** Multiple entries
can have the same path. The reader does not resolve conflicts between files
and directories, filesystem aliases, Unicode normalization, case folding or
existing links. A separate extractor would need to enforce destination
containment, handle collisions and validate platform-specific names at the
point of use.

## Errors and verification

`TarError.offset` identifies a zero-based field or block boundary, or the
input length for missing bytes. `message()` gives the reason.

| Code | Meaning |
| --- | --- |
| 1 | Invalid limits or byte buffer |
| 2 | Input, entry or cumulative payload limit exceeded |
| 3 | Incomplete data, padding or end marker error |
| 4 | Unsupported header signature, version or invalid size |
| 5 | Missing, malformed or incorrect checksum |
| 6 | Unsupported entry type |
| 7 | Invalid archive name |

Run `moil run bootstrap/fixtures/projects/tarContracts/Main.moi` with the
self-hosted compiler. Exit status 42 verifies archive structure, exact
budgets, binary payloads, UTF-8 prefixes, checksums, unsafe paths and error
offsets on the bootstrap VM. Native and bare-metal execution remain unqualified.
