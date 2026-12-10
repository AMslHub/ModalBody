// Shared by the actual AudioWorklet and the offline scheduling tests.
export class ModalBodyRenderer {
  constructor(module, schema, rate) {
    this.schema = schema;
    this.rate = rate;
    this.wasm = new WebAssembly.Instance(module, {}).exports;
    this.wasm._initialize();
    if (this.wasm.mb_init(rate) !== 1) throw Error('Modal Body: DSP initialization failed');
    this.left = new Float32Array(this.wasm.memory.buffer, this.wasm.mb_left(), schema.maxChunk);
    this.right = new Float32Array(this.wasm.memory.buffer, this.wasm.mb_right(), schema.maxChunk);
    this.queue = [];
    this.lastHit = -Infinity;
    this.gateOff = Infinity;
    this.stats = {events: 0, late: 0, maxLateFrames: 0, separated: 0, blocks: 0,
      frames: 0, peak: 0, nonfinite: 0, queueOverflows: 0, maxBlock: 0};
  }
  enqueue(event) {
    if (!Number.isSafeInteger(event.frame) || !Array.isArray(event.values) ||
        event.values.length !== this.schema.parameters.length ||
        !event.values.every(Number.isFinite)) throw Error('Invalid Modal Body event');
    if (this.queue.length >= 4096) { this.stats.queueOverflows++; throw Error('Modal Body event queue full'); }
    // Stable insertion: simultaneous monophonic hits retain scheduling order.
    let i = this.queue.length;
    while (i > 0 && this.queue[i - 1].frame > event.frame) i--;
    this.queue.splice(i, 0, event);
  }
  cancelPending() { this.queue.length = 0; }
  stop() {
    this.cancelPending();
    this.wasm.mb_set(1, 0); // Auto Trigger off; resonator/filter states survive.
    this.wasm.mb_hit(0);
    this.gateOff = Infinity;
  }
  render(channels, startFrame) {
    const length = channels[0]?.length || 0;
    this.stats.blocks++;
    this.stats.maxBlock = Math.max(this.stats.maxBlock, length);
    let offset = 0;
    while (offset < length) {
      const frame = startFrame + offset;
      if (frame >= this.gateOff) { this.wasm.mb_hit(0); this.gateOff = Infinity; }
      let next = this.queue[0];
      let due = next ? Math.max(next.frame, next.trigger ? this.lastHit + 2 : next.frame) : Infinity;
      if (next && due <= frame) {
        this.queue.shift();
        const late = Math.max(0, frame - next.frame);
        if (next.frame < startFrame) { this.stats.late++; this.stats.maxLateFrames = Math.max(this.stats.maxLateFrames, late); }
        if (next.trigger && due > next.frame) this.stats.separated++;
        // All controls in one transaction, followed by the trigger edge.
        for (let p = 1; p < next.values.length; p++) this.wasm.mb_set(p, next.values[p]);
        if (next.trigger) {
          this.wasm.mb_hit(1);
          this.lastHit = frame;
          this.gateOff = frame + 1;
        }
        this.stats.events++;
        continue;
      }
      const count = Math.min(this.schema.maxChunk, length - offset,
        this.gateOff - frame, due - frame);
      if (!(count > 0) || this.wasm.mb_compute(count) !== count) throw Error('Modal Body render failure');
      for (let i = 0; i < count; i++) {
        let l = this.left[i], r = this.right[i];
        if (!Number.isFinite(l) || !Number.isFinite(r)) { l = r = 0; this.stats.nonfinite++; }
        channels[0][offset + i] = l;
        if (channels[1]) channels[1][offset + i] = r;
        this.stats.peak = Math.max(this.stats.peak, Math.abs(l), Math.abs(r));
      }
      offset += count;
    }
    this.stats.frames += length;
  }
  status() {
    return {...this.stats, pending: this.queue.length, sampleRate: this.rate,
      initializations: this.wasm.mb_init_count(), controlsRun: this.wasm.mb_control_count(),
      parameters: Object.fromEntries(this.schema.parameters.map(p => [p.key, this.wasm.mb_get(p.id)])),
      meters: Object.fromEntries(this.schema.meters.map((m, i) => [m.label, this.wasm.mb_meter(i)]))};
  }
}
