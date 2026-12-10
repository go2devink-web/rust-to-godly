// Syntax check every Luau file with luaparse (Lua 5.1 grammar, which our code sticks to).
// Run: node tools/check-lua.js
const fs = require("fs");
const path = require("path");
const luaparse = require("luaparse");

const ROOT = path.resolve(__dirname, "..");
const files = [];
function walk(dir) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) walk(full);
    else if (entry.name.endsWith(".lua")) files.push(full);
  }
}
walk(path.join(ROOT, "src"));

let failed = 0;
for (const file of files) {
  const source = fs.readFileSync(file, "utf8");
  try {
    luaparse.parse(source, { luaVersion: "5.1" });
    console.log("OK   " + path.relative(ROOT, file));
  } catch (error) {
    failed++;
    console.log("FAIL " + path.relative(ROOT, file) + " -> " + error.message);
  }
}
if (failed > 0) {
  console.log(failed + " file(s) failed");
  process.exit(1);
}
console.log("All " + files.length + " files parsed");
