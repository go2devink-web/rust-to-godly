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
// Draws a plain R15 character holding both sword sizes, using the same geometry
// rules as buildSwordModel() in src/server/Swords.lua.
// Run: node tools/preview-sword.js

const BODY = col(96, 122, 158);
const SKIN = col(214, 176, 132);
const HAND = { x: 1.5, y: 3.05, z: 0 };

function box(name, sx, sy, sz, x, y, z, color) {
  return part("char", name, V(sx, sy, sz), translate(x, y, z), color);
}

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

function swordSpec(bladeLen) {
  const width = bladeLen * 0.225;
  const guardY = bladeLen / 2 + bladeLen * 0.05;
  const gripLen = bladeLen * 0.32;
  const gripY = guardY + gripLen / 2;
  return {
    len: bladeLen,
    width,
    thick: bladeLen * 0.075,
    guardY,
    guardH: bladeLen * 0.06,
    guardZ: width * 3.4,
    gripLen,
    gripY,
    gripDia: bladeLen * 0.105,
    pommelY: guardY + gripLen + bladeLen * 0.05,
    hold: gripY,
  };
}

// same maths as heldBase()
function heldBase(handPos, hold, lean) {
  const flatLook = { x: 0, y: 0, z: -1 };
  const right = vec(-flatLook.z, 0, flatLook.x);
  const yAxis = normalize(vec(flatLook.x * lean + right.x * 0.18, 1, flatLook.z * lean + right.z * 0.18));
  const xAxis = normalize(vec(right.x - yAxis.x * dot(right, yAxis), -yAxis.y * dot(right, yAxis), right.z - yAxis.z * dot(right, yAxis)));
  const zAxis = cross(xAxis, yAxis);
  return {
    p: vec(handPos.x + yAxis.x * hold, handPos.y + yAxis.y * hold, handPos.z + yAxis.z * hold),
    m: [
      [xAxis.x, yAxis.x, zAxis.x],
      [xAxis.y, yAxis.y, zAxis.y],
      [xAxis.z, yAxis.z, zAxis.z],
    ],
  };
}

function down(cf, y) {
  return {
    p: vec(cf.p.x + cf.m[0][1] * y, cf.p.y + cf.m[1][1] * y, cf.p.z + cf.m[2][1] * y),
    m: cf.m,
  };
}

function yaw45(cf, deg) {
  const a = (deg * Math.PI) / 180;
  const c = Math.cos(a);
  const s = Math.sin(a);
  const r = cf.m;
  return {
    p: cf.p,
    m: [
      [r[0][0] * c + r[0][2] * s, r[0][1], -r[0][0] * s + r[0][2] * c],
      [r[1][0] * c + r[1][2] * s, r[1][1], -r[1][0] * s + r[1][2] * c],
      [r[2][0] * c + r[2][2] * s, r[2][1], -r[2][0] * s + r[2][2] * c],
    ],
  };
}

function buildSword(base, spec, tier) {
  const steel = col(220, 225, 240);
  const gold = col(224, 188, 96);
  const groove = col(120, 124, 132);
  const leather = col(74, 48, 34);
  const band = col(46, 30, 22);
  const parts = [];
  const piece = (name, size, cf, color) => parts.push(part("sword", name, size, cf, color));

  piece("Blade", V(spec.thick, spec.len * 0.52, spec.width), down(base, -spec.len * 0.24), steel);
  piece("BladeMid", V(spec.thick * 0.94, spec.len * 0.18, spec.width * 0.88), down(base, spec.len * 0.11), steel);
  piece("BladeTip", V(spec.thick * 0.88, spec.len * 0.14, spec.width * 0.72), down(base, spec.len * 0.27), steel);
  piece("BladeEdge", V(spec.thick * 0.8, spec.len * 0.11, spec.width * 0.52), down(base, spec.len * 0.395), steel);
  piece("BladePoint", V(spec.thick * 0.7, spec.len * 0.05, spec.width * 0.26), down(base, spec.len * 0.475), steel);

  for (const side of [-1, 1]) {
    const cf = down(base, -spec.len * 0.24);
    const p = { p: vec(cf.p.x + base.m[0][0] * side * spec.thick * 0.48, cf.p.y + base.m[1][0] * side * spec.thick * 0.48, cf.p.z + base.m[2][0] * side * spec.thick * 0.48), m: cf.m };
    piece("Fuller", V(spec.thick * 0.14, spec.len * 0.4, spec.width * 0.18), p, groove);
  }

  piece("Guard", V(spec.thick * 2, spec.guardH, spec.width * 1.1), down(base, -spec.guardY), gold);
  for (const side of [-1, 1]) {
    const cf = down(base, -spec.guardY);
    const yaw = yaw45(cf, 90); // quillon runs along Z, rotate the box so width is depth
    const shifted = { p: vec(cf.p.x + yaw.m[0][2] * side * spec.guardZ * 0.24, cf.p.y + yaw.m[1][2] * side * spec.guardZ * 0.24, cf.p.z + yaw.m[2][2] * side * spec.guardZ * 0.24), m: yaw.m };
    piece("Quillon", V(spec.thick * 1.5, spec.guardH * 0.8, spec.guardZ * 0.55), shifted, gold);
  }

  piece("Grip", V(spec.gripLen, spec.gripDia, spec.gripDia), down(base, -spec.gripY), leather);
  for (let i = 1; i <= 3; i++) {
    piece("GripBand", V(spec.gripLen * 0.11, spec.gripDia * 1.3, spec.gripDia * 1.3), down(base, -spec.gripY + (i - 2) * spec.gripLen * 0.27), band);
  }
  piece("Pommel", V(spec.len * 0.07, spec.gripDia * 1.55, spec.gripDia * 1.55), down(base, -spec.pommelY), gold);
  if (tier >= 3) {
    const cf = down(base, -spec.pommelY - spec.len * 0.05);
    piece("PommelGem", V(spec.len * 0.1, spec.len * 0.1, spec.len * 0.1), cf, col(150, 255, 90));
  }
  return parts;
}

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

const FRONT = vec(0.5, 0.22, -0.84);
const SIDE = vec(-0.92, 0.18, -0.34);

const bigSpec = swordSpec(7.6);
const smallSpec = swordSpec(4.8);
const bigBase = heldBase(HAND, bigSpec.hold, 0.34);
const smallBase = heldBase(HAND, smallSpec.hold, 0.34);

renderCell(buildCharacter().concat(buildSword(bigBase, bigSpec, 4)), 0, 0, 600, 450, FRONT);
renderCell(buildCharacter().concat(buildSword(bigBase, bigSpec, 4)), 600, 0, 600, 450, SIDE);
renderCell(buildCharacter().concat(buildSword(smallBase, smallSpec, 1)), 0, 450, 600, 450, FRONT);
renderCell(buildCharacter().concat(buildSword(smallBase, smallSpec, 1)), 600, 450, 600, 450, SIDE);

const out = path.join(ROOT, "preview/sword-hold.png");
fs.mkdirSync(path.join(ROOT, "preview"), { recursive: true });
writePng(out, W, H, buffer);
console.log("wrote " + out);
console.log("greatsword: " + (bigSpec.len / 2 + bigSpec.hold).toFixed(2) + " studs from the fist to the tip");
console.log("sword:      " + (smallSpec.len / 2 + smallSpec.hold).toFixed(2) + " studs from the fist to the tip");
`;

fs.writeFileSync(path.join(ROOT, "tools/preview-sword.js"), head + main);
console.log("wrote tools/preview-sword.js");
