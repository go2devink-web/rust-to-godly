# Rust to Godly

A medieval boss-rush dungeon for Roblox. You start with a **Rusty Sword**, fight through
ten rooms of goblins, skeletons, knights and archers, and your blade upgrades every
room: **Rusty â†’ Silver â†’ Diamond â†’ Radioactive â†’ Godly**. After each room you pick one of
three upgrade cards (called "boons"). Room 10 is the boss fight - the Castle Ogre in the Keep, the Ice Warden in the Crypt.

Made to be played solo or with friends in the same server (co-op: enemies chase whoever
is closest, everyone gets their own boons).

![status](https://img.shields.io/badge/status-playable-brightgreen)

**Latest (11 Dec):** playtest pass — enemies stand on the floor and actually walk (bob, lean,
knee bend, flinch, smooth turning), the courtyard has crates, barrels, rubble, banners, weapon
racks and lit braziers along the walls, and the difficulty curve is gentler.

## Play it in 60 seconds (no coding)

1. Install **Roblox Studio** (free) from https://create.roblox.com
2. Download `RustToGodly.rbxlx` from this repo.
3. Open Roblox Studio â†’ **File â†’ Open from File** â†’ pick `RustToGodly.rbxlx`.
4. Press the big **Play** button. The arena builds itself, the HUD appears, and the
   first room starts after a short countdown.

That is the whole game. Nothing to install, no plugins, no assets to upload.

## Controls

| Action | Key / input |
|--------|-------------|
| Swing sword | Left mouse button (hold to keep swinging) |
| Jump | `Space` (press again mid-air for a double jump) |
| Sprint | `Ctrl` (burst of speed, 3s cooldown) - Shift is avoided because Roblox binds it to shift-lock |
| Crouch | `S` (hold - slower, lower, and silent to the Ice Warden) |
| Titles | `Y` (or the TITLES button top-right) - pick which earned title to wear |
| Shift lock | on by default, toggle with `X` or the SET panel |
| Dungeon list | `M` or the MAP button (top right) |
| Sword Spin (damage everything around you) | `E` |
| Ground Slam (leap and smash) | `Q` |
| Rally (heal yourself) | `R` |
| Pick a boon | Click a card, or press `1` `2` `3` |
| Reload (Soldier) | `T` - or just empty the magazine |
| Secret code | `;` opens a box, type the code, Enter |

Dungeons unlock in order: beating **The Keep** unlocks the **Frozen Crypt**, then **The Underworld**,
**The Storm Spire**, **The Sunken Cathedral**, **The Crimson Court**, **The Ashen Wastes**,
**The Verdant Ruins**, **The Clockwork Vault** and finally **The Void Rift** (all saved per player).
Locked dungeons show LOCKED and the server rejects the request until you clear the one before it.

**The three dungeons are genuinely different places.** The Keep is warm stone with a green courtyard
and the Castle Ogre. The Frozen Crypt is a night-time ice hall: blue marble walls, an ice floor,
icicles hanging off the battlements, glowing ice shards, snow drifts, ice spires rising out of
the corner towers, buttresses down the walls, old bones of adventurers who did not make it, and
a **frozen well with a floating crystal** where the Keep has its brazier. Its roster is frost
wraiths, ice golems, frozen knights and skeletons, ending with the **Ice Warden**.

**The Underworld** is purple-black basalt lit by soulfire: green pools of souls set into the floor,
obsidian teeth growing out of the walls with glowing cracks, rib cages and skulls half sunk in the
stone, chains hanging from the battlements, glowing fissures running out from the dais, and wisps
that drift through the hall. Its cast is **Hell Hounds** (three-headed dogs - see below),
**Soul Wisps** (hooded casters throwing green bolts), **Grave Chanters** (skeleton priests in white
vestments who heal the room - kill them first, see below), **Bone Legionnaires** (bone soldiers with
a shield wall and a blade) and **Reapers** (slow, heavy, dragging a scythe), ending with the
**Bone Lord** - the old Crypt boss, now in the place he belongs.

### The Grave Chanter

A skeleton priest: mitre, white vestment with a gold band, red stoles, a gold pectoral with a green
gem, and a staff topped with a glowing soul orb.

- **It does not fight you.** It backs away to keep 20-34 studs between you and it.
- Every **2.6 seconds** it heals the most hurt enemy within **32 studs** for **20% of that enemy's
  max HP**, with a green beam and a flash so you can see where the healing came from.
- That makes it a priority target: leave it alive and the room refills faster than you empty it.
  Its own 170 HP is low for this dungeon on purpose - it's meant to die once you notice it.

### The Soul Wisp

A floating wraith, not a person in a robe: no legs, a robe that fades out through three tiers into
ragged strips, a pointed hood with a hole where the face should be, two cold eyes inside it, a
burning core at the chest, three motes circling it and soul-motes drifting off the cloth. It hovers
about a stud off the ground.

- Keeps 22-36 studs away and throws green bolts; backs off if you close in.
- 95 HP, so it dies fast once you get to it - the problem is getting to it while the room bites.

### The Hell Hound

A real quadruped: horizontal barrel body, four legs on joints, a tail, a spine ridge, and **three
heads** on fanned necks. It is the only enemy in the game not built on the humanoid rig, because a
hound built on a humanoid skeleton is just a person in a dog mask.

- Runs at 13.5 studs/s - the fastest thing in the game after a sprinting player - and stands a head
  taller than a player, with red eyes and embers streaming off its back.
- **Middle mouth fireball:** every ~3.4s, if you are within 26 studs, the centre head spits a glowing
  ball (30 damage, 44 studs/s). It travels straight, so pillars stop it, and it is easy to sidestep
  at range - the danger is being caught while a second and third head bite at you up close.

Picking a dungeon in the MAP panel rebuilds the arena and lights on the spot (lobby only), so the
change is instant.

The **MAP** panel shows one dungeon at a time as a small birds-eye castle. The `<` and `>` arrows walk the chain - left is an easier dungeon, right is a harder one - and the button under it enters the one you are looking at. The Frozen Crypt already has its own ice-blue icon, so when its rooms exist it will slot straight in.

On phones/tablets: the on-screen **SLASH** button attacks, the four buttons on the right
use your abilities, and tapping the world also swings.

## How a run works

- **Lobby hall** (9s) â†’ **Room 1** â†’ boons â†’ **Room 2** â†’ â€¦ â†’ **Room 10: boss** â†’ Victory â†’ **the Abyss**.

The lobby is its own building, about 400 studs away from the arena: a stone hall with four lit
braziers, banners, a gate and a gold spawn pad. You wait, shop and pick classes there, then the
game teleports you into the dungeon when the countdown ends and back again when the run is over.
Nothing spawns you inside the arena any more, and there is no SpawnLocation in it.
- Every enemy you kill drops **monster coins** (goblin 4, skeleton 7, archer 9, knight 14,
  goblin warrior 16, goblin brute 30, boss 200). Press **B** to open the weapon shop and buy
  the next sword: **Silver 30, Diamond 100, Radioactive 200**. Monster coins reset each run.
- Enemies: Goblins (fast, weak), Goblin Warriors (shield + sword, 50 damage), Goblin
  Brutes (huge club, 100 damage), Skeletons (tougher), Archers (shoot arrows â€” close the
  distance), Knights (slow tanks), and the Ogre (charges, stomps shockwaves, summons guards).
- Every enemy is a hand-built 15-part body with real joints, dressed for its type: goblins
  get ragged sashes, belt pouches and pointed shoes; warriors get a plume, cheek guards and
  steel-toed boots; brutes wear a fur mantle with bone spurs and a rope-wrapped club;
  skeletons have a spine, collarbones and a cracked skull; knights get a gorget, house crest,
  cape and full leg plate; archers have a hood brim, face mask and wrapped bow grip. The
  Castle Ogre carries skull pauldrons, back spines and a bone-studded club; the Ice Warden is a
  blind giant in ice plate - a rune blindfold where its eyes should be, a crown of listening shards,
  a frost cape, and a two-handed hammer it drags along the floor. Dragging it is the point: it hunts
  by sound, not sight (see "The Ice Warden" below).
- The Crypt has its own cast, so it never feels like the Keep in blue: **Frost Stalkers** (fast
  12.5 studs/s pack hunters), **Frost Archers** (bone archers with ice bows that fire blue
  bolts), **Frost Knights** (200 HP ice-plate tanks with a rune shield and a glowing blade),
  **Frost Wraiths** and **Ice Golems**.
- Tougher company joins later rooms: **Goblin Shamans** (staff casters throwing green bolts),
  **Orcs** (armoured axe fighters, 78 damage), **Frost Wraiths** (crypt casters, slow blue
  bolts) and **Ice Golems** (340 HP walking walls with a glowing core).
- Hits build a **combo** (shown above the hint bar; hide it from the **SET** button top-right - hiding does not remove the buff). At **20x** your damage becomes **1.5x**
  until you stop hitting things for 3 seconds.
- **If you die, the current room restarts.** Enemies respawn, the boss resets, everyone is
  teleported back to the start and healed, and you lose the combo you had built. Your sword,
  boons and monster coins stay with you.

## The Abyss (endless mode)

Beating the boss no longer ends the run. After the victory screen the gate keeps opening:

- **Rooms continue past 10, forever.** The HUD reads `ABYSS 1`, `ABYSS 2`, ... instead of
  `ROOM 11 / 10`.
- **Every 5th floor is a boss again**, and enemy damage grows +9% per floor on top of the normal
  HP curve (`Config.enemyDamageScale`). The enemy count caps at 18, so it stays playable.
- **Dying in the Abyss ends the run.** No room restart - your floor is your score.
- Each floor cleared pays **25 monster coins**, and you keep getting boon cards between floors.
- Your **deepest floor is saved** to your account and posted to a public **top-5 board** shown in
  the lobby (top right, under the CLASS button).

Knobs, all in `Config.Endless`: `enabled`, `roomsPerBoss`, `coinsPerFloor`.

## Titles

The best title you've earned is worn automatically, floating above your head (and shown in the
lobby panel). **To wear a different one**, press **`Y`** (or the **TITLES** button top-right) and
click it - the choice is saved, and the server checks you actually earned it before it applies.

| Title | Earned by |
|---|---|
| ROOKIE | everyone, from the start |
| DELVER | reach Abyss 3 |
| KEEP BREAKER | clear The Keep |
| CRYPT BREAKER | clear the Frozen Crypt |
| DEATHLESS | clear The Underworld |
| STORM BREAKER | clear The Storm Spire |
| ABYSS WALKER | reach Abyss 8 |
| UNBROKEN | reach Abyss 15 |
| RUST TO GODLY | reach Abyss 25 |

The ladder lives in `Config.Titles` - each entry is a name, a colour, a `rank` (which decides what
beats what), and either a `floor` or a `clear` requirement. Add one entry and it works; no other
code changes.

### THE MATRIX (secret)

**Spoiler.** One title is not on the ladder above, and it is deliberately hard to find - there are
no hints in game, on purpose.

- Walk **behind the notice board** in the lobby and read the back: **"ESCAPE THE CASTLE"**.
- An **Old Brass Key** sits against the left wall, low down behind the banner, with a faint gold
  glint. **Click it** to take it (there is no prompt - nothing tells you it is pickable).
- Take it to the **castle gate** at the far end of the hall and press **E**: both doors slide into
  the walls, and you get **THE MATRIX** plus **1000 coins**.
- **Launch window only.** The reward is handed out for **30 days from the release date** in
  `Config.Secret.release`. After that the gate still opens, but it is empty - and the title can no
  longer be earned. Set `release` to the day you actually publish.
- One per account: the title and coins are saved, and the gate won't pay twice.

### The Storm Spire

The bright one. After three dark dungeons, the Spire is white marble in daylight: blue sky above
the battlements, gold trim, crystal spires with glowing tips, broken columns, blue banners, cloud
wisps drifting at waist height - and **lightning**. Thin arcs blink on and off around the arena, and
the whole sky flashes white every eleven seconds.

- **Wind Stalker** - 120 HP, 14 studs/s, twin daggers. The fastest thing in the game.
- **Storm Herald** - 110 HP, hovers with hidden legs, keeps its distance and throws blue bolts from a
  staff. A halo and light-wings mark it out.
- **Thunder Knight** - a 380 HP slab of plate: visor slit, great shield, lightning hammer. Slow, and
  it does not care.
- Plus the Keep's **Knight** and **Archer**, borrowed to fill the ranks.
- Boss: **the Storm Sovereign** - crowned, caped, 2600 HP, carrying a spear taller than a player.

## Dungeons 5-10

After the Spire the chain keeps going, each with its own palette, lighting, props and cast. All six
work the same way: 10 rooms, a boss at 10, then the Abyss.

| # | Dungeon | Look | Boss | Its own enemies |
|---|---|---|---|---|
| 5 | **The Sunken Cathedral** | flooded teal marble, tide pools, broken pews, drowned pillars | Drowned Abbot | Drowned Thrall, Tide Priest |
| 6 | **The Crimson Court** | red marble, candelabras, blood-red rugs and banners | Blood Count | Vampire Spawn, Blood Knight |
| 7 | **The Ashen Wastes** | burnt brown sandstone, ash dunes, dead trees, embers | Ashen Colossus | Ash Raider, Sand Witch |
| 8 | **The Verdant Ruins** | overgrown grass floor, huge trees, vines, glowing ferns | Ancient Treant | Thornling, Root Colossus |
| 9 | **The Clockwork Vault** | brass and iron, wall gears, pipes, spark vents | Iron Automaton | Brass Sentry, Piston Brute |
| 10 | **The Void Rift** | black basalt, floating rocks, violet rifts, no sun | Void Herald | Void Spawn, Rift Eye |

Earlier enemies fill the ranks in each (Skeletons in the Cathedral and Rift, Knights in the Vault,
Orcs in the Wastes, and so on), so rooms still mix.

**Titles:** TIDEBREAKER, CRIMSON, ASHEN, VERDANT, CLOCKWATCHER, VOIDWALKER - one per clear.

## Combat depth

What a fight actually does now, beyond swinging:

- **Damage numbers.** Every hit floats a number at the point of impact. Crits say `CRIT 84` in gold
  and are bigger.
- **Crits.** 12% base chance, 1.8× damage. The *Critical Eye* boon adds +10% chance and +25% crit
  damage each time you take it.
- **Knockback.** Hits shove enemies away - small enemies a lot, bosses barely at all. It decays over
  ~0.2s, so it reads as a shove rather than teleporting.
- **Telegraphed attacks.** Melee enemies now wind up for **0.3s**, glowing orange, before the hit
  lands. Step out of reach in that window and it misses. No more invisible damage.
- **Elements.** Enemies carry one, and it sticks to you:
  - **Fire** (Hell Hounds, Ash Raiders, Sand Witches, the Ashen Colossus) - **burns** for 3s at
    ~1.2% of your max HP per second.
  - **Ice** (the whole Crypt cast) - **chills** you: 35% slower for 3s.
- Everything stacks with difficulty modes, dungeon rules and the Abyss damage curve, so the same
  swing behaves differently in ten places.

## Difficulty modes

Pick one in the **MAP** panel (four buttons under the dungeon). It applies to the whole server and
only changes in the lobby.

| Mode | Enemy speed | Enemy damage | Enemy count |
|---|---|---|---|
| **Normal** | ×1 | ×1 | ×1 |
| **Hard** | ×1.12 | ×1.3 | ×1.15 |
| **Insane** | ×1.25 | ×1.6 | ×1.35 |
| **Nightmare** | ×1.4 | ×2.0 | ×1.6 |

The multipliers stack with the dungeon's own rule and with the Abyss damage curve, so Nightmare in
the Void Rift is the hardest thing in the game.

## Dungeon rules

Every dungeon has one rule that changes how you play it, shown in the MAP panel under the
description:

| Dungeon | Rule |
|---|---|
| The Keep | none - the baseline |
| Frozen Crypt | **Bitter Cold** - you move 15% slower |
| Underworld | **Soul Drain** - no healing between rooms |
| Storm Spire | **Gale** - tailwind: you and the enemies both move faster |
| Sunken Cathedral | **Flooded** - waist-deep water, 20% slower |
| Crimson Court | **Bleeding** - 15% less max HP every run |
| Ashen Wastes | **Scorching** - enemies hit 15% harder |
| Verdant Ruins | **Regrowth** - enemies slowly heal |
| Clockwork Vault | **Pistons** - the floor slams on a timer, warning ring first |
| Void Rift | **Unstable** - the rift teleports you at random |

## Boss moves

Each boss has one signature move on a ~9 second timer, on top of its normal charge and slam:

- **Castle Ogre** hurls a boulder.
- **Ice Warden** roars, slamming the floor - only when it has heard you.
- **Bone Lord** sends a bone shockwave and reanimates two skeletons.
- **Storm Sovereign** calls lightning down on every player's position.
- **Drowned Abbot** drags everyone toward him with the tide, then slams.
- **Blood Count** drinks: heals himself and cuts everyone within 20 studs.
- **Ashen Colossus** erupts three times in a row.
- **Ancient Treant** roots anyone within 30 studs in place for 1.6s.
- **Iron Automaton** unleashes a two-wave gear storm.
- **Void Herald** folds the rift, dragging players in and cutting whoever lands close.

## Rewards (daily + playtime)

Two reasons to open the game again, both paid in class-roll coins:

- **Daily reward** - first join of each UTC day. **150 coins**, plus **50 per consecutive day**,
  capped at a 7-day streak (day 7 pays 450). Miss a day and the streak resets to 1. Claimed
  automatically on join with a toast.
- **Playtime rewards** - per session, and the later ones change a run rather than just paying:
  - **5 min** - 75 coins
  - **15 min** - 150 coins **and a free boon** (a random upgrade applied straight away)
  - **30 min** - **50x damage for your next dungeon**. Armed when you claim it, spent on the next
    run you start, gone after that run ends.
  - **60 min** - **one free class roll**. The class chest shows `ROLL - FREE (1)` and spends that
    before it touches your coins.

  Reset when you leave, so they reward playing now rather than hoarding.

The lobby panel shows the state: **DAILY REWARD READY**, or **NEXT BONUS IN 4:12**, or
**ALL PLAYTIME BONUSES CLAIMED** once the hour is done. Both are knobs in `Config.Rewards`.

## The Class Chest (coins)

The board is an **OrderedDataStore**, so it needs the same
**Game Settings -> Security -> Enable Studio Access to API Services** tick as the coin wallet.
Without it the game still runs, floors still save to your account, and the board just stays empty.

## The Ice Warden (Frozen Crypt boss)

A giant that **cannot see you at all**. No eyes, just a rune blindfold and a crown of shards. It
hunts by sound:

| What you do | What it hears |
|---|---|
| Stand still | **nothing** - it loses you after ~4 seconds |
| Crouch (hold `S`) and walk | **nothing** - crouched movement is silent |
| Walk | heard within **80 studs** |
| Sprint | heard within **~150 studs** (it ramps with your speed) |
| Swing your sword | heard within **~190 studs** - attacks are the loudest thing you can do |
| Stand within 11 studs | heard regardless, it can feel the footsteps |

- While it has a fix on you it walks straight at you and **slams the whole area**, hitting
  everything within 16 studs. Its slams are loud, so it re-hears itself.
- When it hears nothing it **wanders slowly**, dragging the hammer, sweeping random points.
- Its first sound contact fires the alert toast: *"IT HEARD YOU. IT IS COMING."*

The practical fight: hit it, then **stop moving**. Let it walk to where you were, step aside and
hit again. Ranged classes have it easier - but every shot still makes noise.

**Crouch (hold `S`) beats its ears completely.** Crouched movement is silent at any speed, and you
walk at 45% speed with the camera lowered. Two honest caveats:

- **Swinging still makes noise while crouched.** Otherwise you could stand in front of it and hit
  it forever - the boss would have nothing to react to.
- **Under 11 studs it feels you anyway.** Crouching is not an invisibility cloak; it is how you
  cross the room without being tracked.

Tuning: `blind`, `hearing` and `reach` on the `IceWarden` entry in `Enemies.lua`.

## Blade skins

Three cosmetic skins per weapon - **27 in total**, five sword tiers plus the bow, staff, rifle and scythe - bought with coins. Same stats, different
blade colour, glow and edge light. Press **`K`** (or the **SKINS** button) to open the list; click a
skin to buy it, click it again to wear it.

| Tier | Skins |
|---|---|
| Rusty | Blood Iron 200, Frostbitten 250, Obsidian 300 |
| Silver | Moonsteel 300, Gilded 350, Emberforged 400 |
| Diamond | Glacier 400, Toxic 450, Amethyst 500 |
| Radioactive | Plague 500, Solar 600, Void 700 |
| Godly | Ashen Gold 800, Celestial 900, Crimson God 1000 |
| Bow | Ember 250, Frost 300, Void 350 |
| Staff | Ember 250, Glacier 300, Toxic 350 |
| Rifle | Desert 250, Arctic 300, Obsidian 350 |
| Scythe | Blood Reaper 250, Soul Reaper 300, Void Reaper 350 |

They exist because coins had nowhere to go once every class was owned. A skin you buy is yours
forever, worn automatically for that tier, and only applies to the blade you are carrying.

## The Class Chest (coins)

Beating the boss awards **120 coins**, saved to your account. The class panel opens from the
**CLASS** button in the top-right corner (next to **MAP**) - it is a screen now, not a chest you
walk to; the old chest prop was removed on 11 Dec. The button is hidden while a fight is running.

- A roll costs **75 coins** and spins a left-to-right reel that lands on a class.
- Odds are shown in the panel: Archer 42%, Mage 32%, Paladin 22%, Necromancer 1%, Soldier 3%.
- A class you already own pays back **25 coins**, so repeats are not a total loss.

| Class | Rarity | HP bonus (1000 base) | Speed | Damage | Swing |
|---|---|---|---|---|---|
| Knight | Starter (free) | +0 (1000 HP) | 20 | 1.0x | 1.0x |
| Archer | Uncommon | -100 (900 HP) | 24 | 0.9x | 1.25x faster |
| Mage | Rare | +200 (1200 HP) | 16 | 1.3x | 0.85x slower |
| Paladin | Epic | +400 (1400 HP) | 18 | 1.05x | 0.95x |
| Necromancer | Legendary | +100 (1100 HP) | 21 | 1.45x | 1.05x |
| Soldier | Epic | -200 (800 HP) | 22 | 1.0x | 1.0x |

- Press **C** at any time to open the class switcher and swap between classes you own.
  Your choice saves and applies immediately (health, walk speed, damage and weapon).
- **Knight** is free and always owned.
- A new player starts with 150 coins, enough for two rolls.

Coins persist through a DataStore. In Studio that needs
**Game Settings -> Security -> Enable Studio Access to API Services**; without it the
wallet still works but forgets between sessions.

## Health (armor shop removed)

Base health is **1000 HP**, flat, for every class. There is no armor shop any more - it was
scrapped on 11 Dec so health is one number you can reason about instead of a second upgrade ladder
competing with swords for monster coins.

- Your **class** adds its HP bonus on top (table above).
- **Boon cards** can add max HP between rooms - *Blessed Vigor* is +400.
- Between rooms you get **600 HP** back.
- Owning the **Godly Bundle** adds **+600 max HP** on every run, which is what the old "Godly
  Armor" tier used to do.

## The Paladin (greatsword class)

Equipping the Paladin swaps in a oversized greatsword (bigger blade, gold guard) - same
3-hit combo swing, heavier look.

- **E - Rapid Strikes** (12s): 7 slashes over 3 seconds, each hitting everything within
  10 studs for ~80 damage (scaled by your boons). It roots nothing, so you can keep moving.
- **Q - Consecration** (14s): plants holy ground for 4 seconds. Every 0.5s it damages
  enemies inside an 11-stud circle for ~25 and heals you 15.
- **R - Aegis** (30s): 4 seconds of damage immunity plus a 30% heal. The "I am not dying
  here" button.
- Passive: +200 max HP (the tankiest class) at 18 walk speed.

## The Soldier (modern class)

The joke class: a modern operator in a medieval keep. Olive gear, rifle, grenades.

- **M1 - rifle:** hold to fire. Tracers fly at 220 studs/s for about half a sword hit each,
  roughly 6 shots a second. No ammo, no reload.
- **E - Frag Grenade** (10s): arcs 14 studs ahead, 2 second fuse, 6-stud blast for 2x damage.
- **Q - Reinforcements** (30s): two paratroopers drop from the sky and fight for **4 seconds**.
  While they are out **your gun is disabled** - you call them in, they do the shooting.
- **R - Airstrike** (40s): five bombs fall in a line ahead of you, 9-stud blast each, 3x damage.
- Passive: fastest class (speed 22), weakest health (-200 HP), so 800 base.

## The Necromancer (scythe class)

Grim reaper kit: hood, void face, cloak and a two-handed scythe. Legendary roll (1% - the rarest thing in the chest).

- **Passive - Raise:** every **5 kills** raises a servant that fights for you for 15 seconds.
  Up to 3 servants at once; each new one renews the count.
- **E - Scythe Dash** (9s): launches you forward, damaging every enemy you pass through for
  30, with a brief moment of invulnerability.
- **Q - Soul Harvest** (12s): drains everything within 13 studs for heavy damage and heals you
  25 per enemy hit (up to 5 enemies).
- **R - Army of the Dead** (35s): raises 3 servants at once for 12 seconds, no kill count needed.
- Passive stats: +50 HP, speed 21, highest damage multiplier (1.45x).

## The Angelic (game pass class)

Heaven-forged knight: gold halo, glowing white wings, radiant greatsword.

- **E - Divine Judgement** (14s): a 16-stud judgement circle. Every enemy inside is **executed
  instantly** if either condition is true: it is below **30% health**, or it has already dealt
  this player **more than 25% of their max HP**. Enemies that match neither take **no damage
  at all** from it.
- **Q - Ascension** (12s): leap into the air and crash down for area damage.
- **R - Divine Realm** (50s): the arena turns angelic for **12 seconds** - white marble pillars
  with gold caps appear, and **every enemy freezes in place** and cannot move. The trade-off
  is that **your damage drops to 25%** for those 12 seconds.
- **Included in the Godly Bundle** as of 11 Dec: owning the 300-Robux bundle grants the Angelic
  class automatically, on purchase and on every later join.
- It can still be sold on its own: set `Config.GamePassClassID` to a 500-Robux pass and both routes
  work. While that id is 0 and `GamePassClassFreeForTesting` is true, every player has it.

## The Archer (bow class)

Equip the Archer at the chest and your sword is replaced with a bow.

- **Hold LMB to charge, release to shoot.** Charge for ~1.1s for a fully powered arrow
  (more damage, faster flight, bigger hit). Arrows travel ~95-130 studs per second.
- **E - Hunter's Shot** (8s cooldown): one golden arrow, ~50% harder than a fully charged
  shot, with a fat hit radius.
- **Q - Arrow Rain** (18s cooldown): 10-20 arrows fall from the sky around you, each hitting
  a small area on impact.
- **R - Berserk** (26s cooldown): +40% fire rate for 10 seconds.
- **Ctrl - Sprint** still works.
- The arrow damage scales with your sword tier, boons and class multiplier, so the class
  keeps up as rooms get harder.
- On touch screens the SLASH button becomes SHOOT and fires a half-charged arrow.

## The Mage (spell class)

Equip the Mage and your sword becomes a glowing staff.

- **LMB - Arcane Orb:** hold to charge, release to throw a slow orb. It flies about
  52-70 studs per second and explodes on impact for splash damage; charge makes the blast
  bigger (5 to 9 stud radius), not faster.
- **E - Frost Nova** (10s): damages and chills everything within 13 studs, slowing enemies
  to 40% speed for 3 seconds. Bosses shrug it off.
- **Q - Meteor** (20s): a ring marks the spot you are aiming at, then a meteor lands one
  second later for huge area damage across 16 studs.
- **R - Chain Lightning** (16s): a bolt jumps to up to 5 enemies, losing 15% damage per jump,
  with a visible arc between each target.
- **Ctrl - Sprint** still works.
- Trade-off: the slowest class (speed 16). Everything hits hard, but getting cornered hurts.

## The Godly Bundle (300 Robux)

Four passes exist in the code and none of them are on sale, because a pass has to be created on
Roblox's website before a game can check for it. `Config.lua` has one field per pass:

| Pass | Price | Config field | Grants |
|---|---|---|---|
| **Godly Bundle** | 300 | `GodlyGamePassID` | Godly Sword, +600 max HP, **Angelic class** |
| **Angelic** | 500 | `GamePassClassID` | Angelic class on its own (optional - the bundle includes it) |
| **2x Money** | 150 | `CoinPassID` | double monster coins |
| **2x Damage** | 200 | `DamagePassID` | double damage |

Leave a field at `0` and that pass is simply not sold - the button answers "not on sale yet"
instead of failing silently. The server prints which ones are unset into Studio's **Output** at
start, so you can see what is missing at a glance.
The Godly Sword is a Roblox **game pass**. Roblox does not let a place file create a game
pass by itself, so there are two one-time steps:

### 1. Create the pass

1. Go to https://create.roblox.com â†’ your experience (create it first, see below) â†’
   **Monetization â†’ Passes â†’ Create a Pass**.
2. Name it `Godly Bundle`, price it **300 Robux**, description
   "Godly Sword and +600 max HP, every run."
3. Save it, then copy the **Pass ID** (a number in the pass's URL).

### 2. Paste the ID

Open `src/shared/Config.lua` (or, inside Studio, `ReplicatedStorage â†’ Config`) and set:

```lua
Config.GodlyGamePassID = 123456789   -- your pass id
```

One pass grants three things: the **Godly Sword** (70 damage, fastest swing, longest reach),
**+600 max HP**, and the **Angelic class**, on every run. Everyone else climbs the normal sword
ladder instead.

In game it is a rainbow bar at the top of a three-row column on the left edge - **Godly Bundle**
above **2x Money** and **2x Damage**, all the same width so they read as one group. Clicking it
opens Roblox's own purchase window; buying is applied immediately, no rejoin, and the bar then
reads OWNED. The price is
never printed in game - Roblox's own window shows it - so the banner cannot drift out of date
when you change the price. Until the
pass id is set, clicking answers "The Godly Bundle is not on sale yet" instead of failing silently.

**Want to try the Godly Sword before you have a pass?** Set
`Config.GodlyFreeForTesting = true` â€” every player gets it. Set it back to `false` before
you publish for real.

## Publishing the game to Roblox

1. In Studio: **File â†’ Publish to Roblox**. Give it a name and create the experience.
2. Roblox will hand you a place file URL; that is your live game.
3. Create the game pass (above) and paste the ID into `Config`.
4. Publish again so the live game has the pass ID.

## Lighting

The place uses Roblox **Future** lighting (real-time point-light shadows and reflections), plus
an Atmosphere layer, Bloom, and a subtle ColorCorrection. That is why torches, neon eyes and the
glowing swords throw light onto the stone. All of it is set up in World.lua (setupLighting)
and the technology flag lives on the Lighting service in the place file.

## Sound

Roblox will only play audio that has been uploaded by someone, and since 2022 only audio whose
owner has allowed it — so a place file cannot carry its own sounds. The game therefore ships with
a small set of **bundled engine sounds** (`rbxasset://sounds/...`, files that already exist inside
the Roblox client, no upload and no permission needed) and a table you can point at real ones.

Every gameplay event already fires a named sound through `Config.Sounds`:

| event | when |
|-------|------|
| `swing` | a sword swing or rifle shot |
| `hit` | a hit lands |
| `enemyDie` | an enemy dies |
| `hurt` | the player takes damage |
| `coin` | monster coins are awarded |
| `reload` | the Soldier reloads |
| `purchase` | a sword or class is bought |
| `ui` | a button is clicked |
| `boss` | the boss room starts |
| `victory` / `defeat` | run ends |

To use a real sound: **Creator Store** → filter Audio → free → copy the asset id → paste it into
that event's `id` in `Config.Sounds`. `volume`, `pitch` and `jitter` (random pitch spread) are
per-event. `Config.SoundEnabled = false` mutes everything in one line.

### Theme music

There is no music track bundled with the Roblox client - but there is a short plucked bass note, and
a note played back at a different speed is a different pitch. So the theme is a tiny sequencer:
one bass note, pitched through a D-minor pattern at 64 BPM, with a faster, darker pattern for the
boss room. It reads as a low medieval pulse rather than a melody, which suits a dungeon.

- `Config.Music.pattern` is an array of semitone offsets (`nil` = rest). Change the numbers and the
  tune changes.
- `Config.Music.bpm` / `bossBpm` set the tempo; `rootPitch` transposes everything.
- `Config.Music.track` - put a real uploaded music id here and it loops that instead of the
  sequencer, with no other change.
- `Config.Music.enabled = false` stops it.
- The crypt also switches the sound engine to Cave reverb, so hits and bolts echo differently there.

Currently audible from the bundled set: enemy deaths, coins, reloads, purchases, button clicks and
victory. Sword hits, hurt and boss roars are deliberately left silent rather than faked with an
unrelated ping — drop an id in and they start working with no code change.
## Tuning (all in one file)

Everything worth changing lives in `src/shared/Config.lua` (or `ReplicatedStorage â†’ Config`):

| Setting | What it does |
|---------|--------------|
| `MaxRooms` | How many rooms a run has (10 by default, boss is the last room) |
| `Swords` | Every sword's damage, swing speed, range and colour |
| `SwordPrices` | Monster-coin price of each sword tier |
| `Abilities` | Cooldowns, damage, radius of dash/spin/slam/rally |
| `PlayerMaxHP`, `PlayerWalkSpeed` | How tough and fast you are |
| `HealBetweenRooms` | Health restored between rooms (600) |
| `GodlyBonusHP` | Extra max HP from the Godly Bundle (600) |
| `roomEnemyCount(room)` | How many enemies spawn per room |
| `enemyHPGrowth(room)` | How much enemy HP grows per room |
| `EnemyDamageMultiplier` | Scales every hit a monster lands on you (1.3 = 30% harder than the raw numbers) |

Boons (upgrade cards) are in `src/shared/Upgrades.lua` â€” each card is a name, a
description and one line that changes a stat. Add your own by copying a card.

## Repo layout

```
RustToGodly.rbxlx          <- the one-click place file (this is the game)
default.project.json       <- Rojo project, for people who sync source with Studio
src/shared/Config.lua      <- tuning numbers
src/shared/Upgrades.lua    <- boon cards
src/server/World.lua       <- builds the keep, walls, torches, gates, dais
src/server/Enemies.lua     <- goblins/skeletons/knights/archers + ogre boss AI
src/server/Swords.lua      <- builds the sword in your hand and swings it
src/server/Fighters.lua    <- player stats, attacks, abilities, upgrades
src/server/Game.server.lua <- run flow: lobby -> rooms -> boons -> boss -> victory
src/client/Hud.client.lua  <- HUD, ability buttons, boon cards, input
tools/build-place.js       <- rebuilds RustToGodly.rbxlx from src/
tools/check-lua.js         <- syntax check for all Lua files
tools/check-globals.js     <- finds identifiers that do not exist (the bug class that broke the Knight)
tools/preview-enemies.js   <- renders preview/enemies-*.png from the real part data
tools/preview-sword.js     <- renders a character holding the sword (grip placement check)
tools/preview-hound.js     <- renders the three-headed Hell Hound (quadruped)
tools/preview-roster.js    <- labelled roster of a dungeon's enemies (preview/crypt-roster.png)
tools/preview-map-icons.js <- the MAP castle icon in all ten dungeon palettes
preview/enemies-1..4.png   <- front and side view of every enemy (two per image)
```

## Enemy previews

`node tools/preview-enemies.js` reads the part sizes, offsets and rotations straight out of
`Enemies.lua` and draws every enemy to `preview/`. It is not a Roblox render - flat-shaded
boxes, no materials or lighting - but it catches the things that actually go wrong when
models are placed by numbers: parts floating in mid-air, parts sunk inside a body, or a
whole parent moving a detail somewhere silly. Run it after touching any enemy.

### Rebuilding the place after editing `src/`

```powershell
node tools/check-lua.js     # syntax check
node tools/build-place.js   # regenerates RustToGodly.rbxlx
```

Then open `RustToGodly.rbxlx` in Studio and play.

### Using Rojo instead (optional)

If you prefer editing files in an external editor and syncing live into Studio, install
[Rojo](https://rojo.space) and run `rojo serve` in this folder, then connect the Rojo
Studio plugin using `default.project.json`.

## Known limits / next steps

**Waiting on you (Roblox website, cannot be done from code):**

- **The Godly Bundle is not on sale yet.** The whole flow is built: gold banner down the left edge,
  Roblox's own purchase window, immediate grant of Godly Sword + 600 max HP. It stays inert because
  `Config.GodlyGamePassID = 0`. Two steps fix it: publish the experience, then
  **Monetization -> Passes -> Create a Pass** (`Godly Bundle`, 300 Robux), and paste the pass ID
  into `Config.lua`. Same story for the **Angelic** class pass (`Config.GamePassClassID`) and the
  two boost passes (**2x Money**, **2x Damage**). Until then it answers
  "The Godly Bundle is not on sale yet".
- **The game is not published.** Everything runs in Studio; there is no public experience yet.
  Publishing is what gives you a game page, a link to share, and somewhere to attach passes.

**Fixed on 11 Dec:** enemies and their bolts used to pass straight through pillars and walls,
because enemy movement is done by setting CFrame, which ignores collision. Enemies now raycast
ahead and slide along whatever is in the way, the boss's charge stops on impact, and enemy bolts
are eaten by walls. Melee reach also dropped by 1 stud on every enemy.

**Known limits:**

- **Combat audio is bundled, not uploaded.** `swing` and `hit` use Roblox's own classic sword
  sounds (`rbxasset://sounds/swordslash.wav` and `swordlunge.wav`), which ship inside the client, so
  they need no upload or permission. Swapping in your own recorded sounds is just pasting an id into
  `Config.Sounds`. If a client ever drops one of those files the slot simply plays nothing - it does
  not error.
- Enemy and sword models are built from parts, not meshes. Enemies are full R15-style humanoid rigs
  (torso, arms, legs, hands, feet, Motor6D joints) with a procedural walk cycle, so mesh swaps or
  Roblox's own animations can be layered on later.
- No leaderboard. Coins and unlocked classes do persist between sessions through a DataStore, but
  best-run stats are not recorded anywhere.
- The secret code (`K33P-0F-TH3-D34D`) lives in a public repo, so it is a tester shortcut only.

## License

MIT. Change it, sell it, share it.
