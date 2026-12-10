export function resolveModalBodyParameters(schema, value = {}, noteToFrequency = globalThis.getFreq) {
  const grouped = value.mbparams ?? {};
  if (!grouped || typeof grouped !== 'object' || Array.isArray(grouped))
    throw Error('mbparams expects an object');
  const known = new Set(schema.parameters.flatMap(p => [p.key, p.method, p.label]));
  known.add('instance'); known.add('mbinstance');
  for (const key of Object.keys(grouped)) if (!known.has(key)) throw Error('Unknown Modal Body parameter: ' + key);
  let trigger = true;
  const values = schema.parameters.map(p => {
    const supplied = value[p.method] !== undefined || grouped[p.key] !== undefined ||
      grouped[p.method] !== undefined || grouped[p.label] !== undefined;
    let raw = grouped[p.label] ?? grouped[p.method] ?? grouped[p.key] ?? p.init;
    // Individual methods take precedence regardless of chain ordering.
    if (value[p.method] !== undefined) raw = value[p.method];
    // Strudel note names/MIDI values become Hz before the event enters the queue.
    // Explicit Modal Body frequency controls always take precedence.
    if (p.key === 'frequency' && !supplied && value.note != null) {
      if (typeof noteToFrequency !== 'function')
        throw Error('Modal Body note() requires Strudel getFreq()');
      raw = noteToFrequency(value.note);
      if (!Number.isFinite(raw) || raw <= 0) throw Error('Invalid Modal Body note: ' + String(value.note));
    }
    // Warm turns double-quoted object values into mini-notation patterns too.
    // A single literal is safe to unwrap; rhythmic object fields belong in mb...().
    if (raw?._Pattern) {
      if (raw.__pure === undefined) throw Error('Use single-quoted fixed values in mbparams, or ' + p.method + '() for patterns');
      raw = raw.__pure;
    }
    let number;
    if (typeof raw === 'boolean') number = +raw;
    else if (typeof raw === 'number') number = raw;
    else if (typeof raw === 'string') {
      const text = raw.trim();
      if (text !== '' && Number.isFinite(Number(text))) number = Number(text);
      else number = p.symbols[text.toLowerCase().replace(/[^a-z0-9]/g, '')];
    }
    if (!Number.isFinite(number)) throw Error('Invalid ' + p.method + ': ' + String(raw));
    number = Math.min(p.max, Math.max(p.min, number));
    if (p.step >= 1) number = p.min + Math.round((number - p.min) / p.step) * p.step;
    if (p.key === 'hit') trigger = supplied ? number !== 0 : true;
    return number;
  });
  return {values, trigger};
}

export function resolveModalBodyInstance(value = {}) {
  let raw = value.mbinstance ?? value.mbparams?.mbinstance ?? value.mbparams?.instance ?? 0;
  if (typeof raw === 'string' && raw.trim() !== '') raw = Number(raw);
  if (!Number.isInteger(raw) || raw < 0 || raw > 7)
    throw Error('mbinstance expects an integer from 0 to 7');
  return raw;
}
