// Finds identifiers that do not exist.
// The Knight's `GOLD` typo crashed a whole enemy type at runtime without a syntax error,
// so this walks every Lua file and reports global reads that resolve to nothing.
// Run: node tools/check-globals.js
const fs = require("fs");
const path = require("path");
const luaparse = require("luaparse");

const ROOT = path.resolve(__dirname, "..");

// Everything Roblox and plain Lua give you without declaring it.
const KNOWN = new Set([
  // Lua
  "print", "warn", "error", "assert", "pcall", "xpcall", "select", "next", "pairs", "ipairs",
  "unpack", "type", "typeof", "tostring", "tonumber", "rawget", "rawset", "rawequal",
  "setmetatable", "getmetatable", "require", "collectgarbage", "loadstring", "newproxy",
  "string", "table", "math", "os", "coroutine", "bit32", "utf8", "debug", "gcinfo",
  "tick", "time", "wait", "delay", "spawn", "settings", "task", "version",
  // Roblox data types
  "game", "workspace", "script", "plugin", "shared", "Instance", "Enum", "Vector2", "Vector3",
  "CFrame", "Color3", "BrickColor", "UDim", "UDim2", "NumberSequence", "NumberSequenceKeypoint",
  "ColorSequence", "ColorSequenceKeypoint", "NumberRange", "TweenInfo", "Ray", "Region3",
  "Rect", "PhysicalProperties", "Font", "Random", "DateTime", "RaycastParams", "OverlapParams",
  "CatalogSearchParams", "PathWaypoint", "Faces", "Axes", "DockWidgetPluginGuiInfo",
  // Roblox services
  "Players", "RunService", "TweenService", "ReplicatedStorage", "ServerStorage",
  "ServerScriptService", "StarterGui", "StarterPlayer", "StarterPack", "Lighting",
  "SoundService", "UserInputService", "ContextActionService", "GuiService", "TextService",
  "Debris", "CollectionService", "HttpService", "MarketplaceService", "PathfindingService",
  "PhysicsService", "DataStoreService", "BadgeService", "TeleportService", "Workspace",
  "Teams", "ContentProvider", "LocalizationService", "SocialService", "InsertService",
  "VRService", "LogService", "PolicyService", "MessagingService", "MemoryStoreService",
  "AssetService", "TestService", "ChangeHistoryService", "Selection", "StudioService",
  "TextChatService", "VoiceChatService", "AvatarEditorService", "GroupService",
  "NetworkClient", "NetworkServer", "HapticService", "AnalyticsService", "Chat",
]);

function walkFile(source) {
  const ast = luaparse.parse(source, { luaVersion: "5.1", comments: false, locations: true });
  const fileGlobals = new Set();

  // Pass 1: what this file defines as a global (assignment targets, global functions).
  (function collect(node) {
    if (!node || typeof node !== "object") return;
    if (Array.isArray(node)) return node.forEach(collect);
    if (node.type === "AssignmentStatement") {
      for (const target of node.variables) {
        if (target.type === "Identifier") fileGlobals.add(target.name);
      }
    }
    if (node.type === "FunctionDeclaration" && node.isLocal === false && node.identifier) {
      fileGlobals.add(node.identifier.name);
    }
    for (const key of Object.keys(node)) {
      if (key === "loc" || key === "range") continue;
      collect(node[key]);
    }
  })(ast);

  const problems = [];
  const scopes = [new Set()];
  const isDeclared = (name) => {
    for (let i = scopes.length - 1; i >= 0; i--) {
      if (scopes[i].has(name)) return true;
    }
    return false;
  };
  const declare = (name) => scopes[scopes.length - 1].add(name);
  const push = () => scopes.push(new Set());
  const pop = () => scopes.pop();
  const lineOf = (node) => (node.loc ? node.loc.start.line : 0);

  function use(node) {
    if (!node || node.type !== "Identifier") return;
    const name = node.name;
    if (isDeclared(name) || KNOWN.has(name) || fileGlobals.has(name)) return;
    problems.push({ line: lineOf(node), name });
  }

  function walkExpr(node) {
    if (!node || typeof node !== "object") return;
    switch (node.type) {
      case "Identifier":
        use(node);
        return;
      case "MemberExpression":
        walkExpr(node.base);
        return;
      case "IndexExpression":
        walkExpr(node.base);
        walkExpr(node.index);
        return;
      case "CallExpression":
        walkExpr(node.base);
        (node.arguments || []).forEach(walkExpr);
        return;
      case "TableCallExpression":
        walkExpr(node.base);
        walkExpr(node.arguments);
        return;
      case "StringCallExpression":
        walkExpr(node.base);
        return;
      case "BinaryExpression":
      case "LogicalExpression":
        walkExpr(node.left);
        walkExpr(node.right);
        return;
      case "UnaryExpression":
        walkExpr(node.argument);
        return;
      case "TableConstructorExpression":
        for (const field of node.fields || []) {
          if (field.type === "TableKey") {
            walkExpr(field.key);
            walkExpr(field.value);
          } else if (field.type === "TableKeyString") {
            walkExpr(field.value);
          } else {
            walkExpr(field.value);
          }
        }
        return;
      case "FunctionDeclaration":
        walkFunction(node);
        return;
      default:
        return;
    }
  }

  function walkFunction(node) {
    push();
    for (const param of node.parameters || []) {
      if (param.type === "Identifier") declare(param.name);
    }
    walkBlock(node.body);
    pop();
  }

  function walkBlock(body) {
    if (!body) return;
    if (Array.isArray(body)) {
      body.forEach(walkStatement);
      return;
    }
    walkStatement(body);
  }

  function walkStatement(node) {
    if (!node || typeof node !== "object") return;
    switch (node.type) {
      case "LocalStatement":
        (node.init || []).forEach(walkExpr);
        for (const variable of node.variables) {
          if (variable.type === "Identifier") declare(variable.name);
        }
        return;
      case "AssignmentStatement":
        for (const target of node.variables) {
          if (target.type !== "Identifier") walkExpr(target);
        }
        (node.init || []).forEach(walkExpr);
        return;
      case "CallStatement":
        walkExpr(node.expression);
        return;
      case "IfStatement":
        (node.clauses || []).forEach((clause) => {
          if (clause.condition) walkExpr(clause.condition);
          push();
          walkBlock(clause.body);
          pop();
        });
        return;
      case "WhileStatement":
        walkExpr(node.condition);
        push();
        walkBlock(node.body);
        pop();
        return;
      case "RepeatStatement":
        push();
        walkBlock(node.body);
        walkExpr(node.condition);
        pop();
        return;
      case "DoStatement":
        push();
        walkBlock(node.body);
        pop();
        return;
      case "ForNumericStatement":
        walkExpr(node.start);
        walkExpr(node.end);
        walkExpr(node.step);
        push();
        declare(node.variable.name);
        walkBlock(node.body);
        pop();
        return;
      case "ForGenericStatement":
        (node.iterators || []).forEach(walkExpr);
        push();
        for (const variable of node.variables || []) declare(variable.name);
        walkBlock(node.body);
        pop();
        return;
      case "ReturnStatement":
        (node.arguments || []).forEach(walkExpr);
        return;
      case "FunctionDeclaration":
        if (node.isLocal && node.identifier) declare(node.identifier.name);
        walkFunction(node);
        return;
      case "Chunk":
        walkBlock(node.body);
        return;
      default:
        return;
    }
  }

  walkBlock(ast.body);
  return problems;
}

const files = [];
(function walk(dir) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) walk(full);
    else if (entry.name.endsWith(".lua")) files.push(full);
  }
})(path.join(ROOT, "src"));

let total = 0;
for (const file of files) {
  const relative = path.relative(ROOT, file);
  let problems;
  try {
    problems = walkFile(fs.readFileSync(file, "utf8"));
  } catch (error) {
    console.log(`PARSE FAIL ${relative} -> ${error.message}`);
    total++;
    continue;
  }
  if (!problems.length) {
    console.log("OK   " + relative);
    continue;
  }
  for (const problem of problems) {
    console.log(`BUG  ${relative}:${problem.line}  undefined: ${problem.name}`);
    total++;
  }
}

console.log(total === 0 ? "No undefined identifiers" : `${total} problem(s)`);
if (total > 0) process.exit(1);
