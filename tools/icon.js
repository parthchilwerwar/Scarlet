// Draws the icon of the app from its own font and colours, each size for itself, into assets/.   node tools/icon.js   (needs Playwright)
const fs = require("fs"), path = require("path"), { chromium } = require("playwright");
const here = path.dirname(__dirname);
const font = fs.readFileSync(path.join(here, "fonts/instrument-serif.ttf")).toString("base64");
const sizes = [16, 20, 24, 32, 40, 48, 64, 128, 256];

function page(n) {
  // Small ones get thicker letters and a wider caret, or nothing is left of them.
  const bold = { 16: 0.05, 20: 0.045, 24: 0.04, 32: 0.03, 40: 0.02, 48: 0.015 }[n] || 0.004;
  const bar = Math.max(Math.round(n * 0.055), 2), pad = n < 40 ? 0 : n * 0.03, tall = Math.round(n * 0.54);
  return `<style>@font-face{font-family:T;src:url(data:font/ttf;base64,${font})} *{margin:0} body{background:transparent} div{position:absolute}
    .b{inset:${pad}px;border-radius:${n * 0.22}px;background:radial-gradient(120% 90% at 50% -10%,#e0122f 0%,#8c0b20 38%,#2a060d 78%,#12080a 100%)}
    .s{left:0;top:0;width:${n * 0.86}px;height:${n}px;font:${n * 0.86}px/${n * 0.97}px T;color:#f6f0f0;text-align:center;-webkit-text-stroke:${n * bold}px #f6f0f0}
    .c{left:${Math.round(n * 0.7)}px;top:${Math.round((n - tall) / 2)}px;width:${bar}px;height:${tall}px;background:#ff3550;border-radius:${n > 40 ? bar / 2 : 0}px}</style>
    <div class=b></div><div class=s>S</div><div class=c></div>`;
}

(async () => {
  const b = await chromium.launch(), shots = [];
  for (const n of sizes) {
    const t = await b.newPage({ viewport: { width: n, height: n } });
    await t.setContent(page(n));
    await t.evaluate(() => document.fonts.load("20px T"));
    shots.push(await t.screenshot({ omitBackground: true }));
  }
  await b.close();
  // An icon file: how many pictures, then for each its size and place, then the pictures.
  const head = Buffer.alloc(6 + 16 * sizes.length);
  head.writeUInt16LE(1, 2); head.writeUInt16LE(sizes.length, 4);
  let at = head.length;
  sizes.forEach((n, i) => {
    const e = 6 + 16 * i;
    head[e] = n % 256; head[e + 1] = n % 256;
    head.writeUInt16LE(1, e + 4); head.writeUInt16LE(32, e + 6);
    head.writeUInt32LE(shots[i].length, e + 8); head.writeUInt32LE(at, e + 12);
    at += shots[i].length;
  });
  fs.mkdirSync(path.join(here, "assets"), { recursive: true });
  fs.writeFileSync(path.join(here, "assets/scarlet.ico"), Buffer.concat([head, ...shots]));
  fs.writeFileSync(path.join(here, "assets/scarlet.png"), shots[shots.length - 1]);
})();
