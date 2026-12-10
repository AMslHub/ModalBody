// Replaced by pack_strudel.py; no fetch, CDN or local server is used at playback.
(() => {
  const schema = __MODAL_BODY_SCHEMA__;
  const wasmBase64 = __MODAL_BODY_WASM__;
  const workletSource = __MODAL_BODY_WORKLET__;
  const key = '__modalBodyV291';
  const state = globalThis[key] ||= {schema, compiled: null, session: null,
    controlsRegistered: false, nextID: 0, modules: new WeakMap()};
  if (state.schema.integrationSHA256 !== schema.integrationSHA256)
    throw Error('Different Modal Body build already installed; reload once');

  function createSession(context) {
    const session = {context, instances: new Map(), pending: new Map(),
      disposed: false, stopped: false, stopSerial: 0};
    const getInstance = id => {
      id = resolveModalBodyInstance({mbinstance: id});
      const instance = session.instances.get(id);
      if (!instance) throw Error('Modal Body instance ' + id + ' is not loaded. Use await loadMyModalBody({instances: ' + (id + 1) + '}) first');
      return instance;
    };
    session.manager = {
      context, schema,
      // Preserve the original single-instance API for instance 0.
      get node() { return getInstance(0).node; },
      get output() { return getInstance(0).output; },
      get instanceIds() { return [...session.instances.keys()].sort((a,b) => a-b); },
      getInstance,
      event(time, value = {}) { getInstance(resolveModalBodyInstance(value)).event(time, value); },
      status() { return getInstance(0).status(); },
      async statusAll() {
        return Object.fromEntries(await Promise.all(this.instanceIds.map(async id => [id, await getInstance(id).status()])));
      },
      cancelPending() { for (const instance of session.instances.values()) instance.cancelPending(); },
      stop() {
        session.stopped = true; session.stopSerial++;
        for (const instance of session.instances.values()) instance.stop();
      },
      resume() {
        session.stopped = false;
        for (const instance of session.instances.values()) instance.resume();
      },
    };
    return session;
  }

  async function createInstance(session, id) {
    const ctx = session.context;
    if (!state.compiled) state.compiled = WebAssembly.compile(
      Uint8Array.from(atob(wasmBase64), c => c.charCodeAt(0))
    ).catch(error => { state.compiled = null; throw error; });
    const module = await state.compiled;
    if (!state.modules.has(ctx)) {
      const url = URL.createObjectURL(new Blob([workletSource], {type: 'text/javascript'}));
      const loading = ctx.audioWorklet.addModule(url)
        .catch(error => { state.modules.delete(ctx); throw error; })
        .finally(() => URL.revokeObjectURL(url));
      state.modules.set(ctx, loading);
    }
    await state.modules.get(ctx);
    if (session.disposed) throw Error('Modal Body AudioContext changed while loading');
    const node = new AudioWorkletNode(ctx, 'modalbody-v2.9.1', {
      numberOfInputs: 0, numberOfOutputs: 1, outputChannelCount: [2],
      processorOptions: {module, schema},
    });
    const output = ctx.createGain();
    const requests = new Map();
    let readyResolve, readyReject;
    const ready = new Promise((resolve, reject) => { readyResolve = resolve; readyReject = reject; });
    const timer = setTimeout(() => readyReject(Error('Modal Body worklet startup timed out')), 15000);
    node.port.onmessage = ({data}) => {
      if (data.type === 'ready') readyResolve();
      if (data.type === 'status') { requests.get(data.id)?.({...data.status, instanceId: id}); requests.delete(data.id); }
      if (data.type === 'error') { console.error('Modal Body ' + id + ':', data.message); readyReject(Error(data.message)); }
    };
    node.onprocessorerror = () => { console.error('Modal Body AudioWorklet failed: ' + id); readyReject(Error('AudioWorklet failure')); };
    try {
      await ready;
      if (session.disposed) throw Error('Modal Body AudioContext changed while loading');
    } catch (error) { node.disconnect(); node.port.close(); throw error; }
    finally { clearTimeout(timer); }
    output.gain.value = session.stopped ? 0 : 1;
    // Warm rebuilds its master output when switching projects. Keep our own
    // bridge so reconnecting never removes analysers attached to public output.
    const route = ctx.createGain();
    let connectedMaster = null;
    const ensureConnected = () => {
      const master = getSuperdoughAudioController().output?.destinationGain;
      if (!master || master.context !== ctx) throw Error('Modal Body: compatible Strudel master output unavailable');
      if (master === connectedMaster) return;
      route.disconnect();
      connectToDestination(route);
      connectedMaster = master;
    };
    const dispose = () => { node.disconnect(); output.disconnect(); route.disconnect(); node.port.close(); };
    try { ensureConnected(); node.connect(output); output.connect(route); }
    catch (error) { dispose(); throw error; }
    const instance = {
      id, context: ctx, node, output, schema, dispose,
      event(time, value = {}) {
        if (!Number.isFinite(time)) throw Error('Invalid Modal Body event time');
        const event = resolveModalBodyParameters(schema, value);
        event.frame = Math.round(time * ctx.sampleRate);
        ensureConnected();
        node.port.postMessage({type: 'event', event});
      },
      cancelPending() { node.port.postMessage({type: 'cancel'}); },
      stop() {
        node.port.postMessage({type: 'stop'});
        output.gain.cancelScheduledValues(ctx.currentTime);
        output.gain.setTargetAtTime(0, ctx.currentTime, 0.005);
      },
      resume() {
        ensureConnected();
        output.gain.cancelScheduledValues(ctx.currentTime);
        output.gain.setTargetAtTime(1, ctx.currentTime, 0.005);
      },
      status() {
        const requestID = ++state.nextID;
        return new Promise((resolve, reject) => {
          const timeout = setTimeout(() => { requests.delete(requestID); reject(Error('Modal Body status timeout')); }, 2000);
          requests.set(requestID, status => { clearTimeout(timeout); resolve(status); });
          node.port.postMessage({type: 'status', id: requestID});
        });
      },
    };
    session.instances.set(id, instance);
    return instance;
  }

  function ensureInstance(session, id) {
    if (session.instances.has(id)) return Promise.resolve(session.instances.get(id));
    if (!session.pending.has(id)) {
      const pending = createInstance(session, id).finally(() => session.pending.delete(id));
      session.pending.set(id, pending);
    }
    return session.pending.get(id);
  }

  globalThis.loadMyModalBody = async function loadMyModalBody(options = {}) {
    const count = options?.instances ?? 1;
    if (!options || typeof options !== 'object' || Array.isArray(options) ||
        !Number.isInteger(count) || count < 1 || count > 8)
      throw Error('loadMyModalBody expects {instances: 1..8}');
    if (typeof registerSound !== 'function' || typeof registerControl !== 'function' ||
        typeof register !== 'function' || typeof getAudioContext !== 'function' ||
        typeof connectToDestination !== 'function' || typeof getSuperdoughAudioController !== 'function')
      throw Error('Modal Body requires Strudel Warm audio and pattern functions');
    const ctx = getAudioContext();
    if (!ctx.audioWorklet) throw Error('AudioWorklet unavailable: use HTTPS and a supported browser');
    if (state.session && state.session.context !== ctx) {
      state.session.disposed = true;
      state.session.manager.stop();
      for (const instance of state.session.instances.values()) {
        instance.dispose();
      }
      state.session = null;
    }
    const session = state.session ||= createSession(ctx);
    const stopSerial = session.stopSerial;
    const scheduler = globalThis.strudelMirror?.repl?.scheduler;
    if (scheduler && state.scheduler !== scheduler) {
      const onToggle = scheduler.onToggle;
      scheduler.onToggle = function(started, ...args) {
        if (started) state.session?.manager.resume(); else state.session?.manager.stop();
        return onToggle?.call(this, started, ...args);
      };
      state.scheduler = scheduler;
    }
    // Allocate before scheduling, never in the sound callback or on each hit.
    await Promise.all(Array.from({length: count}, (_, id) => ensureInstance(session, id)));
    if (session.disposed) throw Error('Modal Body AudioContext changed while loading');
    if (!state.controlsRegistered) {
      for (const p of schema.parameters) Object.assign(globalThis, registerControl(p.method));
      Object.assign(globalThis, registerControl('mbinstance'));
      globalThis.mbparams = register('mbparams', (params, pat) => {
        resolveModalBodyParameters(schema, {mbparams: params});
        resolveModalBodyInstance({mbparams: params});
        return pat.fmap(value => ({...value, mbparams: {...value.mbparams, ...params}}));
      });
      state.controlsRegistered = true;
    }
    // Project switching clears Warm's sound map, independently of our DSP pool.
    // Replacing this one key is idempotent and does not create another body.
    state.onTrigger ||= (time, value) => state.session.manager.event(time, value);
    registerSound('modalbody', state.onTrigger, {type: 'synth', prebake: true});
    session.manager.cancelPending();
    if (session.stopSerial === stopSerial) session.manager.resume();
    globalThis.modalBody = session.manager;
    return session.manager;
  };
})();
