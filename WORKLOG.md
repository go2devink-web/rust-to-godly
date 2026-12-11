# Worklog

## 2026-12-10 â€” v1: the whole game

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
- Run flow: 9s lobby â†’ 5 rooms â†’ three-card boon choice after each room â†’ boss â†’ victory â†’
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
- Not yet playtested inside Roblox Studio (no Studio on this machine) â€” first job next time.

**Next**
- Playtest in Studio: check sword grip angle, swing timing, boss telegraphs.
- Add sound effects and a hit-pause ("juice") on sword impacts.
- Save best clear time / wins per player (DataStore).
- Add a second boss and a "hard mode" room modifier.

## 2026-12-10 â€” fix: opening the file showed empty sky

The place file had no saved geometry, so Studio's edit view was empty until Play was pressed.
- Added a static `ArenaPreview` folder to `RustToGodly.rbxlx` (floor, walls, towers, gates,
  pillars, brazier, spawn pad) plus a saved camera shot, so the keep is visible on open.
- `World.lua` deletes `ArenaPreview` on start, so the real arena does not double up.
- Fighters now handle a player who already has a character when the game starts, and any
  player who falls below the map is teleported back to spawn.

## 2026-12-10 â€” enemies, sword, dash, wind rings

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

## 2026-12-10 â€” humanoid enemy rigs

Replaced the box enemies with proper humanoid bodies.
- Every enemy is now an R15-style rig: `HumanoidRootPart`, `LowerTorso`, `UpperTorso`,
  `Head`, `Left/RightUpperArm`, `Left/RightLowerArm`, `Left/RightHand`,
  `Left/RightUpperLeg`, `Left/RightLowerLeg`, `Left/RightFoot`.
- Limbs are joined with Motor6D joints using the standard R15 names (`RootJoint`, `Waist`,
  `Neck`, `LeftShoulder`, `RightElbow`, `LeftHip`, `RightKnee`, `LeftAnkle`, ...), so
  normal Roblox animations can drive these models.
- Proportions are humanoid, not sticks: 2x2 torso, 1.4-long arms with 1.2 forearms and
  0.6 hands, 1.5 thighs, 1.4 shins and proper feet. One scale factor per enemy type.
- Procedural animation: legs and arms swing while walking, small idle sway when standing,
  and a wind-up swing whenever an enemy attacks (`animateRig`).
- Each type looks different: goblin (green skin, ragged tunic, ears, fangs, club),
  skeleton (exposed ribs, pelvis, jaw, tattered cape, rusty blade), knight (breastplate,
  pauldrons, skirt, helmet with visor and red crest, shield, sword), archer (cloth tunic,
  hood, scarf, quiver with arrows, bow and string), ogre boss (belly, fur, horns, red
  eyes, big club).
- Combat is unchanged: same AI, HP, damage, ranged arrows, boss charge/slam/summon. All
  melee and AoE range checks now use flat (ground) distance so the taller rigs still hit.
- Boss colour telegraphs now tint the whole body instead of one part.

**Not verified**: the new rigs have not been seen in Play mode. The Studio window kept
being covered by the browser during checks, so only successful place loading is confirmed.

## 2026-12-10 â€” wind rings: one continuous line each
- Sword Spin rings rebuilt: 34 overlapping segments per ring (1.65x chord length) so each
  ring reads as one continuous white line instead of a dotted circle.
- Added per-segment wobble (radius +-3.5%, small height jitter, slight length variance) so
  the rings look like wind and not a perfect machine circle.
- Rotation unchanged: three rings, 6/9/12 stud radius, different heights, all spinning
  counter-clockwise at different speeds.

## 2026-12-10 — 1000 HP and goblin warrior / brute

- Player HP raised from 110 to 1000. Between-room heal 35 -> 300, Rally heal 35 -> 250,
  Blessed Armor +25 -> +250 max HP, Vampiric Blade 3 -> 25 HP per kill, Devotion +150 heal.
- New enemy: **Goblin Warrior** (armoured goblin, shield + sword, 90 HP, 50 damage, appears
  from room 2).
- New enemy: **Goblin Brute** (big belly, tusks, huge club, 260 HP, 100 damage, appears from
  room 3).
- Every existing enemy's damage rescaled for the new HP pool: goblin 28, skeleton 40,
  archer 35, knight 65, ogre 130 (shockwave hits for 182).
- Room spawn table is now a weighted pick (pickKind) so the new types mix in by room.
- Balance note: enemy HP was left alone, so with 1000 HP the player survives far longer than
  before. If rooms feel too easy, raise Config.enemyHPGrowth or the per-kind hp values.

## 2026-12-10 — smaller sword, three-hit combo

- Sword scaled down about 25%: blade 6.4 -> 4.8 studs, guard/grip/pommel smaller, and the
  whole weapon sits closer to the body (4.6 -> 3.4 studs forward).
- Three-hit combo: every swing inside a 1.2s window chains to the next step.
  1. left-to-right slash, 2. right-to-left slash, 3. overhead chop with 1.6x damage,
  150 degree arc, a vertical slash effect and a small forward lunge.
- Swing animation now takes a style ("left" / "right" / "overhead") so the sword sweeps in
  the matching direction instead of always the same arc.
- Combo resets on respawn and when you stop swinging for 1.2s.
- HUD hint mentions the combo.

## 2026-12-10 — skeletal moss

- Skeleton enemy got three moss patches (skull, chest, left thigh) and exactly one
  red-capped mushroom growing on the right of its skull, for ancient-ruin vibes.

## 2026-12-10 — coin wallet (step 1 of the shop)

- New server module PlayerData.lua: per-player coins, owned items and class,
  loaded from a DataStore on join and saved on leave. If DataStore is unavailable
  (Studio without API services) it silently falls back to a session-only wallet.
- Beating the boss awards 120 coins and saves immediately. Toast tells each player their
  new total.
- HUD shows the saved balance under the HP panel.
- Next: lobby shop panel + the left-to-right spinning gacha reel, then real classes.

## 2026-12-10 — class chest with a spinning reel

- Physical chest near the spawn pad with a ProximityPrompt ("Open / Class Chest").
- Classes.lua (shared): Knight (free starter), Archer (uncommon, 40%), Mage (rare, 30%),
  Paladin (epic, 20%), Necromancer (legendary, 10%). Each sets HP, walk speed, damage and
  swing-speed multipliers.
- Chest UI: Blox-Fruits style horizontal reel of class cards. The server picks the class
  first, then the client animates the strip (Quint ease out, 2.4s) so it lands on the
  winning card. Duplicates refund 25 coins. Odds are printed in the panel.
- Equip any owned class from the panel; the choice saves and is applied every run through
  Fighters.setClass.
- New players start with 150 coins (two rolls).
- Coins save to a DataStore, with a session-only fallback when API services are off.

## 2026-12-10 — the Archer: charged bow, hunter shot, arrow rain, berserk

- New Shots.lua: server-side player projectiles (straight arrows and falling rain arrows),
  with hit detection against the enemy list and impact bursts.
- Archer class now uses a real bow (Swords.equipBow), mounted on the torso with a
  Motor6D, with a recoil kick on every shot.
- Hold-to-charge: the client tracks hold time and sends it on release; the server clamps to
  1.1s and scales damage, speed and hit radius from 0.55x to 1.35x.
- E: Hunter's Shot (8s) - golden arrow, 1.35 x 1.5 damage, wider hit radius.
- Q: Arrow Rain (18s) - 10-20 arrows fall around the player, 4.6 stud splash each.
- R: Berserk (26s) - +40% fire rate for 10s.
- Ability buttons on the HUD are now class-aware (labels, hotkeys, colours and cooldowns
  swap between the sword kit and the bow kit), and the hint line explains charging.
- Ability dispatch is validated server-side: archer abilities only for the Archer, sword
  abilities only for sword classes.

## 2026-12-10 — the Mage: orb, frost nova, meteor, chain lightning

- Charged Arcane Orb: slow splash projectile (Shots.spawn now takes a splash radius and a
  size), damage and blast scale with charge.
- Frost Nova: 13-stud damage burst plus a new enemy slow system
  (Enemies.applySlow / slowUntil / slowFactor, bosses immune).
- Meteor: telegraph disc, one second delay, then a big falling orb that splats a 16-stud
  area. New Shots.spawnMeteor.
- Chain Lightning: up to 5 jumps, each jump 15% weaker, neon arcs drawn between targets.
- Mage gets a staff prop (shaft + glowing violet orb + point light) via Swords.equipStaff.
- HUD treats Archer and Mage as "charged" classes, swaps ability labels per class and shows
  class-specific hints.
- Fixed a real bug found during the edit: efreshWeapon was calling itself recursively
  (a bad bulk replace), which would have stack-overflowed on every respawn.

## 2026-12-10 — longer dungeon: 10 rooms, 20 boons

- Config.MaxRooms 5 -> 10. Rooms 1-9 are fights, room 10 is the boss.
- RoomSwordTier extended to { 1,1,2,2,3,3,4,4,4,4 } so the sword ladder spans the longer run.
- Enemy HP growth softened from 1.4x to 1.32x per room (room 10 is now ~3.9x, not 5.9x).
- Enemy count per room caps at 20 (math.min(6 + room * 2, 20)).
- Boss HP now scales with room number (x1.6 by room 10) so the finale keeps up with nine
  boon picks.
- Boon pool doubled from 12 to 20: Brutality, Frenzy, Long Arm, Titan Blood, Stone Skin,
  Bloodthirst, Headsman, Swiftness. Nine picks per run can no longer exhaust the pool.

## 2026-12-10 — monster coins replace free sword upgrades

- Swords are no longer handed out per room. Enemies drop monster coins on kill (their
  existing reward values: goblin 4, skeleton 7, archer 9, knight 14, warrior 16, brute 30,
  boss 200) and you buy the next tier during the run.
- Prices in Config.SwordPrices: Silver 30, Diamond 100, Radioactive 200.
- B opens a weapon shop panel with the three swords, prices, and OWNED state. Buying goes
  through a server-validated BuySword remote (checks order, price, and Godly owners).
- Monster coins are per player and reset at the start of every run; the sword you bought
  stays with you for that run.
- HUD gained a monster-coin badge, and every class hint line mentions the B key.

## 2026-12-10 — confirmation: sword purchases are per-run only

- Monster coins and the bought sword tier live on the fighter, and esetAll sets 	ier = 1
  and clears scrap at the start of every run. Nothing about swords is saved to the
  DataStore: PlayerData only stores coins, unlocked classes/items and the equipped class.
- Removed the now-unused Config.RoomSwordTier table (nothing referenced it after the shop
  replaced automatic upgrades).

## 2026-12-10 — armor instead of flat HP, and a gear shop

- Base health dropped to 500 (Config.PlayerMaxHP). Health now comes from armor bought with
  monster coins: Rusty 50 (+75), Silver 100 (+125), Diamond 200 (+250), Radioactive 500
  (+400), Godly 600 (game pass). All per run, reset at the lobby like swords.
- Classes now contribute an HP *bonus* instead of an absolute number: Knight +0, Archer -50,
  Mage +100, Paladin +200, Necromancer +50.
- Fighters.setArmor applies the delta to current max health and heals by the same amount,
  so boon HP bonuses stack on top correctly.
- B now opens a two-column GEAR SHOP modal (weapons left, armor right) with owned/price
  states and the monster-coin balance.
- Server-validated BuyArmor remote: checks order, price, and refuses the Godly tier
  (game-pass only).

## 2026-12-10 — Paladin class

- Greatsword: Swords.equipGreatsword (0.6x7.6x1.9 blade, gold guard, bigger pommel, own
  trail) mounted like the other weapons.
- E Rapid Strikes: 7 slashes over 3s, 80 damage each in a 10-stud radius, 12s cooldown,
  alternating left/right swing animations.
- Q Consecration: 4s holy field, 0.5s ticks of ~25 damage in an 11-stud circle, heals the
  player 15 per tick, 14s cooldown.
- R Aegis: 4s damage immunity (reuses invulnUntil) + 30% max-HP heal + golden bubble, 30s.
- Ability dispatch now validates against the class's own ability table instead of hard-coded
  class checks, so each class can only fire its own kit.
- Necromancer is still on the sword kit and keeps E spin / Q slam / R rally until its own
  pass. Servants.lua (summoned skeleton servants) is written but not wired into the build.

## 2026-12-10 — Soldier class

- New class: Soldier (Epic, weight 15). Adds a fifth rollable class to the chest; odds are
  now computed as real percentages instead of raw weights.
- Swords.equipRifle: part-built rifle (receiver, barrel, stock, magazine, grip, scope) on a
  Motor6D, held at the chest.
- M1 fires fast projectiles (220 speed, half a sword hit, 0.16s between shots).
- E Frag Grenade: tweened throw, 2.2s fuse, 6-stud blast, 10s cooldown.
- Q Reinforcements: two paratrooper allies (Servants.spawn(..., "soldier")) with canopy
  drop, rifle tracers and 4s lifetime. The caster's attacks are disabled for those 4s via
  
oAttackUntil.
- R Airstrike: five delayed meteors in a line ahead, 9-stud blasts, 40s cooldown.
- Servants.lua is now wired into the game (init, update, clear on room reset) and supports
  both bone servants (melee) and soldiers (ranged).

## 2026-12-10 — Soldier odds + class switcher

- Rollable weights rebalanced to sum to 100: Archer 35, Mage 30, Paladin 18, Necromancer 14,
  Soldier 3. The Soldier is now exactly a 3% roll.
- New C panel: lists every class you own, shows which one is equipped, and swaps on click.
  It reuses the existing ShopEquip remote (server still validates ownership) and suppresses
  the chest UI so switching does not pop the big shop panel open.
- State payload now carries owned (the unlocked class list) so the C panel can build itself
  without talking to the server first.

## 2026-12-10 — Necromancer class

- Reaper look: Swords.equipNecroRobes welds a hood with a void interior, a cloak, shoulder
  cloth and a skirt to the head/torso, plus Swords.equipScythe (7.4-stud shaft, glowing
  curved blade and tip, point light) on the same SwordMotor so swing animations still work.
- Passive: every 5 kills raises a bone servant (15s lifetime, max 3 per player). Counter lives
  on the fighter and resets each run.
- E Scythe Dash: 7-step velocity dash with i-frames, 30 damage to every enemy crossed,
  9s cooldown, burst trail.
- Q Soul Harvest: 13-stud AoE for 1.6x damage, heals 25 per enemy hit (max 5), 12s.
- R Army of the Dead: three servants at once for 12s, 35s cooldown.
- Servants.countFor(owner) added so the passive respects a per-player cap.

## 2026-12-10 — Necromancer is a 1% roll

- Class weights rebalanced to sum to 100 again: Archer 42, Mage 32, Paladin 22, Soldier 3,
  Necromancer 1. The Necromancer is now the rarest result in the chest.

## 2026-12-10 — next session plan (written down so it is not forgotten)

**Queued: one more class, sold as a game pass.**
- Decide the concept: weapon + 3 abilities + passive, like the other classes.
- Game pass class should NOT be in the chest roll pool. Instead it unlocks permanently for
  pass owners, exactly like Config.GodlyGamePassID does for the Godly Sword:
  MarketplaceService:UserOwnsGamePassAsync on join, then grant the class in PlayerData.owned.
- Needs: a new pass created on create.roblox.com, its id pasted into Config, and a
  Config.GamePassClassID field mirroring the sword's pattern (0 = off, testing flag optional).
- It should still equip through the C class switcher, so no new UI work.

## 2026-12-10 — Angelic game-pass class

- Replaced the Dragon Knight idea with the Angelic class before it shipped. Look: gold halo
  (14 seeded segments), glowing white wings and a radiant greatsword.
- E Divine Judgement: 16-stud circle. Executes enemies below 30% HP, or enemies that have
  already dealt the player more than 25% of their max HP. Everyone else takes zero damage.
- To support that, damage now carries its source: Enemies.onHitPlayer(player, amount, source)
  and Fighters.damage(player, amount, source) accumulate a per-enemy aggro table per player.
  Arrows and boss shockwaves remember which enemy fired them.
- R Divine Realm: 50s cooldown, 12 seconds. Spawns 10 white marble pillars with gold caps,
  freezes every enemy (Enemies.freezeAll + rozenUntil gates movement and the boss state
  machine), and multiplies the caster's damage by 0.25 for the duration.
- Q Ascension kept as the mobility/area option.
- Game-pass unlock: Config.GamePassClassID with GamePassClassFreeForTesting = true while
  the pass does not exist yet; granted into PlayerData.owned on join and equippable from the
  C switcher.

## 2026-12-10 — Angelic pass price

- Angelic class is priced at **500 Robux**. Recorded as Config.GamePassClassPrice for
  reference; the real price is set when the pass is created on create.roblox.com.

## 2026-12-10 — double jump

- Jump already existed (Space, Config.PlayerJumpPower 52). Added a second jump in mid-air:
  press Space again while airborne for a 58-power boost with a small burst.
- Fighters.doubleJump only fires when off the ground and the charge is ready; the charge
  refills on landing (FloorMaterial ~= Air), tracked in Fighters.update.
- Client sends a doublejump action on Space; server validates.

## 2026-12-10 — Dash renamed to Sprint

- The Shift ability now reads **SPRINT** everywhere: ability button, every class hint line, and
  the README controls table. Internal action id stays dash, so nothing about the behaviour
  changed - it is still the 3s burst with i-frames and speed streaks.

## 2026-12-10 — hit combo counter

- Every point of damage dealt to an enemy builds a combo, whatever the source: sword, spells,
  arrows, rifle, grenades, summons. Counting happens inside Enemies.damage so nothing can be
  forgotten by a new ability.
- The combo caps at 20 and expires 3 seconds after the last hit.
- At 20x every hit deals **1.5x damage** (applied through the Enemies.applyCombo hook so the
  multiplier lands before damage is subtracted).
- HUD shows "COMBO 12x" bottom-centre, turning into "COMBO 20x - 1.5x DAMAGE" in gold at the
  cap; hidden below 2x.
- Named hitCombo internally because comboExpire was already taken by the 3-hit sword combo.

## 2026-12-10 — settings button with a combo toggle

- New **SET** button in the top-right corner opens a small settings panel.
- Only setting so far: "Combo counter ON/OFF". Turning it off hides the combo text but the
  server-side combo and the 1.5x damage at 20x keep working - the panel says so.
- Preference is per session (client-side only); it is not saved to the DataStore.

## 2026-12-10 — shift lock

- Shift lock is ON by default: UserInputService.MouseBehavior = LockCenter, so the camera stays
  behind the character and the cursor is pinned to the middle (aim still reads from the centre).
- Toggle with **X** or the second row in the SET panel.
- It releases automatically whenever a panel is open (chest, gear, class, cards, settings) so
  the cursor is usable, then re-locks when the panel closes.
- The place now sets StarterPlayer.EnableMouseLockOption = false, because Roblox's built-in
  shift lock is bound to Shift and would fight with the Sprint ability.

## 2026-12-10 — dying restarts the room

- Fighters.onDeath fires the first time a player's health hits 0 in a room.
- Game queues a 2.5 second delay, then estartRoom(): clears enemies, summoned servants and
  projectiles, rebuilds the room's spawn queue, resets the boss, zeroes every ability cooldown
  and the hit combo, revives and teleports all players, and toasts "ROOM n RESTARTED".
- Progress inside the room is lost; sword tier, armor tier, boons and monster coins are kept,
  so it is a room reset rather than a run reset.
- Guarded by phase: if the room got cleared in the meantime the restart is skipped.

## 2026-12-10 — dungeon selector in the HUD

- Config.Dungeons lists the dungeons (the keep is open, a Frozen Crypt is listed as locked) and
  Config.DefaultDungeon picks the starting one.
- New **MAP** button (top right) and **M** key open a dungeon panel showing every dungeon with
  OPEN / ACTIVE / LOCKED badges. Clicking sends SelectDungeon; the server validates the id and
  the unlocked flag, then broadcasts the change.
- The state payload now carries dungeon, so the panel highlights whatever the server has set.
  Selection is server-wide because everyone shares one arena.
- The arena still builds as the keep; when a second dungeon exists, World.build takes the id
  and lays out a different map. This pass only wires the choice through.

## 2026-12-10 — dungeons unlock in order

- Config.Dungeons now uses a equires chain instead of a manual unlocked flag: the Frozen
  Crypt requires keep.
- PlayerData saves a cleared list per player (DataStore), with hasCleared / markCleared.
- On victory the current dungeon is marked cleared for every player present and saved, and the
  toast announces the next dungeon that just unlocked.
- SelectDungeon checks the requesting player's cleared list, so a locked dungeon answers with
  "Clear The Keep first". Selection stays server-wide once allowed.
- Dungeon panel badges now come from the player's own progress: ACTIVE / OPEN / LOCKED.

## 2026-12-10 — realistic lighting

- The place file now sets Lighting Technology to **Future** (token 4), so point lights cast real
  shadows and metal/neon read properly. Also attempted at runtime under pcall for safety.
- World.setupLighting adds and tunes: Atmosphere (density 0.32, haze 1.4, warm tint),
  Bloom (0.75 intensity), ColorCorrection (slight contrast/saturation, warm tint),
  ShadowSoftness 0.35, EnvironmentDiffuseScale 0.7, EnvironmentSpecularScale 0.6,
  ExposureCompensation 0.1.
- Torches, enemy eyes, the staff orb, swords and the Divine Realm pillars now actually illuminate
  the stone around them.
- Cost note: Future lighting is heavier on low-end devices; if mobile struggles, the fallback is
  to set Technology back to ShadowMap (3).

## 2026-12-10 - detailed enemy models

- Every enemy now carries a second layer of detail on top of its base rig. The rig itself is
  unchanged (15 parts, R15 joint names), so movement, damage flash and health bars still work.
- buildBody now also exposes lowerArmL/R, lowerLegL/R and footL/footR so armour and boots can be
  welded to them.
- Goblin: nose, wart, chest sash, belt pouch with flap, loincloth, pointed shoes, armband,
  two metal studs on the club.
- Goblin Warrior: helmet plume + base, cheek guards, gorget, belt buckle, thigh plates, knee
  guards, steel-toed boots, shield rim, sword pommel.
- Goblin Brute: fur mantle with trim, bone shoulder spurs, nose ring, two belly plates, wrist
  wraps, knee spikes, three rope wraps and a bone spike on the club.
- Skeleton: collarbones, four spine segments, shoulder blades, hip bone, tattered skirt, jaw
  teeth, skull crack, brow socket, finger bones.
- Knight: gorget, chest crest + gold mark, cape, visor slits, helmet rim, pauldron rims, arm
  cuffs, thigh plates, knee guards, sabatons, sword pommel.
- Archer: hood brim, face mask with stitch, leather bracers, quiver strap and cap, belt pouch,
  knee wraps, boots, wrapped bow grip.
- Castle Ogre: skull pauldrons with horns, three back spines, arm bands, belt skull, nostrils,
  chin, tusks, toe claws, four bone spikes around the club head.
- Bone Lord: robe with hem, collar, cape trim, shoulder spikes, three crown gems, jaw fangs,
  chest chains, three claws per hand, two blade runes, neon guard.
- Verified: all 12 Lua files parse (`node tools/check-lua.js`); place rebuilt.
- Not playtested in Studio from this machine - first job is a visual pass on the ogre and
  skeleton, since those gained the most small parts.

## 2026-12-10 - enemy preview renderer, and the three bugs it found

- Added `tools/preview-enemies.js`: parses Enemies.lua, evaluates the base body plus every
  `attach(...)` call (including the loops), and renders each enemy from two angles into
  `preview/enemies-1..4.png`. Flat-shaded boxes, no Roblox materials - a placement check.
- It immediately caught a shipped bug: the Knight's chest crest used `GOLD`, which is not a
  constant in Enemies.lua. In Roblox that is `nil`, and `part.Color = nil` throws, so every
  Knight would have failed to dress. Replaced with an explicit Color3.
- Two long multi-line `attach(...)` calls (ogre club spikes, bone lord crown gems) were
  rewritten onto one line with a local offset, which is also easier to read.
- Placement fixes after looking at the renders:
  - Castle Ogre's new skull pauldrons were 3x1.8x3 studs after the 2.3 scale - bigger than its
    head and reading as white wings. Shrunk to 0.95x0.5x1.05 and moved out/up slightly.
  - Bone Lord's shoulder spikes were sticking up beside the skull. Shrunk and moved back
    behind the shoulders so they read as armour, not antennae.
  - Bone Lord's neon guard was welded at the wrong end of the greatblade, leaving a cyan block
    on the floor. Moved to the hilt end.
  - Skeleton shoulder blades sat inside the cape; moved back so the tips show.
- Verified: all 12 files parse, place rebuilt, four preview sheets regenerated and inspected.

## 2026-12-10 - bug hunt: three real bugs, one of them fatal

- **FATAL, fixed:** the place file published in the previous commit contained the half-finished
  Frozen Crypt work (World.lua calling setupLighting against a `theme` that was never set). Roblox
  would error on the first line of the server script and no arena would build. The WIP is now
  parked in git stash instead of the source tree, and the place is rebuilt from clean code.
- `Fighters.lua`: `destroySpinEffect` was called in `revive()` but declared as a `local function`
  1,450 lines further down, so it was `nil` at the call site. Respawn threw an error and leaked the
  spin effect. Added a forward declaration and made the later definition assign to it.
- `Hud.client.lua`: removed a leftover `RUSTTOGODLY_DEBUG` print that fired 3 seconds after spawn.
- New tool `tools/check-globals.js`: parses every file, walks scopes and reports any identifier
  that resolves to nothing (undefined globals and locals used before they exist). This is exactly
  the bug class that broke the Knight's crest. Run it after any edit.
- Audit results now: 12/12 files parse, zero undefined identifiers, every module function called
  from another file exists, every HUD `state.x` field is actually sent by the server, every remote
  the client waits for is created.
- What this does NOT prove: no playtest has happened. Logic bugs (wrong damage number, an ability
  that can be spammed) cannot be found by a static checker.

## 2026-12-10 - MAP panel rebuilt as a castle carousel

- The dungeon list is gone. The MAP panel now shows one dungeon at a time as a small
  birds-eye castle drawn entirely from UI frames: courtyard, crenellated outer wall with a
  gate gap, four round corner towers with roof caps, central keep with a rotated roof, and a
  path out of the gate. No image upload needed.
- `<` and `>` arrows on the left and right of the picture walk the chain: left = easier,
  right = harder. They grey out at the ends. Order comes from Config.Dungeons, so a new
  dungeon only has to be added to that table to appear in the carousel.
- Under the picture: name, "1 / 2" position, ACTIVE / READY / LOCKED badge, description, and
  a button that enters the dungeon you are looking at. Locked entries show
  "LOCKED - CLEAR THE KEEP FIRST" but still send the request so the server's refusal toast
  explains itself.
- Each dungeon has its own palette: the Keep is warm stone and green courtyard, the Frozen
  Crypt is blue stone and an iced-over courtyard. It is already visible as the right-hand
  entry in the carousel, greyed out as LOCKED.
- The panel follows whatever the server has selected while it is closed, and stops following
  the moment the player starts browsing, so clicking arrows does not fight the state updates.
- Added `tools/preview-map-icon.js` to render the icon shape at 3x outside Studio
  (preview/map-icons.png). It caught the first version drawing towers as ellipses, because
  percentage sizes on a wide box are not square - they are fixed pixel sizes now.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt from clean source.

## 2026-12-10 - the Godly pass is now a real, buyable pass

- The pass existed in the config but had no way to be bought: `Config.GodlyGamePassID` was 0 and
  nothing ever called `PromptGamePassPurchase`. It is now wired end to end.
- **One pass, two rewards:** the Godly Bundle hands over the Godly Sword and Godly Armor
  (+600 max HP). That was already how owning it behaved; it just could not be purchased.
- New `BuyPass` remote + a gold price button in the top right of the HUD. It shows the price
  while unowned and "OWNED" in green after, driven by a new `godly` field in the state payload.
- `requestGodlyPass` on the server: refuses politely while the id is 0, otherwise checks
  ownership first (so re-clicking never opens a pointless window), then opens Roblox's purchase
  prompt. `PromptGamePassPurchaseFinished` grants immediately - no rejoin needed.
- The Godly Armor row in the gear shop now opens the same purchase window instead of a dead-end
  toast, and says so: "+600 max HP - 300 R$ PASS (top right)".
- `Fighters.grantGodly` refreshes the held sword right away, so the blade changes mid-run.
- Fixed while in there: `if not MarketplaceService:PromptGamePassPurchase then` is a method call
  with no arguments in Lua and does not parse. Caught by check-lua.
- Still true: only a human with the Roblox account can create the pass itself and paste the id.
  README steps updated (create pass, paste id, then it just works).

## 2026-12-10 - the pass banner is a long shaking bar, not a corner button

- Replaced the small 64x46 "300 R$" button with a 250x56 bar laid along the left edge
  (rotated 90 degrees, lower half of the screen) so it reads as one long gold banner.
- It shakes: a continuous +/-1.7 degree tilt at 8.5 rad/s plus a 2.8% size breath and a
  pulsing gold outline. The shake stops the moment the pass is owned, and the bar turns green
  and reads "GODLY BUNDLE - OWNED".
- Placement reason: the right edge is the ability column and the top right holds SET/MAP, so a
  bar there would sit on top of buttons. The left edge is free below the HP/sword panel.
- One RenderStepped connection, disconnected on ownership, so it costs nothing after buying.

## 2026-12-10 - no price on the pass banner

- The banner no longer prints a Robux price. It reads "GODLY BUNDLE" while unowned and
  "GODLY BUNDLE - OWNED" once owned. Roblox's purchase window shows the real price anyway,
  so a stale number in the HUD can never lie to a player after a price change.
- Gear shop's Godly Armor row now points at the banner instead of quoting a price.
- Note for later: check-globals/check-lua choke on a UTF-8 BOM at the top of a Lua file, because
  PowerShell's `Set-Content -Encoding utf8` adds one. Strip it when writing files from a script.

## 2026-12-10 - pass banner styled like the paid UI kits

- ForgeGUI is an AI kit generator that emits uploaded image assets, so there is no "design" to
  copy into frame-drawn UI, and its art is licensed. What is worth copying is the styling
  pattern that makes those buttons convert, and that is now in:
  - a bronze gradient across the bar's thickness (dark edge, lit centre) instead of flat brown,
    so it reads as a pressed metal plate;
  - a shine that sweeps the length of the bar every 3.6 seconds;
  - a red "BEST VALUE" tag at the far end, hidden once owned;
  - a periodic size pop every ~7 seconds on top of the constant tilt and breathing;
  - the gold outline thickens and thins on the same beat.
- Price still not printed, per the earlier instruction. Deliberately no "50% OFF" or "SALE":
  fake discounts on Roblox get experiences taken down, and there is nothing discounted here.
- Owned state stops the shake, hides the shine and the tag, and turns the bar green.

## 2026-12-10 - two more passes: 2x Money and 2x Damage

- Both are proper Roblox game passes with their own ids in Config, sold as two small pills
  right next to the Godly banner (left edge, one above the other).
- **2x Money** doubles monster coins on every kill (inside Fighters.addScrap, so every source
  counts) and doubles the 120-coin victory payout.
- **2x Damage** doubles all damage the player deals, applied inside Enemies.applyCombo - the one
  funnel every hit passes through, so swords, abilities and summons all benefit. It stacks with
  the 20x combo for 3x total.
- One purchase path for all three passes: `BuyPass` now takes a key ("godly" / "coins" /
  "damage"), so a new pass is a Config entry plus one HUD button.
- Ownership is checked once at join for all three, each with its own FreeForTesting switch, and
  again on click so a purchase is applied without rejoining.
- Pills are static (the bundle does the shaking) and read "- OWNED" in green once bought, so the
  screen does not vibrate in three places at once.

## 2026-12-10 - all three pass buttons are rainbow

- The Godly banner and the two boost pills now cycle a rainbow: 40 pre-built ColorSequences
  using Color3.fromHSV, swapped by index each frame so nothing is allocated per frame.
  The whole colour wheel scrolls along the bar every ~2.5 seconds.
- Text is white with a dark text stroke, because gold on rainbow is unreadable.
- One RenderStepped loop drives all three gradients, so they stay in step. Owned passes stop
  cycling and settle on a green gradient instead of freezing mid-rainbow.
- The shake, shine and BEST VALUE tag still only run while the bundle is unowned.
- Removed the old start/stop shake machinery: a single passOwned flag gates it now, which is
  fewer states to get wrong.

## 2026-12-11 - the Frozen Crypt is a real dungeon

- Finished the half-started theme work: `World.build(dungeonId)` now applies the dungeon's
  palette and lighting before building, so the same arena code produces two different places.
- Keep: warm stone, green courtyard, red gate glow, dusk. Crypt: blue marble walls, ice floor
  (Material.Ice), night sky, cyan gate glow, heavier haze, colder colour correction, and a
  separate boss-mode fog/ambient so the boss room darkens to deep blue instead of red.
- New ice dressing for the crypt, built only when `theme.ice` is set: 26 icicles hanging off the
  battlement tops, seven clusters of glowing ice shards (each with a point light), and snow
  drifts along the walls.
- Enemy rosters moved into Config: `Config.DungeonMix` holds one function per dungeon, so room
  composition is data rather than an if-chain in Game.server. The crypt fields frost wraiths,
  frozen knights, archers and skeletons - no goblins.
- New enemy `FrostWraith`: hooded ice mage, 72 HP, fires slow frost bolts (blue, thicker and
  33% slower than arrows) instead of arrows. Ranged enemies can now declare `boltColor`.
- Boss is per dungeon: The Keep spawns the Castle Ogre, the Frozen Crypt spawns the **Bone Lord**
  (2,400 HP, appears at room 10), with its own boss toast and guard-summon line. The HUD boss bar
  reads the name from the server instead of a hardcoded "CASTLE OGRE".
- Switching dungeon in the MAP panel now rebuilds the arena and re-hooks the class chest, and is
  refused mid-run ("Finish the run before changing dungeon") because the room layout is shared.
- Fixed the wraith's shoulder shards rendering as antennae above the hood, and gave it robe
  coloured arms instead of bare ice skin.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt, enemy preview sheet 5
  added for the wraith.

## 2026-12-11 - four new enemies

- **Goblin Shaman** (Keep, rooms 2+): 48 HP caster in a mossy robe with a bone necklace and a
  staff orb. Fires green bolts instead of arrows.
- **Orc** (Keep, rooms 3+): 210 HP armoured axe fighter, 78 damage, iron chest plate and
  pauldrons, tusks, topknot. The axe head sits at shoulder height, not dragging on the floor.
- **Ice Golem** (Crypt, rooms 3+): 340 HP, 95 damage, slow (5 studs/s). Ice plates, a glowing
  core in the chest, crystal horns and oversized fists.
- **FrostWraith** moved into the early crypt rooms so the crypt does not open with plain
  skeletons.
- Rosters rebalanced in Config.DungeonMix: the Keep now mixes shamans and orcs from room 3, the
  crypt mixes wraiths, golems, knights and archers, and goblins are gone from the crypt
  entirely.
- Rendered every new model before shipping and fixed three things the renderer caught: the
  shaman's staff orb sat inside the torso, the orc's axe head was a slab across the chest, and
  the golem's crown spikes read as rabbit ears.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - the Soldier rifle has a magazine now

- 30 rounds per magazine, 1.7 second reload, both in Config (SoldierMagSize / SoldierReloadTime).
- Firing the 31st time does not fire: it starts the reload automatically. Reloading blocks firing
  for the whole 1.7s, so emptying the mag in the middle of a crowd now costs you.
- Manual reload with T. It is a no-op if the mag is full or a reload is already running.
- The HUD's damage line becomes an ammo line for Soldiers: "24 / 30 rounds", or
  "RELOADING  1.2s" while it is happening. Other classes still see damage per swing.
- Getting downed and revived refills the magazine, and switching class also refills it, so you
  never re-enter a fight with a dead gun.
- Verified: 12/12 files parse, no undefined identifiers, every HUD state field is sent, place rebuilt.

## 2026-12-11 - Soldier is properly full auto

- Holding the mouse already repeated the shot, but the client asked every 0.07s while the rifle
  only accepts one shot per 0.16s, so roughly half the requests were dropped server side. That
  made the gun feel like it was stuttering or ignoring the hold.
- The client now sends at the rifle's real cadence (0.16s) for Soldiers; every request lands.
  Other classes keep the fast 0.07s tick for melee swings.
- Server allows a 20ms early arrival on the shot timer, so a slightly late network tick still
  fires instead of being discarded, which evens out the rhythm.
- Reload still blocks firing for its full duration, and emptying the mag while holding starts
  the reload automatically.

## 2026-12-11 - the Crypt stops being a recolour

- The crypt used the keep's exact furniture, only tinted. It now builds its own set:
  - **Ice spires** growing out of the four corner towers, four stacked tapering segments each.
  - **Buttresses** of ice along all four inner walls, so the wall line has depth.
  - **A frozen well** at the centre instead of a brazier: stone ring, glowing rim, a 12-stud
    crystal rotating slightly off axis, a cyan point light, and five smaller shards around it.
  - **Bone piles** - skulls and scattered bones - in four corners of the floor, because the
    adventurers who came before did not make it.
- Gate glow is now theme aware: cyan-white in the crypt, orange-red in the keep, instead of both
  dungeons sharing the keep's colours.
- Everything crypt-only is behind `theme.ice`, so the keep is byte-for-byte the same arena.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.
- Still unplayed: the crystal well sits at the exact centre where players spawn-and-fight, so its
  collision (2.2 studs tall ring) is the first thing to check in-game.

## 2026-12-11 - the Crypt is a bigger arena

- Arena size moved into the theme: `theme.half` is the half-width of the floor, default 90 (the
  Keep's current size). The Frozen Crypt sets 112, so its floor is 228x228 instead of 184x184 -
  about 55% more fighting area for the golems to stomp around in.
- Every wall, merlon, tower, gate, torch, icicle, drift, spire and buttress is now placed
  relative to that half-width instead of hardcoded 84/86/90, so the whole place scales together
  with no gaps at the seams.
- Enemy spawn points scale with the arena too (`World.scale()`), so enemies still appear near the
  gates instead of popping out of thin air in the middle of the floor.
- Player spawn, class chest and the crystal well stay where they were: they are all near the
  centre-south, which is still inside the bigger floor.

## 2026-12-11 - the Ice Golem is now a real threat

- Size 1.5 -> 1.85 (close to the Bone Lord's 2.2), so it towers over the wraiths by 75%.
- 520 HP (was 340), 125 damage (was 95), 45 monster coins (was 30), reach 8 (was 7.2), and it is
  slower at 4.6 studs/s so you can still outrun it - just not for long.
- New mechanic: a golem hit **chills you** - walk speed halved for 1.4 seconds. This is the first
  enemy that changes how you move rather than just how much health you lose. Applied in
  Fighters.damage, restored in the update loop, and it does not cancel a Sprint boost if one is
  still running.
- Silhouette work so it reads as dangerous from behind: an ice ridge down the spine, a jaw with
  two fangs, and a bigger glow (range 26 instead of 12) so it lights the floor as it approaches.
- Verified: 12/12 files parse, no undefined identifiers, golem re-rendered at the new scale.

## 2026-12-11 - three more frost enemies, and the crypt stops borrowing the keep's

- **Frost Stalker** (crypt, room 1+): 12.5 studs/s - the fastest enemy in the game - with a mane,
  a humped back and claws. 58 HP, 32 damage. It is the thing that catches you while you are
  dodging a golem.
- **Frost Archer** (room 2+): bone archer in a hood with ice bracers and an ice bow. Fires blue
  bolts like the wraith, 62 HP, 40 damage.
- **Frost Knight** (room 3+): 200 HP, 74 damage, full ice plate, rune shield, glowing blade and a
  crystal crown. The slow, armoured answer to the stalkers.
- Crypt roster rebuilt: rooms 1-3 are stalkers, archers and wraiths, then knights and golems join.
  Ordinary Knights and Archers no longer spawn in the crypt, so nothing is shared with the Keep
  except the basic skeleton.
- Renamed the hound: the humanoid rig makes a four-legged wolf impossible, and a bipedal "hound"
  read as a man in a snout mask. It is a Frost Stalker, which is what it looks like.
- Verified: 12/12 files parse, no undefined identifiers, all three rendered and checked.

## 2026-12-11 - the map icon is a real castle now, not a floor plan

- Replaced the flat top-down icon with an isometric one: the near corner of the castle faces the
  viewer, both walls run away to the left and right, and each wall is a grid of individual brick
  frames (7 courses x 7 bricks per wall, with per-brick colour jitter so they do not look tiled).
- Left wall is shaded darker than the right, which is what sells the depth.
- Towers at both far ends and one in the middle carrying the gate: brick bands, a cap and three
  merlons each. A small pennant on the keep, and a rotated diamond of courtyard under the walls.
- Icon grew from 206x118 to 260x170 to give the bricks room; the panel grew to 320x368 and every
  label below it moved down to match.
- The keep and the crypt still have their own palettes (warm stone vs blue ice) so the two
  dungeons read differently at a glance.
- Verified: 12/12 files parse, no undefined identifiers, mocked at 2x in preview/map-icons.png
  before shipping.
- Frame count: ~150 frames per icon, built once per dungeon switch, cached by dungeon id.

## 2026-12-11 - sound system

- New `Sfx` remote + `Config.Sounds` table: every gameplay event now has a named sound slot with
  its own id, volume, pitch and pitch jitter.
- Client plays it through a small `playSfx(event, position)` helper: positional events get a
  temporary anchored part in the world so co-op players hear the hit where it happened, personal
  events play on the local SoundService.
- Wired: sword swing / rifle shot, enemy death, player hurt, Soldier reload, sword + armor
  purchase, dungeon and pass button clicks, boss room start, victory, defeat.
- Uses Roblox's bundled `rbxasset://sounds/...` files for the events they suit (death, coin,
  reload, purchase, click, victory). Combat sounds are left silent on purpose rather than faked
  with an unrelated ping; pasting a real id into Config.Sounds turns them on with no code change.
- Verified: 12/12 files parse, no undefined identifiers, Sfx remote exists on both sides, place
  rebuilt.

## 2026-12-11 - theme music

- The client can't play a track that was never uploaded, so the theme is generated: a single
  bundled bass note (`rbxasset://sounds/bass.wav`) played back at different speeds to make a scale,
  sequenced through a 16-step D-minor pattern at 64 BPM.
- Two patterns: exploring, and a faster/darker one that takes over in the boss room. Switching is
  read once per 16-step cycle, so it changes on the next bar rather than mid-phrase.
- `Config.Music.track` replaces the whole sequencer with a real uploaded track when one exists.
- Sound engine switches to Cave reverb in the crypt and NoReverb in the keep, so the two dungeons
  sound different even with the same samples.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - secret code unlocks every class

- Press `;` in game to open a one-line code box, type the code, Enter. Escape closes it.
- `Config.SecretCode` defaults to `RUST2GODLY`. Wrong codes are ignored silently - there is no
  failure message, so nobody learns the shape of the right answer by guessing.
- Validation is server side: the HUD only sends the typed string, and the server compares it to
  Config.SecretCode before granting anything, so editing the client cannot fake it.
- It grants every class in Classes.list that the account is missing, saves the player, refreshes the
  class chest payload, and toasts how many were unlocked. Running it again just says you already
  own every class.
- Note: this repo is public, so the code is public too. It is a tester shortcut, not a security
  feature. Set Config.SecretCode = "" to disable it entirely.

## 2026-12-11 - harder secret code

- Changed Config.SecretCode from `RUST2GODLY` to `K33P-0F-TH3-D34D` - longer, with digits and
  dashes instead of leetspeak-adjacent words, so it is not guessable by trying the game's title.
- Still case-insensitive and still checked server side. The point of a longer code is only to stop
  casual guessing; the repo is public, so anyone who reads the source can see it.

## 2026-12-11 - playtest feedback: feet on the ground, props on the walls, gentler rooms

First real playtest happened. Two notes came back: enemies look stiff/floaty, and the arena
feels empty. Plus the difficulty was a bit too hard.

- Floaty: enemies were spawned at groundY = 0.9, and the body hangs 3.7 * scale below its root,
  so every enemy hovered 0.9 studs above the floor. Now groundY = 0 - feet sit exactly on the
  stone, for a goblin and for the ogre.
- Stiff: the walk cycle only swung arms and legs. It now bobs the body on each step, leans into
  the walk, rolls slightly side to side, bends the knees and keeps the feet level. Getting hit
  makes the body flinch back for 0.22s; a swing lunges the torso forward. Turning is smoothed
  (aceAt, 7 rad/s) instead of snapping every frame - that snap was the "sliding prop" feel.
- All of it is driven through the RootJoint motor, so the part's real position and the health bar
  never drift.
- Empty arena: new World.buildProps walks the inside of all four walls and scatters crates
  (some stacked), barrels with iron bands, rubble piles, wall banners, weapon racks and braziers
  with real point lights. Gate lanes, the spawn pad and the chest are kept clear, and the layout
  is seeded (Random.new(2026)) so it is the same arena every session.
- Difficulty, all in Config: oomEnemyCount 8 -> 6 in room 1 (cap 20 -> 18), HP growth 0.32 ->
  0.26 per room, enemy damage x0.85 via EnemyDamageMultiplier, melee cooldown 0.95 -> 1.1s,
  heal between rooms 300 -> 400.
- Verified: 12/12 files parse, place rebuilt (323 KB).

## 2026-12-11 - class chest is a screen now, not a prop

- Decision: the class panel should be UI, not something you walk up to in the lobby.
- Removed the physical chest (mesh, gold lock, glow, ProximityPrompt) and `World.buildChest`.
  `World.build` no longer returns a `chestPrompt` and Game.server no longer hooks it.
- New `ShopOpen` RemoteEvent: the client asks, the server decides. The server refuses during
  `phase == "Fight"` with the same "sealed during a fight" toast the prompt used to give, so the
  rule still lives server side and cannot be bypassed by editing the HUD.
- HUD: a **CLASS** button sits left of **MAP** in the top-right, hidden while a fight is running,
  and fires `ShopOpen`. Same panel, same roll/equip logic as before.
- README updated (it used to say "walk up to the chest and press E").
- Verified: 12/12 files parse, place rebuilt.

## 2026-12-11 - Godly Bundle status written down

- No code change. The bundle has been built since the start (banner, Roblox purchase window,
  Fighters.grantGodly for sword + armor), but it cannot sell anything while
  `Config.GodlyGamePassID = 0` and the experience is unpublished.
- Rewrote "Known limits / next steps" so the blocker is impossible to forget: publish the
  experience, create the pass (Godly Bundle, 300 Robux), paste the ID. Same for the Angelic class
  pass and the 2x Money / 2x Damage passes.
- Also corrected stale claims in that section: it said "no sound effects yet" (sounds shipped) and
  "no saved progress" (coins and classes save through a DataStore).

## 2026-12-11 - Godly Bundle banner turned upright, stacked above the boosts

- The bundle was a vertical bar (Rotation 90) stuck on the left edge, which read as odd next to
  two horizontal pills. It is now a normal horizontal bar sitting directly above them.
- One shared column: `PASS_BAR_WIDTH = 150`, `PASS_COLUMN_X = 74`, same left edge for all
  three, bundle 46 tall at `0.78H - 86`, boosts at `-34` and `+34`. Widths were 250 and 128
  before, so they did not line up.
- Gradient rotation 0 so the rainbow flows left to right across a horizontal bar; the shine sweep,
  the pulse and the small wobble still run. The OWNED state no longer snaps back to Rotation 90 /
  the old size - that reset lived in the state handler and would have un-fixed it on the first
  state tick after buying.
- README updated to describe the column.
- Verified: 12/12 files parse, place rebuilt.

## 2026-12-11 - the sword is held in the hand, not floating at the hip

- Cause: the blade was welded to `UpperTorso` and positioned by `swordBase` at 4.8 studs
  in front of the chest, 0.9 right, 0.9 up, tilted 20 degrees. Nothing about it touched the
  player - that is the "coming out of your hip" look.
- Added `findHand` (RightHand, falling back to R6's Right Arm) and `heldBase`: the grip sits
  in the fist, the blade stands up 4.6 studs above it (the grip length), tipped 19 degrees forward
  and 10 degrees outboard so it clears the head.
- The Motor6D is now parented to the hand, so the sword follows the arm. Equip, `realign`,
  `equipScythe` and the plain `equip` all use the same path.
- The carry pose is rebuilt every frame in `Swords.update` from the hand's live position, rather
  than baked in once at equip time - otherwise whatever pose the arm happened to be in at spawn
  would have been frozen into the weld and the blade would hang sideways.
- Swings: the blade now pivots at the hand, so the old rotation about the blade's own length did
  almost nothing. Side swings roll about Z (a real sweep across the body); the overhead chop still
  pitches down.
- `Swords.remove` now clears stale `SwordMotor`s left on the hand, since the motor no longer
  dies with the torso.
- New `tools/preview-sword.js` renders `preview/sword-hold.png` from a plain R15 rig using the
  same maths, which is how the grip position was checked without Studio.
- Verified: 12/12 files parse, place rebuilt, preview rendered.

## 2026-12-11 - a proper sword model instead of one slab

- Both sizes now come out of one builder, `buildSwordModel` + `swordSpec`. The old code had two
  near-identical copies with a single box blade, one bar for a guard and a cube pommel.
- Blade: five sections that narrow toward the point (1.00 -> 0.88 -> 0.72 -> 0.52 -> 0.26 of the
  width) and get thinner in cross-section as they rise, so there is an actual taper instead of a
  slab with a flat top.
- Fuller: a shallow rib down both faces of the wide section, in a darker shade.
- Crossguard: central block plus two quillons that angle up and out 14 degrees.
- Grip: leather cylinder with three darker wrap bands (cylinder parts, so it is round).
- Pommel: cylinder, plus a glowing stone on tier 3 and up. Tier 2+ keeps the neon centre line and
  the point light.
- The proportions are derived from the blade length, so the 4.8-stud sword and the 7.6-stud
  greatsword are the same design at two sizes. `heldBase` now takes the fist distance from the
  sword's own spec - before this the hand sat near the pommel on the small sword because the 4.6
  offset had been tuned for the greatsword.
- Verified: 12/12 files parse, place rebuilt, preview/sword-hold.png re-rendered (tools/
  make-sword-preview.js mirrors the same numbers so both sizes can be eyeballed off-line).

## 2026-12-11 - armor shop scrapped, base health is 1000

- `Config.PlayerMaxHP` 500 -> 1000. Health is now one flat number plus a class bonus plus boons;
  there is no second upgrade ladder competing with swords for monster coins.
- Deleted `Config.Armor`, `Config.armorForTier`, `Config.armorBonus`, `Fighters.setArmor`,
  the `armorTier` bookkeeping, the `BuyArmor` remote and its server handler, the ARMOR column
  in the gear shop, and the client row that rendered it. The gear shop is now three full-width
  weapon rows instead of two columns.
- Class HP bonuses doubled so the percentages stay where they were against a 1000 base:
  Archer -100, Mage +200, Paladin +400, Necromancer +100, Soldier -200, Angelic +500.
- Heal between rooms 400 -> 600 to keep the same share of a bigger bar.
- The Godly Bundle used to include "Godly Armor" as tier 5. That tier is gone, so owning the pass
  now adds `Config.GodlyBonusHP = 600` max HP directly (Fighters.grantGodly recomputes and tops
  the player up).
- Boon "Blessed Armor +250" renamed "Blessed Vigor +400" - same card, scaled, no longer named
  after a shop that does not exist.
- Bug caught by tools/check-globals.js on the way: grantGodly called maxHpFor before its local
  declaration, which would have been a nil call at runtime. Fixed with a forward declaration.
- README: class table, Health section, Godly Bundle text and tuning table all updated.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - bundle includes Angelic, shorter reach, enemies stop at pillars

- Godly Bundle now also unlocks the **Angelic class**: `grantAngelic` runs on purchase and on
  join for returning owners (silently, no toast every server). The standalone 500-Robux class pass
  still works if its id is set, so either route ends in the same place.
- Melee reach dropped by exactly 1 stud on all 14 enemy kinds (Goblin 5.2 -> 4.2, Ogre 8 -> 7, and
  the default 5.5 -> 4.5).
- Enemies no longer walk through pillars. Enemy movement sets CFrame directly, which ignores
  collision completely, so the fix is a raycast: `blockedBy` tests arena geometry only (enemies
  and players are excluded from the filter) and `advance` slides along the surface, or stays put
  if the slide is blocked too.
- Enemy bolts are eaten by walls: each arrow raycasts along its travel and is destroyed on contact
  with arena geometry, instead of flying through pillars.
- The boss charge also stops on impact instead of passing through the wall.
- Guarded: `blockedBy` returns nil when the enemy folder does not exist yet, and iterates
  `Enemies.targets or {}`, so the first frames of a server cannot crash on a nil.
- README: Angelic section, bundle description, and a "fixed 11 Dec" note on enemy collision.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - damage back up: EnemyDamageMultiplier 0.85 -> 1.3

- Doubling base HP to 1000 (plus the heal bump) had made the game clearly easier. Rather than
  undo the health change, the damage dial moved the other way.
- Goblin now hits for 36 instead of 24, the Ogre for 162 instead of 106. Against 1000 HP that is
  roughly the old "500 HP vs 28" ratio, so the bar is bigger but it drains at a similar rate.
- Kept: 1000 base HP, 600 heal, 6 enemies in room 1, -1 stud reach, enemies blocked by pillars.
- README tuning table updated.

## 2026-12-11 - endless mode: the Abyss, with a deepest-floor board

- Feedback that drove this: "I would play for a while but not come back, you can beat it in two
  hours". Linear content has a fixed number of hours in it; this adds a score that never ends.
- Rooms no longer stop at 10. `isBossRoom` puts a boss on room 10 and then every 5th room;
  `isAbyssRoom` marks anything past the boss. The HUD shows `ABYSS n` instead of `ROOM 11 / 10`.
- Clearing the boss gives the old victory screen and coins, then the heartbeat sends the next
  phase to `startRoom()` instead of the lobby, so the run rolls straight on.
- Death in the abyss ends the run (phase Defeat) instead of restarting the room - that is what
  makes the floor a score. Room-10 deaths still restart as before.
- Scaling: enemy HP keeps following `enemyHPGrowth`; damage now gets
  `Config.enemyDamageScale = 1 + 0.09 * floor` because each enemy's damage is a flat number and
  would otherwise never grow. 25 coins per floor cleared, boons keep coming.
- Board: OrderedDataStore `RustToGodlyAbyss_v1`, key `Name:UserId` (the store has no display
  names), value = deepest floor. Written only on a personal best, so a shallow run cannot
  overwrite a deep one. Top 10 read every 60s and sent to clients; HUD shows the top 5 in the
  lobby and on the defeat screen.
- `PlayerData.bestFloor` saves the personal best separately, so it survives even when the
  DataStore is off in Studio.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - titles above your head

- `Config.Titles` is the ladder: name, colour, `rank` (which decides what beats what), and
  either a `floor` (abyss depth) or a `clear` (dungeon id). Adding an entry needs no other code.
- ROOKIE / DELVER (F3) / KEEP BREAKER / CRYPT BREAKER / ABYSS WALKER (F8) / UNBROKEN (F15) /
  RUST TO GODLY (F25).
- The **best unlocked title is worn automatically** - there is no menu, which avoids building a
  selector screen for a cosmetic you can probably only choose one way anyway.
- `applyTitleTag` builds a BillboardGui on the head (1.5 studs above it, 120 stud distance) and
  is rebuilt on every CharacterAdded, since respawning makes a new head.
- `refreshTitle(player, true)` fires on an abyss death and on a first dungeon clear, so a new
  title announces itself. It compares against the last shown id to avoid a toast every respawn.
- The HUD lobby panel gained a footer: `TITLE: X    BEST Fn`, fed by `state.title` and
  `state.bestFloor`.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - clear counters + THE ODYSSEY / FROST GIANT

- Player data only remembered *that* a dungeon was cleared, not how often. Added
  `data.clears = { keep = n, crypt = n }`, `PlayerData.addClear` and `PlayerData.clearCount`.
- Every completed run at room 10 increments the counter (not just the first). The victory toast now
  reads "KEEP CLEARED 7x" so the grind is visible.
- `Config.Titles` gained a `clears = { id = "keep", times = 100 }` requirement style, handled in
  `equippedTitle`. Added THE ODYSSEY (Keep x100, rank 7) and FROST GIANT (Crypt x100, rank 8).
  Grind titles outrank the floor ladder because 100 clears is a much longer road than Abyss 25.
- HUD board panel gained a second footer line: `KEEP 12x    CRYPT 0x`.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - the Crypt boss is now the blind Ice Warden

- New boss kind `IceWarden` replaces the Bone Lord in the Crypt: 2800 HP, scale 2, 48 parts.
  Ice plate, pauldrons, rune blindfold where the eyes should be, crown of shards, frost cape and a
  two-handed hammer it drags on the floor.
- Model was built with `preview-enemies.js` (added to group 8) and looked at before shipping; the
  dress is written one statement per line because that renderer parses it line by line.
- It is genuinely blind: `Enemies.update` routes `enemy.blind` bosses to `updateWarden`
  instead of `updateBoss`. No sight check anywhere in it.
- Hearing: `hearPlayers` reads each target's horizontal speed. Standing still is silent, walking
  is audible at 80 studs, sprinting scales the radius up to ~1.9x, anything within 11 studs is felt,
  and `Enemies.emitNoise` reports attacks - a swing is 2.4x range, about 190 studs.
- Behaviour: fixed on a sound -> walk to it and slam everything within 16 studs; otherwise wander
  slowly, dragging the hammer. Slams make noise too, so it can lose track of itself.
- First sound contact tints it, fires `Enemies.onWardenAlert` ("IT HEARD YOU. IT IS COMING") and
  restores the tint after half a second.
- README: boss section, enemy list, and a full "The Ice Warden" section with the noise table.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt, previews rendered.

## 2026-12-11 - crouch on hold-S, silent to the Warden

- Hold `S` to crouch: 45% walk speed, hip height dropped, camera lowered, and a
  "CROUCHED - SILENT" label above the hint bar.
- Server authoritative: the client only sends `Action("crouch", nil, 1/0)` on key down/up, and
  `Fighters.setCrouch` applies speed, `Humanoid.HipHeight` and `CameraOffset`.
- Hip height is remembered from the rig (`f.baseHipHeight`) instead of hardcoding R15's 2, so an
  R6 character does not float when it stands back up.
- `gatherTargets` tags each target with `crouched`, and `hearPlayers` zeroes the footstep
  noise for crouched players - silent at any speed.
- Deliberate exception: **attacks still make noise while crouched**. A crouched player hitting the
  boss silently would make the boss unable to ever react.
- Respawn clears the crouch flag so you do not come back flagged silent with normal speed.
- README: controls table, Warden noise table and the two caveats.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - a real lobby hall, spawn is no longer inside the dungeon

- `World.buildLobby` builds a separate stone hall at `LOBBY_ORIGIN = (0, 0, 400)`: 68x68 floor,
  low walls, four corner posts with lit braziers, banners on the side walls, a gate on the far wall
  and a gold dais you spawn on. Built once at startup, never rebuilt with the arena.
- The arena's SpawnLocation is gone on purpose, so a respawn cannot drop you into a room you are
  mid-fight in. The only SpawnLocation in the place is the lobby's.
- `Config.LobbySpawn = (0, 5, 414)`. `teleportPlayer(player, toLobby)` picks the lobby or the
  arena spawn; the lobby phase, the first joiner and dungeon switches all use it.
- `Fighters.lobbyMode` is a flag Game.server sets with the phase, so `teleportToSpawn` (used on
  join and after a class change) also lands in the lobby instead of the arena.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - THE MATRIX: a hidden key and an escapable castle gate

- Lobby now has a **notice board** near the back wall with "THE ABYSS / DEEPEST FLOORS" on the
  front and, on the back (facing the wall), **"ESCAPE THE CASTLE"** in red. SurfaceGui on both
  faces, so you have to physically walk behind it.
- An **Old Brass Key** hangs low against the left wall behind the banner: ring, shaft, two teeth,
  a small gold point light as a glint, and a ProximityPrompt ("Take", 6 studs, no line of sight).
- The gate is real now: the front wall had to be split into two segments around an 18-stud doorway,
  with two sliding doors in it and a lit walkway behind. World.openLobbyGate tweens both doors
  into the walls once per server.
- World.lobbySecrets() hands the prompts to Game.server, which wires them: key -> keyHolders,
  gate -> grant item `matrix` + refresh the title tag. Wrong order says "LOCKED. Something in
  this hall must open it." The prompt stays enabled after opening so later players can still earn
  the title; they just find the gate already open.
- Config.Titles gained a generic `item = "matrix"` requirement, handled in `equippedTitle`,
  so any future secret can be granted as an item and shown as a title.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - the secret pays 1000 coins, for 30 days only

- Reward: THE MATRIX + **1000 coins** (the class-roll currency), granted once per account.
- Time boxed: `Config.Secret.release` is a UTC timestamp, `days = 30`. `Config.secretOpen()`
  compares the clock against it. Inside the window the gate pays out; outside it the doors still
  open but the toast reads "whatever it guarded is long gone" and no title is granted.
- Decision recorded: **no hints, no breadcrumbs, no gate rattle.** Asked whether the easter egg
  needed one and the answer was that a secret nobody finds is the point. Left as-is.
- README section updated with the window and how to change the release date.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - the clue now says "find the key"

- Note on the back of the lobby notice board reads "ESCAPE THE CASTLE / FIND THE KEY".
- Not a location hint: it confirms a key exists, so a player who finds the note knows to search the
  hall instead of assuming the locked gate is just scenery. The hiding spot is still unmarked.
- Verified: 12/12 files parse, place rebuilt.

## 2026-12-11 - the key is clicked, not prompted

- Replaced the key's ProximityPrompt with a **ClickDetector** (12 studs). No floating prompt, no
  "Take" label - the only way to know it is pickable is to try clicking it, which fits a secret
  better than a UI element appearing on approach.
- `keyModel.PrimaryPart.CanQuery = true` so the click ray can actually hit the ring; the rest of
  the key can stay non-queryable.
- Handled in `hookLobbySecrets` via `MouseClick`, same keyHolders logic as before. Works for
  touch taps too.
- Verified: 12/12 files parse, place rebuilt.

## 2026-12-11 - third dungeon: The Underworld

- Chain is now Keep -> Crypt -> Underworld (`requires = "crypt"`). New theme block with its own
  colours, fog, atmosphere and `half = 96`.
- `buildUnderworldDecor` (gated on `theme.underworld`): eight soul pools set into the floor with
  obsidian rims and point lights, sixteen obsidian teeth with glowing cracks, nine bone piles
  (ribs + skull + green eye sockets), ten hanging chains, ten glowing floor fissures radiating from
  the dais, and twelve drifting wisps. Everything animated pulses through the new `souls` list in
  `World.update` (light breathing, pool transparency, wisp bob).
- Only every third wisp carries a light, to keep the point-light count sane (~12 in the room).
- New cast: Hell Hound, Soul Wisp (ranged), Bone Legionnaire (shield + blade), Reaper (scythe).
  First pass was too dark to read against a dark hall, so all four were re-lit: lighter bodies,
  bigger neon features, red harness on the hound, trims on the robes, a soul-green edge on the
  scythe. Rendered and inspected with preview-enemies.js between passes.
- Boss: the **Bone Lord**, reused - it was orphaned when the Crypt got the Ice Warden. Its cyan
  gems/runes were retinted soulfire green so it matches the hall.
- HUD: new `underworld` map palette (dark violet stone, soulfire courtyard, crimson roof).
- Title: **DEATHLESS** for clearing it, rank 4; the floor ladder shifted up to make room.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt, enemy previews rendered.

## 2026-12-11 - the Hell Hound is a real quadruped now, with three heads

- It was a humanoid with a snout stuck on - "a person in a dog mask". Every other enemy uses the
  humanoid rig for the shared walk cycle, weapon mount and hit detection, which cannot produce a dog.
- New `buildBeastBody`: horizontal torso + chest + hips, four legs on Motor6D joints (upper, lower,
  paw), tail in three segments with a glowing tip, spine ridge, ember seam down the back, collar,
  and **three heads** on fanned necks at 0 / +/-0.98 studs with +/-30 degrees of splay.
- New `animateBeast`: diagonal leg pairs swing together, body reads as a gait rather than a slide.
  `Enemies.update` picks the animator from `rig.legs`.
- `spawn` now honours `def.beast` and a per-kind `stand` height (2.9 for the hound) instead of
  the hardcoded 3.7 humanoid drop; the glow light parents to whichever body part exists.
- Fireball: middle mouth, every 3.4s within 26 studs - a 1.35-stud neon ball with its own point light,
  30 damage, 44 studs/s, flies straight and is destroyed by walls (reuses the bolt loop).
  No breath cone - that was explicitly dropped.
- Heads were first too close together and read as one lump, and pale horns made it look spiky, so the
  heads were spread to +/-0.98 and the horns removed; checked with a new `tools/preview-hound.js`
  (the humanoid preview tool cannot draw a quadruped), which mirrors the hound's numbers.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt, hound preview rendered.

## 2026-12-11 - bigger, red-eyed, on fire

- Hell Hound scaled 1.0 -> 1.3 (about a head taller than a player), HP 90 -> 140, damage 26 -> 34,
  reach 5 -> 6: it now reads as an elite rather than a room-1 trash mob.
- Eyes, throat glow, tail tip and collar stud are **red-orange** now instead of soulfire green.
- Fire made physical: a **ParticleEmitter** on the ember seam (30 rate, 0.5-1.2s life, sparkles_main
  texture - a Roblox built-in, so no upload needed) plus glowing cracks in both shoulders.
- Renderer kept in sync (tools/preview-hound.js gained a S = 1.3 factor and the new colours), and the
  result was checked before shipping.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt (386 KB), hound preview
  rendered (53 parts).

## 2026-12-11 - Grave Chanter: a skeleton priest that heals the room

- New support enemy `GraveChanter`: skeleton in white vestments, gold mitre with a cross, red
  stoles, a gold pectoral with a soul gem, and a staff with a glowing orb.
- It does not fight. `updateSupport` backs it away to keep 20-34 studs away from the player, and
  every 2.6s it heals the most hurt ally within 32 studs for 20% of that ally's max HP.
- Healing is visible: `healAlly` tops up the ally, flashes it green, and draws a neon beam from
  the staff to the target that fades out. Fires `attackAnim` so the staff swings.
- Wired with a `support` flag in `Enemies.update`, checked before the normal chase branch so it
  never falls into the melee path. `updateSupport` had to move below `advance`/`faceAt` -
  check-globals caught the nil call before it shipped.
- Mixed into the Underworld rooms 2+ at 10-14% so it appears often enough to matter but never
  floods a room.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt, preview rendered.

## 2026-12-11 - the Chanter's skull is visible now

- The mitre was a tall box that swallowed the head, and the face was two green dots on a blank cube.
- Mitre lowered and narrowed (1.1 wide, 1.0 tall) so the skull shows under it, with the gold band
  sitting on the brow instead of over the eyes.
- Real skull detail: recessed dark sockets with green pupils inside, a nasal cavity, cheekbones,
  a brow ridge, a jaw and five teeth.
- Robe darkened slightly (206, 202, 194) so bone and vestment are two different creams.
- Verified: 12/12 files parse, preview rendered, place rebuilt.

## 2026-12-11 - Soul Wisp is a floating wraith now

- It used to be a hooded humanoid: same boxy body, legs and all.
- Now: **no legs** (the rig's leg parts are set to Transparency 1), a robe that fades through three
  tiers into ragged strips, a pointed hood with a void face and two cold eyes inside, a burning
  core, three motes circling the shoulders, and soul-motes drifting off the cloth (particle emitter
  using a Roblox built-in texture).
- `def.float` (0.9 studs) lifts the body off the ground in `animateRig` by adding to the bob
  offset, so it hovers and sways instead of walking. Works for any future floating enemy.
- Two preview-tool fixes so the offline renders stay honest: it now drops parts set to
  `Transparency = 1`, and particle work moved into an `addMotes` helper because the parser
  cannot evaluate `Instance.new` inside a dress function. Multi-line attach calls were also
  collapsed to one line each.
- Verified: 12/12 files parse, no undefined identifiers, previews rendered, place rebuilt.

## 2026-12-11 - labelled enemy roster sheet

- New `tools/preview-roster.js` (generated by `tools/make-roster-preview.js`): draws every enemy
  in a dungeon on one sheet with its name underneath, rendered from the real part data.
- The rasteriser had no text, so it grew a **5x7 bitmap font** (A-Z, 0-9, space, dash, dot) drawn at
  4x into the PNG.
- Big models would clip at the tool's fixed camera distance, so every model is shrunk by one shared
  factor (0.7) - keeps them comparable and lets the Ice Warden fit.
- Output: `preview/crypt-roster.png`, 980x1976, the seven Crypt enemies.
- Verified: image rendered and read back; names legible; boss no longer clipped.

## 2026-12-11 - you can pick your title now

- Previously the highest earned title was always worn, with no way to choose.
- `PlayerData.title` stores the pick (empty = "wear the best one"). `titleUnlocked` was pulled out
  of `equippedTitle` so the same rule validates both the auto-choice and a manual pick.
- New `PickTitle` remote: the client sends an id, the server looks it up, checks
  `titleUnlocked`, saves and re-tags. A client cannot wear a title it has not earned.
- HUD: **TITLES** button next to MAP/CLASS, or Y. Panel lists every title with LOCKED / WORN
  states, rebuilt from the state payload (`state.titles` with id, name, unlocked) so the client
  never has to know the rules.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - combat sounds are on

- Filled the four empty slots with Roblox's own bundled audio: `swordslash.wav` for swing,
  `swordlunge.wav` for a landed hit, `uuhhh.mp3` pitched up for taking damage, and `bass.wav`
  at 0.42 pitch for the boss room. They ship inside the client, so no upload or permission needed -
  and if a client ever lacks one, the slot plays silence instead of erroring.
- `hit` was never fired before: added `Enemies.onHit` (called from `Enemies.damage`) and wired
  it in Game.server to `sfx("hit", position)`, throttled to one sound per 45ms so a spin through a
  pack does not turn into a machine gun.
- README sound table and the "known limits" note updated - combat audio is no longer silent.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - fourth dungeon: The Storm Spire

- Chain is now Keep -> Crypt -> Underworld -> Storm (`requires = "underworld"`). Brightest theme
  in the game on purpose: white marble, daylight (clockTime 13.2, brightness 3.2), blue fog.
- `buildStormDecor`: crystal spires with glowing tips and gold collars, ruined columns (random
  number of drums so each looks broken differently), blue banners with gold hems, drifting cloud
  wisps, plus **lightning arcs** that blink via `arcs` in World.update and a whole-sky brightness
  flash every 11 seconds.
- Cast: **Wind Stalker** (120 HP, 14 speed - fastest enemy in the game), **Storm Herald** (hovering
  ranged caster with hidden legs, halo and light wings), **Thunder Knight** (380 HP plate tank with
  visor slit, shield and hammer), borrowing the Keep's Knight and Archer, and the
  **Storm Sovereign** boss (2600 HP, crown, cape, spear).
- HUD map icon palette added; new **STORM BREAKER** title (rank 5), floor ladder shifted up.
- Roster tool can now render any dungeon: `preview-roster.js <crypt|underworld|storm>`. Added a
  5x7 font path for long labels (scale 3 above 14 chars) - which exposed a real bug: text centred on
  a half pixel wrote nothing, because the buffer index was fractional. Fixed by flooring x/y.
- Verified: 12/12 files parse, no undefined identifiers, three roster sheets rendered, place rebuilt.

## 2026-12-11 - six more dungeons (5-10)

- Chain: Keep -> Crypt -> Underworld -> Storm -> Sunken -> Blood -> Ash -> Verdant -> Clockwork -> Void.
- Six theme blocks with their own palettes, fog, atmosphere and sizes (half 92-110).
- 12 new regular enemies + 6 bosses, all built in the house style:
  DrownedThrall/TidePriest/DrownedAbbot, VampireSpawn/BloodKnight/BloodCount,
  AshRaider/SandWitch/AshenColossus, Thornling/RootColossus/AncientTreant,
  BrassSentry/PistonBrute/IronAutomaton, VoidSpawn/RiftEye/VoidHerald.
- `simpleMix(first, second, filler)` builds each later dungeon's spawn table from three names, so
  adding a dungeon does not need a hand-written mix function.
- `buildThemeDecor(folder, kind)` covers six prop sets: tide pools and broken pews, candelabras and
  rugs, ash dunes and burnt trees, jungle trees and glowing ferns, wall gears and spark vents, and
  floating rocks with violet rifts. Floating/burning props hook into the existing `souls` and
  `arcs` animation lists.
- Six HUD map palettes, six clear titles (TIDEBREAKER, CRIMSON, ASHEN, VERDANT, CLOCKWATCHER,
  VOIDWALKER) and the floor ladder shifted up to make room.
- Roster tool now covers all ten dungeons; every new dungeon's cast rendered and checked.
- Verified: 12/12 files parse, no undefined identifiers, ten dungeon sheets rendered, place rebuilt
  (479 KB).

## 2026-12-11 - map icons for all ten dungeons

- Every dungeon already had a `DUNGEON_ICONS` palette, so `makeCastleIcon` drew a castle in its
  colours - but the old mock tool only ever drew the Keep, so six of them had never been looked at.
- Rewrote `tools/preview-map-icons.js`: it draws the castle once per palette into a labelled
  sheet (`preview/map-icons-all.png`), with a 5x7 bitmap font for the names.
- Two problems the sheet exposed: the font was **missing the letter Z** (FROZEN CRYPT read
  "FRO EN CRYPT"), and the **Void Rift palette was nearly black on black** - the castle was barely
  visible. Void stone/tower/court colours were lifted and the icon now reads.
- HUD palette updated to match so the in-game icon and the sheet agree.
- Verified: 12/12 files parse, sheet rendered and read back, place rebuilt.

## 2026-12-11 - difficulty modes, dungeon rules, boss signature moves

**Difficulty** (MAP panel, whole-server, lobby only): NORMAL / HARD / INSANE / NIGHTMARE scale
enemy speed (1 -> 1.4), damage (1 -> 2.0) and count (1 -> 1.6). Stacks with the Abyss curve and
with dungeon rules. Server refuses a change mid-run.

**Dungeon rules**: each dungeon carries `rule = { ... }` in Config with a name, a line of text and
whichever effects apply (playerSpeed, playerHp, noHeal, enemyDamage, enemySpeed, regen, hazard,
warp). `Config.ActiveRule` is set when the dungeon changes; Fighters applies the player-side ones
(speed in setClass/resetAll, max HP in maxHpFor, zero heal in giveUpgrades), Enemies applies the
enemy-side ones at spawn and heals regen enemies in its update loop. Two need real code:
`runRuleHazard` (warning ring -> delayed damage, or "pistons" would be a lie) and `runRuleWarp`
(the Void Rift shuffles everyone around mid-fight).

**Boss moves**: `bossSpecial(enemy, target)` on a ~9s timer, dispatched by kind:
boulder (Ogre), bone shockwave + two skeletons (Bone Lord), lightning on every player's position
(Storm Sovereign), tide pull (Drowned Abbot), drain that heals him (Blood Count), triple eruption
(Ashen Colossus), root-pin for 1.6s (Ancient Treant), two-wave gear storm (Iron Automaton), rift
pull (Void Herald), and a roar-slam for the blind Ice Warden. Forward-declared because the Warden's
update sits above the specials - check-globals caught it.

- MAP panel grew to fit a difficulty row and a rule line under each dungeon's description.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt (491 KB).

## 2026-12-11 - combat pass: numbers, crits, knockback, telegraphs, elements

- **Damage numbers**: `Hit` remote fires position/amount/crit on every landed hit; the HUD spawns a
  billboard label that floats up and fades in 0.7s. Crits read "CRIT n" in gold and larger.
- **Crits**: `Config.Combat.critChance = 0.12`, `critMultiplier = 1.8`, rolled in `Fighters.swing`
  and passed through to `Enemies.damage` so the number shown is the number dealt. New boon
  `crit` (Critical Eye: +10% chance, +25% crit damage), plus `critChance`/`critMultiplier` in
  newStats.
- **Knockback**: `Enemies.damage` adds a push vector away from the attacker, capped at 6 studs and
  scaled down to a quarter for bosses; the update loop applies and decays it over ~0.18s.
- **Telegraphs**: melee enemies no longer damage instantly. They set `pendingHit` with a 0.3s
  delay, glow orange, and land the hit only if you are still in reach when it resolves - so a dodge
  actually works.
- **Elements**: 10 enemies tagged fire or ice. On hit, `applyElement` burns (3s, ~1.2% max HP/s,
  ticked once a second) or chills (35% slower for 3s). Toasts say which.
- `Enemies.onHit` now carries amount and crit; the hit *sound* is still throttled separately at
  45ms so a spin through a pack does not machine-gun.
- README: new Combat depth section.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt (499 KB).

## 2026-12-11 - sword shake fixed, arms actually swing

- **Shake**: `Swords.update` rebuilt the sword weld every frame from `hand.CFrame`, and the client
  animates that hand a frame ahead of the server - so the blade jittered whenever you moved. The
  rebuild loop is gone; the weld is set once on equip, with a single re-aim 0.45s later (after the
  arm animation settles) so the blade still sits right in the fist.
- **Arm swing**: Roblox's default `Animate` script owns the joints, so any server-side arm
  movement was overwritten every frame. `Fighters` now takes the rig over per character: disable
  Animate, destroy the Animator, and drive shoulders/hips procedurally - walk swing scaled by speed,
  idle sway at rest, and a real overhead arm arc for the duration of each swing (synced to
  `Config.SwingDuration`). The sword follows the hand, so the blade and the arm move together.
- Trade-off, stated plainly: the character no longer uses Roblox's default walk/idle animations, it
  uses ours. It matches the game's blocky enemies, but it is a different look.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - sprint moved from Shift to Ctrl

- Shift is bound to Roblox's shift-lock switch, so sprinting kept flipping the camera. Sprint is
  now **LeftControl** (right ctrl also works).
- Updated every class hint line, the ability key label, and the README controls table.
- Verified: 12/12 files parse, place rebuilt.

## 2026-12-11 - chevron crosshair

- Replaced the round dot with a **V** built from two rotated bars (40 degrees each), parchment with a
  thin dark outline. No image asset, so it stays sharp at any resolution - the same approach the
  big Roblox games use, they just ship a texture instead.
- The holder is 20x16 and still follows the mouse exactly as the dot did; the touch-device hide and
  the position update are unchanged.
- Verified: 12/12 files parse, place rebuilt.

## 2026-12-11 - daily and playtime rewards

- **Daily**: first join of each UTC day pays 150 coins + 50 per consecutive day (cap 7, so day 7 is
  450). Stored as `lastDaily` (day number) and `streak`; granted in `claimDaily` on join with a
  toast. Days are `math.floor(os.time() / 86400)` so it is timezone-proof.
- **Playtime**: per-session milestones at 5/15/30/60 minutes paying 75/150/300/600. Tracked in a
  `session` table, ticked every frame in the heartbeat (every phase, not just fights), claimed
  once each. Resets on leave by design.
- HUD lobby panel gained a footer line: DAILY REWARD READY / NEXT BONUS IN m:ss / ALL CLAIMED.
  Panel grew from 196 to 232 tall to fit it.
- Rewards block had to move above `stateFor` - check-globals caught the forward use before it
  shipped.
- README: new Rewards section.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - playtime rewards that change a run

- Coins alone were bland. The ladder now escalates in kind, not just in volume:
  - 5 min: 75 coins.
  - 15 min: 150 coins **and a free boon** - `Upgrades.roll(1)` applied immediately.
  - 30 min: **50x damage for your next dungeon** - stored as `fighter.pendingBoost` and multiplied
    into `stats.damageMul` at `startRoom`; `resetAll` wipes it when the run ends, so it lasts
    exactly one dungeon.
  - 60 min: **one free class roll** - `freeRolls[player]` is spent before coins in the ShopRoll
    handler, and the chest button shows `ROLL - FREE (n)`.
- `grantPlaytimeReward` had to be defined above `trackPlaytime` (check-globals caught it), and
  the boost is applied in the room loop where `fighter` is already in scope.
- README rewards section updated.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt (509 KB).

## 2026-12-11 - blade skins: 15 coin sinks

- Coins had nowhere to go once every class was owned, so each sword tier got **3 cosmetic skins**
  (`Config.Skins`), priced 200-1000. Same stats, different blade colour, glow and neon edge.
- `Swords.equip` / `equipGreatsword` / `equipAngelicGreatsword` take an optional `skinId`;
  `buildSwordModel` swaps `steel`/`glow` from the skin. `Fighters.currentSkin(f)` resolves the
  choice for whatever tier the player is holding, so a skin follows you up the sword ladder.
- `BuySkin` remote validates and charges server-side, saves `data.skins` (owned) and
  `data.skinChoice[tierId]`, then re-equips. Clicking an owned skin just wears it.
- HUD: **SKINS** button and K, panel lists all 15 with WORN / OWNED / price states.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt (517 KB).

## 2026-12-11 - skin gambling, like the class chest

- **ROLL A SKIN** button in the SKINS panel: `Config.SkinRoll = { cost = 50, refund = 20 }`. Server
  picks uniformly from all 15 skins, charges the coins, and refunds 20 on a duplicate - same shape as
  the class reel.
- New skins are worn immediately for their tier. Result arrives via a `SkinResult` remote so the
  client only animates; it cannot choose the outcome.
- Client animation: a gold highlight hops between rows every 70ms for 1.2s, then lands on the winner
  with a thicker border; the label reads "NEW SKIN: DIAMOND - TOXIC" or "DUPLICATE - +20 coins
  back". The state handler stops touching row colours while `skinRolling` so the animation is not
  overwritten by the 0.12s state tick.
- Blocked during a fight, like the class chest.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - skins for the class weapons too

- Added `bow`, `staff`, `rifle` and `scythe` skin sets (3 each), taking the total from 15 to
  **27**. `Config.SkinTiers` is the panel/roll order: five swords then four class weapons.
- `Swords.applyWeaponSkin` recolours a built weapon: neon parts take the glow colour, wood (Shaft /
  Grip / Stock) stays wood, everything else takes the skin colour, and PointLights follow the glow.
  Called at the end of equipBow / equipStaff / equipRifle / equipScythe.
- `Fighters.currentSkin` now resolves by **class weapon** first (Archer->bow, Mage->staff,
  Soldier->rifle, Necromancer->scythe) and falls back to the sword tier, so a skin follows the thing
  you are actually holding.
- Roll pool and the SKINS panel both iterate `Config.SkinTiers`; the panel went to a two-column
  layout (27 rows) with the roll button under it.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt (527 KB).

## 2026-12-11 - class weapons upgrade with the sword tier

- `equipBow` and `equipScythe` now take the sword tier: `scaleBuilt` grows the whole weapon
  around its base CFrame before the welds are made, +7% per tier for the bow and +9% for the scythe.
  Damage already scaled (both read `Fighters.swordFor(player).damage`), so this is the visual half.
- The greatsword already upgraded - its blade colour and point light come from the tier - so it was
  left alone beyond the tier argument it already received.
- `Fighters.refreshWeapon` passes `Fighters.tierFor(player)` for bow and scythe.
- Scaling has to happen before welding: WeldConstraint locks relative transforms, so post-build
  scaling would drag the whole assembly instead of resizing it.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt.

## 2026-12-11 - store thumbnail

- `tools/preview-thumbnail.js` (generated by `tools/make-thumbnail.js`) composes a 1280x720 store
  thumbnail: dark violet background with a warm glow behind the middle, contact shadows, three boss
  models from the real part data (Ice Warden, Castle Ogre, Bone Lord), and the title + subtitle in
  the 5x7 bitmap font.
- Copy also written to the user's Downloads as `thumbnail.png`.
- Note: the Hell Hound could not be used - it is a quadruped and the humanoid preview renderer draws
  a blank body for it, which is exactly the "person in a dog mask" problem again. The Ogre took the
  centre instead.
- Verified: image rendered and read back; text legible; models grounded by shadows.

## 2026-12-11 - game passes: wiring ready, creation is a website step

- Added a single `[[ PASSES ]]` block at the top of the pass settings in `Config.lua`: the four
  passes, their prices, which field each one needs and exactly what it grants, as a comment in the
  file people actually open.
- Game.server now prints one line in Studio's Output at startup listing any pass with id 0, so
  "why is the banner not selling anything" answers itself.
- Nothing else to code: the purchase path, ownership checks, grants and grants-on-join already
  existed and are exercised by the existing 0-id fallbacks.
- Verified: 12/12 files parse, no undefined identifiers, place rebuilt (529 KB).

## 2026-12-11 - Godly Bundle is live

- `Config.GodlyGamePassID = 2116352103` (created on the website).
- That switches on the whole bundle path: the rainbow banner sells it, ownership is checked on click
  and on join, and owning it now grants the Godly Sword, +600 max HP and the Angelic class.
- Still 0: `GamePassClassID`, `CoinPassID`, `DamagePassID` - those passes are not created yet,
  and the startup warning will keep listing them until they are.
- Verified: 12/12 files parse, place rebuilt (529 KB). Needs one Publish from Studio to take effect.

## 2026-12-11 - 2x Damage pass wired

- `Config.DamagePassID = 2117852219`. Buying it doubles damage; ownership is checked on click and
  applied on join for returning owners.
- Remaining unset: `CoinPassID` (2x Money) and `GamePassClassID` (Angelic class).
- Verified: 12/12 files parse, place rebuilt.

## 2026-12-11 - 2x Money pass wired

- `Config.CoinPassID = 2116460115`. Doubles monster coins on kills and at the end of a run;
  ownership checked on click and applied on join.
- Remaining unset: `GamePassClassID` (standalone Angelic class, optional - the bundle includes it).
- Verified: 12/12 files parse, place rebuilt.
