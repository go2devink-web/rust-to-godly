const fs = require("fs");
const path = require("path");

const ROOT = path.resolve(__dirname, "..");
const src = fs.readFileSync(path.join(ROOT, "tools/preview-enemies.js"), "utf8");
const lines = src.split(/\r?\n/);
const cut = lines.findIndex((l) => /^\/\/ -+ main\s*$/.test(l));
if (cut < 0) throw new Error("could not find main section");
const head = lines.slice(0, cut).join("\n");

const main = `
// ------------------------------------------------------------------------ main
// Renders the Hell Hound (a quadruped, which the humanoid preview tool cannot do).
// The numbers mirror buildBeastBody() in src/server/Enemies.lua.
// Run: node tools/preview-hound.js

const ASH = col(92, 82, 88);
const DARK = col(58, 50, 58);
const SOUL = col(255, 96, 40);
const EMBER = col(255, 60, 40);
const SPIKE = col(58, 52, 60);
const SNOUT = col(120, 110, 120);
const JAW = col(70, 62, 70);
const METAL = col(160, 164, 176);
const BONE = col(200, 196, 186);
const PAW = col(70, 62, 70);
const S = 1.3;

const parts = [];
let group = 0;

function place(name, size, offset, color, rx, ry, rz) {
  const cf = mul(translate(offset[0] * S, offset[1] * S, offset[2] * S), angles(rx || 0, ry || 0, rz || 0));
  parts.push(part("hound", name, V(size[0] * S, size[1] * S, size[2] * S), cf, color));
}

// torso assembly
place("Torso", [1.55, 1.25, 3.4], [0, 0, 0], ASH);
place("Chest", [1.75, 1.35, 1.3], [0, 0.05, -1.75], ASH);
place("Hips", [1.4, 1.15, 1.1], [0, 0, 1.75], DARK);

for (let i = 1; i <= 5; i++) {
  place("SpineSpike", [0.34, 0.8 - i * 0.06, 0.34], [0, 0.75, -1.1 + i * 0.55], SPIKE, (Math.PI * -18) / 180, 0, 0);
}
place("EmberSeam", [0.28, 0.16, 2.9], [0, 0.68, 0], SOUL);

// three heads on fanned necks
const heads = [
  { x: 0, z: -2.7, y: 0.9, yaw: 0, neck: 0 },
  { x: -0.98, z: -2.35, y: 0.82, yaw: (Math.PI * 30) / 180, neck: -0.72 },
  { x: 0.98, z: -2.35, y: 0.82, yaw: (Math.PI * -30) / 180, neck: 0.72 },
];
heads.forEach((spot, index) => {
  const fx = -Math.sin(spot.yaw);
  const fz = -Math.cos(spot.yaw);
  place("Neck", [0.58, 0.58, 1.45], [spot.neck, spot.y - 0.4, spot.z + 0.8], ASH, (Math.PI * 12) / 180, spot.yaw, 0);
  place("Head", [0.92, 0.85, 1.15], [spot.x, spot.y, spot.z], ASH, 0, spot.yaw, 0);
  place("Snout", [0.58, 0.48, 0.8], [spot.x + fx * 0.86, spot.y - 0.16, spot.z + fz * 0.86], SNOUT, 0, spot.yaw, 0);
  place("Jaw", [0.54, 0.2, 0.75], [spot.x + fx * 0.88, spot.y - 0.44, spot.z + fz * 0.88], JAW, 0, spot.yaw, 0);
  place("MouthGlow", [0.46, 0.14, 0.5], [spot.x + fx * 0.95, spot.y - 0.34, spot.z + fz * 0.95], EMBER, 0, spot.yaw, 0);
  for (const side of [-1, 1]) {
    place("Eye", [0.2, 0.18, 0.12],
      [spot.x + fx * 0.58 - Math.cos(spot.yaw) * 0.24 * side, spot.y + 0.15, spot.z + fz * 0.58 + Math.sin(spot.yaw) * 0.24 * side],
      EMBER, 0, spot.yaw, 0);
    place("Ear", [0.18, 0.58, 0.32],
      [spot.x - Math.cos(spot.yaw) * 0.32 * side, spot.y + 0.62, spot.z + Math.sin(spot.yaw) * 0.32 * side + 0.12],
      ASH, 0, spot.yaw, (Math.PI * -16 * side) / 180);
  }
});

// four legs
const legs = [
  { x: -0.62, z: -1.45, front: true },
  { x: 0.62, z: -1.45, front: true },
  { x: -0.62, z: 1.5, front: false },
  { x: 0.62, z: 1.5, front: false },
];
for (const spot of legs) {
  place("UpperLeg", [0.44, 1.15, 0.44], [spot.x, -1.02, spot.z], DARK);
  place("LowerLeg", [0.34, 1.05, 0.34], [spot.x, -1.72, spot.z + (spot.front ? -0.06 : 0.06)], DARK);
  place("Paw", [0.52, 0.28, 0.72], [spot.x, -2.28, spot.z + (spot.front ? -0.12 : 0.12)], PAW);
}

// tail
place("TailA", [0.4, 0.4, 0.9], [0, 0.25, 2.55], ASH, (Math.PI * -24) / 180, 0, 0);
place("TailB", [0.32, 0.32, 0.8], [0, 0.62, 3.15], ASH, (Math.PI * -34) / 180, 0, 0);
place("TailTip", [0.34, 0.34, 0.34], [0, 1.0, 3.6], SOUL);

// collar
place("Collar", [1.9, 0.35, 0.6], [0, 0.35, -1.35], METAL);
place("CollarStud", [0.34, 0.34, 0.34], [0, 0.55, -1.35], SOUL);

const W = 1200;
const H = 900;
const buffer = Buffer.alloc(W * H * 3, 0);
for (let y = 0; y < H; y++) {
  for (let x = 0; x < W; x++) {
    const t = y / H;
    const o = (y * W + x) * 3;
    const edge = Math.abs(x % 600 - 300) < 1 || Math.abs(y % 450 - 225) < 1;
    buffer[o] = edge ? 40 : Math.round(16 + 10 * (1 - t));
    buffer[o + 1] = edge ? 42 : Math.round(18 + 10 * (1 - t));
    buffer[o + 2] = edge ? 48 : Math.round(24 + 12 * (1 - t));
  }
}
TARGET = { buffer, width: W, height: H };

renderCell(parts, 0, 0, 600, 900, vec(0.55, 0.25, -0.8));
renderCell(parts, 600, 0, 600, 900, vec(-0.95, 0.18, -0.3));

// the root sits 2.9 studs above the soles, so shift the whole thing down to sit on y=0
const out = path.join(ROOT, "preview/hound.png");
fs.mkdirSync(path.join(ROOT, "preview"), { recursive: true });
writePng(out, W, H, buffer);
console.log("wrote " + out + " (" + parts.length + " parts)");
`;

fs.writeFileSync(path.join(ROOT, "tools/preview-hound.js"), head + main);
console.log("wrote tools/preview-hound.js");
