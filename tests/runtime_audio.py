#!/usr/bin/env python3
"""WSLg integration check: run the GUI and measure its PulseAudio loopback."""
import array
import argparse
import math
from pathlib import Path
import re
import subprocess
import sys
import time

root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--buffer", type=int, default=1024, help="Audio buffer in frames")
parser.add_argument("--excitation-type", type=int, choices=range(10), default=0,
                    help="Excitation type; 5-9 test the extended stochastic modes")
parser.add_argument("--sympathetic-mix", type=float, default=0,
                    help="Sympathetic resonance mix (0-1)")
parser.add_argument("--material", type=int, choices=range(37),
                    help="Modal body index; defaults to the Plucked Strings test preset")
parser.add_argument("--test-seconds", type=int, default=12, help="Test duration in seconds (3-300)")
parser.add_argument("--stress-test", action="store_true", help="Use the demanding audio preset")
args = parser.parse_args()
if not 3 <= args.test_seconds <= 300:
    parser.error("--test-seconds must be between 3 and 300")
build = root / "build"
build.mkdir(exist_ok=True)
raw = build / "ModalBody-loopback.raw"
with raw.open("wb") as capture, (build / "loopback.log").open("w") as capture_log:
    recorder = subprocess.Popen(
        ["parec", "--device=RDPSink.monitor", "--format=float32le", "--rate=48000",
         "--channels=2", "--latency-msec=100"],
        stdout=capture, stderr=capture_log,
    )
    try:
        time.sleep(0.3)
        if recorder.poll() is not None:
            raise RuntimeError("PulseAudio recorder failed; see build/loopback.log")
        with (build / "runtime.log").open("w") as log:
            result = subprocess.run(
                [str(build / "ModalBody"), "--buffer", str(args.buffer), "--smoke-test",
                 "--excitation-type", str(args.excitation_type),
                 "--sympathetic-mix", str(args.sympathetic_mix),
                 "--test-seconds", str(args.test_seconds),
                 "--screenshot", str(build / "ModalBody.png")]
                + (["--stress-test"] if args.stress_test else [])
                + (["--material", str(args.material)] if args.material is not None else []),
                stdout=log, stderr=subprocess.STDOUT, timeout=args.test_seconds + 18,
            )
        if result.returncode:
            raise RuntimeError("Application failed; see build/runtime.log")
    finally:
        recorder.terminate()
        try:
            recorder.wait(timeout=3)
        except subprocess.TimeoutExpired:
            recorder.kill()
            recorder.wait()

samples = array.array("f")
data = raw.read_bytes()
samples.frombytes(data[:len(data) // 4 * 4])
if sys.byteorder != "little":
    samples.byteswap()
if not samples or not all(math.isfinite(x) for x in samples):
    raise RuntimeError("Missing or non-finite loopback samples")
peak = max(abs(x) for x in samples)
rms = math.sqrt(sum(x * x for x in samples) / len(samples))
if peak > 0.981:
    raise RuntimeError(f"Loopback peak {peak:.6f} exceeds the DSP output ceiling")
if rms < 1e-6:
    raise RuntimeError("No audible signal reached the PulseAudio output")
# The presets retrigger before the resonances have faded.
# Trim startup/shutdown silence and reject missing output inside that signal.
# PortAudio's native PulseAudio backend can insert zeros without setting its
# callback underflow flag, so the callback statistics alone are insufficient.
audible = [i for i in range(len(samples) // 2)
           if max(abs(samples[2 * i]), abs(samples[2 * i + 1])) > 1e-5]
if not audible:
    raise RuntimeError("No audible stereo frames in the loopback recording")
silent_run = longest_silence = 0
for i in range(audible[0], audible[-1] + 1):
    if samples[2 * i] == 0 and samples[2 * i + 1] == 0:
        silent_run += 1
        longest_silence = max(longest_silence, silent_run)
    else:
        silent_run = 0
gap_ms = longest_silence / 48
if gap_ms >= 20:
    raise RuntimeError(f"Audio dropout: {gap_ms:.1f} ms of silence inside the signal")
runtime_log = (build / "runtime.log").read_text()
report = re.search(r"Audio: (\d+) frames, peak (\S+), underruns (\d+)", runtime_log)
if report is None or int(report[3]) != 0:
    raise RuntimeError("Missing audio statistics or reported underruns; see build/runtime.log")
print(f"PASS: actual WSLg audio output, excitation type {args.excitation_type}; "
      f"material {args.material if args.material is not None else 23}; "
      f"buffer {args.buffer}; {args.test_seconds}s; stress {args.stress_test}; "
      f"sympathetic mix {args.sympathetic_mix:g}; "
      f"{len(samples) // 2} stereo frames, "
      f"peak {peak:.6f}, RMS {rms:.6f}, longest silent gap {gap_ms:.2f} ms; "
      "screenshot build/ModalBody.png")
print("Application report:")
for line in runtime_log.splitlines():
    if line.startswith(("Audio:", "Audio stream:")):
        print(line)
