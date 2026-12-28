// Wakes the machine up in a browser.
//
// Nothing is packed away: the engine is engine.wasm, the whole game is the text
// in game.json, and the pictures, letters and sounds are ordinary files. Every
// byte that lands lights part of a 233-lamp sunflower, the one on the table.
"use strict";
(() => {
  const LAMPS = 233, GOLDEN = 2.399963229728653;
  const wake = document.getElementById("wake"), word = document.getElementById("word");
  const flower = document.getElementById("flower"), pen = flower.getContext("2d");
  const sizes = window.HELIO_SIZES;           // bytes to expect, written by tools/build_web.sh
  // tall windows and wide ones have photographs of their own (src/world.gd, is_tall)
  const shape = () => (innerWidth / innerHeight < 1.25 ? "t" : "w");
  const pictures = (way) => Object.keys(sizes.worlds).filter((f) => f.includes(`_${way}_`) || f.includes("curtain"));
  const total = [sizes.engine, sizes.game, sizes.sound, ...Object.values(sizes.art), ...pictures(shape()).map((f) => sizes.worlds[f])].reduce((a, b) => a + b, 0);
  const got = { engine: 0, rest: 0 };
  let built = 0, shown = 0, done = false, failed = false;

  // three quarters of the flower is the download, the last quarter is building every table
  const goal = () => Math.min((got.engine + got.rest) / total, 1) * 0.75 + built * 0.25;

  function draw(t) {
    if (done && shown > 0.999) return;
    shown += (goal() - shown) * 0.12;
    const W = flower.width, c = W / 2, R = W * 0.45, lit = shown * LAMPS;
    pen.clearRect(0, 0, W, W);
    pen.globalCompositeOperation = "lighter";
    for (let k = 0; k < LAMPS; k++) {
      const u = Math.sqrt((k + 0.5) / LAMPS), a = k * GOLDEN;
      const x = c + Math.cos(a) * R * u, y = c - Math.sin(a) * R * u;
      const on = Math.min(Math.max(lit - k, 0), 1);
      if (on > 0) {
        const hue = 30 - 16 * u, tw = 0.82 + 0.18 * Math.sin(t / 420 - u * 7);
        const g = pen.createRadialGradient(x, y, 0, x, y, W * 0.034);
        g.addColorStop(0, `hsla(${hue},100%,${72 * tw}%,${on})`);
        g.addColorStop(0.35, `hsla(${hue},100%,52%,${0.8 * on * tw})`);
        g.addColorStop(1, `hsla(${hue},100%,40%,0)`);
        pen.fillStyle = g;
        pen.fillRect(x - W * 0.034, y - W * 0.034, W * 0.068, W * 0.068);
      } else {
        pen.fillStyle = "rgba(255,217,160,.17)";
        pen.beginPath(); pen.arc(x, y, W * 0.0052, 0, 7); pen.fill();
      }
    }
    if (!failed) requestAnimationFrame(draw);
  }
  requestAnimationFrame(draw);

  const say = (s) => { word.textContent = s; };
  function fail(why) {
    failed = true;
    console.error(why);
    say("I could not wake up in this browser. A recent Chrome, Edge, Firefox or Safari on a computer or phone should do it.");
  }

  // fetch a file whole, counting what comes in
  async function bring(url) {
    const r = await fetch(url);
    if (!r.ok) throw new Error(url + " " + r.status);
    if (!r.body) { const b = await r.arrayBuffer(); got.rest += b.byteLength; return new Uint8Array(b); }
    const parts = [], from = r.body.getReader();
    let n = 0;
    for (;;) {
      const { done: end, value } = await from.read();
      if (end) break;
      parts.push(value); n += value.byteLength; got.rest += value.byteLength;
    }
    const all = new Uint8Array(n);
    let at = 0;
    for (const p of parts) { all.set(p, at); at += p.byteLength; }
    return all;
  }

  // The photographs behind the table. This engine was built without anything that could
  // unpack them, and a browser does it all day long: here they are turned into plain numbers
  // (src/plates.gd). Width, height, how many numbers a dot has, and then the dots.
  const easel = document.createElement("canvas"), light = easel.getContext("2d", { willReadFrequently: true });
  const hung = {};

  // some browsers do not let a page see what it has painted, so that nobody can be told apart by it
  function honest() {
    easel.width = 16; easel.height = 1;
    const c = (i) => [i * 16, 255 - i * 16, i * 7];
    for (let i = 0; i < 16; i++) { light.fillStyle = `rgb(${c(i)})`; light.fillRect(i, 0, 1, 1); }
    const d = light.getImageData(0, 0, 16, 1).data;
    for (let i = 0; i < 16; i++) if (c(i).some((v, k) => Math.abs(d[i * 4 + k] - v) > 3)) return false;
    return true;
  }

  async function unpack(bytes, colour) {
    const pic = await createImageBitmap(new Blob([bytes], { type: "image/webp" }), { colorSpaceConversion: "none", premultiplyAlpha: "none" });
    const w = pic.width, h = pic.height, n = colour ? 3 : 1;
    easel.width = w; easel.height = h;
    light.drawImage(pic, 0, 0);
    pic.close();
    const from = light.getImageData(0, 0, w, h).data, to = new Uint8Array(8 + w * h * n);
    to.set([w & 255, w >> 8, h & 255, h >> 8, n]);
    let k = 8;
    if (colour) for (let i = 0; i < from.length; i += 4) { to[k++] = from[i]; to[k++] = from[i + 1]; to[k++] = from[i + 2]; }
    // the middle one of three that ought to be the same: a number may have been changed here and there
    else for (let i = 0; i < from.length; i += 4) { const a = from[i], b = from[i + 1], c = from[i + 2]; to[k++] = Math.max(Math.min(a, b), Math.min(Math.max(a, b), c)); }
    return to;
  }

  // without them the game paints something itself, so nothing has to wait for this for ever
  async function hang(way, engine) {
    if (hung[way]) return;
    hung[way] = true;
    try {
      if (!honest()) throw new Error("this browser keeps its canvas to itself");
      const all = pictures(way).filter((f) => !hung[f]).map((f) => { hung[f] = true; const b = bring(f); b.catch(() => {}); return [f, b]; });
      for (const [f, bytes] of all) {
        const numbers = await unpack(await bytes, /_(base|spot|day|gloves|free)\.|curtain/.test(f));
        (await engine).copyToFS("/assets/" + f.replace(".webp", ".raw"), numbers);
      }
    } catch (e) { console.warn("no photographs", e); }
  }

  // the game reports in here (src/main.gd)
  window.HelioPage = {
    touch: window.matchMedia("(pointer: coarse)").matches,
    still: window.matchMedia("(prefers-reduced-motion: reduce)").matches,
    progress(x) { built = x; say("Building the night, one hour at a time"); },
    ready() {
      built = 1; done = true;
      wake.classList.add("gone");
      setTimeout(() => wake.remove(), 1100);
      document.getElementById("canvas").focus();
    },
  };

  // sound may only begin when somebody touches something
  const touch = () => window.HelioAudio.unlock();
  for (const e of ["pointerdown", "pointerup", "touchend", "keydown"]) window.addEventListener(e, touch, { capture: true, passive: true });
  document.addEventListener("visibilitychange", () => window.HelioAudio.hidden(document.hidden));
  window.addEventListener("contextmenu", (e) => e.preventDefault());

  async function go() {
    if (typeof WebAssembly === "undefined") throw new Error("this browser is too old");
    const missing = Engine.getMissingFeatures({ threads: false });
    if (missing.length) throw new Error(missing.join(", "));
    say("Carrying the lamps in");
    const engine = new Engine({
      args: ["--audio-driver", "Dummy"],        // the page plays the sound (audio.js), not the engine
      canvasResizePolicy: 2, executable: "engine", focusCanvas: true, experimentalVK: false, gdextensionLibs: [],
      canvas: document.getElementById("canvas"), fileSizes: { "engine.wasm": sizes.engine },
      onProgress: (n) => { got.engine = n; }, onPrintError: (...a) => console.warn(...a),
    });
    await Engine.load("engine", sizes.engine);  // a missing engine is noticed here
    const running = engine.init("engine"), up = running.then(() => engine);
    const sound = window.HelioAudio.load("audio/", (n) => { got.rest += n; }).catch((e) => console.warn("no sound", e));
    const walls = hang(shape(), up);
    window.addEventListener("resize", () => hang(shape(), up));      // somebody has turned the phone round
    const text = bring("game.json"), art = Object.keys(sizes.art).map((f) => bring(f).then((b) => [f, b]));
    await running;
    // the project, laid out for the engine the way it lies on disk
    const ink = new TextEncoder(), files = JSON.parse(new TextDecoder().decode(await text));
    for (const [path, words] of Object.entries(files)) engine.copyToFS("/" + path, ink.encode(words));
    for (const [path, bytes] of await Promise.all(art)) {
      if (!path.endsWith(".json")) { engine.copyToFS("/assets/" + path, bytes); continue; }
      // a part of the machine, written down as letters
      const { file, base64 } = JSON.parse(new TextDecoder().decode(bytes));
      engine.copyToFS("/" + file, Uint8Array.from(atob(base64), (c) => c.charCodeAt(0)));
    }
    await walls;
    await sound;
    await engine.start({});
  }
  window.addEventListener("unhandledrejection", (e) => { if (!done) fail(e.reason); });
  go().catch(fail);
})();
