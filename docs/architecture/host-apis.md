# Preview host APIs

The project compiler reserves raw host calls for compiler and library adapters.
Only explicitly exported classes cross a project boundary. Select individual
capabilities instead.

```moi
package example
import moilang.library.runtime.variables.EnvironmentVariables
import moilang.library.runtime.files.Files

func main(): int {
    let edition = EnvironmentVariables.get("EDITION")
    if edition == "" { return 1 }
    if !Files.writeText("edition.txt", edition) { return 2 }
    return 0
}
```

The environment facade rejects empty keys, NUL and equals signs. Missing
and empty values both read as an empty string. Use CheckedProcess.variable
if absence needs a separate result. Private classes and top-level functions
are file-local. Private methods and fields belong to their declaring type.
The project index lists public types. This is a language boundary, not a
sandbox for untrusted code.

## Files

CheckedFiles.readLines validates the whole file as UTF-8. LF and CRLF end
lines, a lone CR is data and a final newline adds no phantom line.
CheckedFiles.copyFile reads the source before opening the destination and
returns the copied byte count. Both operations use memory proportional to
the source. A write can truncate an existing file. The copy does not
preserve metadata or guarantee atomic replacement. An unavailable checked
reader returns FileErrorKind.Unavailable. See [the fixture](../../bootstrap/fixtures/projects/checkedIo/Main.moi).

## Native Linux loopback

[The peer fixture](../../bootstrap/fixtures/projects/loopbackPeers/Main.moi)
uses nonblocking IPv4 descriptors restricted to 127.0.0.1, ports 1–65535.
HttpSockets.connectLoopback returns zero on initiation. Poll for writability,
then check the first I/O. TCP can split and coalesce writes. On read, check
bytesRead for EOF (zero), would-block (-11) and other errors. Flush a
pending suffix before writing a new message. Readiness does not prove
successful connection. Close all descriptors and the queue.

UdpSocket.connectLoopback binds the local port and selects one peer.
Send 0–65507 octets per datagram. Invalid octets fail with -22 and oversized
payloads with -90. A receive consumes at most one packet. An empty array
with bytesRead equal to zero is a valid zero-length packet, while -11 means
no packet is ready. No delivery, order or retransmission guarantee is added.

## HTTP and TLS

HttpHeaders.add validates field tokens and rejects control bytes other than
horizontal tab in values. values(name) returns an ordered, case-insensitive
snapshot. Keep repeated Set-Cookie values separate.

HttpClient.get accepts an ASCII HTTPS URL and returns a typed result with
a UTF-8 body up to 1 MiB and a numeric HTTP status. A 404 is a successful
exchange. Check successful() for the 2xx range. NetworkError codes 1–4
mean invalid URL, provider or capture failure, invalid response length
and invalid status. Use trusted destinations. URLs are visible in process
arguments. This helper does not implement a destination allowlist.

The preview provider requires CheckedProcess.capture and /usr/bin/curl.
It disables the default curl configuration and URL globbing, permits only
HTTPS, requires TLS 1.2 or later, preserves certificate and hostname checks
and does not follow redirects. Connect timeout is five seconds, total
timeout fifteen. The host supplies trust roots. This is an HTTPS client,
with no raw TLS socket or server. See [curl TLS verification](https://curl.se/docs/sslcerts.html)
and [curl options](https://curl.se/docs/manpage.html).

Run `bash scripts/test-host-apis.sh path/to/compiler` from the checkout.
The optional `--linux` gate requires Linux x86-64, GNU binutils, timeout,
curl, Node and OpenSSL in a disposable environment with local ports
19443 and 19911–19913 free. The HTTPS test uses a short-lived test CA and
checks 200, 404 and a hostname mismatch. No production credentials are used.
