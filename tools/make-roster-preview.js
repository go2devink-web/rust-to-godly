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
`;

fs.writeFileSync(path.join(ROOT, "tools/preview-roster.js"), head + main);
console.log("wrote tools/preview-roster.js");
