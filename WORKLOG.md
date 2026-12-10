# Worklog

## 2026-12-10 — v1: the whole game

Built **Rust to Godly** from scratch as a medieval boss-rush dungeon.

**What exists now**
- Keep courtyard arena built entirely from code: stone floor, crenellated walls, four
  corner towers, four enemy gates, flickering torches, central brazier dais, pillars.
- Sword combat: a real sword model welded into the player's hand (Motor6D), animated
  swing, 110-degree damage cone, slash effect.
- Five sword tiers: Rusty, Silver, Diamond, Radioactive, Godly. The first four come free
  room by room; Godly is a Roblox game pass (`Config.GodlyGamePassID`, 300 Robux) with a
  testing switch (`Config.GodlyFreeForTesting`).
- Four abilities on cooldowns: Dash, Sword Spin, Ground Slam, Rally (heal).
- Four enemy types (goblin, skeleton, knight, archer with arrows) plus the Castle Ogre
  boss: chase, telegraphed charge, expanding shockwave slam, summons guards at 66% and 33%.
- Run flow: 9s lobby → 5 rooms → three-card boon choice after each room → boss → victory →
  lobby again.
- 12 boons that stack: damage, swing speed, reach, lifesteal, spin damage, slam damage,
  walk speed, max HP, damage reduction, dash cooldown, rally, executioner bonus.
- HUD: HP bar, sword name + damage, boon list, room/phase text, boss health bar, ability
  buttons with cooldown numbers, crosshair, damage flash, down/revive overlay, boon cards.
- Mobile support: on-screen SLASH button, tappable ability buttons, tap-to-swing.
- Death is forgiving: revive at spawn after 4s, run continues.

**How it was verified**
- All 8 Lua files parse cleanly (`node tools/check-lua.js`, luaparse).
- The generated `RustToGodly.rbxlx` is valid XML with all scripts embedded.
- Not yet playtested inside Roblox Studio (no Studio on this machine) — first job next time.

**Next**
- Playtest in Studio: check sword grip angle, swing timing, boss telegraphs.
- Add sound effects and a hit-pause ("juice") on sword impacts.
- Save best clear time / wins per player (DataStore).
- Add a second boss and a "hard mode" room modifier.
