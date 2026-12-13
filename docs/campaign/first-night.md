# The First Night

Night 1 of the campaign, and the first 20 minutes a new player spends in Bell & Brine. This document has three parts:

1. **[Game feel](#1-game-feel)**: how every hit, card, roll and kill looks and sounds. It applies to every fight, not only Night 1, and builds on the VFX and audio rules in the [art and audio guide](../art-audio-guide.md) (sections 8 and 11).
2. **[Onboarding in Night 1](#2-onboarding)**: how the Night 1 fights practise the game by play, one idea per tide, with short edge hints that can be skipped. The Road at Dusk, each hero's walk from work to the meeting spot that teaches their hero before the night, walked by the whole party in parallel, is in [onboarding](onboarding.md).
3. **[The Night 1 arc](#3-the-night-1-arc)**: the story intro, the canal district map, three fights and a boss, the reward pick between fights, and the hook for Night 2.

Rules and numbers referenced here are in [core rules](../rules/core-rules.md), [elements](../rules/elements.md) and the [class overview](../classes/overview.md). The new enemies and the boss are listed with the reference monsters in core rules sections 9.1 and 16.6; their full behaviour is in section 3.5 below. Every table is laid out so that it maps onto a data resource, one row per entry.

**Goal.** A new player who has never seen the game finishes Night 1 having: read a telegraph and stepped out of it; made an Answer and watched the slot come back at half time; fired a planned Volley; turned a monster's attack onto another monster; paid for a Move on purpose; braced or dodged a Dread attack; and killed a boss with friends or alone. Each of those moments is loud enough to remember.

---

## 1. Game feel

### 1.1 Rules that hold everywhere

- **Feel never touches the simulation.** The host runs the fight at 30 ticks per second and never pauses for an effect. Hit-stop, shake, slow motion and pops are drawn on each player's own screen only. Every clock, telegraph ring and Bell dial keeps running through them.
- **Telegraphs are never hidden.** Telegraphs draw above all effects (art guide section 8). Effects that pass over a telegraph hex draw at 60% opacity there.
- **Screen-level feel belongs to you.** Screen shake, camera punch and full-screen flashes only play on the screen of the player who caused or took the event. Other players' events play on the world at their position, smaller (section 1.10). This is what keeps 6 players readable.
- **Every effect has a sound and a shape.** No event is signalled by colour alone (art guide pillar 4) or by sound alone (subtitled cues in section 1.8).
- **Settings scale it.** Screen shake (0 to 100%), flash reduction and reduced motion (menus, Settings, Video and Accessibility) scale every value below. Reduced motion turns camera punch, slow motion and hit-stop off; pops still play but do not scale above 1×.

### 1.2 Hit-stop

Hit-stop freezes the **sprites and particles** of the units involved for a few frames, so a blow reads as heavy. It is per unit, never global: other units, telegraphs, rings, the HUD and the simulation keep moving.

| Event | Frozen units | Duration (ms) | Seen by |
|---|---|---|---|
| Hit for 1 to 3 damage | none | 0 | everyone |
| Hit for 4 to 5 damage | target | 30 | everyone |
| Hit for 6+ damage, a Proving burst, a Bump of 2+, a skid collision | target and hitter | 50 | everyone |
| A third different status lands on one monster | target | 60 | everyone |
| Volley ×1.75 card (3rd and later) | target and hitter | 60 | everyone |
| Kill of a standard monster (threat 2+) | target | 40 | everyone |
| Kill of an elite | target and killer | 80 | everyone |
| Jackpot | the Tray (HUD) | 80 | the roller |
| Dread intent hits a hero | that hero | 80 | everyone |
| Boss phase break | the boss | 80 | everyone |

- The cap is **80 ms** for any one freeze (art guide section 8: 40 to 80 ms for big moments). Overlapping freezes on one unit take the longest, never the sum.
- A unit can be frozen for at most 120 ms in any 500 ms window. Further hit-stops in that window are skipped, so a fast Volley still reads as three blows rather than one long stall.
- The boss kill is the one longer moment, and it happens after the fight has ended (section 1.9).

### 1.3 Screen shake

These tiers are the art guide's budget (section 8) with the events that trigger them. Shake applies to the world layer only; telegraphs and the HUD never move.

| Tier | Amplitude (px) | Duration (ms) | Triggers (on your own screen) |
|---|---|---|---|
| 0 | 0 | 0 | Any event caused by another player; hits of 1 to 3 damage |
| 1, light | 2 | 80 | Your hit of 4+; you take 1 to 4 damage; your skid collision or Bump |
| 2, heavy | 5 | 150 | You take 5+ damage; your Proving burst; your third status on one monster; your kill of an elite; a Volley ×1.75 you play |
| 3, huge | 8 | 250 | Your Overheat; your Jackpot; a Dread intent or an elite or boss strike hits you; boss phase break (everyone) |

- **Cap:** never more than 10 px or 300 ms. Overlapping shakes take the maximum amplitude and the latest end time, never the sum.
- **Rate limit:** at most one tier 2 or 3 shake starts per 500 ms on one screen. A later one inside that window is lowered to tier 1.
- **Direction:** shakes are directional where there is a source: the first half of the shake moves away from the hitter, then it settles with damped noise. Hits you take shake towards you, so a blow from the left feels like it came from the left.
- **Camera punch:** your own tier 3 events add a 1.04× zoom punch for 120 ms towards the event, then ease back. Never during a Dread countdown on you (it would move the reading of the hexes you need to leave).

### 1.4 Damage numbers

Damage numbers use the damage number scene with its three LabelSettings (art guide section 14), plus the styles below. All are Atkinson Hyperlegible Bold with a 2 px dark keyline, and keep a minimum on-screen size at every zoom (art guide section 7).

| Style | When | Colour | Size at 1× (px) | Extra mark |
|---|---|---|---|---|
| Plain | damage with no element | Bone `#E6E0D2` | 28 | none |
| Element | damage from an element hit | element signature, Bone keyline for Ink, Rust and Ferment | 28 | the element icon before the number |
| Boosted | a hit raised by Corroded, Volley, Duet or an Answer | Brass `#B08D46` | 36 | a small up chevron; Volley hits show "×1.25" or "×1.75" beside it |
| Heal | Milk heal, Simmer, revive | Milk `#FAF6E9` | 26 | a "+" sign; rises half as fast |
| Absorbed | damage taken by Ward, Rind or a Barnacle shell | dim Bone `#8F897C` | 22 | shield, wedge or shell icon, and the absorbed amount in brackets |
| Reflected | Riposte parry or a shell reflect hitting a hero | Hostile red `#E5484D` | 28 | a return arrow pointing at the hero |
| Hurt (you) | damage to your own hero | Hostile red | 34 | your ring mark, and a red edge pulse on the HUD panel |
| Hurt (ally) | damage to another hero | Hostile red | 24 | that player's ring mark |

**Motion:** each number pops from 0.6× to 1.15× and settles at 1× over 120 ms, rises 40 px over 700 ms with ease-out, and fades over the last 200 ms. It drifts 8 px sideways away from the hitter so stacked numbers do not overlap.

**Merging:** hits on one unit within 250 ms of each other add into one number that counts up with a tick per step, and keep the style of the strongest hit (Boosted over Element over Plain). A Volley of three cards therefore reads as one number climbing to its total, with the ×1.75 tag.

### 1.5 Pops: Volley, Duet, layered statuses and big moments

A **pop** is a word or plate that bursts on screen for a moment. Pops escalate: the more a moment matters, the bigger it is, the more it adds, and the higher its sound. All pops use Cinzel at weight 700 (art guide section 13.2).

| Pop | Trigger | Shape | Size at 1× (px) | Life (ms) | Hit-stop | Sound |
|---|---|---|---|---|---|---|
| Answer stamp | a card or Move counted as an Answer | a wax seal reading "½" stamps on the slot's cooldown ring | 48 (HUD) | 600 | none | wax stamp, then a rising chime |
| Duet | second hero's hit within 1.0 s | "DUET" with both players' ring marks either side | 30 | 700 | none | two bells a fifth apart, one per player |
| Volley ×2 | 2nd card of a Volley | round brass plate "×2" on the target (art guide section 8) | 40 | while the window lasts | none | `volley_x2.wav` |
| Volley ×3+ | 3rd and later card | toothed plate "×3", "×4" with Bone rays and Lamp glow | 52 | while the window lasts | 60 ms | `volley_x3.wav` |
| Layered | a third different status lands on one monster | "LAYERED" in Brass over the monster's pip row, each pip flaring in turn | 40 | 900 | 60 ms | one short note per status, rising, then the layer sting |
| Turnabout | a monster's intent damages another monster | "TURNABOUT" in Brass with a curling arrow from the hitter to the victim | 40 | 900 | none | brass ratchet and a crowd "oh" from the city |
| Doubles | two matching faces | "DOUBLES" from the Tray, a brass link between the two faces | 30 | 700 | none | two chimes |
| Jackpot | three matching faces | "JACKPOT" from the Tray, faces flare gold, coins spill from the group frame | 56 | 1200 | 80 ms on the Tray | rising three-note fanfare and coin spill |
| Overheat | Stoker Boiler reaches 10 | "OVERHEAT" in pale grey with steam jets around it | 52 | 900 | 50 ms | whistle into a vent blast |
| Tide turned | last monster of a tide dies | "TIDE TURNED" across the top third of the screen | 44 | 1000 | none | the city Bell, one bright stroke |

**Motion:** every pop scales up to 1.3× and settles at 1× (the pop word rule in art guide section 8); Volley plates keep their own 0.6× to 1.15× to 1× pop. The Answer stamp drops onto the existing half-cooldown notch on the ring (`cooldown_answer_mark.svg`).

**Escalation:** pops caused by one player within 1.5 s form a **chain**. Each pop in a chain is 10% larger than the last and its sting is one semitone higher, up to +30% and +3 semitones. A chain ends 1.5 s after its last pop. So a Volley ×3 that layers a third status and turns a monster's attack (Volley, then Layered, then Turnabout) climbs visibly and audibly, and that climb is the reward for planning it.

**Stacking:** a player sees at most **3 pops of their own** at once, stacked upwards above the target, and at most **2 from other players** at 70% size. A new pop pushes out the oldest of the same owner. Pops never sit over a telegraph hex; they nudge upwards until they clear it.

### 1.6 Card play and slot auto-draw

Playing a card has three beats: **commit, travel, land**. The commit beat plays at once on the player's own screen; travel and land follow the host's result.

| Beat | Time (ms) | What happens |
|---|---|---|
| Commit | 0 to 60 | The card lifts 12 px out of its slot and tilts 6° towards the target. Its category sound plays: paper flick (Arts), wax seal (Rites), leather snap and brass latch (Calls). Socket faces fly from the Tray into the card's sockets (each 80 ms, 30 ms apart) with a click per face. |
| Travel | 60 to 180 | The card shrinks into a streak of its element colour that arcs to the target (Arts), sinks into the ground in a ring of runes (Rites), or unfolds into the summon or object (Calls). |
| Land | 180 | The effect plays, then the damage number. The slot behind it goes dark with the locked-slot shade and its cooldown ring starts (art guide section 13.5). |

- If the host rejects the play (the target died first, or the card was not legal on that tick), the card drops back into its slot with a dull thunk and the faces return to the Tray. Nothing is lost.
- **Answer:** when the play is an Answer, the wax "½" stamp (section 1.5) slams onto the slot's ring as the ring jumps to half full, with a 1-frame Bone flash on the ring. This must be the most satisfying small sound in the game: it is what teaches timing.
- **Drawback paid:** a paid drawback shows its icon flying from the card to where it costs (the jammed slot, the Kicked hero, the spoiled faces) with a short low cut sound. A drawback that cost nothing (section 5.8 of core rules) shows its icon crossing out with a light tick instead, so timing it well also feels good.

**Slot auto-draw** uses the existing drawing effect (burst behind the slot, the card pops from 0.85× to 1.08× and settles, ready outline, ready click; art guide section 13.5). Added to it:

- **Which slot, by ear:** the ready click is pitched by slot position, lowest for slot 1 and a whole tone higher per slot. With practice, players hear which slot came back without looking.
- **Name glance:** the drawn card's name appears above the slot for 600 ms in Bone, then fades, so a player watching the board sees what arrived in peripheral vision.
- **Answer glint:** if the drawn card could Answer a live intent on that hero right now, its ready outline pulses twice in Bone and the click gains a second, higher note.
- **Keepsake return:** a keepsake returning to its slot plays the wax seal settling on top of the frame and the ready click, with no burst. It is familiar, not exciting.

### 1.7 Dice roll juice

| Moment | Look | Sound |
|---|---|---|
| Roll | The dice group frame dips 4 px as its cooldown ends and its dice leap out towards the Tray in an arc, staggered 40 ms apart | A shake rattle in the dice's materials |
| Tumble | Each die tumbles for 0.4 s (art guide section 9), bouncing once on the Tray floor | One landing knock per die, in its material: iron clank, brass ring, copper tap, bone click, moonstone chime, coin spin |
| Settle | Each face snaps upright, pops 1.0× to 1.12× to 1.0× in 100 ms, and its drain ring starts | A soft click per face |
| Force 3 | The three pistons pump once, in turn | A brighter click |
| Rare symbol | The rare icon swings once (the hook casts, the fork rings, the poppet waves, the key turns) | Its own short sound |
| Spring | The coil winds a quarter turn | A short wind-up click |
| Blank | The die stays on its frame with a dashed ring that fills as the rest of the roll is spent | A dull wooden tap |
| Blank rerolls | The waiting die hops and tumbles in place, then its face pops into the Tray | A soft single rattle |
| Doubles | The two matching bright faces slide together and weld with a brass seam into one face; "DOUBLES" pop | Two chimes and a weld hiss |
| Jackpot | The three faces flare gold and weld into one; "JACKPOT" pop; the group frame refills at once with a spinning ratchet | Fanfare and coin spill (section 1.5) |
| Face expires | Its drain ring empties, the face shrinks and drifts down like ash | Faint paper rustle (only if no louder sound is playing) |

### 1.8 Telegraph readability checklist

Every monster intent, summon intent and boss attack must pass this list before it ships. The anchors, colours and patterns are in the art guide (sections 4.2 and 8) and core rules section 6.

| # | Check | Pass when |
|---|---|---|
| 1 | **Shape** | The hexes it will hit are drawn as hexes, every one of them, with a bright outline. Cones, lines, flowers and rings are recognisable as a flat outline in greyscale. |
| 2 | **Anchor by pattern** | Aimed: diagonal hatch plus a tether to the monster. Marked: a rune sigil per hex, no tether. Summon: dotted outline. Dread: the triple band, inward teeth and skull badge. The pattern alone tells them apart with colour removed. |
| 3 | **Colour** | Uses only its anchor's signal colour (Aimed orange, Marked violet, Signal teal) and Bone or Ink for Dread bands. No new colour without rerunning the colour check (art guide section 4.4). |
| 4 | **Damage and push** | The damage number sits on the hex nearest the monster; a push arrow shows direction and hexes. Overlapping intents show one summed badge ("5+4") on each shared hex. |
| 5 | **Order** | An order-number badge, and, where intents chain (one pushes a unit into another's area), the badge of the later one shows a small link icon. |
| 6 | **Countdown** | A ring on the badge fills towards resolution; Slow intents show a second outer ring, Snap intents a jagged ring. In the final 1 s the hexes pulse. The Bell dial shows the time to the next Bell. |
| 7 | **Audio cue** | A declare sound positioned at the monster; the rising tick in the final 1 s; Dread adds the low drum on declare and in the final 1 s. The final-1-s cue for an intent covering your hero plays louder and centred, so you can hear that it is yours. |
| 8 | **Subtitle** | With subtitles on, an intent covering your hero shows a caption at the screen edge naming the monster and the time left ("Lamprey, 1 s"), and an off-screen arrow points to it (art guide section 7). |
| 9 | **Friendly-fire warning** | While aiming, every ally in the card's area has the Hostile red double outline and the damage they would take; a card that hits an ally needs a second press or a hold (Settings, Controls, hold-to-confirm), and the cursor shows a red cross-hatch. Self-damage (Recoil, Kick into a telegraph, a Bloat burst next to you) shows the same way on your own hero. |
| 10 | **Enemy-on-enemy hint** | A monster standing in another monster's intent shows a small Brass curling arrow on its hex: "this will hit it". When a push, rotation or skid would move an intent onto a monster, the preview draws the new hexes and the arrow before the player commits. |
| 11 | **Zoom** | All of the above read at 0.6× zoom: outlines stay 2 to 3 px on screen, icons keep their size. |
| 12 | **Clutter** | With 6 heroes and the monster cap on the board, no hero is covered by more than 3 live intents at Fathom 0 (core rules section 11), and each of their hexes still shows a distinct outline. |
| 13 | **No juice on top** | No pop, number or effect is drawn over a live telegraph hex at more than 60% opacity, and none hides a badge. |

### 1.9 Kills and the room-clear payoff

**Kills, by tier:**

| Tier | Look | Sound | Hit-stop and shake |
|---|---|---|---|
| Fodder (threat 1) | A burst of brine droplets; the body slumps and sinks into the cobbles in 300 ms | Wet pop | none; tier 1 shake for the killer only if the kill was a 4+ hit |
| Standard (threat 2 to 4) | Element-coloured burst; the body falls, then dissolves into canal water that runs off towards the nearest canal hex | Heavy splash and a low gurgle | 40 ms; tier 1 for the killer |
| Elite | The body staggers for 200 ms, glowing at the joints, then collapses; a ring of water and light washes outwards over 3 hexes | Deep gurgle, a bell-like ring | 80 ms; tier 2 for the killer |
| Corrupted citizen (Drowned Citizen, Toll-Taker) | Black water runs out of them, they drop to their knees as a person, and a ghostly outline of a city worker sits up and walks away in Bone | A long breath out, a distant door closing | as standard |

- **Corrupted citizens are saved, not killed.** Beating one knocks the canal out of them: the body sinks as water and a faint figure of the person walks off towards the nearest building. The night summary counts them as "citizens brought home".
- **A kill by another monster** (a Turnabout kill) gets the Turnabout pop plus the kill effect, and every hero hears the city crowd's "oh".
- **Last monster of a tide:** "TIDE TURNED" (section 1.5); Wellsprings that will not be used again stop bubbling with a soft plop each.

**Room clear** (the fight is won). The simulation has ended, so feel can take longer here:

| Step | Time (s) | What happens |
|---|---|---|
| 1 | 0.0 to 0.6 | The final kill plays at 0.5× speed on every screen; each camera eases 1.08× towards it. Music drops to the ambience layer. |
| 2 | 0.6 to 1.2 | The city's Bell rings a full major chord, not the fight toll. The defended building's windows light, and the gas lamps around the arena relight one by one outwards from it. |
| 3 | 1.2 to 2.4 | Saved citizens step out of their doorways; the canal settles flat and the fog thins. Each hero plays their class's victory idle (Stoker leans on the shovel; Kitchen Witch tastes from the ladle). |
| 4 | 2.4 to 4.0 | Stat chips fly in from each hero's HUD panel: time, Answers, Volleys, Turnabouts, statuses layered, and one **best moment** ("Volley ×1.75 for 14", "Turned the Lamprey into two Spawnlings"). Any player can press Continue from 1.2 s on; the host's Continue moves everyone on. |

The best moment is chosen from the fight's events by a fixed priority: largest Volley total, then the longest chain (section 1.5), then the biggest Turnabout, then the most statuses on one monster, then the most HP saved by one Answer.

### 1.10 Sound layering and priority

Every sound sits on one of five priority layers. Higher layers duck lower ones and are never cut by voice limits.

| Layer | Contents | Ducking | Voice limit |
|---|---|---|---|
| 1, Warning | The Bell toll, the Gloam toll (3 dB under the Bell toll), the final-1-s tick for intents on your hero, the Dread drum, Stagger, your HP below 25% heartbeat | Ducks layers 3 to 5 by 4 dB for 300 ms | never cut |
| 2, You | Your card plays, Answer stamp, ready clicks, dice, your hits and pops, your Move | Ducks layers 4 and 5 by 2 dB | 8 voices |
| 3, Threats | Monster declares, strikes on you, guard parries and reflects on you, intent ticks not on you (quieter) | none | 6 voices |
| 4, Party | Other players' cards, hits, dice and pops, positioned by where they are relative to your camera, 6 dB quieter than your own | none | 8 voices shared by all other players |
| 5, Bed | Music, city and canal ambience, distant monster sounds | none | music stems plus 4 ambience voices |

- **Layering per hit:** every hit sound has a transient (the attack, under 30 ms), a body (the material or element, 100 to 300 ms) and a tail (room and water, up to 800 ms). When more than 6 hits play inside 250 ms, extra hits keep only their transient.
- **Same sound repeats:** the same sample may not start again within 50 ms; inside 250 ms each repeat is 1.5 dB quieter and pitched up to 50 cents at random.
- **Music:** the adaptive layers in art guide section 11. A Dread declare ducks music by 6 dB for 500 ms. A boss phase break cuts the music to the ambience layer for 1 Bell, then the next phase's layer starts on the downbeat of the Bell.
- **The Bell is sacred:** nothing is louder than the Bell toll, and no effect masks the final-1-s tick of an intent on you.

### 1.11 Readability cap for 6 players

The caps below are per screen, so each of six players always sees a readable fight.

| Item | Cap per screen | When over the cap |
|---|---|---|
| Screen shake | own events only; 1 tier 2+ per 500 ms; max 10 px, 300 ms | lowered to tier 1, or skipped |
| Hit-stop | per unit only, max 80 ms, max 120 ms per unit per 500 ms | skipped |
| Pops | 3 own plus 2 others' (others at 70% size) | oldest of the same owner leaves first |
| Damage numbers | 12 at once | others' numbers of 1 to 2 are dropped first, then merged into the nearest number on the same unit |
| Full-screen flashes | own events only, under 3 per second (art guide section 8) | skipped |
| Particles | 600 live particles | others' effects lose particles first, down to 30% |
| Others' effects | drawn at 70% scale and 80% opacity | always |
| Effects over a telegraph hex | 60% opacity | always |
| Sounds | voice limits in section 1.10 | lowest layer cut first |

### 1.12 Pillar check

| Pillar | How game feel serves it | Risk | Guard |
|---|---|---|---|
| High dopamine | Escalating chains, the Answer stamp, pitched ready clicks, Jackpot and Tide turned, the room-clear relight | Juice drowning the board | Caps in section 1.11; screen-level feel only for your own events |
| Skill over spamming | The loudest, rarest pops (Volley ×3, chains, Turnabout, Answer stamp, a drawback crossed out) all come from planned play; spamming makes small, separate pops and the low "drawback paid" cut | Spam still shows lots of small numbers | Merged numbers make a planned Volley read as one big climbing total, three separate jabs as three small ones |
| Readable telegraphs | Telegraphs stay above juice, never shake, keep their size at every zoom, and have their own top-priority sounds | A busy hit hiding a badge | Checklist items 12 and 13 |
| Co-op 1 to 6 | Other players' moments are visible but smaller, positioned in sound, and Duet and Turnabout pops show both players | 6 players' pops at once | 2 others' pops at a time, at 70% size |

---

## 2. Onboarding

### 2.1 Principles

Night 1 is the second onboarding layer, after the Road at Dusk ([onboarding](onboarding.md)). Fights here are real time and never pause to explain, so the help is edge hints of a few words, and only for ideas the profile has not already shown it knows (`lessons_done`, shared with the roads). A player who has walked their hero's road plays Night 1 with few hints: Out the Door already taught reading a telegraph, the Bell, Answers and friendly fire.

- **Learn by doing, one idea per tide.** Every Night 1 fight is split into **tides** (waves). Each tide's enemy mix, on that node's arena, makes one idea the obvious way to win, and the game shows a hint only when the player is about to need it or has just missed it. There are no tutorial screens and no pauses.
- **Reward the right play, rather than punish the wrong one.** Players learn timing because Answers, Volleys and Turnabouts look and feel great (section 1), not because spamming loses. Night 1 runs at Fathom 0 with no Leviathan Surge, and its fights are smaller than the standard encounter, so a player who fires every card the moment it is ready still wins most fights. Some classes can do so all night (the Kitchen Witch's Butter Glide escapes every Dread area); the lessons hold for them because they are about earning more, not surviving.
- **Short hints that retire.** A hint is at most 8 words, sits at the edge of the screen with a pointer to what it means, and never covers a telegraph. Each hint retires for good once the player has done the thing it teaches, so a quick learner sees almost none.
- **Skippable at every level.** Settings, Gameplay has **Hints: All, New only (default), Off**. Holding the Codex key (F1, or Select) on a hint opens its Codex entry; tapping it dismisses it. A profile that has cleared Night 1 is offered **Skip lessons** in the lobby, which plays Night 1 with the standard tide mixes and no lesson hints.
- **Co-op aware.** Hints are per player and local: each player sees only the hints their profile still needs, in their own view. Party lessons (friendly fire, Duets) need at least two heroes and show only then. Solo players learn friendly fire through their own drawbacks and bursts (tide 3a).
- **Class lessons.** Each class has one class lesson (tide 3b) taught by its own hints, so a party of mixed classes each learns their own trick in the same tide. The Stoker's and the Kitchen Witch's lessons are written here; every other class adds its own as data.

### 2.2 The lesson map

| Fight | Tide | Idea | The play that teaches it | Retires when |
|---|---|---|---|---|
| 1, Lamp Quay | 1a | **Read the telegraph** | Spawnlings declare one-hex bites; step out or hit first | the player leaves or kills before 2 intents land |
| 1, Lamp Quay | 1b | **Answers** | A Drowned Citizen's line on you; kill it, push it, or Lull it, and the slot comes back at half time | 2 Answers made |
| 2, Brewer's Steps | 2a | **Act now or wait** | Brinebloats swell each Bell; pop one now beside you for a small burst, or wait until it drifts into the Spawnlings and pop it for a big one; batch 3 cards into a Volley | 1 Volley of 3 cards, or a Bloat burst that hits 2+ monsters |
| 2, Brewer's Steps | 2b | **Moves cost something** | Choir Singer clusters and Lamprey lines by the canal edge force a Move; the Move's cost shows on the button | 2 Moves that leave a telegraph |
| 3, Tallow Lock | 3a | **Everything hits everything** | Toll-Takers' long lines cross the Spawnlings; let them hit each other, turn them; and see your own area outline your friends | 1 Turnabout |
| 3, Tallow Lock | 3b | **Your class trick** | Kitchen Witch: butter the only lane and make a Toll-Taker skid. Stoker: walk into a bite on purpose and Blow the Valve | the class lesson's condition (section 2.4) |
| Boss, Sunken Steps | Phase 1 | Reading a big shape | Old Gloam's Toll Ring is safe in its middle | none: no hint, the shape teaches it |
| Boss, Sunken Steps | Phase break 1 | **Dread** | The first Dread of the night: brace with Ward, Answer it, or leave its 2-hex area | Brace, Answer or leave once |

The tides run in this order, so each idea builds on the last: reading a telegraph comes before answering it; Answers before the choice of when to act; Moves before butter and before Dread.

### 2.3 Hints

A hint is data: one `HintData` resource per row. **Trigger** is the battle event that can show it; **condition** must also hold; **retire** ends it for that profile for good. A hint is shown at most `max_shows` times per profile, never twice in one Bell, and at most one hint is on screen per player at once (a newer hint waits until the current one fades, 6 s, or retires).

| id | Lesson | Trigger | Condition | Text (8 words max) | Points at | Retire | Max shows |
|---|---|---|---|---|---|---|---|
| `read_telegraph` | 1a | intent declared | covers your hero; first of the fight | "Orange hexes are hit on the Bell." | the intent's badge | you leave or kill before it lands, twice | 3 |
| `bell_dial` | 1a | intent lands on you | you took damage | "Enemies act when the Bell rings." | the Bell dial | `read_telegraph` retires | 2 |
| `answer_preview` | 1b | aiming | the card would be an Answer | "Answer: this slot returns twice as fast." | the ½ mark on the aim preview | 2 Answers | 3 |
| `keep_one` | 1b, 2a | intent lands on you | every hand slot was locked when it was declared | "Keep a card ready for the Bell." | the hand | coverage of 3 Bells in a row | 3 |
| `volley_ready` | 2a | 3 Arts or Calls ready | a monster is in reach of all three | "Three ready: fire together for a Volley." | the hand | 1 Volley of 3 | 3 |
| `bloat_grows` | 2a | Brinebloat Proving reaches 4 | a hero is adjacent to it | "It grows. Pop it among monsters." | the Bloat | a Bloat burst hits 2+ monsters | 2 |
| `move_cost` | 2b | intent declared | covers your hero, the Move is ready, no card would Answer it | "Moving costs this. Spend it to escape." | the Move button and its cost icon | 2 Moves that leave a telegraph | 3 |
| `turnabout` | 3a | intent declared | a monster stands in another monster's intent | "Their attacks hit each other too." | the curling arrow | 1 Turnabout | 3 |
| `friendly_fire` | 3a | aiming | an ally is outlined red | "Red outline: this hits your friend." | the ally | 3 aims that end without hitting an ally | 2 |
| `self_fire` | 3a (solo) | aiming | a drawback or burst would hurt you | "Red on you: this hurts you." | your hero | 3 such aims cancelled or timed so they cost nothing | 2 |
| `butter_lane` | 3b, Kitchen Witch | Butter Glide ready | a Toll-Taker must cross 1 hex to reach you | "Butter the lane. They skid, you glide." | the lane hex | a monster skid collision | 3 |
| `boiler_bait` | 3b, Stoker | intent declared | it covers you; Boiler 6 or less | "Take it. Your Boiler loves the hurt." | the Boiler gauge | Blow the Valve hits 2+ monsters | 3 |
| `dread` | boss | Dread intent declared | it covers your hero | "Skull: brace with 4 Ward, or get out." | the skull badge | a brace, an Answer or a leave | 3 |

**Reactive hints** show once, after a costly mistake, in any fight of any night, unless hints are off:

| id | Trigger | Text | Points at |
|---|---|---|---|
| `riposte` | your card is parried | "Crossed blades bounce hits. Move it instead." | the guard icon |
| `barnacle` | a shell reflects 1 | "Shells: hit 4+ at once to crack." | the shell number |
| `dead_face` | a face expires while a card that could take it was ready | "Faces fade. Click one to use it on its own." | the faded face's basic-use icon |
| `jam_paid` | a Jam locks a ready slot | "Jam costs nothing on a locked slot." | the jammed slot |
| `kick_paid` | a Kick lands you in a telegraph | "Check where the Kick lands you." | the landing hex |
| `stagger` | you are Staggered | "Staggered: everything slowed 2 s." | your hand |

### 2.4 Class lessons (tide 3b)

| Class | Lesson | Arena feature | Hint chain | Retire |
|---|---|---|---|---|
| Kitchen Witch | Butter is your road and their ice | A 1-hex lane between the lock's canal and the lock-house wall, which the Toll-Takers must cross to reach the party | `butter_lane` when the Toll-Takers approach; on a skid, the curling arrow shows the re-aimed line | a skid collision, or a skid that re-aims a line onto a monster |
| Stoker | Getting hit is fuel | Spawnlings and a Drowned Citizen packed in the lock's dry basin, so 3+ monsters stand adjacent to one hex | `boiler_bait` on a bite that covers the Stoker; at Boiler 4+ the Blow the Valve slot pulses in Bone while 2+ monsters are adjacent | Blow the Valve hits 2+ monsters |

A class with no lesson written plays tide 3b as a normal tide.

### 2.5 Pillar check

| Pillar | How onboarding serves it | Risk | Guard |
|---|---|---|---|
| High dopamine | Every lesson ends in a loud success (Answer stamp, Volley ×3, Bloat chain, Turnabout, skid, Valve); hints retire the moment you succeed | Lessons feel like homework | One idea per tide, at most 8 words, never a pause |
| Skill over spamming | Each lesson pays the planner more (half cooldowns, ×1.75, bigger bursts, Turnabout faces) | Spam still wins Night 1, and the per-card simulation does not yet show firing on ready losing for every class at Fathom 1 (the Kitchen Witch's Butter Glide escapes every Dread area) | Onboarding never relies on spam losing: every lesson is a bigger reward for the planned play, so it holds whatever the anti-spam tuning becomes. Telemetry checks lesson success rates (section 3.9) |
| Readable telegraphs | Tide 1a is a single shape on a quiet board; each tide adds one new shape | Too much new on the board at once | Each tide introduces at most one new monster |
| Co-op 1 to 6 | Hints are local; party lessons wait for a party; class lessons run side by side | A veteran waiting on a new player | Hints never pause; Skip lessons for veterans; per-player hint settings |

---

## 3. The Night 1 arc

### 3.1 Story intro

The intro plays after the lobby and before the map: five painted panels with captions, about 45 s, turned by the party's vote ([story pages](../ui/menus.md#story-pages)), with subtitles always on. Panels pan slowly; the Bell tolls on a 5 s rhythm under the music throughout.

| Panel | Picture | Caption |
|---|---|---|
| 1 | Lockhaven at dusk from the bell tower: locks, chimneys, gas lamps coming on along the canals | "Lockhaven runs on salt, steam and cheese. And on the Bell." |
| 2 | The great Bell in its tower, its keeper winding the clockwork that strikes it | "Every five seconds it rings. Every five seconds, the city is still ours." |
| 3 | Night on a quay: the canal surface bulges; wet, jointed shapes crawl up the steps | "At night, things climb out of the canals. They come between the strokes." |
| 4 | A lock-toll collector in his booth, black water running from his eyes, still counting coins | "They call to us. Some of us answer. We bring those ones home." |
| 5 | The heroes on a bridge, lamps lit, tools in hand: the starter classes chosen in the lobby | "Tonight the Bell in the Tallow Reach rang wrong. Go and find out why." |

Panel 5 is assembled from the party's chosen classes (each class supplies one painted pose), so every party sees itself. When anyone in the party has a road to walk, panels 1 to 4 play before the roads and panel 5 plays when the whole party has arrived on the bridge, the First Night's meeting spot ([onboarding](onboarding.md#3-together-on-the-road)).

### 3.2 The Tallow Reach: the map

Night 1 takes place in the **Tallow Reach**, the old candle-makers' canal district. The campaign map shows it as a hand-drawn chart with the canal in Deep teal, four nodes joined by a lamplit route, and the Sunken Steps at the end, where a dark ring in the water marks the wrong Bell.

```mermaid
flowchart LR
  Q[1. Lamp Quay] --> B[2. Brewer's Steps]
  B --> W[Workshop: the Chandlery]
  W --> T[3. Tallow Lock]
  T --> S[Boss: the Sunken Steps]
```

| Node | Arena | Building defended | Threat (% of standard) | Tides | Target length, solo | Target length, 4 players |
|---|---|---|---|---|---|---|
| 1. Lamp Quay | `tallow_quay` (small, 1 canal edge, 1 Wellspring) | the Lamp-house | 50% | 1a, 1b | 40 to 55 s | 50 to 65 s |
| 2. Brewer's Steps | `brewers_steps` (small, a canal across the middle with one bridge, 2 Wellsprings) | the Brewhouse | 75% | 2a, 2b | 55 to 70 s | 65 to 80 s |
| Workshop: the Chandlery | none | none | none | none | about 60 s | about 60 s |
| 3. Tallow Lock | `tallow_lock` (medium, lock gates as walls, a dry lock basin, a 1-hex lane by the lock-house) | the Lock-house | 100% | 3a, 3b | 60 to 75 s | 70 to 90 s |
| Boss: the Sunken Steps | `sunken_steps` (medium, a round canal basin in the middle with the boss's Wellspring and steps around it; every basin hex is next to a street step) | the Chapel of the Bell | boss plus 50% adds | 3 phases | 100 to 130 s | 110 to 140 s |

- The route is fixed in Night 1, so every player meets the lessons in order. Later nights branch.
- **Threat** on a node is the share of the standard budget (core rules section 11) that the tide table is written against. The fight uses each tide's authored counts, scaled by the party threat multiplier and Fathom, and does not fill them up to that budget.
- Each fight arena defends its building as 3 hexes on the north rim, behind the hero spawns. Lamp Quay and Brewer's Steps: (0, −4), (1, −4), (2, −4). Tallow Lock: (0, −5), (1, −5), (2, −5). The Sunken Steps: (0, −6), (1, −6), (2, −6).
- The Tallow Lock gate is a wall along r = 0 from q = −5 to q = 5 except the street hex (0, 0). That hex is the 1-hex lane. South of the gate the dry basin is street: one street hex there has at least three adjacent monster spawns that are also street. Toll-Takers cannot stand on water, so the cut they cross is that street graph.
- A lost fight can be retried at once (core rules section 10); after a loss the lobby offers Steady Clock or Gentle Fire for the retry, with their reward change shown.

**Timeline of a first Night 1** (a new player, solo or in a small party). A first road adds about 9 minutes between the story intro's fourth and fifth panels ([onboarding](onboarding.md)); the timeline leaves it out:

| Minute | What happens |
|---|---|
| 0:00 to 1:30 | Title, Play, Campaign, slot, lobby and class select |
| 1:30 to 2:15 | Story intro |
| 2:15 to 2:45 | Map, Deck view |
| 2:45 to 4:15 | Fight 1, room clear, reward (cards only) |
| 4:15 to 6:15 | Fight 2, room clear, reward (cards or dice) |
| 6:15 to 7:30 | Workshop at the Chandlery |
| 7:30 to 9:45 | Fight 3, room clear, reward (cards, dice or relic) |
| 9:45 to 10:15 | Boss approach: one painted panel and the wrong Bell's toll |
| 10:15 to 13:00 | Boss fight |
| 13:00 to 14:30 | Outro and the Night 2 hook |
| 14:30 to 15:30 | Night summary, Renown, unlocks |

That is about 15 minutes with no losses. A new player who loses one fight and retries, reads a few Codex entries and plays at Steady Clock lands near 20 minutes.

### 3.3 Fights and tides

Each tide is one data row: its monsters at 1 player and Fathom 0, how that wave starts, and what it is there to teach. Counts scale by the party threat multiplier and Fathom. A map node's tides are waves of one fight, in table order. A wave starts when the previous wave has at most 1 of its own monsters left (on the board, queued, or bubbling) and that count is already below the wave's roster, or after `max_bells` from the Bell that wave surfaced, whichever comes first. `max_bells` of 0 is no bell cap. The check runs at the end of a Bell, after monsters act and before wellsprings bubble. The next wave is shuffled with the fight RNG and queued ahead of leftovers. Its opening share, the same 35% as Bell 0, is due on the following Bell, so this Bell is the **breather** and those wellsprings bubble. One monster bubbles per active well; a monster that does not fit waits. Leftovers stay and keep fighting. The fight ends when every wave is defeated, the heroes fall, or the battle times out. Clearing the node saves its building. The boss is one wave.

| Fight | Tide | Monsters at 1 player | Threat | Start | max_bells | New on the board | Lesson |
|---|---|---|---|---|---|---|---|
| 1 | 1a | 4 Spawnlings | 4 | Bell 0: 2 present. One surfaces at Bell 1 and one at Bell 7 | 6 | Spawnling | Read the telegraph |
| 1 | 1b | 2 Drowned Citizens, 3 Spawnlings | 7 | Opening share bubbles on the breather; the rest queue from the next Bell | 8 | Drowned Citizen | Answers |
| 2 | 2a | 3 Brinebloats, 5 Spawnlings | 8 | Opening share bubbles on the breather; the rest queue from the next Bell | 8 | Brinebloat | Act now or wait |
| 2 | 2b | 1 Lamprey, 1 Choir Singer, 1 Drowned Citizen | 8 | Opening share bubbles on the breather; the rest queue from the next Bell | 8 | Lamprey, Choir Singer | Moves cost something |
| 3 | 3a | 3 Toll-Takers, 5 Spawnlings | 11 | Opening share bubbles on the breather; the rest queue from the next Bell | 8 | Toll-Taker | Everything hits everything |
| 3 | 3b | 2 Toll-Takers, 1 Lamprey, 1 Drowned Citizen, 3 Spawnlings | 12 | Opening share bubbles on the breather; the rest queue from the next Bell | 10 | none | Class trick |
| Boss | 1 to 3 | Old Gloam plus adds (section 3.5) | boss + 50% | see 3.5 | none | Old Gloam | Dread, phases |

- At 2 or more players the tides scale by the threat multiplier (core rules section 11) and keep their proportions. Night 1 adds no elites outside the boss fight, whatever the party size, so each new monster is met on its own.
- No tide puts more than 3 live intents on one hero at once (the readability rule, core rules section 11); a monster that would break it waits one Bell before declaring.
- The Dredger and the Bell-Jar Abbess do not appear in Night 1. They arrive from Night 2.

### 3.4 New enemies

Two monsters, both built from intent fields. Brinebloat uses `EnemyData.start_statuses` (statuses with stacks the monster spawns with). The table gives each one's basic attack; their routines (Nibble and Belch, Collect the Toll, Final Demand and Lamp Sweep) are in the [monster roster](../rules/monsters.md#3-night-1-monsters), with every other Night 1 monster's.

| Monster | Family | HP | Threat | Move | Intent | Guard | Other |
|---|---|---|---|---|---|---|---|
| **Brinebloat** | Canal-born, small | 6 | 1 | 1 | Aimed, 1 adjacent hex, 2 damage | none | Spawns with Proving 2 (it grows +1 each Bell to 6 and bursts on death for its stacks on every adjacent unit, as Proving always does) |
| **Toll-Taker** | Corrupted citizen (not Canal-born) | 8 | 2 | 1 | Aimed, line of 4, 4 damage, push 1 | none | Its line hits every unit in it, monsters included |

**Brinebloat.** *A drowned thing swollen with canal gas and something that is still fermenting. It wobbles towards warmth.* It is the timing lesson in one body: killed at once it bursts for 2 on whatever is next to it, often you; left alone it swells to 6 and becomes a bomb you can steer into its friends with a push, a skid or a Turnabout. Its Proving stacks sit beside any other status, so a party that Curdles it in place and Salts its neighbours learns layering on it too. It is Canal-born, so a push into the canal lets it swim; the burst lands on whoever is standing next to it when it dies.

**Toll-Taker.** *Collected the toll at the Tallow Lock for thirty years. Still does. The fee has gone up.* A hunched man in a sodden coat with a long brass toll-pole, coins dripping from his pockets. His line of 4 is the longest Aimed shape on Night 1 and he walks slowly, so his line nearly always passes through other monsters: the natural teacher for Turnabouts. He has no guard, so hitting him is never wrong; turning him is just better. Beating him brings him home (section 1.9).

### 3.5 Boss: Old Gloam, the Sunken Bell

*Lockhaven's first bell cracked in the great frost and was sunk in the Tallow Reach two hundred years ago. Something has grown inside it, and tonight it wants to be rung.*

Old Gloam is a barnacled bronze bell the size of a cottage, hanging from a knot of tentacles that rise out of the basin at the Sunken Steps. Its clapper is a drowned bell-ringer, still holding the rope. Through a split in its bronze flank shows its **heart**: a smaller cracked bell with its own clapper, which rings the Gloam Bell. It is Canal-born and takes one hex (its sprite spans the hex and leans over its neighbours, with one footprint marker, art guide section 7).

**Base numbers** (1 player, Fathom 0): **90 HP**, scaled by the elite and boss HP rule (× (0.5 + 0.5p)) and by Fathom. **p** is the number of players alive when the fight starts. Move 1 along the basin's canal hexes. Adds are the 1-player list below, repeated once per player. That list spends 50% of the 1-player threat (11 at Fathom 0). Fathom scales that 1-player threat before the list is built. The party threat curve does not. At most **4 + 4p** adds are alive at once; the rest stay queued until one dies. Adds other than the boss have +0 / 0 / 150 / 300 / 350 / 400% HP for 1 to 6 players.

| p | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| Boss HP (Fathom 0) | 90 | 135 | 180 | 225 | 270 | 315 |
| Spawnlings | 5 | 10 | 15 | 20 | 25 | 30 |
| Toll-Takers | 1 | 2 | 3 | 4 | 5 | 6 |
| Brinebloats | 2 | 4 | 6 | 8 | 10 | 12 |
| Adds alive at once | 8 | 12 | 16 | 20 | 24 | 28 |
| Toll Ring rings | 1 | 2 | 2 | 3 | 3 | 4 |
| Heroes each Clapper Swing hits | 1 | 1 | 2 | 2 | 3 | 3 |
| Adds each toll spawns | 1 | 2 | 4 | 7 | 8 | 10 |
| Add HP | +0% | +0% | +150% | +300% | +350% | +400% |
| Add attention, Bells sooner | 0 | 0 | 1 | 1 | 2 | 2 |

A **Toll Ring** is that many concentric rings around a safe centre, placed within 4 to cover the most heroes. The first ring is the 6 hexes around the centre; each further ring is the next hexes out. Every ring deals 4 damage (5 in the Last Peal). **Hush** is the centre hex alone, 6 damage (7 in the Last Peal). Each **Clapper Swing** hits ceil(p/2) heroes. Each chosen hero takes an aimed line of 3, 5 damage, push 2. **Backswing** is one line behind the bell, 4 damage, push 2. A Toll Ring or Clapper Swing that catches 2 or more heroes spawns one extra Spawnling, one add for that hit, still inside the cap of 4 + 4p. Each surfacing brings 1, 2, 4, 7, 8 or 10 adds for 1 to 6 players. An add reaches its attention threshold floor((p − 1) / 2) Bells sooner than it does at 1 player.

**Routines.** Each phase plays two routines in a fixed order, opening with the same one at every phase break, and the boss bar names each routine as it starts: Clapper Drill and Muffled Toll, then Undertoll and Verdigris Swing, then Last Peal and Knell. Their steps, tells and the safe-centre Hush are in the [monster roster](../rules/monsters.md#old-gloam-the-sunken-bell-night-1). The big hit of each Gloam toll (the Muffled Hush, the Undertoll, the Last Peal Hush, and the Knell's two hits of 5) warns for 70% of its normal telegraph and resolves on that tick.

**The Gloam Bell.** Old Gloam rings its own cracked bell off the city's beat. From its first Bell until it dies, it tolls every **8/3 of a Bell** (10.67 s), the first toll 0.5 Bell (2.0 s) after that first Bell, in every phase alike. Each toll is an extra monster turn: due intents resolve, then monsters move and declare, so the boss and its adds sometimes act again 2.0 s after a Bell, or a moment before or after one. The tolls fall 2.0 s after a Bell, 0.67 s after a Bell and 0.67 s before a Bell, then the 8-Bell (32 s) pattern repeats; no toll is ever closer than 0.67 s to a game Bell. A toll is monster-only: it does not tick bleed-out, statuses, passives, Fuse countdowns or any cooldown, and every intent still gets at least 0.5 Bell (2.0 s) of warning. The full rule and its timing maths are in [core rules section 2.3](../rules/core-rules.md#23-off-sync-bells-the-gloam-bell).

| Gloam Bell cue | What the party sees and hears |
|---|---|
| Bell heart | The clapper inside Old Gloam's heart swings like a pendulum from one rim to the other, one swing per Gloam period (8/3 Bell), and rings as it strikes the rim. It still moves at about 75% of its peak speed when it strikes, so the moment of each toll is easy to read from the swing alone. The angles, curve and files are in the [HUD doc](../ui/hud.md#gloam-clapper) |
| Off screen | While Old Gloam is off your screen, a small clapper icon beside the Bell bar swings in time with the heart. Nothing shows a number or countdown for the Gloam Bell |
| Toll | A cracked, off-key toll, a quarter-tone flat of the city Bell and drier, so the two are never confused |
| Boss | Old Gloam's bell lurches and a ring of green-black water spreads from its hex as it tolls |

**Phases.** Phase thresholds are notches on the boss HP bar, each with the next phase's icon, so the party sees where the fight will change before it does. Crossing a notch is a **phase break**: Old Gloam's live intent is cancelled, it plays its break, and it declares the phase's opening intent at once. Damage past a notch is kept (no damage is lost), but every phase break plays in order, even when one Volley crosses two notches.

| Phase | HP | Attacks (played through the phase's routines) | Snap | Guard | Adds |
|---|---|---|---|---|---|
| 1, Muffled | 100% to 65% | **Clapper Swing**: aimed line of 3, 5 damage, push 2, hitting ceil(p/2) heroes. **Toll Ring**: the concentric rings in the table above, 4 damage on every ring. **Backswing**: one line of 3 behind it, 4 damage, push 2. **Hush**: the Toll Ring's centre, 6 damage | none | none | 4×p Spawnlings, 1 / 2 / 4 / 7 / 8 / 10 at a time every 3rd Bell (Bells 3, 6, 9...) until spent |
| 2, Cracked | 65% to 30% | **Undertoll**: Slow **Dread** marked 7-hex flower centred on a hero within 4, 9 damage. **Backwash**: ring of 12 around the Undertoll's centre, 3 damage, push 1 outward. **Clapper Swing** | none | Barnacle 6 (verdigris), gained at the break | p Toll-Takers, 2p Brinebloats, and p Spawnlings, surfacing over 4 Bells |
| 3, Last Peal | 30% to 0% | **Toll Ring** (5 damage on each ring), **Hush** (7 damage), **Clapper Swing** and **Backswing** | **Clapper Snap**: aimed adjacent hex, 6 damage, at most once every 3 Bells | Riposte at the Bell after its Snap (as the Abbess) | none; Wellsprings close |

| Phase break | Look and sound | Opening intent |
|---|---|---|
| Into phase 2, at 65% | The bell cracks with a deafening off-key toll; verdigris spreads over it as a shell; the basin water rises one step; music cuts to ambience for 1 Bell; tier 3 shake for everyone; 80 ms hit-stop on the boss | The Undertoll routine; its Undertoll goes on the hero with the highest HP (the first Dread of the night) |
| Into phase 3, at 30% | The tentacles haul the bell half out of the water; its drowned ringer opens its eyes; every remaining Wellspring seals with a gulp; the Gloam Bell's toll gains a shrill overtone (its period does not change) and the music's high-intensity layer starts on the next Bell | The Last Peal routine; its Toll Ring at 5 damage is centred to cover the most heroes |

- **Readability:** one live intent at a time (core rules section 6.1); the Undertoll obeys "at most one Dread per hero"; the Toll Ring's safe centre hex is drawn with a Bone ring and no hatch, so the safe spot reads as clearly as the danger.
- **Unease, not surprise:** the Gloam Bell makes the monsters' rhythm feel wrong, but every intent's ring still fills to the turn it lands on, the heart's swing shows each toll coming, and the pattern repeats every 32 s, so a party that watches the swing can plan around the extra turns.
- **Enemy-on-enemy:** Clapper Swing's push 2 and lines of 3 cross the adds that surface around the basin, so a party that stands with a Toll-Taker or a Bloat between them and the bell gets Turnabouts. A Bloat pushed into the bell bursts on it.
- **Kill:** when Old Gloam falls, every add flees at once (Canal-born and not, counted as fled, no Renown). Adds that have not surfaced are dropped, so the room clears. A fleeing Brinebloat does not burst. The bell sinks with a final, in-tune toll that the city's Bell answers, and the room-clear sequence (section 1.9) plays at its full length with a 1.0 s slow-motion step instead of 0.6 s.

**Data shape.** Bosses carry `EnemyData.phases`, an array of `BossPhaseData` with `hp_below_percent`, `intent`, `alternate_intent`, `snap_intent`, `guards`, `opening_intent`, `routines` (played in order, the first at the break), `adds` and `seal_wellsprings`. Old Gloam's `EnemyData.extra_bell` is an `ExtraBellData` with id `gloam_bell`, `period_bells` 8/3, `offset_bells` 0.5, `min_gap_seconds` 0.5 and `min_warning_bells` 0.5; it lives on the boss, not on a phase, so the period is the same in every phase. The data file does not carry it yet. `adds` is a `BossAddsData`: the enemy types, `threat_percent` of the 1-player add budget, and either a Bell schedule (`every_bells`, `first_bell`, `batch`) or `surface_bells`. The 1-player list is repeated once per player. `EncounterData` has `boss` and `add_threat_percent` (50). Old Gloam's `threat` is 0; the encounter spends the add share on adds and spawns the boss on top. The fight is `data/encounters/old_gloam.tres` on `data/arenas/sunken_steps.tres`, and `sim_runner` selects it with `--encounter old_gloam`.

**Adds and breaks.** The 1-player add threat is `base_threat * fathom * add_threat_percent / 100` (11 at Fathom 0). Phase 1 takes 40% of that as Spawnlings. Phase 2 takes the rest as Toll-Takers and Brinebloats in equal threat: each type spends the greatest total that is at most half the remainder and that its threat divides. Threat that split does not spend rounds up to one Spawnling. That 1-player list is repeated once per player, so 4 players queue exactly four copies. Phase 1 surfaces 1, 2, 4, 7, 8 or 10 adds on Bells 3, 6, 9 and so on, for 1 to 6 players. p is the number of heroes alive when the fight starts; a hero who falls later does not change it. An add's routine reaches the attention wait floor((p − 1) / 2) Bells sooner than the usual 2. At 6 heroes that wait is already spent, so a capped step ends the routine without the approach step. Old Gloam's own routines keep the full wait. Phase 2's list surfaces over the next 4 Bells. At most 4 + 4p adds are alive at once; a due add with no free slot waits for a later Bell. A phase is active once `hp * 100 < hp_below_percent * max_hp`. A break cancels the live intent, replaces the guards, and declares the opening intent from the boss's current hex. One hit that crosses two notches plays both breaks in order; the second cancels the first opening. Damage past a notch is kept. A hit to 0 HP kills Old Gloam and does not open a further phase. A break on a Bell uses the intent's normal warning; a break between Bells is due one Bell later. Undertoll's opening centres on the highest-HP hero who is not already under a Dread intent. A Snap does not advance the alternation. Phase 3 seals the wellsprings, and adds that have not surfaced do not arrive. When Old Gloam dies, every other monster flees and is counted as fled, not killed, including Toll-Takers. A fleeing Brinebloat does not burst. Adds still queued or bubbling are dropped and do not surface. Brinebloats in the add list use this same budget: 2 per player at Fathom 0, repeated with the list, and they count toward the 4 + 4p cap.

The Sunken Steps arena is one medium map at every party size: a 12-hex canal ring, so every basin hex, wellsprings included, is next to a street step. Old Gloam's own movement stays on those canal hexes. A push or pull stops at the canal edge and deals no Bump; it does not move Old Gloam onto the street.

### 3.6 Rewards between fights

After every won fight each hero makes **one** pick on their own screen (menus, Reward pick). New kinds of reward open up over Night 1, so the first pick is simple:

| After | Offered | Kinds |
|---|---|---|
| Fight 1 | 1 of 3 cards, or skip | cards |
| Fight 2 | 1 of 3 cards, or 1 of 2 dice rewards, or skip | cards, dice |
| Fight 3 | 1 of 3 cards, or 1 of 2 dice rewards, or 1 of 2 relics, or skip | cards, dice, relics |
| From Night 2 | all three kinds after every fight | cards, dice, relics |

- **Cards:** as core rules section 16.3 (1 of 3 from the unlocked pool, with the New status tag).
- **Dice rewards** are either a new bag (as section 16.3) or a **face etching**: replace one face of one die in one of the hero's bags for the rest of the night. The screen shows the die's faces before and after and its face odds.
- **Relics** are small passive rules that last the rest of the night. A hero holds at most 3 relics; relics reset with the deck at the start of each night.

| Etching | Face removed | Face added | Allowed on |
|---|---|---|---|
| Brass rivet | `force x1` | `force x2` | Cog, Brass, Copper, Moon |
| Ward plate | a Blank or `force x1` | `ward x1` | any die in a bag |
| Filled gap | a Blank | `force x1` | any die in a bag with 2+ Blanks |
| Lucky notch | `force x1` | `motion x1` or `spring x1` | Cog, Brass |

Night 1's relic pool (later nights add more through Renown unlocks):

| Relic | Flavour | Effect | Teaches |
|---|---|---|---|
| **Brass Metronome** | A ringer's practice metronome, still ticking. | Your Volley window is 2.0 s instead of 1.5 s. | Volleys |
| **Salt Pouch** | Every lock-keeper carries one. | Each Answer you make puts a Ward face in your Tray. | Answers, bracing |
| **Toll Coin** | Taken back from a Toll-Taker, still warm. | Each Turnabout gives you a `force x3` face instead of `force x2` (the cap of 2 per Bell stays). | Enemy-on-enemy |
| **Chipped Teacup** | Nobody knows why this works. | The first Blank you roll each fight lands as `force x2` at once instead of waiting. | Dice |
| **Lock Wedge** | A wooden wedge from the Tallow Lock gates. | Bumps you cause deal +1 damage to both units. | Pushes |
| **Mess Tin** | Dented from a hundred shared suppers. | Duets you complete deal +3 instead of +2. Offered only in a party. | Co-op |

The hero who holds the relic is the only one it changes. Salt Pouch adds its `amount` of Ward faces to that hero's Tray on each Answer; those faces expire with the Tray. Toll Coin raises the Force of that hero's Turnabout faces to its `amount`, and that hero still gains at most `turnabout_max_per_bell` Turnabout faces in one Bell. Chipped Teacup turns the first `amount` Blanks that hero rolls each fight into `force x2` faces that go straight into the Tray. Lock Wedge adds its `amount` to a Bump that hero is credited for, once on each unit that Bump damages. A wall Bump damages only the mover. A stop at the canal edge is not a Bump, and neither is a skid. Mess Tin replaces `duet_bonus` with its `amount` on a Duet that hero completes (the second hit).

| Relic data field | Meaning |
|---|---|
| `id`, `display_name`, `flavour` | as for cards |
| `effect` | one rules hook and its value (`volley_window_seconds`, `answer_ward_face`, `turnabout_faces`, `first_blank_force`, `bump_bonus`, `duet_bonus`) |
| `party_only` | offered only with 2+ heroes |
| `unlock` | Renown unlock id, or none for the Night 1 pool |

The **Workshop at the Chandlery** follows fight 2 (core rules section 16.3: remove or upgrade one card). Night 1 has no second Workshop: the night ends with the boss.

### 3.7 Outro and the Night 2 hook

After the boss's room clear, four panels, about 40 s, turned by the party's vote as the intro is:

| Panel | Picture | Caption |
|---|---|---|
| 1 | The basin, calm; the party pulls the drowned bell-ringer out of the water, alive and coughing | "The ringer kept the old Bell once. Nobody knows how long he was down there." |
| 2 | The ringer, wrapped in a blanket, pointing upriver to the brewery chimneys | "'I wasn't ringing it,' he says. 'I was trying to stop it. It was answering something.'" |
| 3 | Far upriver in the Brewery Wharves, a second dark ring opens in the water, and on a rooftop a hooded figure with a tentacle arm watches | "Somewhere upriver, another bell has started to ring." |
| 4 | On Lamp Quay, a woman in a patched apron behind a gate of scrap, her clockwork lambs bleating round the party's feet | "'They kept the little ones off my yard all night,' says the Scrap Shepherd. 'Upriver, is it? Me and the girls are coming.'" |

- **Night 2** is the **Brewery Wharves**: the Dredger and the Bell-Jar Abbess join the roster, and the Leviathan Surge begins when the party plays at Fathom 1 or higher. Its story and boss idea are in [Nights 2 to 5](nights-2-5.md); the endless mode is [the Long Night](long-night.md).
- The hooded figure is the Half-Drowned, seen before they are playable; the Codex gains a Seen entry for them (menus, Codex: Known, Seen, Locked).
- The night summary shows citizens brought home, the best moment of each fight, and Renown earned; winning Night 1 unlocks the Scrap Shepherd, who is playable from Night 2 ([class overview](../classes/overview.md#campaign-roster)); their road plays before Night 2 the first time a player picks them ([onboarding](onboarding.md#2-who-walks-what)).

### 3.8 Pillar check

| Pillar | How the arc serves it | Risk | Guard |
|---|---|---|---|
| High dopamine | A new monster every tide, a new reward kind every fight, a 3-phase boss with two big breaks, citizens brought home | Too much new for a first night | One new monster per tide; reward kinds open one at a time |
| Skill over spamming | Bloats, Toll-Takers and the boss's Toll Ring and Undertoll all pay for reading and waiting; relics reward Answers, Volleys and Turnabouts, not raw rate | Night 1 is easy enough that spam wins | Intended for a first night; checked by telemetry (section 3.9). Fathom 1 adds the Surge from Night 2 on |
| Readable telegraphs | Each boss phase has 2 intents at most, plus 1 Snap in the last; the safe centre of the Toll Ring is drawn; phase notches on the HP bar | Phase break surprises | Breaks happen at visible notches, and their opening intents are Slow or Standard |
| Co-op 1 to 6 | Tides and boss scale by the standard threat and HP rules; Mess Tin and Duets for parties; the intro shows the party's own heroes | Boss melts at 6 players | Boss HP scales × (0.5 + 0.5p), with p the players alive at fight start. Toll Ring rings, Clapper Swing targets, adds per toll and add attention scale with p. At most 4 + 4p adds are alive, and adds other than the boss take the add HP percents in section 3.5 |
| Original flavour | A sunken bell boss, a toll collector, a fermenting bloat, relics from the city's trades; no fireballs or slashes | none | none |

### 3.9 Telemetry for Night 1

These are measured per first-time profile and tell us whether onboarding works.

| Measure | Target |
|---|---|
| Players who finish Night 1 within 25 minutes | 70%+ |
| Players who make an Answer in fight 1 | 85%+ |
| Players who fire a 3-card Volley by the end of fight 2 | 60%+ |
| Players who cause a Turnabout by the end of fight 3 | 60%+ |
| Hints dismissed without being retired (ignored) | under 30% |
| Boss fight length, solo, Fathom 0 | 100 to 130 s |
| Wins on the first attempt per fight (1, 2, 3, boss) | 95%, 90%, 85%, 70% |
| Locked share in the boss fight (core rules section 14.3) | 80 to 93% |
