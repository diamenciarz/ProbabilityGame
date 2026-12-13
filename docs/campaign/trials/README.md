# Class Trials

A Class Trial is a solo tutorial that teaches one class in about 6 to 8 minutes. In a party, every player who needs a trial plays their own class's trial at the same time, each alone, and the party meets on the first map when everyone is done ([onboarding](../onboarding.md)). This folder holds the ten scripts, one file per class, and the structure they share.

| Class | File |
|---|---|
| Kitchen Witch | [kitchen-witch.md](kitchen-witch.md) |
| Lamplighter | [lamplighter.md](lamplighter.md) |
| Lockkeeper | [lockkeeper.md](lockkeeper.md) |
| Notary of the Deep | [notary-of-the-deep.md](notary-of-the-deep.md) |
| Bellringer | [bellringer.md](bellringer.md) |
| Stoker | [stoker.md](stoker.md) |
| Affineur | [affineur.md](affineur.md) |
| Scrap Shepherd | [scrap-shepherd.md](scrap-shepherd.md) |
| Underwriter | [underwriter.md](underwriter.md) |
| The Half-Drowned | [the-half-drowned.md](the-half-drowned.md) |

## 1. Six beats

Every trial has six beats, played in this order. Each beat teaches exactly one thing.

| # | Beat | Teaches | Pauses |
|---|---|---|---|
| 1 | Dice group | what the class's own dice roll, that they roll themselves, and that faces spoil after 8 s | opening card, one mid card |
| 2 | Signature card | the class's headline card: its shape, its cooldown and its drawback | opening card, one mid card |
| 3 | Trait or resource | the one rule no other class has | opening card, one mid card |
| 4 | Combo | one play where dice modify a card or a card modifies dice | opening card, one mid card |
| 5 | Answer | holding a card for a telegraph: +1 inside it, half cooldown for stopping it | opening card, one mid card |
| 6 | Final fight | everything above at real speed, with a shuffled deck and fair dice | none |

Every beat from 1 to 5 also has a **now or wait** line: the timing choice it is built around. Most reward waiting for the Bell; some reward acting before the board gets worse (the Affineur's Bowl, the Half-Drowned's Bloom). The trial teaches the choice, not a rule.

Ideas that every class needs and no beat names (reading a telegraph, the Bell, card cooldowns, friendly fire, Turnabouts) come from the edge hints of [the First Night](../first-night.md#23-hints) (`read_telegraph`, `bell_dial`, `keep_one`, `friendly_fire`, `turnabout` and the reactive hints). They show during trial beats under the same rules as in Night 1 and retire the same way, so there is no separate drill mode.

## 2. Beat rules

- **Opening card.** Each of beats 1 to 5 starts paused, with a hint card as in the pause and explain rules of [onboarding](../onboarding.md): a title of at most 3 words, one rule sentence of at most 20 words, and the beat's **prompt** as the Try it line (at most 8 words). After Continue, the prompt stays at the edge of the screen until the beat ends.
- **Mid card.** At most one more pause per beat, on the trigger the script names.
- **Final fight.** No pauses. A plain intro panel (one line, not a pause) shows before it starts.
- **Scripted dice and decks.** Beats 1 to 5 use a fixed deck order and may load one roll, as in the scripted hands of [onboarding](../onboarding.md). The final fight shuffles the trial deck and rolls fair.
- **Trial decks hold only cards the trial teaches.** Placeholder cards (Jab, Lunge, Brace, Construct, Heavy Swing, Keen Eye, Brass Hound) never appear. A keepsake the trial does not teach leaves its slot empty, and a deck smaller than the hand leaves slots empty.
- **Clock.** Times are counted in Bells. Monsters arrive on the Bells the script names, at Fathom 0, at 1-player strength.
- **Success.** When a beat's success condition is met, any monsters left sink back into the canal (cosmetic), a brass stamp shows for 3 s and the next beat's opening card follows.
- **Failure, never a game over.** A beat fails when the hero is Downed (after Last Breath) or the beat reaches its Bell limit. The screen dims for 1 s with the line "The tide pulls back." and the beat restarts from its own start state. On a retry the prompt shows as an edge hint, not a pause; after two retries of the same beat, its mid card shows again. Earlier beats stay cleared.

## 3. Skip and replay

- **Skip beat.** A beat that this profile has already cleared shows **Skip beat** on its opening card.
- **Skip trial.** A profile that has cleared the final fight once sees **Skip trial** instead of the first opening card, and goes straight to waiting or to the first map.
- **Replay.** Play, Trials lists every unlocked class's trial. Any cleared beat can be replayed on its own, with explanations on or off. Finished players in the parallel block can replay while they wait.

## 4. Arenas

Three small arenas serve every trial. Each is walled at its edge.

| Arena | Shape |
|---|---|
| **Yard** | a hexagon of radius 3: 37 street hexes, no canal |
| **Quay** | the same hexagon with its two southern rows (9 hexes) as canal; the two ends of the bottom row are wellsprings, so 28 street hexes |
| **Lane** | a 7-hex flower (the pocket, where the hero starts) opening east into a straight street 8 hexes long and 1 hex wide, with a wall along its north side and canal along its south side |

## 5. The stacked lane

Beat 5 of most trials uses the same layout on the lane, so a Toll-Taker's line and a Spawnling's bite overlap on the hero:

- **Hero** in the lane mouth, the hex where the pocket meets the lane.
- **Spawnling** on the next lane hex east, on Gnaw: its scripted first intent bites the hero.
- **Toll-Taker** 4 hexes east of the hero, on Collect the Toll: its scripted Thrust is a line of 4 west, covering the Spawnling and the hero.
- Both declare at Bell 1. A wave can repeat at Bell 5 with the same layout.

A card that kills or moves the Spawnling is an **Answer** (its bite on the hero ends) and earns the **+1**, because the Spawnling stands inside the Thrust ([core rules 5.3](../../rules/core-rules.md#53-answers)). The Thrust still comes, so the beat also asks what the hero does about the Toll-Taker. A class whose card cannot reach the Spawnling swaps in its own object (the Affineur's wheel) or lays the lane out in the yard (the Shepherd's lambs); its file says so.

## 6. Heckles

Each file ends with 2 or 3 lines for spectators to send while voicing an enemy in that trial. They are in the canal's own voice: drowned, patient and hungry. They are cosmetic: they never change any enemy's behaviour.

## 7. Length

A beat's estimate is its play time plus its pauses:

- play: the Bells it takes a first-time player to meet the success condition, at 4 s a Bell (core rules 16.1);
- 8 s per pause card (opening and mid), 3 s for the success stamp;
- for the final fight, 8 s for the intro panel and 6 s for the result.

Retries are not counted. Telemetry checks the real median per beat and per class.

| Class | Bells, beats 1 to 6 | 4 s Bell | 5 s Bell |
|---|---|---|---|
| Kitchen Witch | 8 / 10 / 10 / 11 / 9 / 22 | 6 min 29 s | 7 min 39 s |
| Lamplighter | 8 / 10 / 11 / 11 / 9 / 22 | 6 min 33 s | 7 min 44 s |
| Lockkeeper | 8 / 10 / 9 / 11 / 9 / 22 | 6 min 25 s | 7 min 34 s |
| Notary of the Deep | 8 / 10 / 10 / 11 / 9 / 22 | 6 min 29 s | 7 min 39 s |
| Bellringer | 8 / 10 / 10 / 11 / 9 / 22 | 6 min 29 s | 7 min 39 s |
| Stoker | 8 / 9 / 10 / 11 / 9 / 23 | 6 min 29 s | 7 min 39 s |
| Affineur | 8 / 10 / 10 / 11 / 9 / 22 | 6 min 29 s | 7 min 39 s |
| Scrap Shepherd | 8 / 10 / 10 / 11 / 9 / 22 | 6 min 29 s | 7 min 39 s |
| Underwriter | 8 / 10 / 10 / 11 / 9 / 22 | 6 min 29 s | 7 min 39 s |
| The Half-Drowned | 8 / 10 / 10 / 11 / 9 / 22 | 6 min 29 s | 7 min 39 s |

All ten are within 8 s of each other on paper, and inside 6 to 8 minutes at either Bell length. The likeliest drift is the Notary's and the Underwriter's beat 4, which ask the most of a new player. A class whose measured median drifts more than 30 s from the rest is retuned by adding or removing a wave in one beat, never by cutting a pause.

## 8. Pillar check

| Pillar | How the trials serve it |
|---|---|
| Act now or wait | Every teaching beat is built on one timing choice, named in its **now or wait** line, and the Answer beat makes waiting for the telegraph visibly pay (+1 pop, half-time slot). Two beats reward acting first, so players learn to read the board rather than always hold. |
| Never a generic fireball or slash | Placeholder cards are banned. Every beat is won with the class's own geometry: lamp lines, canal pushes, three-ingredient cooking, turned telegraphs, Knell, the Boiler, wheels, lambs, debts and Corruption. |
| High dopamine | Every beat ends on a loud moment: Supper on four, a monster steaming and stripped, a High Water on three, a parry-proof Flick, a Bloat chain, Overheat, a 14-damage Bowl, a five-lamb Whistle, a doubled bet, a Bloom chain. Retries are instant and never cost earlier beats. |
| Readable telegraphs | Every beat has at most two telegraph shapes on the board, and the stacked lane is the same picture in every trial. |

## 9. What trials leave out

- **Moves.** No beat teaches the class Move. Each Move is available in every beat with its cost on the button, and Night 1 teaches costed Moves in tide 2b (`move_cost` hint).
- **Untaught cards:** Simmer, Rusted Lock Gate, Binding Contract, Countersigned, Change-Ringing, Early Bell, Banked Coals, Aged Rind and Let It In. Players meet them in Night 1 and the Codex.

## 10. Needs from engine

Things a beat needs that are not yet in the docs or data on main:

1. **The trial runner.** `TrialSetData` and `TrialScenarioData` are designed in [onboarding](../onboarding.md) but not built: fixed deck order, one loaded roll per beat, scripted first intents, start state (Tray faces, gauges, lamps, wheels and lambs already placed), opening and mid pause cards, and success counters.
2. **Beat retry and skip.** Restart a beat from its start state on Downed or a Bell limit, keep earlier beats cleared, and offer Skip beat and Skip trial (sections 2 and 3).
3. **The parallel block and spectating.** Training side by side, watching, emotes and voiced enemy heckles are written in open PR 58; main's onboarding still describes separate Drills. Sending a heckle needs a short list of preset lines beside free typing.
4. **Trial arenas.** `ArenaData` for the yard, quay and lane (section 4).
5. **Success counters.** The conditions read counters the fight does not all record yet: knockdowns, pushes into the canal, Bumps by lambs, debts collected, Double or Nothing Force gained, Overheat and Valve hits, kills at Knell 3, Satchel reloads shortened by Resonance, hits on Exposed monsters that would have been guarded, Blanks rerolled, and how many different statuses each monster carries at once. Answers and the +1 already emit `ANSWER_TRIGGERED`.
6. **Bell length.** Core rules 16.1 and `core_rules.tres` say 4 s; the music and Fuse docs say 5 s. The scripts are in Bells and fit 6 to 8 minutes at either length; section 7 gives both.
7. **Rule readings to confirm.** Core rules 5.3 names the main number as the first damage, gauge-damage, push, pull, Ward, Rind or step. Beat 5 assumes Open the Sluice's +1 goes to its push (push 2 knocks down), Whistle's to its lamb run, Adjust the Odds' to its first collection, and that a wheel the Affineur Bowls out of a telegraph counts as moving a hex inside it. The Kitchen Witch's and Bellringer's beat 4 assume Lulled delays an intent that is already live.
8. **Real starter decks.** Starter decks are still padded with placeholder cards, which is why trials use their own decks.
