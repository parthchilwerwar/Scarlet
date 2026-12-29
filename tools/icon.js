// Draws the icon of the app into assets/: an S of flowing blood on black.   node tools/icon.js   (needs Playwright)
// The letter is the one of the titles, Instrument Serif. Each size is drawn for itself, eight times as large, and then made small: small ones get a
// stronger letter, fewer runs and less shine.
const fs = require("fs"), path = require("path"), { chromium } = require("playwright");
const here = path.dirname(__dirname);
const font = fs.readFileSync(path.join(here, "fonts/instrument-serif.ttf")).toString("base64");
const sizes = [16, 20, 24, 32, 40, 48, 64, 128, 256];

// Blood that runs down from (x, y): wide where it leaves the letter, then a thin neck `w`, and a drop of radius `r` at the end.
const run = ([x, y, long, w, r]) => {
  const end = y + long, n = w * 0.42;
  return `M${x - w * 1.5},${y} C${x - w * 0.7},${y + 4} ${x - w * 0.5},${y + long * 0.25} ${x - n},${y + long * 0.55} C${x - n},${y + long * 0.75} ${x - r},${end - r * 1.9} ${x - r},${end - r}
    A${r},${r} 0 0 0 ${x + r},${end - r} C${x + r},${end - r * 1.9} ${x + n},${y + long * 0.75} ${x + n},${y + long * 0.55} C${x + w * 0.5},${y + long * 0.25} ${x + w * 0.7},${y + 4} ${x + w * 1.5},${y} Z`;
};

// All in a square of 256. `more`: how much thicker the letter is than in the font. `glint`: how strongly it shines.
// A run under the middle of a small letter makes a dollar sign of it, so there it leaves on the left, and in the smallest there is none.
function look(n) {
  if (n <= 24) return { size: 262, y: 219, more: 16, runs: [], edge: 0, melt: 2, glint: 0 };
  if (n <= 32) return { size: 222, y: 180, more: 15, runs: [[94, 168, 62, 13, 12]], edge: 0, melt: 3, glint: 0 };
  if (n <= 64) return { size: 214, y: 177, more: 11, runs: [[97, 166, 62, 10, 9.5], [135, 173, 24, 8, 6.5]], edge: 4, melt: 3, glint: 0.45 };
  return { size: 206, y: 172, more: 7, runs: [[103, 164, 62, 8.5, 7], [134, 166, 28, 6.5, 5.4], [158, 56, 27, 4.6, 4.6]], edge: 8, melt: 3.2, glint: 1.15 };
}

function drawing(n) {
  const l = look(n), side = 256 - 2 * l.edge, round = side * 0.225;
  const square = `x="${l.edge}" y="${l.edge}" width="${side}" height="${side}" rx="${round}"`;
  const shine = !l.glint ? "" : `
    <feColorMatrix in="wet" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 1 0" result="shape"/>
    <feGaussianBlur in="shape" stdDeviation="4.6" result="hill"/>
    <feDiffuseLighting in="hill" surfaceScale="8" diffuseConstant="1" lighting-color="#fff" result="light"><feDistantLight azimuth="238" elevation="54"/></feDiffuseLighting>
    <feComposite in="light" in2="body" operator="arithmetic" k1="1.24" k3="0.05" result="lit"/>
    <feComposite in="lit" in2="wet" operator="in" result="lit"/>
    <feSpecularLighting in="hill" surfaceScale="8" specularConstant="${l.glint}" specularExponent="55" lighting-color="#fff0f0" result="glint"><feDistantLight azimuth="238" elevation="50"/></feSpecularLighting>
    <feComposite in="glint" in2="wet" operator="in" result="glint"/>
    <feMerge><feMergeNode in="lit"/><feMergeNode in="glint"/></feMerge>`;
  const blood = !l.glint ? ["#ff2a45", "#e0122f", "#b80d24"] : ["#de102b", "#b90a21", "#840516"];
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${n}" height="${n}" viewBox="0 0 256 256" style="display:block"><defs>
    <linearGradient id="black" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#261b1d"/><stop offset=".5" stop-color="#100b0c"/><stop offset="1" stop-color="#040303"/></linearGradient>
    <linearGradient id="blood" gradientUnits="userSpaceOnUse" x1="0" y1="24" x2="0" y2="232"><stop offset="0" stop-color="${blood[0]}"/><stop offset=".5" stop-color="${blood[1]}"/><stop offset="1" stop-color="${blood[2]}"/></linearGradient>
    <clipPath id="in"><rect ${square}/></clipPath>
    <!-- Letter and runs melt into one: blurred together, and cut sharp again. Then light falls on it as on a hill. -->
    <filter id="flow" x="-20%" y="-20%" width="140%" height="140%" color-interpolation-filters="sRGB">
      <feGaussianBlur in="SourceGraphic" stdDeviation="${l.melt}" result="soft"/>
      <feColorMatrix in="soft" type="matrix" values="1 0 0 0 0  0 1 0 0 0  0 0 1 0 0  0 0 0 24 -10.5" result="wet"/>
      <feFlood flood-color="${blood[1]}"/><feComposite in2="wet" operator="in" result="under"/>
      <feComposite in="SourceGraphic" in2="wet" operator="in" result="over"/>
      <feMerge result="body"><feMergeNode in="under"/><feMergeNode in="over"/></feMerge>${shine}
    </filter></defs>
    <rect ${square} fill="url(#black)"/>
    <g clip-path="url(#in)"><g filter="url(#flow)" fill="url(#blood)">
      <text x="128" y="${l.y}" font-family="T" font-size="${l.size}" text-anchor="middle" stroke="url(#blood)" stroke-width="${l.more}" stroke-linejoin="round">S</text>
      ${l.runs.map((r) => `<path d="${run(r)}"/>`).join("")}
    </g></g></svg>`;
}

(async () => {
  const b = await chromium.launch();
  // `to`: how large the picture is in the end. It is halved until it is that, so every point is the middle of the ones it was.
  const shot = async (n, to = n) => {
    const t = await b.newPage({ viewport: { width: n, height: n }, deviceScaleFactor: 8 });
    await t.setContent(`<style>@font-face{font-family:T;src:url(data:font/ttf;base64,${font})} *{margin:0} body{background:transparent}</style><i style="font:1px T;position:absolute;opacity:0">S</i>${drawing(n)}`);
    await t.evaluate(() => document.fonts.ready);
    const big = (await t.screenshot({ omitBackground: true })).toString("base64");
    const small = await t.evaluate(async ([png, to]) => {
      let at = new Image();
      at.src = "data:image/png;base64," + png;
      await at.decode();
      for (let w = at.width / 2; w >= to; w /= 2) {
        const c = Object.assign(document.createElement("canvas"), { width: w, height: w });
        c.getContext("2d").drawImage(at, 0, 0, w, w);
        at = c;
      }
      return at.toDataURL("image/png").split(",")[1];
    }, [big, to]);
    await t.close();
    return Buffer.from(small, "base64");
  };
  const shots = [];
  for (const n of sizes) shots.push(await shot(n));
  const large = await shot(256, 512);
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
  fs.writeFileSync(path.join(here, "assets/scarlet.png"), large);
})();
