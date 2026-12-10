#!/usr/bin/env python3
"""Build the unchanged modular Faust graph as one standalone WASM reactor."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / 'build/strudel'
OUT = Path(os.environ.get('MB_OUTPUT', ROOT / 'out/strudel-v2.9.1'))
MODULES = ['TriggerDSP', 'BloomDSP', 'CrashDSP', 'OutputDSP', 'ModalUnitDSP',
           'CoreUnitDSP', 'CoreGainDSP', 'CavityDSP']
BUILD.mkdir(parents=True, exist_ok=True)
OUT.mkdir(parents=True, exist_ok=True)
source = (ROOT / 'ModalBody.dsp').read_bytes()
assert re.search(rb'MAX_BANKS\s*=\s*4\s*;', source)
assert b'declare version "2.9.1"' in source
subprocess.run(['make', 'build/dsp.stamp'], cwd=ROOT, check=True)

def flatten(items):
    for item in items:
        if 'items' in item:
            yield from flatten(item['items'])
        else:
            yield item

# Explicit short names are stable public API; Faust owns ranges and defaults.
names = ('hit auto autofreq strength humanstrength frequency size modes complexity '
         'tuning chord harmonicity detune voicing inversion chordspread core coredecay '
         'corebrightness sympathetic coupling material decay decaytracking damping '
         'brightness stiffness pluck cavity cavitysize cavitydecay position strikeamount '
         'hardness bessel excitation duration density color positionspread impact '
         'nonlinearity bloom bloomtime crash stereo volume headroom saturation limiter '
         'limitthreshold limitrelease softclip').split()
labels = re.findall(r'(?m)^\w+\s*=\s*(?:hslider|nentry|checkbox|button)\("([^"\[]+)', source.decode())
assert len(labels) == len(names), (len(labels), len(names))
short = dict(zip(labels, names))
params, meters = {}, {}
for name in MODULES:
    target = BUILD / (name + '.c')
    dsp = ROOT / 'build' / (name + '.dsp')
    if not target.exists() or target.stat().st_mtime < dsp.stat().st_mtime:
        print('Faust C with external controls:', name, flush=True)
        subprocess.run(['faust', '-t', '60', '-lang', 'c', '-ec', '-json', '-cn', name,
                        str(dsp), '-o', str(target)], check=True, timeout=70)
    meta = json.loads(dsp.with_suffix('.dsp.json').read_text())
    for item in flatten(meta['ui']):
        label = item['label']
        if label.startswith('Internal/'):
            continue
        if item['type'] in ('hbargraph', 'vbargraph'):
            meters[label] = item
            continue
        data = {k: item.get(k, 0) for k in ('init', 'min', 'max', 'step')}
        if item['type'] in ('button', 'checkbox'):
            data.update(init=0, min=0, max=1, step=1)
        data.update(key=short[label], method='mb' + short[label], label=label, type=item['type'])
        data['unit'] = next((m['unit'] for m in item.get('meta', []) if 'unit' in m), '')
        menus = [m['style'] for m in item.get('meta', []) if 'style' in m]
        if menus:
            data['symbols'] = {re.sub(r'[^a-z0-9]', '', n.lower()): int(v)
                               for n, v in re.findall(r"'([^']+)'\s*:\s*(-?\d+)", menus[0])}
        assert label not in params or params[label] == data, label
        params[label] = data
assert set(params) == set(labels), set(labels) - set(params)
ordered = [dict(params[label], id=i) for i, label in enumerate(labels)]
aliases = {'excitation': {'impulse': 0, 'metal': 1, 'wood': 2, 'felt': 3,
                         'advanced': 5, 'brush': 6, 'particle': 7, 'bounce': 8, 'friction': 9},
           'material': {'snare': 31, 'saw': 32, 'angklung': 35, 'scrap': 36},
           'chord': {'m7': 12, 'm9': 13, 'm': 4, 'maj': 3, 'min': 4}}
for p in ordered:
    p.setdefault('symbols', {}).update(aliases.get(p['key'], {}))
schema = {'name': 'Modal Body', 'version': '2.9.1', 'sourceSHA256': hashlib.sha256(source).hexdigest(),
          'maxBanks': 4, 'defaultModes': 96, 'inputs': 0, 'outputs': 2, 'maxChunk': 256,
          'parameters': ordered,
          'meters': [dict(label=k, min=v['min'], max=v['max']) for k,v in sorted(meters.items())],
          'compiler': subprocess.check_output(['faust', '--version'], text=True).splitlines()[0],
          'compilation': 'Faust -lang c -ec; WASI SDK 34 clang -O3 -fwrapv -msimd128 -ffp-contract=off, no fast-math; selective control dependencies; modular graph'}
(OUT / 'modalbody-v2.9.1.json').write_text(json.dumps(schema, indent=2) + '\n')

header = '#pragma once\n#include <stdint.h>\n#include <faust/gui/CInterface.h>\n'
for name in MODULES:
    header += (f'void* new{name}(void);\nvoid init{name}(void*,int);\n'
               f'void buildUserInterface{name}(void*,UIGlue*);\nvoid control{name}(void*);\n'
               f'void masked{name}(void*,uint64_t);\n'
               f'void compute{name}(void*,int,float**,float**);\n')
    # Derive the exact dependency graph from Faust's straight-line control code.
    # Internal indices and instance constants never change after initialization.
    # Fail closed if a future Faust version emits a different control structure.
    code = (BUILD / (name + '.c')).read_text()
    fields = dict(re.findall(r'ui_interface->add\w+\(ui_interface->uiInterface, "([^"]+)", &dsp->(\w+)', code))
    dependencies = {field: (1 << labels.index(label) if label in labels else 0)
                    for label, field in fields.items()}
    body = re.search(r'void control' + name + r'\([^)]*\) \{(.*?)\n\}', code, re.S)[1]
    assignment = r'\s*dsp->([if](?:Slow|Hbargraph|Vbargraph)\d+) = ([^;]+);'
    statements = re.findall(assignment, body)
    assert not re.sub(assignment, '', body).strip(), name
    masked = f'\n#include <stdint.h>\nvoid masked{name}({name}* dsp, uint64_t dirty) {{\n'
    masked += f'#ifdef MB_FULL_CONTROLS\n control{name}(dsp); return;\n#endif\n'
    masked += f' if (dirty == UINT64_MAX) {{ control{name}(dsp); return; }}\n'
    for field, expression in statements:
        mask = 0
        for ref in re.findall(r'dsp->(\w+)', expression):
            assert ref in dependencies or re.fullmatch(r'[if]Const\d+|fSampleRate', ref), (name, ref)
            mask |= dependencies.get(ref, 0)
        dependencies[field] = mask
        if mask:
            masked += f' if (dirty & UINT64_C({mask})) dsp->{field} = {expression};\n'
    masked += '}\n'
    (BUILD / (name + '.masked.c')).write_text(code + masked)
header += f'#define PARAM_COUNT {len(ordered)}\n#define METER_COUNT {len(meters)}\n'
header += 'static const char* param_names[] = {' + ','.join(json.dumps(p['label']) for p in ordered) + '};\n'
header += 'static const float param_defaults[] = {' + ','.join(str(float(p['init']))+'f' for p in ordered) + '};\n'
header += 'static const char* meter_names[] = {' + ','.join(json.dumps(k) for k in sorted(meters)) + '};\n'
(BUILD / 'modules.h').write_text(header)
sdk = Path(os.environ.get('WASI_SDK_PATH', ROOT / 'build/strudel-tools/wasi-sdk-34.0-x86_64-linux'))
clang = sdk / 'bin/clang'
if not clang.is_file():
    raise SystemExit('Install WASI SDK 34 or set WASI_SDK_PATH; see strudel/README.md')
# Only Faust headers come from the host; system headers must come from WASI.
flags = ['-O3', '-ffp-contract=off', '-fwrapv', '-msimd128', '-DFAUSTFLOAT=float',
         '-idirafter', '/usr/include', '-I'+str(BUILD)]
if os.environ.get('MB_FULL_CONTROLS'):
    flags += ['-DMB_FULL_CONTROLS']
objects = []
for name in MODULES:
    obj = BUILD / (name + '.o')
    subprocess.run([str(clang), *flags, '-include', 'faust/gui/CInterface.h', '-c',
                    str(BUILD / (name + '.masked.c')), '-o', str(obj)], check=True)
    objects.append(str(obj))
exports = ['mb_init', 'mb_set', 'mb_get', 'mb_hit', 'mb_compute', 'mb_left', 'mb_right',
           'mb_meter', 'mb_init_count', 'mb_control_count']
subprocess.run([str(clang), *flags, '-mexec-model=reactor',
                str(ROOT / 'strudel/src/engine.c'), *objects, '-lm',
                '-Wl,--initial-memory=16777216', '-Wl,--max-memory=16777216',
                *['-Wl,--export='+n for n in exports],
                '-o', str(OUT / 'modalbody-v2.9.1.wasm')], check=True)
assert hashlib.sha256((ROOT / 'ModalBody.dsp').read_bytes()).hexdigest() == schema['sourceSHA256']
print('Built', OUT / 'modalbody-v2.9.1.wasm', flush=True)
