"""Run the compiled Linux httpSockets fixture in an isolated network namespace."""
import argparse
import os
from pathlib import Path
import socket
import statistics
import subprocess
import time

request = b"GET / HTTP/1.1\r\nHost: localhost\r\n\r\n"
response = b"HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nOK"


def receive(client, size, flags=0):
    chunks = bytearray()
    while len(chunks) < size:
        part = client.recv(size - len(chunks), flags)
        if not part:
            break
        chunks.extend(part)
    return chunks


def exchange(client, count, flags=0):
    client.sendall(request * count)
    received = receive(client, len(response) * count, flags)
    if received != response * count:
        raise RuntimeError(f"wrong HTTP response ({len(received)} bytes): {received[:60]!r}")


def scheduling(pid):
    # The first two Linux schedstat counters are CPU time and run-queue wait.
    fields = Path(f"/proc/{pid}/schedstat").read_text().split()
    return int(fields[0]) / 1e6, int(fields[1]) / 1e6


def tcp_counters():
    result = []
    for path, section, name in [("/proc/net/netstat", "TcpExt:", "DelayedACKs"),
                                ("/proc/net/snmp", "Tcp:", "RetransSegs")]:
        lines = Path(path).read_text().splitlines()
        for index in range(0, len(lines), 2):
            header = lines[index].split()
            if header[0] == section:
                result.append(int(lines[index + 1].split()[header.index(name)]))
                break
    return result


def sample(client, server, flags):
    initial = tcp_counters()
    process_cpu = time.process_time_ns()
    before = scheduling(server.pid)
    local = scheduling(os.getpid())
    timings = []
    start = time.perf_counter_ns()
    for _ in range(10):
        t0 = time.perf_counter_ns()
        exchange(client, 50, flags)
        timings.append((time.perf_counter_ns() - t0) / 1e6)
    elapsed = (time.perf_counter_ns() - start) / 1e6
    end = scheduling(server.pid)
    done = scheduling(os.getpid())
    cpu = (time.process_time_ns() - process_cpu) / 1e6
    counters = tcp_counters()
    return (elapsed, max(timings), end[0] - before[0], end[1] - before[1],
            cpu, done[1] - local[1], counters[0] - initial[0], counters[1] - initial[1])


def summarize(samples):
    for mode, rows in enumerate(samples):
        if len(rows) < 2:
            continue
        times = [row[0] for row in rows]
        rates = sorted(500000 / t for t in times)
        spread = statistics.stdev(rates) / statistics.mean(rates)
        print(f"mode={mode} blocks={len(rows)} aggregate={500000 / statistics.mean(times):.0f} "
              f"median={statistics.median(rates):.0f} "
              f"p05={rates[round(0.05 * (len(rows)-1))]:.0f} "
              f"p95={rates[round(0.95 * (len(rows)-1))]:.0f} cv={spread:.1%} "
              f"delayedAcks={sum(row[6] for row in rows)} retransmits={sum(row[7] for row in rows)}")


def profile(client, server, blocks, calibrate, wait_all):
    cpus = sorted(os.sched_getaffinity(0))
    print("logical CPUs available", len(cpus), flush=True)
    print("blocking recv uses MSG_WAITALL", wait_all)
    print("mode,ms,worstBatchMs,serverCpuMs,serverWaitMs,clientCpuMs,clientWaitMs,"
          "delayedAcks,retransmits,controlMs")
    # Affinity only affects these two processes inside the disposable container.
    # Alternate the order of the four modes to balance warmup and drift.
    samples = [[], [], [], []]
    for index in range(blocks):
        mode = (index if (index // 4) % 2 == 0 else 3 - index) % 4
        if mode >= 2:
            os.sched_setaffinity(server.pid, [cpus[0]])
            os.sched_setaffinity(0, [cpus[len(cpus) // 2]])
        else:
            os.sched_setaffinity(server.pid, cpus)
            os.sched_setaffinity(0, cpus)
        client.settimeout(None if mode % 2 else 5)
        # Independent CPU control outside the timed exchange. The server is
        # idle. No socket operation contributes to this measurement.
        control = 0.0
        if calibrate:
            start = time.process_time_ns()
            sum(range(100000))
            control = (time.process_time_ns() - start) / 1e6
        flags = socket.MSG_WAITALL if wait_all and mode % 2 else 0
        values = (*sample(client, server, flags), control)
        samples[mode].append(values)
        print(str(mode) + "," + ",".join(f"{v:.4f}" for v in values))
    os.sched_setaffinity(0, cpus)
    summarize(samples)


def exercise(server, blocks, calibrate, wait_all, two_clients, codec):
    for _ in range(300):
        if server.poll() is not None:
            raise RuntimeError(f"listener exited with {server.returncode}")
        try:
            client = socket.create_connection(("127.0.0.1", 18887), timeout=5)
            break
        except ConnectionRefusedError:
            time.sleep(0.01)
    else:
        raise TimeoutError("listener did not start")

    with client:
        client.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        if codec:
            # Stall the reader long enough to fill the nonblocking send buffer.
            time.sleep(0.25)
            expected = b'{"id":42}\x00\xff\x80\x00' + b'ab' * (4 * 1024 * 1024)
            data = receive(client, len(expected) + 1)
            status = server.wait(timeout=5)
            if status or data != expected:
                raise RuntimeError(f"codec stream mismatch, status={status}, size={len(data)}, prefix={data[:30]!r}")
            print("JSON, raw octets, ByteBuffer and 8 MiB resumed without data loss")
            return
        client.sendall(request[:4])
        time.sleep(0.01)
        if two_clients:
            # A partial request on the first socket must not stall the next.
            with socket.create_connection(("127.0.0.1", 18887), timeout=5) as other:
                exchange(other, 1)
                client.sendall(request[4:])
                if receive(client, len(response)) != response:
                    raise RuntimeError("fragmented request failed")
                for _ in range(499):
                    exchange(client, 1)
                    exchange(other, 1)
                if server.wait(timeout=5):
                    raise RuntimeError(f"reactor exited with {server.returncode}")
                print("1000 responses across two interleaved connections")
            return
        client.sendall(request[4:])
        if receive(client, len(response)) != response:
            raise RuntimeError("fragmented request failed")
        timings = []
        for _ in range(499):
            start = time.perf_counter_ns()
            exchange(client, 1)
            timings.append((time.perf_counter_ns() - start) / 1000)
        if blocks:
            import signal
            signal.alarm(60)
            profile(client, server, blocks, calibrate, wait_all)
            signal.alarm(0)
        else:
            start = time.perf_counter()
            for _ in range(10):
                exchange(client, 50)
            elapsed = time.perf_counter() - start
            print(f"499 serial median {statistics.median(timings):.1f} us, "
                  f"p99 {sorted(timings)[493]:.1f} us, 500 pipelined {500/elapsed:.0f} responses/s")
    if server.wait(timeout=5):
        raise RuntimeError(f"server exited with {server.returncode}")

def prepare(directory, blocks, nagle):
    root = Path(__file__).resolve().parents[1] / "bootstrap"
    fixture = root / "fixtures/projects/httpSockets"
    directory.mkdir(parents=True, exist_ok=True)
    source = (fixture / "Main.moi").read_text()
    if "rounds < 1000" not in source or "client.noDelay(true)" not in source:
        raise ValueError("unexpected httpSockets fixture")
    rounds = 500 + 500 * (blocks or 1)
    source = source.replace("rounds < 1000", f"rounds < {rounds}")
    if nagle:
        source = source.replace("client.noDelay(true)", "client.noDelay(false)")
    config = (fixture / "moislang.properties").read_text().replace(
        "../../../library", (root / "library").as_posix())
    for name, content in [("moislang.properties", config), ("Main.moi", source)]:
        with (directory / name).open("x", encoding="utf-8", newline="\n") as out:
            out.write(content)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("server", nargs="?")
    parser.add_argument("--prepare", type=Path, help="Create a separate fixture for the chosen load")
    parser.add_argument("--nagle", action="store_true", help="Prepare the TCP_NODELAY-off control")
    parser.add_argument("--blocks", type=int, default=0,
                        help="Linux profiling. Build fixture with 500 + 500 * blocks requests")
    parser.add_argument("--calibrate", action="store_true",
                        help="Time a fixed CPU-only loop before each block")
    parser.add_argument("--wait-all", action="store_true",
                        help="Use MSG_WAITALL in blocking client modes 1 and 3")
    parser.add_argument("--two-clients", action="store_true",
                        help="Exercise the separate httpReactor fixture")
    parser.add_argument("--codec", action="store_true", help="Exercise the httpCodec fixture")
    args = parser.parse_args()
    if args.codec and (args.prepare or args.two_clients or args.blocks):
        parser.error("the codec test requires its own fixture")
    if args.two_clients and (args.prepare or args.blocks):
        parser.error("the two-client reactor test has a fixed request count")
    if args.blocks < 0:
        parser.error("blocks must be nonnegative")
    if args.prepare:
        prepare(args.prepare, args.blocks, args.nagle)
        raise SystemExit(0)
    if not args.server or args.nagle:
        parser.error("provide a server binary or use --prepare")
    with subprocess.Popen([args.server]) as process:
        try:
            exercise(process, args.blocks, args.calibrate, args.wait_all, args.two_clients, args.codec)
        finally:
            if process.poll() is None:
                process.kill()
            print("server exit", process.wait())
