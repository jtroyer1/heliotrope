// The photographs behind the table (assets/worlds) come folded up, and this engine was built
// without anything that could unfold them. A browser does it all day long. Here they are turned
// into plain numbers (src/plates.gd): width, height, how many numbers a dot has, and then the dots.
//
// It works in a back room of its own, so that the ball never has to wait for a view. Where a
// browser has no back rooms the page does it itself: the same file is loaded there as well.
"use strict";
((me) => {
  let easel = null, light = null;

  // some browsers do not let a page see what it has painted, so that nobody can be told apart by it
  function honest() {
    easel.width = 16; easel.height = 1;
    const c = (i) => [i * 16, 255 - i * 16, i * 7];
    for (let i = 0; i < 16; i++) { light.fillStyle = `rgb(${c(i)})`; light.fillRect(i, 0, 1, 1); }
    const d = light.getImageData(0, 0, 16, 1).data;
    for (let i = 0; i < 16; i++) if (c(i).some((v, k) => Math.abs(d[i * 4 + k] - v) > 3)) return false;
    return true;
  }

  me.helioUnpack = async (bytes, colour) => {
    if (!easel) {
      const e = typeof document === "undefined" ? new OffscreenCanvas(16, 1) : document.createElement("canvas");
      light = e.getContext("2d", { willReadFrequently: true });
      easel = e;
      if (!honest()) { easel = null; throw new Error("this browser keeps its canvas to itself"); }
    }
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
  };

  if (typeof document === "undefined") me.onmessage = async ({ data: { id, bytes, colour } }) => {
    try {
      const numbers = await me.helioUnpack(bytes, colour);
      me.postMessage({ id, numbers }, [numbers.buffer]);
    } catch (e) { me.postMessage({ id, why: String(e) }); }
  };
})(self);
