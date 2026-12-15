# The Road at Dusk

Every hero's story starts at work. At dusk each hero is hurrying to finish their trade's last job of the day, then sets out across Lockhaven to meet the others. Monsters from the canals are already on the streets, so the fights on the way teach the game. The road is solo and plays in real time. Nothing in the world names it as teaching: no instructor, no dummies, and no pause cards. The street does the teaching, with one short line at the edge of the screen.

A road has two stretches:

| Stretch | What it teaches | Length | File |
|---|---|---|---|
| **Out the Door** | what every hero shares: hexes and Moves, rolling a bag, card sockets, telegraphs, the cooldown choice, friendly fire and the keys | about 4 min 30 s | [out-the-door.md](out-the-door.md) |
| **Across Town** | only that hero's own dice group, Move trick, signature card, trait and one layering play | about 5 min | one file per hero, below |

How roads fit the campaign, profiles, skipping and multiplayer is in [onboarding](../onboarding.md).

## 1. Heroes, homes and streets

Out the Door is played in the hero's own workplace and street, with the hero's own simple starter cards. Across Town goes on from there to the meeting spot.

| Hero | At dusk | Out the Door street | Across Town | Road plays | Ends at |
|---|---|---|---|---|---|
| Kitchen Witch | the soup kitchen, ladling the night shift's stew | Ladle Row | [kitchen-witch.md](kitchen-witch.md) | before Night 1 | the bridge above Lamp Quay |
| Lamplighter | the gasworks yard, lighting the evening round | Wick Street | [lamplighter.md](lamplighter.md) | before Night 1 | the bridge above Lamp Quay |
| Lockkeeper | the lock-house at Mill Lock, closing the gates on the night tide | the Mill Lock towpath | [lockkeeper.md](lockkeeper.md) | before Night 1 | the bridge above Lamp Quay |
| Bellringer | Saltgate chapel tower, ringing evensong | Bellfounders' Steps | [bellringer.md](bellringer.md) | before Night 1 | the bridge above Lamp Quay |
| Stoker | the Brine Street pumping station, banking the fires | Pump Yard | [stoker.md](stoker.md) | before Night 1 | the bridge above Lamp Quay |
| Affineur | the cheese caves under Rind Hill, turning the wheels | Cave Mouth Lane | [affineur.md](affineur.md) | before Night 1 | the bridge above Lamp Quay |
| Scrap Shepherd | the scrapyard pens, winding the flock | Tinpen Lane | [scrap-shepherd.md](scrap-shepherd.md) | before Night 2 | the timber wharf at the Brewery Wharves |
| Underwriter | the insurance house, closing the day's book | Coin Alley | [underwriter.md](underwriter.md) | before Night 3 | the Chancery Cut, under the clerks' lit windows |
| Notary of the Deep | chambers on Quill Court, sealing a drowned man's will | Quill Court | [notary-of-the-deep.md](notary-of-the-deep.md) | before Night 4 | the Foundry Locks, under the glowing chimneys |
| The Half-Drowned | a houseboat at the Drowned Moorings, mending her sister's nets | the Drowned Moorings | [the-half-drowned.md](the-half-drowned.md) | before Night 5 | the foot of the Constant |

Six heroes are open when a campaign starts. The other four unlock one per night, after Nights 1 to 4. A road plays the first time a player picks that hero, so the road of a hero unlocked later is walked before the night the player first brings them, and ends at that night's meeting spot (the last column). Each night's meeting spot is where that night's first story panel stands: the bridge for Night 1, then the Brewery Wharves, the Chancery Cut, the Foundry Locks and the Constant. No mode ever has two of the same hero, so each road is walked by one player.

## 2. Beats

Each stretch is a chain of short street fights called beats. Each beat teaches exactly one thing.

| Across Town beat | Teaches |
|---|---|
| 1 | the hero's dice group, and the trick in their Move |
| 2 | the signature card: its shape, its cooldown and its drawback, if it has one |
| 3 | the trait: the one rule no other hero has |
| 4 | one layering play, where dice change a card or a card changes dice, or two statuses land on one monster |
| 5 | the final fight: everything above at real speed, with a shuffled deck and fair dice |

Every teaching beat has a **now or wait** line: the timing choice it is built around. Most reward waiting for the Bell; some reward acting before the board gets worse (the Affineur's Bowl, the Half-Drowned's Bloom). The road teaches the choice, not a rule.

## 3. Beat rules

- **Street line.** Each beat shows one line of at most 8 words at the edge of the screen as it starts, without pausing (for example "Glide out of the line on butter."). It stays until the beat ends.
- **Edge hint.** At most one more line per beat, on the trigger the script names. It shows at the edge, without pausing, for 4 s.
- **Codex note.** The rule behind the beat, in one sentence of at most 20 words, goes into the hero's Codex page when the beat starts. The pause menu shows the current beat's note.
- **Scripted dice and decks.** Teaching beats use a fixed deck order and may load one roll. The final fight shuffles the road's deck and rolls fair.
- **Road decks hold only cards the road teaches,** all from the class's own deck. A keepsake the road does not teach leaves its slot empty, and a deck smaller than the hand leaves slots empty.
- **Clock.** Times are counted in Bells. Monsters arrive on the Bells the script names, at Fathom 0, at 1-player strength.
- **Success.** When a beat's success condition is met, any monsters left sink back into the canal and the hero walks on to the next corner (about 4 s, the camera following). There is no stamp or score on screen.
- **Failure, never a game over.** A beat fails when the hero is Downed (after Last Breath) or the beat reaches its Bell limit. The screen dims for 1 s with the line "The tide pulls back." and the hero is back at that street corner, in the beat's start state. On the second retry of the same beat, its edge hint shows from the start. Earlier beats stay done.
- **Gold.** Each beat has a Gold goal. Gold is never shown during the road; the Roads page of the menu lights a lamp for each one. A beat whose script names no Gold goal takes the success with no HP lost.

## 4. Arenas

Three street shapes serve every road. Each is walled at its edge and dressed as a place on that hero's way (a square, a quay, a canal lane).

| Arena | Shape |
|---|---|
| **Yard** | a hexagon of radius 3: 37 street hexes, no canal |
| **Quay** | the same hexagon with its two southern rows (9 hexes) as canal; the two ends of the bottom row are wellsprings, so 28 street hexes |
| **Lane** | a 7-hex flower (the pocket, where the hero starts) opening east into a straight street 8 hexes long and 1 hex wide, with a wall along its north side and canal along its south side |

Out the Door adds the hero's **workplace**, a yard whose walls and three work spots are that trade's (stoves, lamps, lock gates and so on).

## 5. The stacked lane

Out the Door's cooldown beat uses this layout on the lane, so a Toll-Taker's line and a Spawnling's bite overlap on the hero:

- **Hero** in the lane mouth, the hex where the pocket meets the lane.
- **Spawnling** on the next lane hex east, on Gnaw: its scripted first intent bites the hero.
- **Toll-Taker** 4 hexes east of the hero, on Collect the Toll: its scripted Thrust is a line of 4 west, covering the Spawnling and the hero.
- Both declare at Bell 1. The wave repeats at Bell 5 with the same layout.

A card that kills or moves the Spawnling is an **Answer**: its bite on the hero ends ([core rules 5.3](../../rules/core-rules.md#53-answers)). The Thrust still comes, so the beat also asks what the hero does about the Toll-Taker. A hero whose card needs an object to reach the Spawnling starts with it in place: the Lamplighter's lamp 2 hexes east of the Spawnling, the Affineur's wheel in the pocket behind the hero, and the Shepherd's two lambs in the pocket.

## 6. Heckles

Each file ends with 2 or 3 lines for spectators to send while voicing an enemy on that road. They are in the canal's own voice: drowned, patient and hungry. They are cosmetic and never change any enemy's behaviour.

## 7. Length

A beat's estimate is the Bells it takes a first-time player to meet the success condition, at 5 s a Bell (100% game speed; a slower game speed stretches Bells and cooldowns together), plus four seconds for the walk to the next corner. The final fight adds 10 s for the arrival at the meeting spot. Retries are not counted. Telemetry checks the real median per beat and per hero.

| Stretch | Bells | Time |
|---|---|---|
| Out the Door | 6 / 7 / 8 / 8 / 10 / 8, plus a 12 s opening shot | 4 min 31 s |
| Across Town, Lamplighter | 8 / 9 / 10 / 10 / 18 | 5 min 01 s |
| Across Town, every other hero | 8 / 9 / 9 / 10 / 18 | 4 min 56 s |

A hero whose measured median drifts more than 30 s from the rest is retuned by adding or removing a wave in one beat. The likeliest drift is the Notary's and the Underwriter's beat 4, which ask the most of a new player.

## 8. Pillar check

| Pillar | How the roads serve it |
|---|---|
| Act now or wait | Every teaching beat is built on one timing choice, named in its **now or wait** line, and Out the Door's stacked lane makes waiting for the telegraph visibly pay (the Answer stamp, half-time slot). Two Across Town beats reward acting first, so players learn to read the board rather than always hold. |
| Never a generic fireball or slash | Placeholder cards are banned, Out the Door included: every hero learns the shared rules with their own Lob, Arc, Sluice, Toll, Shovel or Bowl. |
| High dopamine | Every beat ends on a loud moment: Supper on four, a High Water on three, a 14-damage Bowl, a five-lamb Whistle, a doubled bet, a Bloom chain. Retries are instant and never cost earlier beats. |
| Readable telegraphs | Every beat has at most two telegraph shapes on the board, and Out the Door's stacked lane is the same picture for every hero. |
| Character-led story | The road is the hero's own evening: their work, their street, their way across town. |

## 9. What roads leave out

**Untaught cards:** Simmer, Rusted Lock Gate, Binding Contract, Countersigned, Change-Ringing, Early Bell, Banked Coals, Aged Rind and Let It In. Players meet them in the nights and the Codex.
