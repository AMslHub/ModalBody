#!/usr/bin/env python3
"""Compile small Faust modules instead of expanding a 96-mode expression tree."""
from pathlib import Path
import re
import signal
import subprocess
import sys
import time

root = Path(__file__).resolve().parents[1]
build = root / "build"
build.mkdir(exist_ok=True)
source = (root / "ModalBody.dsp").read_text()
process_definition = re.search(r"(?m)^process\s*=", source)
if process_definition is None:
    raise SystemExit("Expected a process definition")
definitions = source[:process_definition.start()]
# Preserve the equations, but prevent Faust's box evaluator from repeatedly
# expanding nested chord expressions before conversion to shared signals.
table_pattern = r"(?m)^(chordCount|chord[2-6])\s*=\s*\(([^;]+)\)\s*:\s*ba\.selectn\(36,int\(chord\)\);"
definitions, table_count = re.subn(
    table_pattern,
    lambda m: f"{m[1]} = rdtable(waveform{{{m[2]}}},int(chord));",
    definitions,
)
if table_count != 6:
    raise SystemExit("Expected six constant chord tables")
for function in ("anchorSemi", "anchorRank", "invertedSemi", "voicingOctaves",
                 "spreadOctaves", "voicedSemi", "pitchClass", "nearestVoicedNote",
                 "chordCandidate", "closerTone", "nearestChordSemi",
                 "chordShift", "modeRatioAt", "safeFrequency",
                 "rawRatio", "modeAmplitude", "modeDecay", "strikeGain",
                 "spectralLevel", "modalRadius"):
    pattern = rf"(?m)^{function}\(([^)]+)\)\s*="
    definitions, matches = re.subn(pattern,
        lambda m: f"{function}({m[1]}) = ({m[1]}) : {function}Signal;\n"
                  f"{function}Signal({m[1]}) =", definitions)
    if matches != 1:
        raise SystemExit(f"Expected one definition of {function}")
banks = int(re.search(r"MAX_BANKS\s*=\s*(\d+)\s*;", source).group(1))
if not 1 <= banks <= 4:
    raise SystemExit("MAX_BANKS must be between 1 and 4")
(build / "ModalBodyConfig.hpp").write_text(
    f"#pragma once\ninline constexpr int modalBodyBanks = {banks};\n")
modules = {
    "TriggerDSP": "process = excitation;",
    "BloomDSP": "process = bloomExcitation;",
    "CrashDSP": "process = crashExcitation;",
    "OutputDSP": "process = si.bus(2) : (*(masterGain),*(masterGain)) : (saturate,saturate) : protectStereo;",
    "ModalUnitDSP": 'modeK = nentry("Internal/Mode",1,1,24,1);\n'
                    'modeG = nentry("Internal/Generation",0,0,3,1);\n'
                    'process = modeUnit(modeK,modeG);',
    "CoreUnitDSP": 'coreK = nentry("Internal/Mode",1,1,6,1);\n'
                   'process = coreUnit(coreK);',
    "CoreGainDSP": 'process = si.bus(2) : (*(effectiveCore),*(effectiveCore));',
    "CavityDSP": "process = cavityBank;",
}
for name, process in modules.items():
    dsp_file = build / f"{name}.dsp"
    header = build / f"{name}.hpp"
    dsp_file.write_text(definitions + process + "\n")
    print(f"Faust: {name}", flush=True)
    started = time.monotonic()
    try:
        subprocess.run(["faust", "-t", "45", "-cn", name, str(dsp_file), "-o", str(header)],
                       check=True, timeout=55)
    except subprocess.CalledProcessError as error:
        header.unlink(missing_ok=True)
        if error.returncode == -signal.SIGALRM:
            print(f"Faust: {name} exceeded its 45-second compilation limit", file=sys.stderr)
        else:
            print(f"Faust: {name} failed with return code {error.returncode}", file=sys.stderr)
        sys.exit(1)
    except subprocess.TimeoutExpired:
        header.unlink(missing_ok=True)
        print(f"Faust: {name} exceeded the 55-second process timeout", file=sys.stderr)
        sys.exit(1)
    print(f"Faust: {name} completed in {time.monotonic() - started:.2f}s", flush=True)
