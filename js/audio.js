window.HanMo = window.HanMo || {};

window.HanMo.Audio = (function () {
  let ctx = null;
  let muted = false;

  function ensureCtx() {
    if (muted) return null;
    if (!ctx) {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (AC) ctx = new AC();
    }
    if (ctx && ctx.state === 'suspended') {
      ctx.resume().catch(() => {});
    }
    return ctx;
  }

  function tone(freq, duration, type = 'triangle', volume = 0.08, slideTo = null) {
    const c = ensureCtx();
    if (!c) return;
    const now = c.currentTime;
    const osc = c.createOscillator();
    const gain = c.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(freq, now);
    if (slideTo) osc.frequency.exponentialRampToValueAtTime(slideTo, now + duration);
    gain.gain.setValueAtTime(volume, now);
    gain.gain.exponentialRampToValueAtTime(0.001, now + duration);
    osc.connect(gain);
    gain.connect(c.destination);
    osc.start(now);
    osc.stop(now + duration);
  }

  return {
    toggleMute() { muted = !muted; return muted; },
    isMuted() { return muted; },
    click() { tone(520, 0.06, 'triangle', 0.05, 680); },
    slash() {
      tone(420, 0.12, 'sawtooth', 0.09, 110);
      setTimeout(() => tone(240, 0.09, 'square', 0.05, 90), 40);
    },
    heavyHit() {
      tone(180, 0.18, 'sawtooth', 0.12, 55);
      setTimeout(() => tone(95, 0.16, 'triangle', 0.1, 45), 35);
    },
    heal() {
      tone(523, 0.12, 'sine', 0.06, 659);
      setTimeout(() => tone(659, 0.16, 'sine', 0.06, 784), 90);
    },
    arrayBreak() {
      tone(620, 0.12, 'sawtooth', 0.1, 180);
      setTimeout(() => tone(220, 0.22, 'square', 0.09, 70), 90);
    },
    arrayActivate() {
      tone(440, 0.12, 'triangle', 0.07, 554);
      setTimeout(() => tone(659, 0.18, 'triangle', 0.08, 880), 90);
    },
    victory() {
      [523, 659, 784, 1046].forEach((f, idx) => {
        setTimeout(() => tone(f, 0.18, 'triangle', 0.08), idx * 110);
      });
    },
    levelUp() {
      [440, 554, 659, 880].forEach((f, idx) => {
        setTimeout(() => tone(f, 0.12, 'sine', 0.06), idx * 75);
      });
    }
  };
})();
