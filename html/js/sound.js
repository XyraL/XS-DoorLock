const Sfx = (() => {
    let ctx = null;
    let master = null;
    let enabled = true;
    let base = 0.5;

    function ensure() {
        if (!ctx) {
            const Ctx = window.AudioContext || window.webkitAudioContext;
            if (!Ctx) return null;
            ctx = new Ctx();
            master = ctx.createGain();
            master.gain.value = 1;
            master.connect(ctx.destination);
        }
        if (ctx.state === 'suspended') ctx.resume();
        return ctx;
    }

    function output(volume, pan) {
        const gain = ctx.createGain();
        gain.gain.value = volume;
        if (ctx.createStereoPanner) {
            const panner = ctx.createStereoPanner();
            panner.pan.value = Math.max(-1, Math.min(1, pan || 0));
            gain.connect(panner);
            panner.connect(master);
        } else {
            gain.connect(master);
        }
        return gain;
    }

    function tone(dest, type, freq, start, length, level, endFreq) {
        const osc = ctx.createOscillator();
        const env = ctx.createGain();
        osc.type = type;
        osc.frequency.setValueAtTime(freq, start);
        if (endFreq) osc.frequency.exponentialRampToValueAtTime(endFreq, start + length);
        env.gain.setValueAtTime(0.0001, start);
        env.gain.exponentialRampToValueAtTime(level, start + 0.006);
        env.gain.exponentialRampToValueAtTime(0.0001, start + length);
        osc.connect(env);
        env.connect(dest);
        osc.start(start);
        osc.stop(start + length + 0.03);
    }

    function noise(dest, start, length, level, freq, q, kind = 'bandpass') {
        const frames = Math.max(1, Math.ceil(ctx.sampleRate * length));
        const buffer = ctx.createBuffer(1, frames, ctx.sampleRate);
        const data = buffer.getChannelData(0);
        for (let i = 0; i < frames; i += 1) data[i] = Math.random() * 2 - 1;
        const src = ctx.createBufferSource();
        src.buffer = buffer;
        const filter = ctx.createBiquadFilter();
        filter.type = kind;
        filter.frequency.value = freq;
        filter.Q.value = q || 1;
        const env = ctx.createGain();
        env.gain.setValueAtTime(level, start);
        env.gain.exponentialRampToValueAtTime(0.0001, start + length);
        src.connect(filter);
        filter.connect(env);
        env.connect(dest);
        src.start(start);
        src.stop(start + length + 0.03);
    }

    const SOUNDS = {
        keypress: (d, t) => tone(d, 'square', 1046, t, 0.05, 0.16),
        beep: (d, t) => tone(d, 'sine', 1320, t, 0.09, 0.45),
        granted: (d, t) => { tone(d, 'sine', 1175, t, 0.08, 0.4); tone(d, 'sine', 1568, t + 0.1, 0.13, 0.4); },
        deny: (d, t) => { tone(d, 'square', 233, t, 0.2, 0.22); tone(d, 'square', 185, t + 0.22, 0.26, 0.22); },
        chirp: (d, t) => tone(d, 'sine', 880, t, 0.2, 0.3, 2100),
        scan: (d, t) => { tone(d, 'sine', 520, t, 0.7, 0.08, 980); noise(d, t, 0.7, 0.05, 2400, 4); },
        swipe: (d, t) => noise(d, t, 0.2, 0.55, 3200, 0.9),
        bolt: (d, t) => { noise(d, t, 0.06, 0.9, 900, 1.3); tone(d, 'triangle', 150, t, 0.12, 0.55, 70); noise(d, t + 0.1, 0.06, 0.55, 1700, 1.6); },
        maglock: (d, t) => { tone(d, 'sawtooth', 112, t, 0.3, 0.2); noise(d, t + 0.29, 0.06, 0.8, 1300, 1.5); },
        click: (d, t) => { noise(d, t, 0.04, 0.8, 2600, 2); tone(d, 'triangle', 320, t, 0.05, 0.3, 130); },
        shackle: (d, t) => { noise(d, t, 0.05, 0.9, 3600, 3); noise(d, t + 0.07, 0.09, 0.7, 1900, 2); },
        motor: (d, t) => { tone(d, 'sawtooth', 56, t, 1.5, 0.1); noise(d, t, 1.5, 0.08, 420, 0.7, 'lowpass'); },
        alarm: (d, t) => { tone(d, 'square', 960, t, 0.24, 0.18); tone(d, 'square', 720, t + 0.25, 0.24, 0.18); tone(d, 'square', 960, t + 0.5, 0.24, 0.18); tone(d, 'square', 720, t + 0.75, 0.2, 0.18); },
    };

    function play(name, volume = 1, pan = 0) {
        if (!enabled || !SOUNDS[name]) return;
        if (!ensure()) return;
        SOUNDS[name](output(Math.max(0, Math.min(1.5, volume)), pan), ctx.currentTime + 0.01);
    }

    function ui(name, scale = 1) {
        play(name, base * scale, 0);
    }

    function configure(opts = {}) {
        enabled = opts.enabled !== false;
        if (typeof opts.volume === 'number') base = opts.volume;
    }

    return { play, ui, configure, names: Object.keys(SOUNDS) };
})();
