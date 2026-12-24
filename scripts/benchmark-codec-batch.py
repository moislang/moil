"""Compare prebuilt codecBatch programs. Run each sample in a fresh process."""
import argparse
import hashlib
import json
import math
import os
from pathlib import Path
import statistics
import subprocess
import time


def measure(command):
    start = time.perf_counter_ns()
    with subprocess.Popen(command, stdout=subprocess.DEVNULL) as child:
        if os.name == "nt":
            import ctypes as ct
            from ctypes import wintypes as win

            class Counters(ct.Structure):
                _fields_ = [("cb", win.DWORD), ("faults", win.DWORD),
                            ("peak", ct.c_size_t), ("other", ct.c_size_t * 7)]

            child.wait()
            handle = win.HANDLE(int(child._handle))
            values = [ct.c_ulonglong() for _ in range(4)]
            if not ct.windll.kernel32.GetProcessTimes(handle, *(ct.byref(x) for x in values)):
                raise ct.WinError()
            cpu = (values[2].value + values[3].value) / 10000
            mem = Counters()
            mem.cb = ct.sizeof(mem)
            if not ct.windll.psapi.GetProcessMemoryInfo(handle, ct.byref(mem), mem.cb):
                raise ct.WinError()
            peak = mem.peak
        else:
            import sys
            _, status, usage = os.wait4(child.pid, 0)
            child.returncode = os.waitstatus_to_exitcode(status)
            cpu = (usage.ru_utime + usage.ru_stime) * 1000
            peak = usage.ru_maxrss * (1 if sys.platform == "darwin" else 1024)
        if child.returncode != 42:
            raise RuntimeError((command, child.returncode))
    return (time.perf_counter_ns() - start) / 1e6, cpu, peak


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("images", type=Path, nargs="+")
    parser.add_argument("--vm", type=Path, help="Run all MLBC images through the same VM")
    parser.add_argument("--samples", type=int, default=30)
    parser.add_argument("--warmup", type=int, default=3)
    args = parser.parse_args()
    if args.samples < 1 or args.warmup < 0:
        parser.error("invalid sample or warmup count")
    runs = {image.resolve(): [] for image in args.images}
    for index in range(-args.warmup, args.samples):
        for image in (reversed(runs) if index % 2 else runs):
            command = [args.vm.resolve(), image, "run"] if args.vm else [image]
            values = measure(command)
            if index >= 0:
                runs[image].append(values)
    for image, samples in runs.items():
        wall, cpu, peak = zip(*samples)
        print(json.dumps(dict(
            image=image.name, sha256=hashlib.sha256(image.read_bytes()).hexdigest(),
            bytes=image.stat().st_size, samples=len(samples),
            median_ms=statistics.median(wall),
            p95_ms=sorted(wall)[math.ceil(len(wall) * .95) - 1],
            median_cpu_ms=statistics.median(cpu), median_peak_rss_bytes=statistics.median(peak),
        )))


if __name__ == "__main__":
    main()
