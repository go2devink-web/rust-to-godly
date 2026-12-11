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
// Draws a plain R15 character holding the sword exactly the way src/server/Swords.lua
// places it, so the grip-in-hand maths can be checked without opening Studio.
// Run: node tools/preview-sword.js

const BODY = col(96, 122, 158);
const SKIN = col(214, 176, 132);

function box(name, sx, sy, sz, x, y, z, color) {
  return part("char", name, V(sx, sy, sz), translate(x, y, z), color);
}

// right hand sits where an R15 rig keeps it, arm hanging down
const HAND = { x: 1.5, y: 3.05, z: 0 };

function buildCharacter() {
  const parts = [];
  parts.push(box("LowerTorso", 2, 0.7, 1, 0, 3.55, 0, BODY));
  parts.push(box("UpperTorso", 2, 2, 1, 0, 4.9, 0, BODY));
  parts.push(box("Head", 1.5, 1.5, 1.5, 0, 6.75, 0, SKIN));
  for (const sx of [-1, 1]) {
    parts.push(box("UpperArm", 1, 1.45, 1, sx * 1.5, 5.35, 0, BODY));
    parts.push(box("LowerArm", 1, 1.45, 1, sx * 1.5, 3.95, 0, SKIN));
    parts.push(box("Hand", 1, 0.9, 1, sx * 1.5, 3.05, 0, SKIN));
    parts.push(box("UpperLeg", 1, 2, 1, sx * 0.5, 2.2, 0, col(60, 70, 96)));
    parts.push(box("LowerLeg", 1, 2, 1, sx * 0.5, 0.2, 0, col(60, 70, 96)));
  }
  return parts;
}

// same maths as heldBase() in Swords.lua
function heldBase(handPos, lean) {
  const flatLook = { x: 0, y: 0, z: -1 }; // character faces -Z
  const right = vec(-flatLook.z, 0, flatLook.x);
  let yAxis = normalize(vec(flatLook.x * lean + right.x * 0.18, 1, flatLook.z * lean + right.z * 0.18));
  let xAxis = normalize(vec(right.x - yAxis.x * dot(right, yAxis), -yAxis.y * dot(right, yAxis), right.z - yAxis.z * dot(right, yAxis)));
  const zAxis = cross(xAxis, yAxis);
  const position = vec(handPos.x + yAxis.x * 4.6, handPos.y + yAxis.y * 4.6, handPos.z + yAxis.z * 4.6);
  return {
    p: position,
    m: [
      [xAxis.x, yAxis.x, zAxis.x],
      [xAxis.y, yAxis.y, zAxis.y],
      [xAxis.z, yAxis.z, zAxis.z],
    ],
  };
}

function offset(cf, y) {
  return {
    p: vec(cf.p.x + cf.m[0][1] * y, cf.p.y + cf.m[1][1] * y, cf.p.z + cf.m[2][1] * y),
    m: cf.m,
  };
}

function buildSword(base) {
  const parts = [];
  parts.push(part("sword", "Blade", V(0.6, 7.6, 1.9), base, col(220, 225, 240)));
  parts.push(part("sword", "Guard", V(1.3, 0.6, 4.8), offset(base, -3.15), col(232, 196, 100)));
  parts.push(part("sword", "Grip", V(0.7, 2.8, 0.7), offset(base, -4.5), col(74, 48, 34)));
  parts.push(part("sword", "Pommel", V(1.1, 1.1, 1.1), offset(base, -5.9), col(232, 196, 100)));
  return parts;
}

const base = heldBase(HAND, 0.34);
const parts = buildCharacter().concat(buildSword(base));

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
renderCell(parts, 0, 0, 600, 900, vec(0.5, 0.22, -0.84));
renderCell(parts, 600, 0, 600, 900, vec(-0.95, 0.2, -0.28));

const out = path.join(ROOT, "preview/sword-hold.png");
fs.mkdirSync(path.join(ROOT, "preview"), { recursive: true });
writePng(out, W, H, buffer);

const handToBlade = Math.hypot(base.p.x - HAND.x, base.p.y - HAND.y, base.p.z - HAND.z);
console.log("wrote " + out);
console.log("blade centre is " + handToBlade.toFixed(2) + " studs from the hand (grip length)");
console.log("blade tip at y = " + (base.p.y + base.m[1][1] * 3.8).toFixed(2));
`;

fs.writeFileSync(path.join(ROOT, "tools/preview-sword.js"), head + main);
console.log("wrote tools/preview-sword.js");
