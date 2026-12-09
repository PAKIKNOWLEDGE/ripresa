#!/usr/bin/env python
"""frametime probe judge — reads a frametime.log and prints the acceptance verdict.

Usage: python tools/judge-frametime.py [frametime.log]
Acceptance (AGENTS.md rule 8): dt median locked to refresh period, >12ms spike
rate < 0.3%, and no spike within 3 frames after a zero-sleep frame.
"""
import statistics
import sys

SPIKE_MS = 12.0
ACCEPT_RATE = 0.30  # percent


def judge(path):
    lines = open(path).readlines()
    cols = [l.split() for l in lines]
    dt = [float(c[2]) * 1000 for c in cols]
    sl = [float(c[3]) for c in cols]
    # skip startup (first 100 frames: window init, cache load)
    dt, sl = dt[100:], sl[100:]
    n = len(dt)

    med = statistics.median(dt)
    fps = 1000 / med
    spikes = sum(1 for d in dt if d > SPIKE_MS)
    rate = spikes / n * 100

    # zero-sleep → next-3-frames spike correlation (the limiter regression signature)
    zs = [i for i in range(n) if sl[i] == 0]
    chained = sum(1 for i in zs if any(dt[i + k] > SPIKE_MS for k in range(1, 4) if i + k < n))

    print(f"file          : {path}")
    print(f"frames        : {n}")
    print(f"dt median     : {med:.2f} ms  ({fps:.0f} fps)")
    print(f"spikes >{SPIKE_MS:.0f}ms  : {spikes}/{n} = {rate:.2f}%   (accept < {ACCEPT_RATE}%)")
    print(f"zero-sleep    : {len(zs)} frames; chained spike within 3 frames: {chained}")
    print()

    checks = []
    checks.append(("dt median near 6.94ms (144Hz lock)", abs(med - 6.944) < 1.0))
    checks.append((f"spike rate < {ACCEPT_RATE}%", rate < ACCEPT_RATE))
    checks.append(("zero-sleep no longer causes spikes", chained == 0 or len(zs) == 0))

    ok = True
    for label, passed in checks:
        print(f"[{'PASS' if passed else 'FAIL'}] {label}")
        ok = ok and passed
    print()
    print("VERDICT:", "ACCEPTED — land it" if ok else "REJECTED — keep digging")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(judge(sys.argv[1] if len(sys.argv) > 1 else "frametime.log"))
