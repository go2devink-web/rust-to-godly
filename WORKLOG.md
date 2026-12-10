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

## 2026-12-10 — fix: opening the file showed empty sky

The place file had no saved geometry, so Studio's edit view was empty until Play was pressed.
- Added a static `ArenaPreview` folder to `RustToGodly.rbxlx` (floor, walls, towers, gates,
  pillars, brazier, spawn pad) plus a saved camera shot, so the keep is visible on open.
- `World.lua` deletes `ArenaPreview` on start, so the real arena does not double up.
- Fighters now handle a player who already has a character when the game starts, and any
  player who falls below the map is teleported back to spawn.

## 2026-12-10 — enemies, sword, dash, wind rings

- Enemies are now little part-built characters instead of single cubes: goblins with ears,
  glowing eyes and a club; skeletons with ribs, jaw and a rusty blade; knights with helmet,
  crest, visor, shield and sword; archers with cloak, hood and bow; the ogre has a head,
  horns, glowing eyes, belt and club.
- Sword is mounted on the **torso** instead of the hand. The hand is driven by the idle
  animation, which kept twisting the blade into the ground. The torso is stable.
- Sword got bigger (6.4-stud blade), a bright edge for tier 2+, a point light and a swing
  trail.
- Dash now launches you forward (92 studs/s + upward lift) and gives a 1.2s walk-speed
  boost to 34, plus speed streaks behind you.
- Sword Spin draws three white wind rings (26 segments each) orbiting the player
  counter-clockwise at different speeds and heights, replacing the single expanding sphere.
- HUD: right-anchored panels use AnchorPoint so the ability buttons stop sliding off screen;
  HP panel moved below Roblox's own top bar; the default health/backpack icons are hidden.

**Known issues for next session**
- Wind rings still look like many separate dashes. Requested change: one continuous,
  slightly irregular line per ring ("like real wind") instead of a tidy dotted circle.
- Ability column position on high-DPI screens still needs checking; a temporary
  `RUSTTOGODLY_DEBUG` print reports GUI size in the Output window.
- The torso-mounted sword and the new rings have not been play-tested in Studio yet.
