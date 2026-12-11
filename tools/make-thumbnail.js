const fs = require("fs");
const path = require("path");

const ROOT = path.resolve(__dirname, "..");
const src = fs.readFileSync(path.join(ROOT, "tools/preview-enemies.js"), "utf8");
const lines = src.split(/\r?\n/);
const cut = lines.findIndex((l) => /^\/\/ -+ main\s*$/.test(l));
if (cut < 0) throw new Error("could not find main section");
const head = lines.slice(0, cut).join("\n");

const main = String.raw`
// ------------------------------------------------------------------------ main
// 1280x720 store thumbnail: hero models from the game, title text, glow.
// Run: node tools/preview-thumbnail.js
const W = 1280;
const H = 720;
const buffer = Buffer.alloc(W * H * 3, 0);

const FONT = {
  A: "01110,10001,10001,11111,10001,10001,10001",
  B: "11110,10001,10001,11110,10001,10001,11110",
  C: "01110,10001,10000,10000,10000,10001,01110",
  D: "11110,10001,10001,10001,10001,10001,11110",
  E: "11111,10000,10000,11110,10000,10000,11111",
  F: "11111,10000,10000,11110,10000,10000,10000",
  G: "01110,10001,10000,10111,10001,10001,01111",
  H: "10001,10001,10001,11111,10001,10001,10001",
  I: "01110,00100,00100,00100,00100,00100,01110",
  J: "00111,00010,00010,00010,00010,10010,01100",
  K: "10001,10010,10100,11000,10100,10010,10001",
  L: "10000,10000,10000,10000,10000,10000,11111",
  M: "10001,11011,10101,10101,10001,10001,10001",
  N: "10001,11001,10101,10011,10001,10001,10001",
  O: "01110,10001,10001,10001,10001,10001,01110",
  P: "11110,10001,10001,11110,10000,10000,10000",
  Q: "01110,10001,10001,10001,10101,10010,01101",
  R: "11110,10001,10001,11110,10100,10010,10001",
  S: "01111,10000,10000,01110,00001,00001,11110",
  T: "11111,00100,00100,00100,00100,00100,00100",
  U: "10001,10001,10001,10001,10001,10001,01110",
  V: "10001,10001,10001,10001,10001,01010,00100",
  W: "10001,10001,10001,10101,10101,11011,10001",
  X: "10001,10001,01010,00100,01010,10001,10001",
  Y: "10001,10001,01010,00100,00100,00100,00100",
  Z: "11111,00001,00010,00100,01000,10000,11111",
  0: "01110,10001,10011,10101,11001,10001,01110",
  1: "00100,01100,00100,00100,00100,00100,01110",
  2: "01110,10001,00001,00010,00100,01000,11111",
  3: "11110,00001,00001,01110,00001,00001,11110",
  4: "00010,00110,01010,10010,11111,00010,00010",
  5: "11111,10000,11110,00001,00001,10001,01110",
  6: "00110,01000,10000,11110,10001,10001,01110",
  7: "11111,00001,00010,00100,01000,01000,01000",
  8: "01110,10001,10001,01110,10001,10001,01110",
  9: "01110,10001,10001,01111,00001,00010,01100",
  " ": "00000,00000,00000,00000,00000,00000,00000",
  "-": "00000,00000,00000,11111,00000,00000,00000",
  ".": "00000,00000,00000,00000,00000,01100,01100",
  "'": "00100,00100,00000,00000,00000,00000,00000",
};

function put(x, y, c) {
  x = Math.floor(x);
  y = Math.floor(y);
  if (x < 0 || y < 0 || x >= W || y >= H) return;
  const o = (y * W + x) * 3;
  buffer[o] = c[0];
  buffer[o + 1] = c[1];
  buffer[o + 2] = c[2];
}
function get(x, y) {
  const o = (y * W + x) * 3;
  return [buffer[o], buffer[o + 1], buffer[o + 2]];
}
function text(str, x, y, scale, c) {
  let cursor = Math.floor(x);
  for (const ch of str.toUpperCase()) {
    const rows = (FONT[ch] || FONT[" "]).split(",");
    for (let ry = 0; ry < 7; ry++) {
      for (let rx = 0; rx < 5; rx++) {
        if (rows[ry][rx] !== "1") continue;
        for (let sy = 0; sy < scale; sy++) {
          for (let sx = 0; sx < scale; sx++) {
            put(cursor + rx * scale + sx, y + ry * scale + sy, c);
          }
        }
      }
    }
    cursor += 6 * scale;
  }
}
const textW = (str, scale) => str.length * 6 * scale - scale;

// background: dark violet, warm glow behind the middle, vignette at the edges
for (let y = 0; y < H; y++) {
  for (let x = 0; x < W; x++) {
    const t = y / H;
    let r = 12 + 10 * (1 - t);
    let g = 8 + 8 * (1 - t);
    let b = 22 + 16 * (1 - t);

    const dx = (x - W * 0.5) / (W * 0.5);
    const dy = (y - H * 0.58) / (H * 0.5);
    const d = Math.sqrt(dx * dx + dy * dy);
    const glow = Math.max(0, 1 - d) ** 2;
    r += glow * 92;
    g += glow * 34;
    b += glow * 58;

    const vx = (x - W / 2) / (W / 2);
    const vy = (y - H / 2) / (H / 2);
    const vig = 1 - 0.45 * Math.min(1, vx * vx + vy * vy);
    put(x, y, [r * vig, g * vig, b * vig]);
  }
}

// floor haze
for (let y = Math.floor(H * 0.72); y < H; y++) {
  const fade = (y - H * 0.72) / (H * 0.28);
  for (let x = 0; x < W; x++) {
    const c = get(x, y);
    put(x, y, [c[0] * (1 - fade * 0.35), c[1] * (1 - fade * 0.4), c[2] * (1 - fade * 0.3)]);
  }
}

TARGET = { buffer, width: W, height: H };

const kinds = buildBodies();
function shrink(list, k) {
  return list.map((p) => ({
    name: p.name,
    group: p.group,
    size: vec(p.size.x * k, p.size.y * k, p.size.z * k),
    cframe: { m: p.cframe.m, p: vec(p.cframe.p.x * k, p.cframe.p.y * k, p.cframe.p.z * k) },
    color: p.color,
  }));
}

// soft contact shadows so the models sit on the floor instead of floating
function shadow(cx, cy, rx, ry) {
  for (let y = Math.floor(cy - ry); y <= cy + ry; y++) {
    for (let x = Math.floor(cx - rx); x <= cx + rx; x++) {
      const dx = (x - cx) / rx;
      const dy = (y - cy) / ry;
      const d = dx * dx + dy * dy;
      if (d > 1) continue;
      const k = 1 - d;
      const c = get(x, y);
      put(x, y, [c[0] * (1 - 0.55 * k), c[1] * (1 - 0.55 * k), c[2] * (1 - 0.5 * k)]);
    }
  }
}
shadow(300, 662, 150, 26);
shadow(690, 676, 195, 32);
shadow(1080, 660, 140, 24);
// three heroes: the Warden (left), the Ogre (centre), the Bone Lord (right)
renderCell(shrink(buildKind(kinds.IceWarden), 0.95), 120, 170, 440, 500, vec(-0.55, 0.2, -0.8));
renderCell(shrink(buildKind(kinds.BoneLord), 0.92), 900, 175, 440, 500, vec(0.55, 0.2, -0.8));
renderCell(shrink(buildKind(kinds.Boss), 0.9), 430, 150, 520, 540, vec(0.1, 0.16, -0.98));

// title
const title = "RUST TO GODLY";
const titleScale = 9;
const titleX = (W - textW(title, titleScale)) / 2;
// shadow, then gold
text(title, titleX + 4, 44 + 4, titleScale, [18, 10, 14]);
text(title, titleX, 44, titleScale, [240, 206, 120]);

const subtitle = "10 DUNGEONS - ENDLESS ABYSS - 7 CLASSES";
const subScale = 4;
text(subtitle, (W - textW(subtitle, subScale)) / 2, 128, subScale, [210, 200, 220]);

const out = path.join(ROOT, "preview/thumbnail.png");
fs.mkdirSync(path.join(ROOT, "preview"), { recursive: true });
writePng(out, W, H, buffer);
console.log("wrote " + out + " (" + W + "x" + H + ")");
`;

fs.writeFileSync(path.join(ROOT, "tools/preview-thumbnail.js"), head + main);
console.log("wrote tools/preview-thumbnail.js");
