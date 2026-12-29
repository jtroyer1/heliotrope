// Everything you hear, in a browser. The game (src/sound.gd) only sends notes;
// this keeps the time.
//
// Loops arrive as MP3 wrapped in themselves (a little of the end before the
// start, a little of the start after the end), so whatever delay a decoder adds
// there is always a full period to loop over and never a gap.
"use strict";
window.HelioAudio = (() => {
  const AC = window.AudioContext || window.webkitAudioContext;
  const ctx = new AC({ latencyHint: "interactive" });
  const G = (v, to) => { const g = ctx.createGain(); g.gain.value = v; g.connect(to); return g; };
  const lim = ctx.createDynamicsCompressor();
  lim.threshold.value = -9; lim.knee.value = 8; lim.ratio.value = 7; lim.attack.value = 0.003; lim.release.value = 0.16;
  const last = ctx.createGain(); last.gain.value = 0.84;   // a little air above the loudest moment
  lim.connect(last); last.connect(ctx.destination);
  const master = G(1, lim), fx = G(0.95, master), mouth = G(1.33, master);
  // music goes through a short delay. When the delay sways, the pitch does; the beat stays where it was
  const sway = ctx.createDelay(0.1), swing = ctx.createOscillator(), depth = G(0, sway.delayTime);
  sway.delayTime.value = 0; swing.frequency.value = 0.54; swing.connect(depth); swing.start(); sway.connect(master);
  const music = G(0.86, sway);
  const pans = [];
  for (let i = 0; i < 9; i++) {
    if (ctx.createStereoPanner) { const p = ctx.createStereoPanner(); p.pan.value = -0.62 + 1.24 * i / 8; p.connect(fx); pans.push(p); } else pans.push(fx);
  }
  let man = null, base = "audio/";
  const raw = new Map(), buf = new Map(), songs = new Map(), loops = new Map();
  const stem = [1, 0, 0];
  const ringing = new Set();
  let now = null, words = null, held = false, away = false, woken = false;
  // it may only play once somebody has touched the page, and not while the game or the tab is resting
  const settle = () => { if (held || away) ctx.suspend(); else if (woken) ctx.resume(); };

  const get = async (url) => { const r = await fetch(url); if (!r.ok) throw new Error(url + " " + r.status); return r.arrayBuffer(); };
  // The short sounds lie one behind the other on a reel (tools/build_web.sh). This cuts one out and puts the
  // reel's own first 44 bytes before it, which say what kind of WAV it is; only the two lengths are different
  const snip = (reel, at, n) => {
    const one = new Uint8Array(44 + n), v = new DataView(one.buffer);
    one.set(reel.subarray(0, 44)); one.set(reel.subarray(at, at + n), 44);
    v.setUint32(4, 36 + n, true); v.setUint32(40, n, true);
    return one.buffer;
  };
  const decode = (ab) => new Promise((ok, no) => { const p = ctx.decodeAudioData(ab, ok, no); if (p && p.catch) p.catch(no); });
  const names = (n) => Object.keys(man.music).filter((k) => k.startsWith(n + "_")).sort((a, b) => ORDER(a) - ORDER(b));
  const ORDER = (k) => ["bed", "body", "voice", "all"].indexOf(k.split("_")[1]);

  function fetchSong(n) {
    if (!songs.has(n)) {
      const s = { n, ready: null, bufs: null };
      s.ready = Promise.all(names(n).map((k) => get(base + "music/" + k + ".mp3").then(decode))).then((b) => { s.bufs = b; return s; }).catch(() => { songs.delete(n); return null; });
      songs.set(n, s);
      // two songs in the ear, one in the pocket: older ones are let go
      const keep = [...songs.keys()].slice(-3);
      for (const k of [...songs.keys()]) if (!keep.includes(k) && !(now && now.n === k)) songs.delete(k);
    }
    return songs.get(n).ready;
  }

  function start(n, s, fade) {
    const t = ctx.currentTime + 0.03, L = man.music[names(n)[0]];
    const d = { n, t0: t, L, out: G(0, music), src: [], g: [], once: n === "over" };
    s.bufs.forEach((b, i) => {
      const src = ctx.createBufferSource(), g = G(s.bufs.length > 1 ? stem[i] : 1, d.out);
      src.buffer = b;
      if (!d.once) { src.loop = true; src.loopStart = man.pre; src.loopEnd = man.pre + L; }
      src.connect(g); src.start(t, man.pre); d.src.push(src); d.g.push(g);
    });
    d.out.gain.setValueAtTime(0.0001, t);
    d.out.gain.linearRampToValueAtTime(1, t + Math.max(fade, 0.02));
    return d;
  }
  function stop(d, fade) {
    const t = ctx.currentTime;
    d.out.gain.cancelScheduledValues(t);
    d.out.gain.setValueAtTime(d.out.gain.value, t);
    d.out.gain.linearRampToValueAtTime(0, t + Math.max(fade, 0.03));
    d.src.forEach((s) => { try { s.stop(t + fade + 0.1); } catch (e) { /* already quiet */ } });
    setTimeout(() => d.out.disconnect(), (fade + 0.4) * 1000);
  }

  const api = {
    // called by the page while the lamps are lighting up; bring(url) fetches a file and counts its bytes
    async load(root, bring) {
      base = root;
      man = JSON.parse(new TextDecoder().decode(await bring(root + "manifest.json")));
      const jobs = [];
      for (const [reel, cuts] of Object.entries(man.reels)) jobs.push([root + reel, (b) => { for (const [n, [at, len]] of Object.entries(cuts)) raw.set(n, snip(b, at, len)); }]);
      for (const [n, ext] of Object.entries(man.sfx)) if (ext !== "reel") jobs.push([root + "sfx/" + n + "." + ext, (b) => raw.set(n, b.buffer)]);
      for (const n of man.voice) jobs.push([root + "voice/" + n + ".mp3", (b) => raw.set("v:" + n, b.buffer)]);
      let k = 0;
      const worker = async () => {
        while (k < jobs.length) {
          const [url, keep] = jobs[k++];
          try { keep(await bring(url)); } catch (e) { console.warn("sound missing", url); }
        }
      };
      await Promise.all(Array.from({ length: 8 }, worker));
      const dec = [...raw.entries()].map(async ([n, ab]) => { try { buf.set(n, await decode(ab)); } catch (e) { /* silence is fine */ } raw.delete(n); });
      await Promise.all(dec);
      fetchSong("attract").then(() => fetchSong("seed"));
    },
    unlock() { woken = true; if (ctx.state !== "running") settle(); },
    state: () => ctx.state,
    sfx(n, gain, rate, pan, from) {
      const b = buf.get(n);
      if (!b || ringing.size > 40 || ctx.state !== "running") return;
      const s = ctx.createBufferSource(), g = G(gain, pans[Math.round((pan + 1) * 4)] || fx);
      s.buffer = b; s.playbackRate.value = rate; s.connect(g); s.start(0, from || 0);
      const me = { s, g }; ringing.add(me);
      s.onended = () => { ringing.delete(me); g.disconnect(); };
    },
    // whatever is still ringing dies away in one breath, so the next thing can be heard
    still(secs) {
      const t = ctx.currentTime;
      for (const { s, g } of ringing) {
        g.gain.setValueAtTime(Math.max(g.gain.value, 0.001), t);
        g.gain.exponentialRampToValueAtTime(0.001, t + secs);
        s.stop(t + secs + 0.02);
      }
    },
    loop(n, gain, rate) {
      let l = loops.get(n);
      if (!l) {
        const b = buf.get(n);
        if (!b || gain < 0.002) return;
        l = { s: ctx.createBufferSource(), g: G(0, fx) };
        l.s.buffer = b; l.s.loop = true;
        if (man.sfx[n] === "mp3") { l.s.loopStart = man.pre; l.s.loopEnd = man.pre + 4.0; }
        l.s.connect(l.g); l.s.start(); loops.set(n, l);
      }
      const t = ctx.currentTime;
      l.g.gain.setTargetAtTime(gain, t, 0.05);
      l.s.playbackRate.setTargetAtTime(Math.min(Math.max(rate, 0.3), 3), t, 0.05);
    },
    say(n, gain, pan) {
      const b = buf.get("v:" + n);
      if (!b) return 1.2;
      if (words) { words.g.gain.setTargetAtTime(0, ctx.currentTime, 0.02); words.s.stop(ctx.currentTime + 0.12); }
      let to = mouth;
      if (pan && ctx.createStereoPanner) { to = ctx.createStereoPanner(); to.pan.value = pan; to.connect(mouth); }
      const s = ctx.createBufferSource(), g = G(gain, to), mine = words = { s, g };
      s.buffer = b; s.connect(g); s.start();
      // when it speaks, everything else steps back
      const t = ctx.currentTime;
      for (const [m, low, up] of [[music.gain, 0.42, 0.86], [fx.gain, 0.52, 0.95]]) {
        m.cancelScheduledValues(t); m.setValueAtTime(m.value, t);
        m.linearRampToValueAtTime(low, t + 0.09);
        m.setValueAtTime(low, t + Math.max(b.duration - 0.6, 0.3));
        m.linearRampToValueAtTime(up, t + b.duration + 0.25);
      }
      s.onended = () => { g.disconnect(); if (to !== mouth) to.disconnect(); if (words === mine) words = null; };
      return b.duration;
    },
    music(n, fade) {
      if (now) { stop(now, fade); now = null; }
      api.want = n;
      if (!n) return;
      const s = songs.get(n);
      if (s && s.bufs) now = start(n, s, fade);
      else fetchSong(n).then((r) => { if (r && api.want === n && !now) now = start(n, r, fade); });
    },
    expect(n) { fetchSong(n); },
    stems(a, b, c) {
      [a, b, c].forEach((v, i) => {
        if (stem[i] === v) return;
        stem[i] = v;
        if (now && now.g.length > 1) now.g[i].gain.setTargetAtTime(v, ctx.currentTime, 0.45);
      });
    },
    bend(k) {
      const t = ctx.currentTime;
      depth.gain.setTargetAtTime(0.0106 * k, t, 0.5);
      sway.delayTime.setTargetAtTime(0.0125 * k, t, 0.5);
    },
    pos() { return now && ctx.state === "running" ? Math.max(ctx.currentTime - now.t0 - (ctx.outputLatency || 0.02), 0) % now.L : -1; },
    mute(m) { master.gain.setTargetAtTime(m ? 0 : 1, ctx.currentTime, 0.02); },
    pause(p) { held = p; settle(); },
    hidden(h) { away = h; settle(); },
  };
  return api;
})();
