// Mock of the MAP panel's castle icon: an isometric castle with visible brick walls.
// Mirrors makeCastleIcon() in Hud.client.lua so the shape can be checked without Studio.
// Run: node tools/preview-map-icon.js
const fs = require("fs");
const path = require("path");
const zlib = require("zlib");

const ROOT = path.resolve(__dirname, "..");
const SCALE = 2;
const ICON_W = 260;
const ICON_H = 170;
const W = ICON_W * SCALE + 40;
const H = ICON_H * SCALE + 40;
const OX = 20;
const OY = 20;

const pixels = Buffer.alloc(W * H * 3, 0);
for (let i = 0; i < W * H; i++) {
  pixels[i * 3] = 12;
  pixels[i * 3 + 1] = 14;
  pixels[i * 3 + 2] = 18;
}

function put(x, y, c) {
  x = Math.round(x);
  y = Math.round(y);
  if (x < 0 || y < 0 || x >= W || y >= H) return;
  const o = (y * W + x) * 3;
  pixels[o] = c[0];
  pixels[o + 1] = c[1];
  pixels[o + 2] = c[2];
}

function rect(x, y, w, h, c) {
  const x0 = Math.round(x);
  const y0 = Math.round(y);
  const x1 = Math.round(x + w);
  const y1 = Math.round(y + h);
  for (let yy = y0; yy < y1; yy++) for (let xx = x0; xx < x1; xx++) put(xx, yy, c);
}

function poly(pts, c) {
  let minY = Math.min(...pts.map((p) => p[1]));
  let maxY = Math.max(...pts.map((p) => p[1]));
  for (let y = Math.floor(minY); y <= Math.ceil(maxY); y++) {
    const xs = [];
    for (let i = 0; i < pts.length; i++) {
      const [ax, ay] = pts[i];
      const [bx, by] = pts[(i + 1) % pts.length];
      if ((ay <= y && by > y) || (by <= y && ay > y)) xs.push(ax + ((y - ay) / (by - ay)) * (bx - ax));
    }
    xs.sort((a, b) => a - b);
    for (let k = 0; k + 1 < xs.length; k += 2) {
      for (let x = Math.floor(xs[k]); x < Math.ceil(xs[k + 1]); x++) put(x, y, c);
    }
  }
}

const jitter = (i, amount) => {
  const n = Math.sin(i * 12.9898) * 43758.5453;
  return ((n - Math.floor(n)) - 0.5) * amount;
};

// ---- geometry (same numbers as the Lua) ----
const CORNER_X = 130;
const BASE_Y = 146;
const BRICK_W = 12;
const ROW_H = 10;
const ROWS = 7;
const COLS = 7;
const SKEW = 5;
const WALL_H = ROWS * ROW_H;

const STONE_LIGHT = [150, 146, 136];
const STONE_MID = [122, 118, 110];
const STONE_DARK = [88, 84, 78];
const MORTAR = [58, 55, 50];
const ROOF = [126, 62, 58];
const GROUND = [58, 72, 50];

// ground diamond
poly(
  [
    [CORNER_X, BASE_Y + 14],
    [CORNER_X - 96, BASE_Y + 2],
    [CORNER_X, BASE_Y - 22],
    [CORNER_X + 96, BASE_Y + 2],
  ],
  GROUND
);

// a wall face: rows of bricks, each row shifted outward as it rises
function wall(direction) {
  for (let r = 0; r < ROWS; r++) {
    const y = BASE_Y - (r + 1) * ROW_H;
    const shift = (r + 1) * SKEW * direction;
    for (let c = 0; c < COLS; c++) {
      const x = CORNER_X + shift + (direction < 0 ? -(c + 1) * BRICK_W : c * BRICK_W);
      const shade = 1 - r * 0.045;
      const base = direction < 0 ? STONE_DARK : STONE_MID;
      const j = jitter(r * 31 + c * 7 + (direction < 0 ? 0 : 100), 16);
      rect(x, y, BRICK_W - 1.5, ROW_H - 1.5, [
        Math.max(0, Math.min(255, base[0] * shade + j)),
        Math.max(0, Math.min(255, base[1] * shade + j)),
        Math.max(0, Math.min(255, base[2] * shade + j)),
      ]);
    }
  }
}

wall(-1);
wall(1);

// battlements along both wall tops
for (let side = -1; side <= 1; side += 2) {
  const topY = BASE_Y - WALL_H;
  const shift = ROWS * SKEW * side;
  for (let c = 0; c < COLS; c++) {
    if (c % 2 === 1) continue;
    const x = CORNER_X + shift + (side < 0 ? -(c + 1) * BRICK_W : c * BRICK_W);
    rect(x, topY - 5, BRICK_W - 1.5, 5, side < 0 ? STONE_MID : STONE_LIGHT);
  }
}

// towers: near corner, plus one at each far end
function tower(cx, baseY, height, width, body, cap) {
  rect(cx - width / 2, baseY - height, width, height, body);
  // brick bands
  for (let y = baseY - height + 8; y < baseY; y += 9) {
    rect(cx - width / 2, y, width, 1.6, MORTAR);
  }
  // cap + battlements
  rect(cx - width / 2 - 2, baseY - height - 6, width + 4, 6, cap);
  for (let i = 0; i < 3; i++) {
    rect(cx - width / 2 - 2 + i * ((width + 4) / 3) + 1, baseY - height - 11, (width + 4) / 3 - 3, 6, cap);
  }
}

tower(CORNER_X - COLS * BRICK_W - ROWS * SKEW + 6, BASE_Y - WALL_H, 34, 22, STONE_DARK, STONE_MID);
tower(CORNER_X + COLS * BRICK_W + ROWS * SKEW - 6, BASE_Y - WALL_H, 34, 22, STONE_MID, STONE_LIGHT);
tower(CORNER_X, BASE_Y, 58, 26, STONE_MID, STONE_LIGHT);

// gate in the near tower
rect(CORNER_X - 7, BASE_Y - 20, 14, 20, [30, 26, 24]);
poly(
  [
    [CORNER_X - 7, BASE_Y - 20],
    [CORNER_X - 7, BASE_Y - 26],
    [CORNER_X, BASE_Y - 32],
    [CORNER_X + 7, BASE_Y - 26],
    [CORNER_X + 7, BASE_Y - 20],
  ],
  [30, 26, 24]
);

// flag on the near tower
rect(CORNER_X - 1, BASE_Y - 58 - 22, 1.6, 22, [70, 62, 52]);
poly(
  [
    [CORNER_X - 1, BASE_Y - 58 - 22],
    [CORNER_X + 16, BASE_Y - 58 - 17],
    [CORNER_X - 1, BASE_Y - 58 - 11],
  ],
  ROOF
);

// ---- png ----
const CRC_TABLE = (() => {
  const t = new Int32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    t[n] = c;
  }
  return t;
})();
function crc32(b) {
  let c = -1;
  for (let i = 0; i < b.length; i++) c = CRC_TABLE[(c ^ b[i]) & 0xff] ^ (c >>> 8);
  return (c ^ -1) >>> 0;
}
function chunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length);
  const body = Buffer.concat([Buffer.from(type, "ascii"), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(body));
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
const out = path.join(ROOT, "preview/map-icons.png");
fs.writeFileSync(out, png);
console.log("wrote " + out + " (" + W + "x" + H + ")");
