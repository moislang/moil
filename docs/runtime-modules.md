# Runtime modules

The installed CLI resolves these preview packages on the VM and native host.
Application code imports individual host capabilities. The host interface follows the same project visibility rules as any other class.

| Import | Static methods |
| --- | --- |
| `moilang.library.runtime.environment.Environment` | `variable(name)`, `arguments()`, `option(name, variable, fallback)` |
| `moilang.library.runtime.variables.EnvironmentVariables` | `get(name)`, `getOrDefault(name, fallback)` |
| `moilang.library.runtime.process.ProcessArguments` | `count()`, `at(index)`, `all()`, `named(name)` |
| `moilang.library.runtime.files.Files` | `exists(path)`, `readText(path)`, `writeText(path, value)`, `readBytes(path)`, `writeBytes(path, data)` |

```mois
package example
import moilang.library.runtime.environment.Environment
import moilang.library.io.Console

func main(): int {
    Console.printline(Environment.option("port", "PORT", "8080"))
    return 0
}
```

`PORT=9000 moil run Main.moi --port 4200` prints 4200. The first nonempty
value wins in the order command line, environment, fallback. Named arguments
use the first exact match among `port=value`, `--port=value` and `--port value`.
Indices start at zero after the executable and driver options. Out-of-range
indices yield an empty string. `all()` returns a new array.

The original lookup helpers are read-only. Empty names and names containing NUL or
`=` yield an empty string. The host ABI also represents absent and empty
values with the same empty string in the original lookup. For required
configuration use the checked lookup below.

## Current process and standard streams

Use `CheckedProcess` when an empty value is meaningful. For example, this
program accepts an explicitly empty variable, returns 2 when it is absent
and writes the value without adding a newline.

```mois
package example

import moilang.library.runtime.process.CheckedProcess
import moilang.library.runtime.process.ProcessError
import moilang.library.core.Success
import moilang.library.core.Failure

func main(): int {
    let process = CheckedProcess()
    let value = process.variable("GREETING")
    let status = match value {
        Success(text) -> 0,
        Failure(reason) -> reason.code()
    }
    if status != 0 { return status }
    return match process.writeOut(value.valueOr("")) {
        Success(count) -> 0,
        Failure(reason) -> reason.code()
    }
}
```

Each method returns `Result<T, ProcessError>`. Errors expose `code()`,
`message()`, `missing()` and `endOfInput()`. Error messages omit the input.

| Operation | Success | Failure codes |
| --- | --- | --- |
| `argument(index)` | Owned UTF-8 string at a zero-based program argument index, including an empty argument | 2 outside the range, 6 invalid UTF-8 |
| `variable(name)` | First exact, case-sensitive match in the inherited environment, including an empty value | 1 invalid name, 2 absent, 6 invalid value |
| `readLine()` | One UTF-8 line without LF or CRLF, including an empty line or final unterminated text | 3 EOF before any bytes, 4 failed read, 6 malformed UTF-8 |
| `writeOut(text)`, `writeError(text)` | UTF-8 byte count on stdout or stderr | 6 invalid UTF-8, 7 failed write |
| `exitStatus(value)` | An integer in 0 through 255 for the caller to return from `main` | 8 out of range |
| `setVariable(name, value)`, `removeVariable(name)` | `true`, including removal of an absent name | 1 invalid name, 6 invalid value, 9 shared environment |
| `run(path, arguments)` | Integer exit status after waiting for a child | 10 invalid request, 11 launch or wait failure, 12 termination by signal |
| `capture(path, arguments, input)` | UTF-8 stdout after a successful native child exit, including empty output | 5 unavailable, 6 invalid UTF-8 output, 10 invalid request, 11 unsuccessful child or transfer |

Names must be nonempty UTF-8 without NUL or `=`. Changes apply to Moi
lookups and the environment passed to future child processes. They do
not change the parent shell or a foreign library's libc environment.
Set variables on the root before launching workers. While worker packets
share the environment, mutation fails. Values permit `=` and empty strings.
The runtime releases its private environment on exit. A host
that filters the inherited environment makes filtered names appear absent.
The API provides no sandbox or extra privileges. Arguments exclude compiler
options and the executable. `exitStatus` validates without terminating the
process, so normal cleanup still runs. Zero conventionally means success.

Descriptors 0, 1 and 2 are borrowed and never closed. Reads block until
newline, EOF or error. A failed read discards partial data. Writes retry
short transfers, can leave partial output on error and preserve embedded
NULs. Host signals such as SIGPIPE can terminate the program before a
write returns. The transitional executor reports code 5 for unavailable
checked environment and stream calls. Use a matching compiler and VM for
bytecode containing runtime calls 17 through 22, or distribute it using
`moil bundle app.mlbc -o app-dist`. The installed POSIX driver validates
the image and packages its own VM alongside the unchanged bytecode.

```mois
let process = CheckedProcess()
let changed = process.setVariable("GREETING", "Olá")!
let status = process.run("/usr/bin/printenv", ["GREETING"])!
let removed = process.removeVariable("GREETING")!
return status
```

`run` requires an absolute executable path and UTF-8 arguments without
NUL. The encoded request is limited to 1 MiB and the OS may impose a
smaller limit. The child inherits standard streams and the working
directory. No PATH search or shell expansion is performed. A close-on-exec
pipe reports launch failure separately from an actual exit of 127.
The call is synchronous and exposes no child handle or timeout.
Run `sh scripts/test-child-process.sh /path/to/moil` for inheritance,
argument boundaries, repeated launch failures and relocating the bundle.

`capture` accepts the same executable and argument format as `run`. It sends
up to 2 MiB through stdin, reads stdout concurrently and inherits stderr.
The native adapter rejects output of 2,097,408 bytes or more. Failed calls
discard partial output. Callers choose any timeout supported by the child.
The bootstrap VM reports unavailable. The
[host capture fixture](../bootstrap/fixtures/projects/hostCapture/Main.moi)
checks both paths, including a transfer larger than the pipe buffer.

Package client policy lives in [mpkg](https://github.com/moislang/mpkg).
New clients supply their own process arguments. Native runtime call 14
retains its prior request bytes for compatibility with existing clients.

Run `sh scripts/test-checked-process.sh /path/to/moil` for the VM and
native executable. For cross-target tests pass `--executable /path/to/program`
or `--vm /path/to/compiler /path/to/process.mlbc`. The script controls
the environment, pipes input from files, compares both output streams and
checks exit codes, closed descriptors and malformed text.

## Checked file operations

Use a `CheckedFiles` instance when callers need to distinguish an empty file
from a failed read. Reads and writes return a `Result`. This example treats
an absent optional file as empty and reports all other failures.

```mois
package example

import moilang.library.runtime.files.CheckedFiles
import moilang.library.runtime.files.FileError
import moilang.library.core.Success
import moilang.library.core.Failure
import moilang.library.io.Console

func main(): int {
    let files = CheckedFiles()
    let contents = files.readText("notes.txt")
    let status = match contents {
        Success(value) -> 0,
        Failure(reason) -> reason.code()
    }
    if status == 2 { return 0 }
    if status != 0 { return status }
    Console.printline(contents.valueOr(""))
    return 0
}
```

| Method | Result on success |
| --- | --- |
| `readText(path)` | UTF-8 string, including the empty string |
| `readBytes(path)` | An owned `int[]` with values from 0 to 255 |
| `writeText(path, value)` | Number of UTF-8 bytes written |
| `writeBytes(path, data)` | Number of bytes written, including zero bytes |
| `metadata(path)` | A `FileMetadata` snapshot of the target |

For single-command native tools, `supportsAtomicReplace()` reports support
for two additional boolean operations. `lockForProcess(path)` creates or
truncates a dedicated lock file, waits for the exclusive lock and holds its
descriptor until process exit. Acquire it once per lock path and never use
the data file itself as the lock. After successfully writing `path.next`,
`replaceNext(path)` atomically renames that sibling over `path`. Writers
must coordinate access to the staging file. The bootstrap VM returns
`false` for all three methods.

Import `moilang.library.runtime.files.FileMetadata` for the success type of
`Result<FileMetadata, FileError>`. For example, `let info = files.metadata("notes.txt")!`
propagates lookup errors. The lookup follows symbolic links and does not open
the file for reading. A file with no read permissions can still have visible
metadata. A dangling link gives error 2.

Use `info.isFile()` for regular files and `info.isDirectory()` for directories.
`info.permissions()` returns the low nine permission bits (416 for octal 0640).
`sizeBytes` and `modifiedSeconds` are 64-bit integers. The modification time
is measured in whole seconds since the Unix epoch plus the fractional part
in `modifiedNanoseconds`. Call `metadata` again to observe later changes.

Use postfix `!` to propagate failures or match the `FileError` to recover.
The error exposes `path`, `code()`, `message()`, `missing()` and `denied()`.
The zero-based `offset` identifies an invalid input byte or the first missing
byte of a truncated UTF-8 sequence. Other failures use -1.

| Code | Meaning |
| --- | --- |
| 1 | Empty path, embedded NUL or malformed UTF-8 path |
| 2 | Missing file or directory component during read or metadata lookup |
| 3 | Permission denied during read open or metadata lookup |
| 4 | Other open, read or close failure during reading |
| 5 | Checked read or metadata lookup unavailable in the transitional bootstrap executor |
| 6 | Text is invalid UTF-8 |
| 7 | Byte outside 0 through 255 |
| 8 | The host could not open, write or close the destination |
| 9 | Other metadata lookup failure |

Relative paths use the process working directory. The library passes the path
to the host without normalization. Reads collect the entire file, including
short reads before EOF, and discard partial data on failure. Writes validate
the input before opening the destination. They truncate an existing file and
can leave partial output on failure. The writer closes the descriptor once,
even after a failed write. Success requires both the full transfer and a
successful close. There is no rollback or durability guarantee (`fsync`).

The original static `Files` API remains available. Its read methods can return
empty data on failure and its byte writer returns void. Use the matching native
compiler and runtime for checked operations. Bytecode using host calls 15 or 16
requires an updated executor.

Run `sh scripts/test-checked-files.sh /path/to/moil` to exercise the
[fixture](../bootstrap/fixtures/projects/checkedFiles/Main.moi) in isolated
directories. The permission test runs when a mode-000 file is unreadable.
To compare prebuilt artifacts on another host, pass
`--artifacts /path/to/compiler /path/to/files.mlbc /path/to/executable`.
This mode checks both memory reports and compares the output files. It
skips the extra probe build, which needs the source tree.
An isolated native runtime forces short transfers, a read failure after
partial progress and a close failure after a complete write.

The native implementations tested here target macOS and Linux on ARM64.
They use Darwin `stat` and Linux `newfstatat` respectively. The fixture
uses UTC for the modification time, creates a sparse file when `truncate`
or `mkfile` is available and exercises write failure on hosts with
`/dev/full`. Permission checks depend on the process credentials.

## Pulsars and HTTP sockets

See the [concurrency and transport preview](research/pulsar-http.md) for the
VM task APIs, Linux readiness queue, supported targets and benchmark procedure.

See [preview host contracts](architecture/host-apis.md) for checked file operations, native loopback TCP and UDP, and the HTTPS provider.
