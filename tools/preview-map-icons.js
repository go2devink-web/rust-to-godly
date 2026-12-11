// Renders the MAP-panel castle icon in every dungeon's palette, so all ten can be
// compared at once. This is a mock of makeCastleIcon() in Hud.client.lua: same
// shapes, same idea, drawn with the same kind of 2D primitives.
// Run: node tools/preview-map-icons.js
const fs = require("fs");
const path = require("path");
const zlib = require("zlib");

const ROOT = path.resolve(__dirname, "..");
const SCALE = 2;
const ICON_W = 260;
const ICON_H = 170;
const COLS = 2;
const CELL_W = ICON_W * SCALE + 40;
const CELL_H = ICON_H * SCALE + 70;
const W = COLS * CELL_W + 40;
const H = Math.ceil(10 / COLS) * CELL_H + 40;

const pixels = Buffer.alloc(W * H * 3, 0);
function put(x, y, c) {
  x = Math.floor(x);
  y = Math.floor(y);
  if (x < 0 || y < 0 || x >= W || y >= H) return;
  const o = (y * W + x) * 3;
  pixels[o] = c[0];
  pixels[o + 1] = c[1];
  pixels[o + 2] = c[2];
}
function rect(x, y, w, h, c) {
  for (let yy = Math.floor(y); yy < Math.floor(y + h); yy++) {
    for (let xx = Math.floor(x); xx < Math.floor(x + w); xx++) put(xx, yy, c);
  }
}
function poly(pts, c) {
  let minY = Infinity;
  let maxY = -Infinity;
  for (const p of pts) {
    minY = Math.min(minY, p[1]);
    maxY = Math.max(maxY, p[1]);
  }
  for (let y = Math.floor(minY); y <= Math.ceil(maxY); y++) {
    const xs = [];
    for (let i = 0; i < pts.length; i++) {
      const [x1, y1] = pts[i];
      const [x2, y2] = pts[(i + 1) % pts.length];
      if ((y1 <= y && y2 > y) || (y2 <= y && y1 > y)) {
        xs.push(x1 + ((y - y1) / (y2 - y1)) * (x2 - x1));
      }
    }
    xs.sort((a, b) => a - b);
    for (let k = 0; k + 1 < xs.length; k += 2) {
      for (let x = Math.floor(xs[k]); x < Math.ceil(xs[k + 1]); x++) put(x, y, c);
    }
  }
}
const jitter = (i, amount) => (Math.sin(i * 12.9898) * 43758.5453 % 1) * amount;

// 5x7 font, same as the roster sheet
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
  " ": "00000,00000,00000,00000,00000,00000,00000",
  "-": "00000,00000,00000,11111,00000,00000,00000",
};
function text(str, x, y, scale, c) {
  let cursor = Math.floor(x);
  for (const ch of str.toUpperCase()) {
    const rows = (FONT[ch] || FONT[" "]).split(",");
    for (let ry = 0; ry < 7; ry++) {
      for (let rx = 0; rx < 5; rx++) {
        if (rows[ry][rx] !== "1") continue;
        rect(cursor + rx * scale, y + ry * scale, scale, scale, c);
      }
    }
    cursor += 6 * scale;
  }
}
const textWidth = (str, scale) => str.length * 6 * scale - scale;

const PALETTES = [
  { name: "THE KEEP", ground: [56, 50, 42], court: [98, 116, 76], stone: [126, 120, 110], stoneDark: [88, 84, 78], stoneLight: [162, 156, 144], tower: [150, 144, 132], roof: [126, 64, 66], accent: [232, 190, 96] },
  { name: "FROZEN CRYPT", ground: [28, 36, 52], court: [122, 178, 206], stone: [94, 110, 134], stoneDark: [62, 76, 96], stoneLight: [136, 158, 184], tower: [132, 152, 178], roof: [66, 92, 128], accent: [150, 225, 255] },
  { name: "UNDERWORLD", ground: [20, 16, 26], court: [70, 190, 130], stone: [78, 66, 92], stoneDark: [36, 30, 46], stoneLight: [112, 96, 128], tower: [96, 82, 114], roof: [126, 44, 96], accent: [140, 255, 190] },
  { name: "STORM SPIRE", ground: [70, 96, 138], court: [196, 226, 252], stone: [206, 214, 228], stoneDark: [140, 152, 174], stoneLight: [244, 248, 255], tower: [224, 232, 246], roof: [64, 110, 186], accent: [240, 214, 140] },
  { name: "SUNKEN CATHEDRAL", ground: [28, 52, 56], court: [96, 190, 180], stone: [110, 142, 144], stoneDark: [56, 80, 84], stoneLight: [164, 194, 194], tower: [132, 164, 166], roof: [52, 104, 116], accent: [120, 235, 215] },
  { name: "CRIMSON COURT", ground: [28, 14, 18], court: [150, 40, 52], stone: [120, 60, 68], stoneDark: [60, 26, 32], stoneLight: [172, 104, 108], tower: [140, 76, 82], roof: [132, 32, 46], accent: [238, 200, 120] },
  { name: "ASHEN WASTES", ground: [96, 78, 60], court: [198, 170, 132], stone: [150, 128, 106], stoneDark: [96, 78, 62], stoneLight: [198, 174, 146], tower: [168, 144, 118], roof: [132, 90, 64], accent: [255, 176, 96] },
  { name: "VERDANT RUINS", ground: [34, 52, 34], court: [108, 172, 96], stone: [112, 136, 96], stoneDark: [62, 82, 54], stoneLight: [160, 186, 132], tower: [132, 158, 112], roof: [64, 108, 70], accent: [226, 232, 150] },
  { name: "CLOCKWORK VAULT", ground: [44, 36, 26], court: [198, 158, 92], stone: [140, 116, 80], stoneDark: [74, 60, 42], stoneLight: [196, 168, 116], tower: [160, 134, 94], roof: [108, 80, 48], accent: [255, 200, 110] },
  { name: "VOID RIFT", ground: [18, 12, 28], court: [120, 78, 170], stone: [92, 74, 124], stoneDark: [52, 40, 72], stoneLight: [140, 118, 180], tower: [108, 88, 146], roof: [120, 60, 168], accent: [210, 160, 255] },
];

const BRICK_W = 12 * SCALE;
const ROW_H = 10 * SCALE;
const ROWS = 7;
const COLM = 7;
const SKEW = 5 * SCALE;
const WALL_H = ROWS * ROW_H;

function castle(p, ox, oy) {
  const CX = ox + (ICON_W * SCALE) / 2;
  const BASE_Y = oy + 146 * SCALE;

  poly(
    [
      [CX, BASE_Y + 14 * SCALE],
      [CX - 96 * SCALE, BASE_Y + 2 * SCALE],
      [CX, BASE_Y - 22 * SCALE],
      [CX + 96 * SCALE, BASE_Y + 2 * SCALE],
    ],
    p.ground
  );
  poly(
    [
      [CX - 60 * SCALE, BASE_Y - 4 * SCALE],
      [CX, BASE_Y - 20 * SCALE],
      [CX + 60 * SCALE, BASE_Y - 4 * SCALE],
      [CX, BASE_Y + 10 * SCALE],
    ],
    p.court
  );

  function wall(direction) {
    for (let r = 0; r < ROWS; r++) {
      const y = BASE_Y - (r + 1) * ROW_H;
      const shift = (r + 1) * SKEW * direction;
      for (let c = 0; c < COLM; c++) {
        const x = CX + shift + (direction < 0 ? -(c + 1) * BRICK_W : c * BRICK_W);
        const shade = 1 - r * 0.05;
        const base = direction < 0 ? p.stoneDark : p.stone;
        const j = jitter(r * 31 + c * 7 + (direction < 0 ? 0 : 100), 14 * SCALE);
        rect(
          x,
          y,
          BRICK_W - 3,
          ROW_H - 3,
          base.map((v) => Math.max(0, Math.min(255, v * shade + j)))
        );
      }
      // mortar line under each course
      rect(CX + shift - COLM * BRICK_W, y + ROW_H - 2, COLM * BRICK_W * 2, 2, p.stoneDark.map((v) => v * 0.6));
    }
  }
  wall(-1);
  wall(1);

  // battlements
  for (let side = -1; side <= 1; side += 2) {
    const topY = BASE_Y - WALL_H;
    const shift = ROWS * SKEW * side;
    for (let c = 0; c < COLM; c++) {
      if (c % 2 === 1) continue;
      const x = CX + shift + (side < 0 ? -(c + 1) * BRICK_W : c * BRICK_W);
      rect(x, topY - 8 * SCALE, BRICK_W - 3, 8 * SCALE, side < 0 ? p.stoneDark : p.stoneLight);
    }
  }

  // side towers
  for (let side = -1; side <= 1; side += 2) {
    const x = CX + side * (COLM * BRICK_W + ROWS * SKEW) - 17 * SCALE;
    const y = BASE_Y - WALL_H - 20 * SCALE;
    rect(x, y, 34 * SCALE, WALL_H + 24 * SCALE, side < 0 ? p.stoneDark : p.stone);
    for (let k = 0; k < 3; k++) {
      rect(x + k * 12 * SCALE, y - 7 * SCALE, 8 * SCALE, 7 * SCALE, p.tower);
    }
    rect(x + 4 * SCALE, y + 10 * SCALE, 8 * SCALE, 12 * SCALE, p.accent.map((v) => v * 0.8));
  }

  // centre keep
  rect(CX - 29 * SCALE, BASE_Y - WALL_H - 26 * SCALE, 58 * SCALE, WALL_H + 30 * SCALE, p.stone);
  for (let k = 0; k < 5; k++) {
    rect(CX - 29 * SCALE + k * 12 * SCALE, BASE_Y - WALL_H - 33 * SCALE, 8 * SCALE, 7 * SCALE, p.stoneLight);
  }
  // gate
  rect(CX - 9 * SCALE, BASE_Y - 26 * SCALE, 18 * SCALE, 26 * SCALE, p.ground.map((v) => v * 0.55));
  rect(CX - 9 * SCALE, BASE_Y - 30 * SCALE, 18 * SCALE, 3 * SCALE, p.accent);
  // flag
  rect(CX, BASE_Y - WALL_H - 46 * SCALE, 2 * SCALE, 16 * SCALE, p.stoneDark);
  poly(
    [
      [CX + 2 * SCALE, BASE_Y - WALL_H - 46 * SCALE],
      [CX + 15 * SCALE, BASE_Y - WALL_H - 40 * SCALE],
      [CX + 2 * SCALE, BASE_Y - WALL_H - 34 * SCALE],
    ],
    p.roof
  );
}

for (let y = 0; y < H; y++) {
  for (let x = 0; x < W; x++) {
    const o = (y * W + x) * 3;
    const t = y / H;
    pixels[o] = Math.round(14 + 8 * (1 - t));
    pixels[o + 1] = Math.round(16 + 8 * (1 - t));
    pixels[o + 2] = Math.round(22 + 10 * (1 - t));
  }
}

PALETTES.forEach((p, index) => {
  const col = index % COLS;
  const row = Math.floor(index / COLS);
  const ox = 20 + col * CELL_W;
  const oy = 20 + row * CELL_H;
  castle(p, ox, oy);
  const label = p.name;
  text(label, ox + 10, oy + ICON_H * SCALE + 12, 3, [232, 224, 196]);
});

function crc32(buf) {
  let c = -1;
  for (const byte of buf) {
    c ^= byte;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  }
  return (c ^ -1) >>> 0;
}
const TABLE = (() => {
  const t = new Int32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    t[n] = c;
  }
  return t;
})();
function crc32b(buf) {
  let c = -1;
  for (const byte of buf) c = TABLE[(c ^ byte) & 0xff] ^ (c >>> 8);
  return (c ^ -1) >>> 0;
}
function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length);
  const body = Buffer.concat([Buffer.from(type, "ascii"), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32b(body));
  return Buffer.concat([len, body, crc]);
}
const raw = Buffer.alloc((W * 3 + 1) * H);
for (let y = 0; y < H; y++) {
  raw[y * (W * 3 + 1)] = 0;
  pixels.copy(raw, y * (W * 3 + 1) + 1, y * W * 3, (y + 1) * W * 3);
}
const ihdr = Buffer.alloc(13);
ihdr.writeUInt32BE(W, 0);
ihdr.writeUInt32BE(H, 4);
ihdr[8] = 8;
ihdr[9] = 2;
const png = Buffer.concat([
  Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
  chunk("IHDR", ihdr),
  chunk("IDAT", zlib.deflateSync(raw, { level: 9 })),
  chunk("IEND", Buffer.alloc(0)),
]);
fs.mkdirSync(path.join(ROOT, "preview"), { recursive: true });
const out = path.join(ROOT, "preview/map-icons-all.png");
fs.writeFileSync(out, png);
console.log("wrote " + out + " (" + W + "x" + H + ", " + PALETTES.length + " palettes)");
