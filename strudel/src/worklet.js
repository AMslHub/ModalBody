class ModalBodyProcessor extends AudioWorkletProcessor {
  constructor(options) {
    super();
    const {module, schema} = options.processorOptions;
    this.renderer = new ModalBodyRenderer(module, schema, sampleRate);
    this.failed = false;
    this.port.onmessage = ({data}) => {
      try {
        if (data.type === 'event') this.renderer.enqueue(data.event);
        else if (data.type === 'cancel') this.renderer.cancelPending();
        else if (data.type === 'stop') this.renderer.stop();
        else if (data.type === 'status') this.port.postMessage({type: 'status', id: data.id, status: this.renderer.status()});
      } catch (error) { this.port.postMessage({type: 'error', message: error.message}); }
    };
    this.port.postMessage({type: 'ready'});
  }
  process(inputs, outputs) {
    if (this.failed) return true;
    try { this.renderer.render(outputs[0], currentFrame); }
    catch (error) {
      this.failed = true;
      outputs[0].forEach(channel => channel.fill(0));
      this.port.postMessage({type: 'error', message: error.message});
    }
    return true; // Persistent monophonic source, including during silence.
  }
}
registerProcessor('modalbody-v2.9.1', ModalBodyProcessor);
