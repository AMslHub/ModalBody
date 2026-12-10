#!/usr/bin/env python3
"""Assemble the copy/paste prebake; every playback dependency is embedded."""
import base64
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'strudel/src'
OUT = ROOT / 'out/strudel-v2.9.1'
schema = json.loads((OUT / 'modalbody-v2.9.1.json').read_text())
schema['instanceControl'] = {'method': 'mbinstance', 'key': 'instance', 'init': 0,
                             'min': 0, 'max': 7, 'preload': 'loadMyModalBody({instances: N})'}

def js_literal(value):
    # Warm's prebake transpiler interprets double-quoted strings as mini notation.
    # Single-quote every embedded string, including JSON labels and base64.
    if isinstance(value, str):
        escapes = {'\\': '\\\\', "'": "\\'", '\n': '\\n', '\r': '\\r', '\t': '\\t',
                   '\b': '\\b', '\f': '\\f', '\u2028': '\\u2028', '\u2029': '\\u2029'}
        return "'" + ''.join(escapes.get(c, c if ord(c) >= 32 else f'\\u{ord(c):04x}') for c in value) + "'"
    if isinstance(value, dict):
        return '{' + ','.join(js_literal(k) + ':' + js_literal(v) for k,v in value.items()) + '}'
    if isinstance(value, list):
        return '[' + ','.join(js_literal(v) for v in value) + ']'
    return json.dumps(value, allow_nan=False)
renderer = (SRC / 'renderer.mjs').read_text().replace('export class ', 'class ', 1)
worklet = renderer + '\n' + (SRC / 'worklet.js').read_text()
params = (SRC / 'parameters.mjs').read_text().replace('export function ', 'function ')
template = (SRC / 'prebake.js').read_text()
schema.pop('integrationSHA256', None)
schema['integrationSHA256'] = hashlib.sha256(
    (json.dumps(schema, sort_keys=True) + template + worklet + params).encode()
    + (OUT / 'modalbody-v2.9.1.wasm').read_bytes()).hexdigest()
(OUT / 'modalbody-v2.9.1.json').write_text(json.dumps(schema, indent=2) + '\n')
template = template.replace('  const schema =', params + '\n  const schema =', 1)
for key, value in {
    '__MODAL_BODY_SCHEMA__': schema,
    '__MODAL_BODY_WASM__': base64.b64encode((OUT / 'modalbody-v2.9.1.wasm').read_bytes()).decode(),
    '__MODAL_BODY_WORKLET__': worklet,
}.items():
    template = template.replace(key, js_literal(value))
header = ('// Modal Body V2.9.1 — Strudel Warm Prebake\n'
          '// Gesamten Text in Settings > Prebake kopieren, speichern und neu laden.\n'
          '// Im Pattern zuerst: await globalThis.loadMyModalBody()\n'
          '// WASM und AudioWorklet sind eingebettet; kein eigener Server erforderlich.\n')
(OUT / 'Modal-Body-Prebake-v2.9.1.txt').write_text(header + template)
(OUT / 'Modal-Body-Testpattern-v2.9.1.txt').write_text((ROOT / 'strudel/Testpattern.txt').read_text())
(OUT / 'Modal-Body-Multi-Testpattern-v2.9.1.txt').write_text((ROOT / 'strudel/Multi-Testpattern.txt').read_text())
(OUT / 'Modal-Body-Noten-Testpattern-v2.9.1.txt').write_text((ROOT / 'strudel/Noten-Testpattern.txt').read_text())
notes = (ROOT / 'strudel/Parameter-notes.txt').read_text()
notes += '\nALLE 53 PARAMETER\n\n'
for p in schema['parameters']:
    notes += (f"{p['method']}(Wert) / mbparams-Schlüssel: {p['key']}\n"
              f"  Faust: {p['label']}\n"
              f"  init={p['init']:g}; min={p['min']:g}; max={p['max']:g}; step={p['step']:g}"
              f"; Einheit: {p.get('unit') or 'ohne Einheit'}\n\n")
notes += '\nSYMBOLISCHE NAMEN (einschließlich Kurzformen)\n\n'
for p in schema['parameters']:
    if p['symbols']:
        notes += p['method'] + ':\n'
        for value in sorted(set(p['symbols'].values())):
            names = [name for name, number in p['symbols'].items() if number == value]
            notes += f"  {value}: {', '.join(names)}\n"
        notes += '\n'
notes += '\nQUELLSTAND\nSHA256 ModalBody.dsp: ' + schema['sourceSHA256'] + '\n'
(OUT / 'Modal-Body-Parameter-v2.9.1.txt').write_text(notes)
print('Packed', OUT / 'Modal-Body-Prebake-v2.9.1.txt')
