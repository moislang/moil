# Pulsars and HTTP transport preview

Tracking issues [#144](https://github.com/moislang/moil/issues/144) and [#143](https://github.com/moislang/moil/issues/143).

## Calling a Pulsar on the VM

```moi
package example
import moilang.library.concurrency.pulsar.Pulsar

pulsar func calculate(value: int): int { return value * 2 }

func main(): int {
    let task = calculate(21)
    let result = task.join()
    return result.valueOr(0)
}
```

Importing `Pulsar` enables typed handles. The declared return type describes
the payload. A call creates a `Pulsar<T>` and schedules its body. Existing
fire-and-forget calls without the import retain their original execution path.
The typed path uses cooperative VM tasks. It does not run CPU work on
multiple cores. A task yields when it must wait for another task or for a
synchronization operation. A CPU loop without waits can delay other tasks.

- `join()` consumes one `Result<T, PulsarError>`. A pending `tryJoin()` leaves
  the result available. All copies of a handle refer to the same result.
  Cancellation takes effect at the next scheduling turn. A parent completes
  after its children. Join failed tasks to observe their errors.
- `PulsarGroup<T>` offers `add`, `joinAny`, `joinAll`, `cancelAll` and counts.
  `Supervisor<T>.joinAll()` returns individual results in submission order.
  `restart(factory, retries)` repeats failed attempts within the supplied
  budget. Use a factory whose side effects tolerate repetition.
- `Channel<T>(capacity)` supplies separate senders and receivers. Zero
  capacity requires a waiting reader. Positive capacity bounds the FIFO.
  `send` waits for space and `trySend` returns false if unavailable.
  `receive` and `tryReceive` return a result. Channel error 1 means
  unavailable and 2 means closed. Buffered messages can drain after close.
  Release each endpoint when done. The compiler adds lexical cleanup and
  the VM tracks task captures. The last sender or receiver closes the channel.
- `Mutex<T>.lock()` returns a scoped guard. Check `isLocked()` before using
  a `tryLock()` guard. `get` and `set` copy values across the boundary.
  `ConditionVariable<T>.waitWhile` releases and reacquires the guard around
  waits. `Semaphore.acquire()` returns a scoped permit. Release guards before
  joining work that might need the same lock.

The compiler warns about direct file operations, mutations to copied
arguments, discarded typed results and launches in loops. The file conflict
check covers adjacent top-level task launches with direct FileSystem calls
and identical literal paths or direct parameters bound to those literals.
It does not resolve aliases, indirect effects or general control flow.
A stalled VM reports a deadlock. Timed waits, preemption, a reusable
multicore pool and native typed joins are still outstanding.

Run `python scripts/test-pulsars.py PATH_TO_COMPILER` from the repository root.

## Linux TCP transport

`moilang.library.net.http.HttpSockets` owns one IPv4 loopback listener,
connection or readiness queue. The raw host operations remain internal.
The native Linux targets use nonblocking close-on-exec sockets, accept4,
MSG_NOSIGNAL and level-triggered epoll. The VM and Darwin return -38 when
opening a listener or readiness queue. No Windows native target exists.

1. Call `listener.listen(port, backlog)` and `queue.openQueue()`.
2. Register `queue.watch(listener, token, false, false)`. Poll returns up to
   64 tokens. Use `tokenAt(i)` for each ready entry. Readiness may also mean
   EOF or an error. A timeout of zero polls once. A negative one waits.
3. Accept into an unused socket with `client.accept(listener)`. Set
   `client.noDelay(true)` for small writes and register the new connection.
4. Read with `client.read(limit)` and immediately check `bytesRead()`.
   Zero is EOF. Negative results are Linux errno values with reversed sign.
   A read returns a new string of up to 65,504 bytes. Preserve partial
   messages and any bytes following the end of the current message.
5. Call `client.write(data)` once per message. The compiler infers the type.
   Strings, octet arrays (`int[]`) and `ByteBuffer` are raw. Other supported
   values use [typed JSON](../architecture/codecs.md). A nonnegative return
   counts the full accepted payload in bytes, including any queued suffix.
   Each connection retains at most one message of up to 1 MiB. A second
   write returns -11 until the first drains. Invalid data returns -22.
   While `client.hasPending()`, register writable interest using
   `queue.watch(client, token, true, true)` and call `client.flush()` on
   readiness. Zero means drained, -11 means wait again. Resume read interest
   after draining. HttpReactor handles this before applying the callback
   action. The caller supplies HTTP headers and message boundaries.
6. Close on completion. Close is idempotent and removes the descriptor from
   epoll. Use distinct, nonnegative tokens through 2147483647.

`HttpReactor.serve(port, backlog, capacity, idleMs, handler)` creates the
sockets inside one native Pulsar. It owns a bounded slot table and accepts
up to 32 connections per readiness turn. The callback receives the socket
and slot index. Return 1 for read, 2 for write, 0 to close or -1 to stop.
The idle timeout applies to the whole poll. The callback runs on the
reactor task. A blocking or CPU-heavy callback delays the other connections.

These APIs expose raw transport. The test programs know the exact request
length and send a fixed HTTP/1.1 response. They do not implement a general
HTTP parser, request validation, chunked decoding, TLS or per-client
deadlines. Keep these fixtures on loopback.

## Measuring variance

The client validates every byte. One fragmented request and 499 serial
requests precede the timed pipeline. Each sample contains ten batches of
50 requests on one persistent connection. A run with 200 samples therefore
needs a server built for 100,500 requests. The script creates a separate
fixture to keep the default smoke test small.

```sh
python3 scripts/test-http-sockets.py --prepare build/socket-load --blocks 200
moil build build/socket-load/Main.moi --emit-asm x86_64-unknown-linux-gnu -o build/socket.s
clang --target=x86_64-unknown-linux-gnu -c build/socket.s -o build/socket.o
ld.lld -static -o build/socket build/socket.o
python3 scripts/test-http-sockets.py ./build/socket --blocks 200
```

Run in an isolated Linux network namespace. TCP counters are namespace-wide.
The output gives elapsed time, worst batch, server and client CPU time,
Linux run-queue wait, delayed ACKs, retransmissions and throughput variation.
Modes 0 and 1 use default affinity. Modes 2 and 3 pin each process to a
separate logical CPU when available. Even modes give the Python client a
five-second timeout. Odd modes use blocking reads. The order alternates.
Use `--calibrate` to measure a CPU-only control before each sample or
`--wait-all` to test MSG_WAITALL in the blocking modes. Use `--nagle` with
`--prepare` to disable TCP_NODELAY in the fixture. For the separate
`httpReactor` executable, pass `--two-clients` to test an incomplete request
and an active peer.

### Local measurements on 2026-12-24

Linux containers on Docker Desktop exposed 12 logical CPUs. All tests used
loopback with external networking disabled. The client was Python 3.13.

| Linux x86-64 load | Responses | Median rate per 500 | 5th percentile | 95th percentile | Rate CV |
| --- | ---: | ---: | ---: | ---: | ---: |
| No compiler process | 300,000 | 51,294/s | 43,093/s | 54,149/s | 7.6% |
| Concurrent compiler self-build | 300,000 | 50,994/s | 38,197/s | 54,259/s | 10.4% |

Each row pools three runs across all four client modes. The two conditions
were sequential. These data show an association with contention and do not
isolate host CPU frequency, VM scheduling or kernel costs. Neither row
recorded a delayed ACK or a retransmission. Guest run-queue wait for the
two processes combined was below 0.19 ms at the 95th percentile. CPU time
charged to the server closely tracked elapsed time. A separate CPU-only
control before each block had weak correlation with elapsed time (r = 0.19).
Pinning the two processes improved the unloaded median by about 3% in
timeout mode. The spread persisted.

For the original timeout client with default affinity, combining 10 blocks
into 5,000-response windows reduced the unloaded coefficient of variation
from 7.8% to 4.9%. Compare repeated, warmed runs and report the tails.
A single 500-response window lasts about 10 ms. One millisecond of extra
work reduces its reported throughput by about 9%.

A separate A/B test on emulated Linux ARM64 changed only TCP_NODELAY.
With Nagle enabled, three 500-response trials took 399.1 to 402.8 ms with
nine delayed ACKs each. With TCP_NODELAY they took 20.8 to 21.9 ms with
zero delayed ACKs. This accounts for the original large stalls. The
remaining x86-64 variation has no single confirmed cause. These numbers
measure the fixed transport fixture, without a general HTTP parser or
production handler.
