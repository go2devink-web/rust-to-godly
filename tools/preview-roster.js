// Renders every enemy kind to preview/enemies.png by reading the real part data
// out of src/server/Enemies.lua. This is a placement check, not a Roblox render:
// it draws flat-shaded boxes with the same sizes, offsets and rotations the game uses,
// so intersecting/floating parts show up before anyone opens Studio.
// Run: node tools/preview-enemies.js
const fs = require("fs");
const path = require("path");
const zlib = require("zlib");

const ROOT = path.resolve(__dirname, "..");
const SOURCE = fs.readFileSync(path.join(ROOT, "src/server/Enemies.lua"), "utf8").split(/\r?\n/);

// ---------------------------------------------------------------- lua-ish eval
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));

const M = {
  pi: Math.PI,
  rad: (d) => (d * Math.PI) / 180,
  cos: Math.cos,
  sin: Math.sin,
};

function vec(x, y, z) {
  return { x, y, z };
}
function col(r, g, b) {
  return { r, g, b };
}
const V = (x, y, z) => vec(x, y, z);
const C = (r, g, b) => col(r, g, b);
// Enum.Material.Metal -> "Metal" (only used as a label here)
const ENUM = new Proxy({}, { get: () => new Proxy({}, { get: (t, key) => String(key) }) });

function evalExpr(src, env) {
  const js = src
    .replace(/math\.rad/g, "M.rad")
    .replace(/math\.pi/g, "M.pi")
    .replace(/math\.cos/g, "M.cos")
    .replace(/math\.sin/g, "M.sin")
    .replace(/Vector3\.new/g, "V")
    .replace(/Color3\.fromRGB/g, "C")
    .replace(/\bnil\b/g, "null")
    .replace(/\.\./g, "+");
  const names = Object.keys(env);
  const values = names.map((n) => env[n]);
  try {
    return new Function("M", "V", "C", "Enum", ...names, `return (${js});`)(M, V, C, ENUM, ...values);
  } catch (error) {
    throw new Error(`cannot evaluate "${src}": ${error.message}`);
  }
}

// ------------------------------------------------------------- cframe helpers
// A transform is a rotation (3x3 rows) plus a position, in world space.
const identity = () => ({ m: [[1, 0, 0], [0, 1, 0], [0, 0, 1]], p: vec(0, 0, 0) });

function mul(a, b) {
  const m = [[0, 0, 0], [0, 0, 0], [0, 0, 0]];
  for (let i = 0; i < 3; i++) {
    for (let j = 0; j < 3; j++) {
      m[i][j] = a.m[i][0] * b.m[0][j] + a.m[i][1] * b.m[1][j] + a.m[i][2] * b.m[2][j];
    }
  }
  const p = vec(
    a.p.x + a.m[0][0] * b.p.x + a.m[0][1] * b.p.y + a.m[0][2] * b.p.z,
    a.p.y + a.m[1][0] * b.p.x + a.m[1][1] * b.p.y + a.m[1][2] * b.p.z,
    a.p.z + a.m[2][0] * b.p.x + a.m[2][1] * b.p.y + a.m[2][2] * b.p.z
  );
  return { m, p };
}

function translate(x, y, z) {
  return { m: [[1, 0, 0], [0, 1, 0], [0, 0, 1]], p: vec(x, y, z) };
}

// CFrame.Angles in Roblox applies X then Y then Z (R = Rx * Ry * Rz).
function angles(rx, ry, rz) {
  const [cx, sx] = [Math.cos(rx), Math.sin(rx)];
  const [cy, sy] = [Math.cos(ry), Math.sin(ry)];
  const [cz, sz] = [Math.cos(rz), Math.sin(rz)];
  const Rx = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]];
  const Ry = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]];
  const Rz = [[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]];
  const mul3 = (a, b) => [
    [a[0][0] * b[0][0] + a[0][1] * b[1][0] + a[0][2] * b[2][0], a[0][0] * b[0][1] + a[0][1] * b[1][1] + a[0][2] * b[2][1], a[0][0] * b[0][2] + a[0][1] * b[1][2] + a[0][2] * b[2][2]],
    [a[1][0] * b[0][0] + a[1][1] * b[1][0] + a[1][2] * b[2][0], a[1][0] * b[0][1] + a[1][1] * b[1][1] + a[1][2] * b[2][1], a[1][0] * b[0][2] + a[1][1] * b[1][2] + a[1][2] * b[2][2]],
    [a[2][0] * b[0][0] + a[2][1] * b[1][0] + a[2][2] * b[2][0], a[2][0] * b[0][1] + a[2][1] * b[1][1] + a[2][2] * b[2][1], a[2][0] * b[0][2] + a[2][1] * b[1][2] + a[2][2] * b[2][2]],
  ];
  return { m: mul3(mul3(Rx, Ry), Rz), p: vec(0, 0, 0) };
}

// ------------------------------------------------------------------ scene build
// Colour constants declared at the top of Enemies.lua (GOBLIN, BONE, STEEL, ...).
const COLORS = {};
for (const line of SOURCE) {
  const match = line.match(/^local (\w+) = Color3\.fromRGB\((\d+), (\d+), (\d+)\)$/);
  if (match) COLORS[match[1]] = col(+match[2], +match[3], +match[4]);
}

function part(group, name, size, cframe, color) {
  const node = {
    name,
    group,
    size: vec(size.x, size.y, size.z),
    cframe,
    color: color || col(200, 200, 200),
  };
  return node;
}

function buildBodies() {
  const kinds = {};
  let current = null;
  let collecting = false;
  let depth = 0;
  let bodyLines = [];

  for (let i = 0; i < SOURCE.length; i++) {
    const line = SOURCE[i];
    const kindStart = line.match(/^\t(\w+) = \{$/);
    if (kindStart) {
      current = { name: kindStart[1], scale: 1, colours: {}, lines: [] };
      kinds[current.name] = current;
      continue;
    }
    if (!current) continue;
    const scaleMatch = line.match(/^\t\tscale = ([\d.]+),/);
    if (scaleMatch) current.scale = parseFloat(scaleMatch[1]);
    const colourMatch = line.match(/^\t\t(skin|torsoColor|legColor|headColor|armColor|handColor|bootColor) = (\w+|\d+),/);
    if (colourMatch) current.colours[colourMatch[1]] = colourMatch[2];
    const inlineColour = line.match(/^\t\t(skin|torsoColor|legColor|headColor|armColor|handColor|bootColor) = Color3\.fromRGB\((\d+), (\d+), (\d+)\),/);
    if (inlineColour) current.colours[inlineColour[1]] = [inlineColour[2], inlineColour[3], inlineColour[4]].map(Number);
    const materialMatch = line.match(/^\t\tmaterial = Enum\.Material\.(\w+),/);
    if (materialMatch) current.material = materialMatch[1];
    if (/dress = function\(body\)/.test(line)) {
      collecting = true;
      bodyLines = [];
      continue;
    }
    if (collecting && /^\t\tend,$/.test(line)) {
      collecting = false;
      current.lines = bodyLines;
      continue;
    }
    if (collecting) bodyLines.push(line);
  }
  return kinds;
}

// Mirrors buildBody() in Enemies.lua: 15 parts, sizes and offsets in unscaled studs.
const BASE_PARTS = [
  ["LowerTorso", [1.9, 0.7, 1.05], [0, 0.05, 0], "legColor"],
  ["UpperTorso", [2.1, 2, 1.05], [0, 1.3, 0], "torsoColor"],
  ["Head", [1.5, 1.5, 1.5], [0, 2.85, 0], "headColor"],
  ["LeftUpperArm", [0.85, 1.4, 0.85], [-1.5, 1.5, 0], "armColor"],
  ["LeftLowerArm", [0.75, 1.2, 0.75], [-1.5, 0.2, 0], "armColor"],
  ["LeftHand", [0.65, 0.6, 0.65], [-1.5, -0.55, 0], "handColor"],
  ["RightUpperArm", [0.85, 1.4, 0.85], [1.5, 1.5, 0], "armColor"],
  ["RightLowerArm", [0.75, 1.2, 0.75], [1.5, 0.2, 0], "armColor"],
  ["RightHand", [0.65, 0.6, 0.65], [1.5, -0.55, 0], "handColor"],
  ["LeftUpperLeg", [0.95, 1.5, 0.95], [-0.55, -1.2, 0], "legColor"],
  ["LeftLowerLeg", [0.85, 1.4, 0.85], [-0.55, -2.65, 0], "legColor"],
  ["LeftFoot", [0.9, 0.5, 1.3], [-0.55, -3.45, -0.2], "bootColor"],
  ["RightUpperLeg", [0.95, 1.5, 0.95], [0.55, -1.2, 0], "legColor"],
  ["RightLowerLeg", [0.85, 1.4, 0.85], [0.55, -2.65, 0], "legColor"],
  ["RightFoot", [0.9, 0.5, 1.3], [0.55, -3.45, -0.2], "bootColor"],
];

const BODY_ALIAS = {
  lowerTorso: "LowerTorso",
  upperTorso: "UpperTorso",
  head: "Head",
  upperArmL: "LeftUpperArm",
  upperArmR: "RightUpperArm",
  lowerArmL: "LeftLowerArm",
  lowerArmR: "RightLowerArm",
  handL: "LeftHand",
  handR: "RightHand",
  upperLegL: "LeftUpperLeg",
  upperLegR: "RightUpperLeg",
  lowerLegL: "LeftLowerLeg",
  lowerLegR: "RightLowerLeg",
  footL: "LeftFoot",
  footR: "RightFoot",
};

function buildKind(spec) {
  const S = spec.scale;
  const parts = [];
  const body = {};
  const byName = {};

  const resolveColour = (key) => {
    const value = spec.colours[key];
    if (Array.isArray(value)) return col(value[0], value[1], value[2]);
    if (typeof value === "string" && COLORS[value]) return COLORS[value];
    return undefined;
  };
  const skin = resolveColour("skin") || col(150, 150, 150);
  const fallback = {
    torsoColor: resolveColour("torsoColor"),
    legColor: resolveColour("legColor"),
    headColor: resolveColour("headColor"),
    armColor: resolveColour("armColor"),
    handColor: resolveColour("handColor"),
    bootColor: resolveColour("bootColor"),
  };

  for (const [name, size, offset, colorKey] of BASE_PARTS) {
    const color = fallback[colorKey] || skin;
    const cube = part(
      spec.name,
      name,
      vec(size[0] * S, size[1] * S, size[2] * S),
      translate(offset[0] * S, offset[1] * S, offset[2] * S),
      color
    );
    parts.push(cube);
    byName[name] = cube;
  }
  for (const alias of Object.keys(BODY_ALIAS)) body[alias] = byName[BODY_ALIAS[alias]];

  const env = { body, Vector3: { new: V }, Color3: { fromRGB: C }, math: M, ...COLORS };

  function attach(parent, name, size, offset, color, material, rx, ry, rz) {
    const cf = mul(
      mul(mul(parent.cframe, translate(offset.x * S, offset.y * S, offset.z * S)), angles(rx || 0, ry || 0, rz || 0)),
      identity()
    );
    const node = part(spec.name, String(name), vec(size.x * S, size.y * S, size.z * S), cf, color);
    parts.push(node);
    byName[String(name)] = node;
    return node;
  }

  // Index of the `end` that closes a for-loop whose body starts at `start`.
  function findBlockEnd(start, level) {
    let depth = 0;
    for (let i = start; i < spec.lines.length; i++) {
      const text = spec.lines[i].trim();
      if (/^for .* do$/.test(text)) {
        depth++;
        continue;
      }
      if (text === "end") {
        if (depth === 0) return i;
        depth--;
      }
    }
    return spec.lines.length;
  }

  function execBlock(start, end, level) {
    let i = start;
    while (i < end) {
      const raw = spec.lines[i];
      const indent = raw.match(/^\t*/)[0].length;
      const text = raw.trim();
      if (text === "" || text.startsWith("--")) {
        i++;
        continue;
      }
      if (indent !== level) {
        i++;
        continue;
      }

      const numFor = text.match(/^for (\w+) = (.+) do$/);
      const ipairsFor = text.match(/^for _?, (\w+) in ipairs\(\{(.+)\}\) do$/);

      if (numFor) {
        const [fromStr, toStr, stepStr] = splitArgs(numFor[2]);
        const from = evalExpr(fromStr, env);
        const to = evalExpr(toStr, env);
        const step = stepStr === undefined ? 1 : evalExpr(stepStr, env);
        const bodyEnd = findBlockEnd(i + 1, level + 1);
        for (let v = from; step > 0 ? v <= to : v >= to; v += step) {
          env[numFor[1]] = v;
          execBlock(i + 1, bodyEnd, level + 1);
        }
        i = bodyEnd + 1;
        continue;
      }
      if (ipairsFor) {
        const items = splitArgs(ipairsFor[2]).map((s) => evalExpr(s, env));
        const bodyEnd = findBlockEnd(i + 1, level + 1);
        for (const item of items) {
          env[ipairsFor[1]] = item;
          execBlock(i + 1, bodyEnd, level + 1);
        }
        i = bodyEnd + 1;
        continue;
      }

      const localAttach = text.match(/^local (\w+) = attach\(/);
      if (localAttach) {
        const inner = text.slice(text.indexOf("attach(") + "attach(".length, text.lastIndexOf(")"));
        const args = splitArgs(inner).map((s) => evalExpr(s, env));
        env[localAttach[1]] = attach(...args);
        i++;
        continue;
      }

      // part.Transparency = 1 removes the part from the render, so hidden rig
      // pieces (a floating enemy's legs) do not show up in the preview
      const hide = text.match(/^(\w+)\.Transparency = ([\d.]+)$/);
      if (hide) {
        const node = env[hide[1]];
        if (node && Number(hide[2]) >= 1) {
          const at = parts.indexOf(node);
          if (at >= 0) parts.splice(at, 1);
        }
        i++;
        continue;
      }

      const localMatch = text.match(/^local (\w+) = (.+)$/);
      if (localMatch) {
        env[localMatch[1]] = evalExpr(localMatch[2], env);
        i++;
        continue;
      }
      if (/^attach\(/.test(text)) {
        const argStr = text.slice("attach(".length, text.lastIndexOf(")"));
        const args = splitArgs(argStr).map((s) => evalExpr(s, env));
        attach(...args);
        i++;
        continue;
      }
      i++;
    }
    return i;
  }

  execBlock(0, spec.lines.length, 3);
  return parts;
}

// Splits "a, b, c" without breaking on commas inside parentheses.
function splitArgs(src) {
  const out = [];
  let depthParen = 0;
  let current = "";
  for (const ch of src) {
    if (ch === "(") depthParen++;
    if (ch === ")") depthParen--;
    if (ch === "," && depthParen === 0) {
      out.push(current.trim());
      current = "";
      continue;
    }
    current += ch;
  }
  if (current.trim() !== "") out.push(current.trim());
  return out;
}

// ------------------------------------------------------------------- rendering
// Active drawing target, set before each render.
let TARGET = { buffer: Buffer.alloc(1, 0), width: 1, height: 1 };

const LIGHT = (() => {
  const v = vec(-0.4, 0.75, -0.5);
  const l = Math.hypot(v.x, v.y, v.z);
  return vec(v.x / l, v.y / l, v.z / l);
})();

function normalize(v) {
  const l = Math.hypot(v.x, v.y, v.z) || 1;
  return vec(v.x / l, v.y / l, v.z / l);
}
function sub(a, b) {
  return vec(a.x - b.x, a.y - b.y, a.z - b.z);
}
function dot(a, b) {
  return a.x * b.x + a.y * b.y + a.z * b.z;
}
function cross(a, b) {
  return vec(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x);
}

function corners(p) {
  const hx = p.size.x / 2;
  const hy = p.size.y / 2;
  const hz = p.size.z / 2;
  const pts = [];
  for (const sx of [-1, 1]) {
    for (const sy of [-1, 1]) {
      for (const sz of [-1, 1]) {
        const lx = sx * hx;
        const ly = sy * hy;
        const lz = sz * hz;
        pts.push(
          vec(
            p.cframe.p.x + p.cframe.m[0][0] * lx + p.cframe.m[0][1] * ly + p.cframe.m[0][2] * lz,
            p.cframe.p.y + p.cframe.m[1][0] * lx + p.cframe.m[1][1] * ly + p.cframe.m[1][2] * lz,
            p.cframe.p.z + p.cframe.m[2][0] * lx + p.cframe.m[2][1] * ly + p.cframe.m[2][2] * lz
          )
        );
      }
    }
  }
  return pts;
}

const FACES = [
  [0, 1, 3, 2],
  [4, 6, 7, 5],
  [0, 4, 5, 1],
  [2, 3, 7, 6],
  [0, 2, 6, 4],
  [1, 5, 7, 3],
];

function renderCell(parts, cx, cy, cw, ch, viewDirRaw) {
  const viewDir = normalize(viewDirRaw);
  const eye = vec(viewDir.x * 22, viewDir.y * 22, viewDir.z * 22);
  const forward = normalize(vec(-eye.x, -eye.y, -eye.z));
  const right = normalize(cross(forward, vec(0, 1, 0)));
  const up = cross(right, forward);

  const toCam = (p) => {
    const d = sub(p, eye);
    return vec(dot(d, right), dot(d, up), dot(d, forward));
  };

  const faces = [];
  for (const p of parts) {
    const pts = corners(p);
    const camPts = pts.map(toCam);
    for (const f of FACES) {
      const quad = f.map((idx) => camPts[idx]);
      const world = f.map((idx) => pts[idx]);
      const normal = normalize(cross(sub(world[1], world[0]), sub(world[3], world[0])));
      const mid = world.reduce((acc, w) => vec(acc.x + w.x / 4, acc.y + w.y / 4, acc.z + w.z / 4), vec(0, 0, 0));
      if (dot(normal, sub(mid, eye)) > 0) continue;
      const depth = quad.reduce((acc, q) => acc + q.z / 4, 0);
      if (quad.some((q) => q.z <= 0.01)) continue;
      const shade = clamp(0.35 + 0.75 * Math.max(0, dot(normal, LIGHT)), 0.12, 1.15);
      faces.push({ quad, depth, shade, color: p.color });
    }
  }
  faces.sort((a, b) => b.depth - a.depth);

  let minU = Infinity;
  let maxU = -Infinity;
  let minV = Infinity;
  let maxV = -Infinity;
  for (const face of faces) {
    for (const q of face.quad) {
      const u = q.x / q.z;
      const v = q.y / q.z;
      minU = Math.min(minU, u);
      maxU = Math.max(maxU, u);
      minV = Math.min(minV, v);
      maxV = Math.max(maxV, v);
    }
  }
  if (!faces.length) return;
  const pad = 0.08;
  const scale = Math.min((cw * (1 - pad)) / (maxU - minU), (ch * (1 - pad)) / (maxV - minV));
  const offX = cx + cw / 2 - ((minU + maxU) / 2) * scale;
  const offY = cy + ch / 2 + ((minV + maxV) / 2) * scale;

  for (const face of faces) {
    const pts = face.quad.map((q) => [offX + (q.x / q.z) * scale, offY - (q.y / q.z) * scale]);
    const rgb = [
      clamp(face.color.r * face.shade, 0, 255),
      clamp(face.color.g * face.shade, 0, 255),
      clamp(face.color.b * face.shade, 0, 255),
    ];
    fillPolygon(pts, rgb);
  }
}

function edge(ax, ay, bx, by, px, py) {
  return (bx - ax) * (py - ay) - (by - ay) * (px - ax);
}

function fillPolygon(points, rgb) {
  // Screen y is flipped, so a clockwise-in-world quad arrives counter-clockwise.
  // Normalise the winding first, otherwise the inside test rejects every pixel.
  let area = 0;
  for (let i = 0; i < points.length; i++) {
    const [ax, ay] = points[i];
    const [bx, by] = points[(i + 1) % points.length];
    area += ax * by - bx * ay;
  }
  if (area < 0) points = points.slice().reverse();

  let minX = Infinity;
  let maxX = -Infinity;
  let minY = Infinity;
  let maxY = -Infinity;
  for (const [x, y] of points) {
    minX = Math.min(minX, x);
    maxX = Math.max(maxX, x);
    minY = Math.min(minY, y);
    maxY = Math.max(maxY, y);
  }
  const { buffer, width, height } = TARGET;
  minX = Math.max(0, Math.floor(minX));
  maxX = Math.min(width - 1, Math.ceil(maxX));
  minY = Math.max(0, Math.floor(minY));
  maxY = Math.min(height - 1, Math.ceil(maxY));
  for (let y = minY; y <= maxY; y++) {
    for (let x = minX; x <= maxX; x++) {
      let inside = true;
      for (let i = 0; i < points.length; i++) {
        const [ax, ay] = points[i];
        const [bx, by] = points[(i + 1) % points.length];
        if (edge(ax, ay, bx, by, x + 0.5, y + 0.5) < 0) {
          inside = false;
          break;
        }
      }
      if (!inside) continue;
      const o = (y * width + x) * 3;
      buffer[o] = rgb[0];
      buffer[o + 1] = rgb[1];
      buffer[o + 2] = rgb[2];
    }
  }
}

// ------------------------------------------------------------------------ png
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

function writePng(file, width, height, rgb) {
  const raw = Buffer.alloc((width * 3 + 1) * height);
  for (let y = 0; y < height; y++) {
    raw[y * (width * 3 + 1)] = 0;
    rgb.copy(raw, y * (width * 3 + 1) + 1, y * width * 3, (y + 1) * width * 3);
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8;
  ihdr[9] = 2;
  const png = Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    chunk("IHDR", ihdr),
    chunk("IDAT", zlib.deflateSync(raw, { level: 9 })),
    chunk("IEND", Buffer.alloc(0)),
  ]);
  fs.writeFileSync(file, png);
}

// ------------------------------------------------------------------------ main
// A labelled roster sheet: every enemy in one dungeon, drawn with its name under
// it. Uses a tiny 5x7 bitmap font because the rasteriser has no text.
// Run: node tools/preview-roster.js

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
};

function put(x, y, c) {
  if (x < 0 || y < 0 || x >= W || y >= H) return;
  const o = (y * W + x) * 3;
  TARGET.buffer[o] = c[0];
  TARGET.buffer[o + 1] = c[1];
  TARGET.buffer[o + 2] = c[2];
}

function textWidth(text, scale) {
  return text.length * (5 * scale + scale) - scale;
}

function drawText(text, x, y, scale, rgb) {
  x = Math.floor(x);
  y = Math.floor(y);
  let cursor = x;
  for (const ch of text.toUpperCase()) {
    const glyph = FONT[ch] || FONT[" "];
    const rows = glyph.split(",");
    for (let ry = 0; ry < 7; ry++) {
      for (let rx = 0; rx < 5; rx++) {
        if (rows[ry][rx] !== "1") continue;
        for (let sy = 0; sy < scale; sy++) {
          for (let sx = 0; sx < scale; sx++) {
            put(cursor + rx * scale + sx, y + ry * scale + sy, rgb);
          }
        }
      }
    }
    cursor += 5 * scale + scale;
  }
}

// who lives where. Run with a dungeon name to pick one: storm, crypt, underworld.
const DUNGEONS = {
  crypt: [
    { kind: "FrostStalker", label: "FROST STALKER" },
    { kind: "Skeleton", label: "SKELETON" },
    { kind: "FrostArcher", label: "FROST ARCHER" },
    { kind: "FrostWraith", label: "FROST WRAITH" },
    { kind: "FrostKnight", label: "FROST KNIGHT" },
    { kind: "IceGolem", label: "ICE GOLEM" },
    { kind: "IceWarden", label: "ICE WARDEN  -  BOSS" },
  ],
  underworld: [
    { kind: "Skeleton", label: "SKELETON" },
    { kind: "HellHound", label: "HELL HOUND" },
    { kind: "SoulWisp", label: "SOUL WISP" },
    { kind: "GraveChanter", label: "GRAVE CHANTER" },
    { kind: "BoneLegionnaire", label: "BONE LEGIONNAIRE" },
    { kind: "Reaper", label: "REAPER" },
    { kind: "BoneLord", label: "BONE LORD  -  BOSS" },
  ],
  storm: [
    { kind: "WindStalker", label: "WIND STALKER" },
    { kind: "Archer", label: "ARCHER" },
    { kind: "StormHerald", label: "STORM HERALD" },
    { kind: "Knight", label: "KNIGHT" },
    { kind: "ThunderKnight", label: "THUNDER KNIGHT" },
    { kind: "StormSovereign", label: "STORM SOVEREIGN  -  BOSS" },
  ],
  sunken: [
    { kind: "DrownedThrall", label: "DROWNED THRALL" },
    { kind: "Skeleton", label: "SKELETON" },
    { kind: "TidePriest", label: "TIDE PRIEST" },
    { kind: "DrownedAbbot", label: "DROWNED ABBOT  -  BOSS" },
  ],
  blood: [
    { kind: "VampireSpawn", label: "VAMPIRE SPAWN" },
    { kind: "Archer", label: "ARCHER" },
    { kind: "BloodKnight", label: "BLOOD KNIGHT" },
    { kind: "BloodCount", label: "BLOOD COUNT  -  BOSS" },
  ],
  ash: [
    { kind: "AshRaider", label: "ASH RAIDER" },
    { kind: "Orc", label: "ORC" },
    { kind: "SandWitch", label: "SAND WITCH" },
    { kind: "AshenColossus", label: "ASHEN COLOSSUS  -  BOSS" },
  ],
  verdant: [
    { kind: "Thornling", label: "THORNLING" },
    { kind: "GoblinShaman", label: "GOBLIN SHAMAN" },
    { kind: "RootColossus", label: "ROOT COLOSSUS" },
    { kind: "AncientTreant", label: "ANCIENT TREANT  -  BOSS" },
  ],
  clockwork: [
    { kind: "BrassSentry", label: "BRASS SENTRY" },
    { kind: "Knight", label: "KNIGHT" },
    { kind: "PistonBrute", label: "PISTON BRUTE" },
    { kind: "IronAutomaton", label: "IRON AUTOMATON  -  BOSS" },
  ],
  void: [
    { kind: "VoidSpawn", label: "VOID SPAWN" },
    { kind: "Skeleton", label: "SKELETON" },
    { kind: "RiftEye", label: "RIFT EYE" },
    { kind: "VoidHerald", label: "VOID HERALD  -  BOSS" },
  ],
};

const which = process.argv[2] || "crypt";
const ROSTER = DUNGEONS[which];
if (!ROSTER) throw new Error("unknown dungeon: " + which);

const kinds = buildBodies();
const COLS = 2;
const CELL_W = 470;
const CELL_H = 420;
const NAME_H = 64;
const W = COLS * CELL_W + 40;
const H = Math.ceil(ROSTER.length / COLS) * (CELL_H + NAME_H) + 40;

const buffer = Buffer.alloc(W * H * 3, 0);
for (let y = 0; y < H; y++) {
  for (let x = 0; x < W; x++) {
    const o = (y * W + x) * 3;
    const t = y / H;
    buffer[o] = Math.round(14 + 8 * (1 - t));
    buffer[o + 1] = Math.round(16 + 8 * (1 - t));
    buffer[o + 2] = Math.round(22 + 10 * (1 - t));
  }
}
TARGET = { buffer, width: W, height: H };

const VIEW = vec(0.55, 0.22, -0.8);

// the rasteriser's camera sits a fixed distance away, so big models (the boss)
// would clip; shrink everything by the same factor to keep them comparable
function shrink(list, k) {
  return list.map((p) => ({
    name: p.name,
    group: p.group,
    size: vec(p.size.x * k, p.size.y * k, p.size.z * k),
    cframe: { m: p.cframe.m, p: vec(p.cframe.p.x * k, p.cframe.p.y * k, p.cframe.p.z * k) },
    color: p.color,
  }));
}

ROSTER.forEach((entry, index) => {
  const spec = kinds[entry.kind];
  if (!spec) throw new Error("kind not found: " + entry.kind);
  const parts = shrink(buildKind(spec), 0.7);
  const col = index % COLS;
  const row = Math.floor(index / COLS);
  const x = 20 + col * CELL_W;
  const y = 20 + row * (CELL_H + NAME_H);

  // cell frame
  for (let yy = y; yy < y + CELL_H + NAME_H; yy++) {
    for (let xx = x; xx < x + CELL_W - 20; xx++) {
      if (yy === y || xx === x) put(xx, yy, [52, 48, 60]);
    }
  }

  renderCell(parts, x, y, CELL_W - 20, CELL_H - 10, VIEW);
  const scale = entry.label.length > 14 ? 3 : 4;
  const tw = textWidth(entry.label, scale);
  drawText(entry.label, x + Math.max(10, (CELL_W - 20 - tw) / 2), y + CELL_H + 8, scale, [232, 224, 196]);
});

const out = path.join(ROOT, "preview/" + which + "-roster.png");
fs.mkdirSync(path.join(ROOT, "preview"), { recursive: true });
writePng(out, W, H, buffer);
console.log("wrote " + out + " (" + W + "x" + H + ", " + ROSTER.length + " enemies)");
