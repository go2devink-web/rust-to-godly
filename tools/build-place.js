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
  world: "src/server/World.lua",
  enemies: "src/server/Enemies.lua",
  swords: "src/server/Swords.lua",
  fighters: "src/server/Fighters.lua",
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

function serviceItem(className, name, children) {
  return [
    `<Item class="${className}" referent="${nextRef()}">`,
    "<Properties>",
    `<string name="Name">${name}</string>`,
    "</Properties>",
    children.join("\n"),
    "</Item>",
  ].join("\n");
}

const replicatedStorage = serviceItem("ReplicatedStorage", "ReplicatedStorage", [
  scriptItem("ModuleScript", "Config", FILES.config),
  scriptItem("ModuleScript", "Upgrades", FILES.upgrades),
]);

const serverScriptService = serviceItem("ServerScriptService", "ServerScriptService", [
  scriptItem("Script", "Game", FILES.game),
  scriptItem("ModuleScript", "World", FILES.world),
  scriptItem("ModuleScript", "Enemies", FILES.enemies),
  scriptItem("ModuleScript", "Swords", FILES.swords),
  scriptItem("ModuleScript", "Fighters", FILES.fighters),
]);

const starterPlayerScripts = serviceItem("StarterPlayerScripts", "StarterPlayerScripts", [
  scriptItem("LocalScript", "Hud", FILES.hud),
]);

const starterPlayer = serviceItem("StarterPlayer", "StarterPlayer", [starterPlayerScripts]);

const workspaceItem = serviceItem("Workspace", "Workspace", []);
const lightingItem = serviceItem("Lighting", "Lighting", []);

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
