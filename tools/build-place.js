// Builds RustToGodly.rbxlx: a single Roblox place file with every script inside.
// Run: node tools/build-place.js
const fs = require("fs");
const path = require("path");

const ROOT = path.resolve(__dirname, "..");
let refCounter = 0;
const nextRef = () => "RBX" + String(refCounter++);

const FILES = {
  config: "src/shared/Config.lua",
  upgrades: "src/shared/Upgrades.lua",
  classes: "src/shared/Classes.lua",
  world: "src/server/World.lua",
  enemies: "src/server/Enemies.lua",
  swords: "src/server/Swords.lua",
  fighters: "src/server/Fighters.lua",
  shots: "src/server/Shots.lua",
  servants: "src/server/Servants.lua",
  playerdata: "src/server/PlayerData.lua",
  game: "src/server/Game.server.lua",
  hud: "src/client/Hud.client.lua",
};

function readSource(file) {
  const full = path.join(ROOT, file);
  const source = fs.readFileSync(full, "utf8");
  if (source.includes("]]>")) {
    throw new Error("Source contains a CDATA terminator: " + file);
  }
  return source;
}

function scriptItem(className, name, file) {
  const source = readSource(file);
  return [
    `<Item class="${className}" referent="${nextRef()}">`,
    "<Properties>",
    `<string name="Name">${name}</string>`,
    `<ProtectedString name="Source"><![CDATA[${source}]]></ProtectedString>`,
    "</Properties>",
    "</Item>",
  ].join("\n");
}

function serviceItem(className, name, children, extraProps) {
  const props = [`<string name="Name">${name}</string>`];
  if (extraProps) {
    for (const prop of extraProps) props.push(prop);
  }
  return [
    `<Item class="${className}" referent="${nextRef()}">`,
    "<Properties>",
    ...props,
    "</Properties>",
    children.join("\n"),
    "</Item>",
  ].join("\n");
}

const replicatedStorage = serviceItem("ReplicatedStorage", "ReplicatedStorage", [
  scriptItem("ModuleScript", "Config", FILES.config),
  scriptItem("ModuleScript", "Upgrades", FILES.upgrades),
  scriptItem("ModuleScript", "Classes", FILES.classes),
]);

const serverScriptService = serviceItem("ServerScriptService", "ServerScriptService", [
  scriptItem("Script", "Game", FILES.game),
  scriptItem("ModuleScript", "World", FILES.world),
  scriptItem("ModuleScript", "Enemies", FILES.enemies),
  scriptItem("ModuleScript", "Swords", FILES.swords),
  scriptItem("ModuleScript", "Fighters", FILES.fighters),
  scriptItem("ModuleScript", "Shots", FILES.shots),
  scriptItem("ModuleScript", "Servants", FILES.servants),
  scriptItem("ModuleScript", "PlayerData", FILES.playerdata),
]);

const starterPlayerScripts = serviceItem("StarterPlayerScripts", "StarterPlayerScripts", [
  scriptItem("LocalScript", "Hud", FILES.hud),
]);

const starterPlayer = serviceItem("StarterPlayer", "StarterPlayer", [starterPlayerScripts], [
  // custom shift lock lives in the HUD; the built-in one is bound to Shift, which is Sprint
  '<bool name="EnableMouseLockOption">false</bool>',
]);

// --- static preview of the keep, so the place is not an empty sky in Studio ---
// The real arena is built by World.lua at runtime; this folder is destroyed on Play.
function packColor(rgb) {
  return rgb[0] + rgb[1] * 256 + rgb[2] * 65536;
}

function previewPart(name, size, pos, color, transparency) {
  const props = [
    `<string name="Name">${name}</string>`,
    `<bool name="Anchored">true</bool>`,
    `<Vector3 name="size"><X>${size[0]}</X><Y>${size[1]}</Y><Z>${size[2]}</Z></Vector3>`,
    `<CoordinateFrame name="CFrame"><X>${pos[0]}</X><Y>${pos[1]}</Y><Z>${pos[2]}</Z>` +
      `<R00>1</R00><R01>0</R01><R02>0</R02><R10>0</R10><R11>1</R11><R12>0</R12>` +
      `<R20>0</R20><R21>0</R21><R22>1</R22></CoordinateFrame>`,
    `<Color3uint8 name="Color3uint8">${packColor(color)}</Color3uint8>`,
  ];
  if (transparency !== undefined) {
    props.push(`<float name="Transparency">${transparency}</float>`);
  }
  return [
    `<Item class="Part" referent="${nextRef()}">`,
    "<Properties>",
    ...props,
    "</Properties>",
    "</Item>",
  ].join("\n");
}

const STONE = [108, 104, 96];
const DARK = [38, 34, 34];
const previewParts = [
  previewPart("Courtyard", [184, 4, 184], [0, -2, 0], [92, 88, 82]),
  previewPart("Wall", [184, 24, 6], [0, 12, 90], STONE),
  previewPart("Wall", [184, 24, 6], [0, 12, -90], STONE),
  previewPart("Wall", [6, 24, 184], [90, 12, 0], STONE),
  previewPart("Wall", [6, 24, 184], [-90, 12, 0], STONE),
  previewPart("Tower", [20, 34, 20], [-84, 17, -84], STONE),
  previewPart("Tower", [20, 34, 20], [84, 17, -84], STONE),
  previewPart("Tower", [20, 34, 20], [-84, 17, 84], STONE),
  previewPart("Tower", [20, 34, 20], [84, 17, 84], STONE),
  previewPart("Gate", [26, 18, 8], [0, 9, 86], DARK, 0.15),
  previewPart("Gate", [26, 18, 8], [0, 9, -86], DARK, 0.15),
  previewPart("Gate", [8, 18, 26], [86, 9, 0], DARK, 0.15),
  previewPart("Gate", [8, 18, 26], [-86, 9, 0], DARK, 0.15),
  previewPart("Pillar", [8, 22, 8], [-34, 11, -34], STONE),
  previewPart("Pillar", [8, 22, 8], [34, 11, -34], STONE),
  previewPart("Pillar", [8, 22, 8], [-34, 11, 34], STONE),
  previewPart("Pillar", [8, 22, 8], [34, 11, 34], STONE),
  previewPart("Brazier", [4, 3, 4], [0, 2, 0], [40, 36, 32]),
  previewPart("SpawnPad", [28, 1, 28], [0, 0.5, 58], [196, 168, 110]),
];

const previewFolder = serviceItem("Folder", "ArenaPreview", previewParts);

function normalize(v) {
  const len = Math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]) || 1;
  return [v[0] / len, v[1] / len, v[2] / len];
}

function cross(a, b) {
  return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
}

function cameraItem(eye, target, fov) {
  const forward = normalize([target[0] - eye[0], target[1] - eye[1], target[2] - eye[2]]);
  const right = normalize(cross(forward, [0, 1, 0]));
  const up = cross(right, forward);
  const row = (a, b, c) =>
    `<R00>${a[0]}</R00><R01>${b[0]}</R01><R02>${c[0]}</R02>` +
    `<R10>${a[1]}</R10><R11>${b[1]}</R11><R12>${c[1]}</R12>` +
    `<R20>${a[2]}</R20><R21>${b[2]}</R21><R22>${c[2]}</R22>`;
  return [
    `<Item class="Camera" referent="${nextRef()}">`,
    "<Properties>",
    '<string name="Name">Camera</string>',
    `<float name="FieldOfView">${fov}</float>`,
    `<CoordinateFrame name="CFrame"><X>${eye[0]}</X><Y>${eye[1]}</Y><Z>${eye[2]}</Z>` +
      `${row(right, up, [-forward[0], -forward[1], -forward[2]])}</CoordinateFrame>`,
    "</Properties>",
    "</Item>",
  ].join("\n");
}

const previewCamera = cameraItem([0, 88, 172], [0, 10, 0], 68);

const workspaceItem = serviceItem("Workspace", "Workspace", [previewFolder, previewCamera]);
const lightingItem = serviceItem("Lighting", "Lighting", [], [
  // Future lighting: real-time point-light shadows and PBR-style reflections
  '<token name="Technology">4</token>',
]);

const place = [
  '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">',
  workspaceItem,
  lightingItem,
  replicatedStorage,
  serverScriptService,
  starterPlayer,
  "</roblox>",
  "",
].join("\n");

const outFile = path.join(ROOT, "RustToGodly.rbxlx");
fs.writeFileSync(outFile, place, "utf8");
console.log("Wrote " + outFile + " (" + place.length + " bytes)");
