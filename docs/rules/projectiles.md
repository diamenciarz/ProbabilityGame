# Projectiles

This document is the source of truth for **projectiles**: slow shots that travel across the board one hex at a time. Some monsters fire them (the shooters in the [monster roster](monsters.md#6-shooters)) and a few hero cards launch them ([class overview](../classes/overview.md)). The combat loop they plug into is in [core rules](core-rules.md); the fields are in [data formats](../data-formats.md#projectiles); the look is in the [fight HUD](../ui/hud.md#projectiles) and the [art and audio guide](../art-audio-guide.md#28-projectiles).

A projectile is a telegraph that walks. It is a visible object on the board with a facing and a drawn path, it moves on a fixed rhythm that every player can learn, and it hits the first thing that stands in its way: hero, monster or summon. Two projectiles that meet destroy each other, so players can shoot a monster's shot down, and monsters that walk into each other's shots hurt each other.

## 1. The projectile

- A projectile sits on one hex and faces one of the six hex directions. It is **not a unit**: it cannot be targeted, damaged, pushed, pulled, swapped, Blotted or Lulled, and it does not block movement or lines. Area cards pass over it.
- It carries what it will do when it hits, fixed when it was fired: damage, an optional push along its facing, and for hero shots the card's element and any rare symbol effects (Hook, Fork, Poppet, Skeleton Key).
- Its **range** is counted from the hex it was fired from, the shooter's hex for a monster: the first hex is the **muzzle**, the hex it appears on, and it can reach range 6 at most (ProjectileData `range_hexes`). Its path never leaves the arena.
- Its **front hex** is the next hex along its facing. "Right in front of it" means the front hex: that is the hex a projectile hits on its next step.
- Projectiles fly over canal and Wellspring hexes. Butter does nothing to them.
- A monster's projectile keeps flying after its shooter dies. A hero's projectile keeps flying after its hero is Downed or becomes a Ghost; it still counts as theirs.

## 2. Timing: the step

Every projectile on the board moves together, on one rhythm:

| Rule | Value |
|---|---|
| Step interval | **0.5 Bell (2.0 s)**: one hex per step |
| Step times | **0.25 and 0.75 of each Bell** (1.0 s and 3.0 s after it), halfway between the Bell and the half-Bell |
| Steps per Bell | 2 |
| Longest flight | 5 steps after the muzzle: 10 s, 2.5 Bells |

The fight's sound runs on that grid: Bell, step, half-Bell, step, Bell. A projectile step never lands on a Bell or a half-Bell tick, so a step never resolves on the same tick as a monster intent, a Snap or a hero card queued for the Bell.

- Steps are counted in Bells (`projectile_step_bells`, `projectile_step_offset_bells`), so they scale with the Bell length, Quick Bells and game speed. Pause freezes them.
- **Early Bell:** steps follow each Bell's interval as it actually runs. When the Bellringer pulls a Bell forward, a step that would fall less than 0.5 s before the new Bell is skipped, and the grid starts again from the new Bell.
- **Off-sync Bells:** a Gloam toll that lands less than 0.5 s before a step pushes that step back to 0.5 s after the toll (`projectile_toll_gap_seconds`). No fight with an off-sync Bell has shooters among its adds today.

### 2.1 Order inside a step

On each step tick, in this order:

1. Hero actions queued on this tick resolve. A hero who Moves on the last tick before a step escapes it.
2. Every projectile works out its next hex: its front hex (for a bending shot, the hex after its turn, section 4.3).
3. **Clashes.** Projectiles that would end in the same hex, projectiles that would swap hexes (each moving into the other's), and a projectile moving into a hex where another projectile stays put this step (one that is holding, section 3.2) are all removed. Owner does not matter: monster shots clash with monster shots, hero shots with hero shots.
4. **Hits.** Each remaining projectile whose next hex holds a unit hits that unit and is removed (section 3). One whose next hex is a wall, a building or off the map is removed; a monster's projectile damages the building first (section 3.1).
5. A projectile on the last hex of its range fizzles instead of moving.
6. Every other projectile moves into its next hex.

Several projectiles that hit the same unit on one step all hit it, in the order they were fired.

## 3. Hits

A projectile hits **the first unit in its way**, and only that unit:

- **On a step:** the unit in its front hex (section 2.1).
- **At launch:** a unit standing on the muzzle hex is hit at once, as the shot is fired. A projectile fired onto a hex that already holds a projectile clashes with it at once; both are removed.
- **Walking into it:** a unit that enters a projectile's own hex, by its own movement, a Move, a push, a pull, a skid or a leap landing, is hit at once and the projectile is removed. The unit's movement carries on. Projectiles do not hit units whose hex they leave.

What a hit does:

- **Damage** like any hit: Ward absorbs first, then Rind, then HP. Corroded, Exposed, Knell and Barnacle apply as usual. A projectile is never Dread, so Brace does nothing special against it, though its Ward still absorbs.
- A **push**, if the projectile has one, moves the unit along the projectile's facing, with the usual Bump and canal rules (core rules section 8). A push that moves a unit that is not Canal-born at least `knockdown_min_hexes` knocks it down (its live intent is cancelled).
- **Heroes, monsters and summons alike.** Friendly fire is full (core rules section 7): a hero's shot hurts an ally, a monster's shot hurts another monster. A monster's projectile that damages another monster is a **Turnabout** (core rules 6.3). Objects (lamps, wheels, gates, the cauldron) are units and take the hit.
- **Downed heroes and Lantern Ghosts** are not hit; projectiles pass over their hexes.

### 3.1 Buildings and walls

A wall stops any projectile without effect. A **building** hex stops any projectile; a monster's projectile damages it for its damage plus Enrage, as an aimed intent does (core rules 6.2), and a hero's projectile does not damage it. Shooters therefore threaten the buildings a fight defends.

### 3.2 The grace step

A hero put into a projectile's front hex by a **monster's** push, pull, skid or leap landing gets one step of grace: that projectile **holds** for its next step (it stays where it is and does not hit), then steps as usual. The hero therefore has at least 3.0 s (the first step after the Bell plus one more) to leave. The grace is only for heroes moved by monsters: a hero who walks into a front hex, or a monster pushed into one by a hero, gets none. While a monster's push is aimed into a projectile's path, its push arrow ends in a red ring so the danger is visible from the moment the push is declared.

## 4. Monster shots

### 4.1 The Shoot intent

A shooter fires with a **Shoot** intent: an ordinary intent (core rules 6.1), declared at step 7 and resolving on the next Bell like any Standard intent, with a projectile instead of a hit area.

- **Shown as** an Aimed telegraph: the muzzle hex, then the whole path to the end of its range, drawn as the projectile's path line (section 6), tethered to the shooter, with its order badge and damage number on the unit that would be hit first. Every hex of the path counts as a hex of the intent while it is declared.
- **Aimed:** pushing or rotating the shooter moves and turns the shot with it. Notary rotations (Blotted) turn it. Lulled delays the shot one Bell. Killing the shooter, or a knockdown, cancels it before it is fired.
- **Firing** happens when the intent resolves (Bell step 3): the projectile appears on the muzzle hex, and from then on it is a projectile, not an intent.
- **Damage is fixed at firing:** the intent's damage, with the shooter's Salted, Enrage and the Fathom damage step applied then. Statuses the shooter gains later do not change a shot already in flight.
- A Shoot intent can fire several projectiles at once (a fan or a pair of lanes); each is its own projectile from then on, and the intent's telegraph draws every path.
- A Shoot can carry **Recoil N**: as it fires, the shooter slides N hexes directly backwards. That is its own movement, not a push: it does not break a Barnacle shell, it Bumps whatever is behind it (1 damage to both per hex left), and canal rules apply. The telegraph draws the slide as a short grey arrow behind the shooter.

### 4.2 How shooters aim

- A shooter faces along one of the six lines from its hex, and its target is the first unit on that line. It chooses by the usual targeting (core rules 16.6), counting only lines where a hero is the first unit within range: it moves at step 7 to get such a line, then declares.
- If no line within its reach has a hero as the first unit, it fires along the line to the nearest hero anyway, through whatever stands in the way. Standing behind a monster is how the party baits a shooter into a Turnabout.
- Monsters **ignore projectiles** when they move and choose targets. They walk into shots and through lanes. That is how players bait them.

### 4.3 Bending shots

A projectile can carry one **bend**: after `turn_after_steps` steps it turns 60° and flies on. The direction of the turn is chosen when the shot is declared, towards the side its target stood on, and never changes. The whole bent path is drawn from the start, so a bend is read exactly like a straight shot. Only the Lantern Angler fires bending shots today.

### 4.4 Limits

- Each shooter has at most **3** of its projectiles on the board (EnemyData `max_live_projectiles`). A Shoot step that would pass that waits, as a step waits for the attention cap (core rules 6.6).
- At most **2 + N** monster projectiles are on the board at once for N players (`monster_projectile_cap_base` + `monster_projectile_cap_per_player` × N). A Shoot step that would pass the cap waits the same way.
- **Attention:** a monster projectile in flight counts as one live intent, for the attention cap, on the hero who is the first unit on its path. A declared Shoot counts like any intent.
- **Encounter rule:** at most 1 + N shooters alive at once, and no shooter among a boss's adds.

## 5. Hero shots

Some hero cards **launch** a projectile instead of hitting at once ([class overview](../classes/overview.md)): the Lamplighter's Will-o'-the-Wick, the Stoker's Shovel a Clinker and the Lockkeeper's Drift Log. They use the same rules, the same speed and the same steps as monster shots.

- **Aiming:** the card picks the launch hex (a hex beside the hero, or one of their objects) and one of the six directions. The preview draws the path in the player's colour, the first unit it would hit with what it would take, every ally it would hit outlined in Hostile red, and a **clash star** where it would meet a monster's projectile if nothing else changed.
- **What it carries:** damage, push and element are fixed when the card is played, with its sockets. The card's element lands on the monster it hits. Rare symbols act at the hit: Hook pulls the unit hit towards the hero, Fork echoes onto the nearest other monster within 2 of it, Poppet wards the hero nearest it, and Skeleton Key ignores Riposte and breaks the shell.
- **Judged at the hit:** Answers, Volleys, Duets, the Answer +1 and combos are judged when the projectile hits or clashes, as for a Fuse (core rules 5.9). If that makes the card an Answer, its slot unlocks at half its cooldown counted from the play (at once if that time has passed).
- **Guards:** a monster in Riposte parries a hero's projectile, and the hero who launched it takes the parry damage wherever they are.
- **Limits:** a hero has at most **2** live projectiles of their own (`hero_projectiles_max`). A third card that launches cannot be played until one is gone. A hero shot whose path's first unit is an ally counts as a telegraph on that ally for the attention cap, as a Fuse does.
- **Heat:** Will-o'-the-Wick and Shovel a Clinker melt butter on every hex they pass and on the hex they hit (core rules 8.1).

### 5.1 Shooting a shot down

A hero shot that clashes with a monster shot removes both. If the monster shot's path had a hero as its first unit, the play is an **Answer** (core rules 5.3: an intent that would hit a hero no longer exists), and the board calls out "Shot down!".

The sure way to shoot a shot down is head-on: launch along its own line, towards it, from anywhere ahead of it. Two projectiles flying at each other on one line always clash, one hex apart (they swap) or in the hex between them (they share it), because both step together. Crossing shots clash only if they reach the same hex on the same step; the clash star says when that will happen.

## 6. Reading the board

Everything a projectile will do is on the board before it does it:

- The **projectile** itself, with its facing.
- Its **path line** from its hex to the end of its range or the first wall, building or map edge: chevrons on each hex, in Aimed orange for monster shots and the player's colour for hero shots.
- Its **front hex**, filled, with a ring that fills to the next step and pulses in the last 0.5 s, and a soft tick on each step.
- An **impact marker** on the first unit on the path: a crosshair, the damage number, and one pip per step left before it hits. Heroes it would hit get the Hostile red double outline.
- **Clash stars** where two paths will meet on the same step if nothing changes.
- An edge pointer for any projectile whose path reaches a hero while the projectile is outside the view.

The board shows every path in full, every step lands on the same grid, and no projectile is ever fired from outside the arena, so no hit can come from off screen or from a shot that was not drawn.

## 7. Interactions

| Thing | With projectiles |
|---|---|
| Ward, Rind | Absorb projectile damage like any damage. A Ward face's Cover is a cheap answer to a shot you cannot dodge. |
| Brace | No special effect: projectiles are never Dread. |
| Motion (pushes, Step) | Pushes move units into and out of paths. A Step (Motion face) gets a hero out of a path at once, ignoring the Move's cooldown and cost. |
| Hook (pulls) | Pulls a monster into a path, or a hero out of one. |
| Butter | Skidding units are hit when they pass through a projectile's hex or stop in a front hex. Heat shots melt butter. |
| Summons and objects | Are units: they stop shots and take the hit. A lamb, wheel, gate or lamp placed in a path is cover for whoever stands behind it. A summon placed in a front hex is an Answer if a hero was the shot's first unit. |
| Riposte, Barnacle | Riposte parries hero shots only (the hero takes the parry damage). Barnacle absorbs and breaks as for any hit. |
| Lulled, Blotted | Delay or turn a declared Shoot; no effect on a projectile in flight. |
| Salted, Enrage | Change a shooter's damage when it fires, not later. |
| Corroded, Exposed, Knell | Add to the damage a unit takes when it is hit. |
| Statuses of the shot | Element statuses come only from hero shots, on monsters (elements). Monster shots apply no statuses unless their intent says so. |
| Turnabout | A monster shot that damages a monster gives the Turnabout faces. |
| Answers and Chilled | A monster projectile in flight is a live enemy telegraph whose hexes are its path up to and including the first unit. Moving out of that path, blocking it, pushing a monster into it in front of a hero, or shooting it down is an Answer; a shot that hits a hero unanswered Chills them (core rules 5.3). |
| Pause, game speed | Freeze and scale steps like every other clock. |

## 8. Why these numbers

The pillars ask that shots are **readable**, **dodgeable**, give **high dopamine** and never land **unfair off-screen hits**. Two speeds were compared, one hex per second and one hex per two seconds, with a simple reaction model:

- **Fast** player: notices and acts in about 1.3 s (log-normal spread). **Slow** player: about 2.6 s.
- The Move is ready 65% of the time; otherwise a Motion face in the Tray (40%) dodges at once; otherwise the hero waits out the rest of the Move cooldown (up to 3.25 s).
- **Busy fight:** half the time the hero is in the middle of another answer and starts 2.0 s (fast) or 3.0 s (slow) later.
- Warning for a shot at a hero d hexes away = the Shoot intent's Bell (4.0 s) + the first step + one step per further hex.

Share of shots dodged (200,000 trials each):

| Case | Warning at 1 hex/s | Fast / slow, quiet | Fast / slow, busy | Warning at 1 hex/2 s | Fast / slow, quiet | Fast / slow, busy |
|---|---|---|---|---|---|---|
| Targeted, 2 hexes away | 4.5 s | 98 / 81% | 91 / 45% | 5.0 s | 99 / 87% | 94 / 55% |
| Targeted, 3 away | 5.5 s | 100 / 91% | 96 / 65% | 7.0 s | 100 / 97% | 100 / 86% |
| Targeted, 4 away | 6.5 s | 100 / 96% | 99 / 81% | 9.0 s | 100 / 100% | 100 / 97% |
| Targeted, 5 away | 7.5 s | 100 / 98% | 100 / 90% | 11.0 s | 100 / 100% | 100 / 99% |
| Pushed by a monster into the front hex, with the grace step | 1.5 s | 52 / 8% | 27 / 4% | 3.0 s | 89 / 52% | 53 / 26% |
| Ends own Move 2 hexes ahead of a shot | 1 to 2 s | 49 / 9% | not run | 2 to 4 s | 88 / 51% | not run |

What the loop decided:

- **2 s per hex.** At one hex a second a busy slow player dodged under half of the close shots and almost none of the shots they were pushed into, even with grace; at two seconds every targeted shot at range 3 or more is dodged 86% or more by a busy slow player, and a fast player dodges nearly everything. The threat of a shot is the Move it costs, the lane it closes and the pushes that drive heroes into it, not reaction speed.
- **Steps on the quarter-Bells.** Steps never share a tick with the Bell or a Snap, so a monster's push always lands a hero at least 1.0 s before the next step, and the grace step makes that 3.0 s.
- **The grace step** exists because the pushed-into-the-front-hex case was 1% (slow, quiet) without it. A walk into a front hex gets no grace: the path is drawn, and the Move preview marks front hexes in red.
- **One speed for every projectile**, so a player who has learnt the rhythm reads every shot, and head-on shoot-downs always work.
- **Range 6 and the caps** keep the board readable: at most 2 + N monster shots, 3 per shooter, 2 per hero, each gone within 2.5 Bells.
- **Dopamine** comes from what slow shots make possible: a monster walking into another's shot (Turnabout), a clash shot down in mid-air, a lamb thrown in front of a friend, a Clinker rolling into a crowd a Bell after it was shovelled.
- **Damage** is set like a Standard intent's, 3 to 6, because almost every shot is dodgeable on its own. Shooters' damage per Bell on paper is about half a melee soldier's; their threat values (2 to 4) reflect that, and what they add is pressure on Moves and positions.

The simulation measures, per shooter type: shots fired, shots that hit a hero, a monster (Turnabouts) or a building, shots that fizzled, shots shot down, and hits on heroes pushed into a path. Targets: under 35% of a shooter's shots hit a hero for the batch bot, at least one Turnabout from a shot per fight with two or more shooters, and under 10% of hero hits from shots coming from a monster push.
