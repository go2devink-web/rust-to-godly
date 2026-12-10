// Renders the MAP panel's castle icon at 3x so the shape can be checked without Studio.
// Mirrors the frame layout in Hud.client.lua (makeCastleIcon). Numbers are duplicated
// here on purpose: this is a mock, not the running UI.
// Run: node tools/preview-map-icon.js
const fs = require("fs");
const path = require("path");
const zlib = require("zlib");

const ROOT = path.resolve(__dirname, "..");
const SCALE = 3;
const ICON_W = Math.round(206 * SCALE);
const ICON_H = Math.round(118 * SCALE);
const GAP = 40;
const W = ICON_W * 2 + GAP * 3;
const H = ICON_H + GAP * 2;
const pixels = Buffer.alloc(W * H * 3, 0);
for (let i = 0; i < W * H; i++) {
  pixels[i * 3] = 14;
  pixels[i * 3 + 1] = 16;
  pixels[i * 3 + 2] = 20;
}

const clamp = (v) => Math.max(0, Math.min(255, Math.round(v)));

function put(x, y, color) {
  if (x < 0 || y < 0 || x >= W || y >= H) return;
  const o = (y * W + x) * 3;
  pixels[o] = color[0];
  pixels[o + 1] = color[1];
  pixels[o + 2] = color[2];
}

function rect(originX, originY, cx, cy, cw, ch, color) {
  const x0 = Math.round(originX + (cx - cw / 2) * ICON_W);
  const y0 = Math.round(originY + (cy - ch / 2) * ICON_H);
  const x1 = Math.round(originX + (cx + cw / 2) * ICON_W);
  const y1 = Math.round(originY + (cy + ch / 2) * ICON_H);
  for (let y = y0; y < y1; y++) {
    for (let x = x0; x < x1; x++) put(x, y, color);
  }
}

function polygon(originX, originY, points, color) {
  const pts = points.map(([px, py]) => [originX + px * ICON_W, originY + py * ICON_H]);
  let minY = Math.min(...pts.map((p) => p[1]));
  let maxY = Math.max(...pts.map((p) => p[1]));
  for (let y = Math.floor(minY); y < Math.ceil(maxY); y++) {
    const xs = [];
    for (let i = 0; i < pts.length; i++) {
      const [ax, ay] = pts[i];
      const [bx, by] = pts[(i + 1) % pts.length];
      if ((ay <= y && by > y) || (by <= y && ay > y)) {
        xs.push(ax + ((y - ay) / (by - ay)) * (bx - ax));
      }
    }
    xs.sort((a, b) => a - b);
    for (let k = 0; k + 1 < xs.length; k += 2) {
      for (let x = Math.floor(xs[k]); x < Math.ceil(xs[k + 1]); x++) put(x, y, color);
    }
  }
}

function circle(originX, originY, cx, cy, cw, ch, color) {
  const rx = (cw * ICON_W) / 2;
  const ry = (ch * ICON_H) / 2;
  const ccx = originX + cx * ICON_W;
  const ccy = originY + cy * ICON_H;
  for (let y = Math.floor(ccy - ry); y <= Math.ceil(ccy + ry); y++) {
    for (let x = Math.floor(ccx - rx); x <= Math.ceil(ccx + rx); x++) {
      const nx = (x - ccx) / rx;
      const ny = (y - ccy) / ry;
      if (nx * nx + ny * ny <= 1) put(x, y, color);
    }
  }
}

const DUNGEONS = {
  keep: {
    ground: [56, 50, 42],
    court: [98, 116, 76],
    stone: [126, 120, 110],
    tower: [150, 144, 132],
    roof: [126, 64, 66],
    accent: [232, 190, 96],
  },
  crypt: {
    ground: [28, 36, 52],
    court: [122, 178, 206],
    stone: [94, 110, 134],
    tower: [132, 152, 178],
    roof: [66, 92, 128],
    accent: [150, 225, 255],
  },
};

function drawIcon(originX, originY, p) {
  rect(originX, originY, 0.5, 0.5, 1, 1, p.ground);
  rect(originX, originY, 0.5, 0.52, 0.6, 0.56, p.court);
  rect(originX, originY, 0.5, 0.16, 0.84, 0.07, p.stone);
  rect(originX, originY, 0.27, 0.84, 0.3, 0.07, p.stone);
  rect(originX, originY, 0.73, 0.84, 0.3, 0.07, p.stone);
  rect(originX, originY, 0.15, 0.5, 0.07, 0.62, p.stone);
  rect(originX, originY, 0.85, 0.5, 0.07, 0.62, p.stone);
  for (let i = 0; i <= 6; i++) {
    rect(originX, originY, 0.17 + i * 0.11, 0.1, 0.05, 0.04, p.stone);
  }
  for (const [tx, ty] of [[0.15, 0.16], [0.85, 0.16], [0.15, 0.84], [0.85, 0.84]]) {
    circle(originX, originY, tx, ty, (26 * SCALE) / ICON_W, (26 * SCALE) / ICON_H, p.tower);
    circle(originX, originY, tx, ty, (15 * SCALE) / ICON_W, (15 * SCALE) / ICON_H, p.roof);
    circle(originX, originY, tx, ty, (7 * SCALE) / ICON_W, (7 * SCALE) / ICON_H, p.accent);
  }
  rect(originX, originY, 0.5, 0.5, 0.26, 0.26, p.tower);
  // rotated roof: a diamond inside the keep
  polygon(originX, originY, [[0.5, 0.405], [0.593, 0.5], [0.5, 0.595], [0.407, 0.5]], p.roof);
  circle(originX, originY, 0.5, 0.5, 0.078, 0.078 * 1.2, p.accent);
  rect(originX, originY, 0.5, 0.84, 0.12, 0.08, p.accent);
  rect(originX, originY, 0.5, 0.95, 0.09, 0.1, p.court);
}

const CRC_TABLE = (() => {
  const table = new Int32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    table[n] = c;
  }
  return table;
})();
function crc32(buf) {
  let c = -1;
  for (let i = 0; i < buf.length; i++) c = CRC_TABLE[(c ^ buf[i]) & 0xff] ^ (c >>> 8);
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

drawIcon(GAP, GAP, DUNGEONS.keep);
drawIcon(GAP * 2 + ICON_W, GAP, DUNGEONS.crypt);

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

drawIcon(GAP, GAP, DUNGEONS.keep);
drawIcon(GAP * 2 + ICON_W, GAP, DUNGEONS.crypt);

fs.mkdirSync(path.join(ROOT, "preview"), { recursive: true });
const out = path.join(ROOT, "preview/map-icons.png");
fs.writeFileSync(out, png);
console.log("wrote " + out + " (" + W + "x" + H + ")");
