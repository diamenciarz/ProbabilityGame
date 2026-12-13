# Timing model

How long a person needs to take in each piece of information and act on it, and the Bell, telegraph and cooldown lengths that follow from that. Every duration in the game should be set from this model, not by feel. Game speed (a global slow-down that scales all of these values together) is in [game-speed.md](game-speed.md).

All seconds here are **simulated seconds at 100% game speed**. At a slower speed every value is the same number of ticks and takes longer in real time.

## 1. Human figures

| Figure | Value used | Basis |
|---|---|---|
| Simple reaction (see a change, respond) | 0.25 s | Visual simple reaction time is about 200 to 250 ms ([mental chronometry](https://en.wikipedia.org/wiki/Mental_chronometry)). |
| Choice reaction | 0.2 s + 0.15 s per bit, bits = log2(options + 1) | Hick–Hyman law, about 150 ms per bit for an unpractised mapping ([Hick's law](https://en.wikipedia.org/wiki/Hick%27s_law)). Practice lowers the slope. |
| One fixation (look at one thing) | 0.25 to 0.3 s | Fixations last about 200 to 300 ms, a saccade 30 to 50 ms. |
| Counting icons | about 0.05 s each up to 4, then about 0.3 s each | Subitizing covers up to about 4 items ([subitizing](https://en.wikipedia.org/wiki/Subitizing)). |
| Finding a target | constant time if it pops out by one feature (colour, shape); about 25 to 50 ms per item if it needs two features together | Feature and conjunction search ([visual search](https://en.wikipedia.org/wiki/Visual_search)). |
| Reading | about 4 words per second | Silent reading of non-fiction averages about 238 words per minute ([Brysbaert 2019](https://doi.org/10.1016/j.jml.2019.104047)). |
| Pointing with a mouse | 0.5 s to a nearby hex, 1.1 s as a general average | Fitts's law; the Keystroke-Level Model uses P = 1.1 s, K = 0.2 to 0.28 s per key, M = 1.35 s of mental preparation ([KLM](https://en.wikipedia.org/wiki/Keystroke-level_model)). A hex is 128 px wide, and a typical aim moves 2 to 5 hexes: about 2.5 bits, about 0.5 s. |
| Decisions are one at a time | a second decision waits for the first | Psychological refractory period ([PRP](https://en.wikipedia.org/wiki/Psychological_refractory_period)). Motor actions can overlap the next look; choices cannot overlap each other. |
| Things held in mind | about 4 | Working memory holds about 4 chunks ([working memory](https://en.wikipedia.org/wiki/Working_memory)). |
| Sustained action rate | roughly 60 actions per minute for lower-league real-time strategy players, over 200 for professionals | SkillCraft study of StarCraft II players ([Thompson et al. 2013](https://pmc.ncbi.nlm.nih.gov/articles/PMC3776738)). Playing a card is 2 actions (pick, aim). |

## 2. Time budget per step

Three player profiles. **New**: first nights, still reading cards and learning enemy shapes. **Practised**: knows their own deck and the Night 1 enemies; this is the player 100% speed is built for. **Expert**: plans ahead and overlaps looking with clicking.

| Step | New | Practised | How it is built |
|---|---|---|---|
| Notice a new thing (a telegraph appears, a slot comes back) | 0.35 s | 0.25 s | simple reaction |
| Parse one telegraph: find it, read its shape, see whether it covers you, read damage and order | 1.5 s | 0.8 s | pop-out find, then 2 to 3 fixations |
| Glance at one dice roll (2 to 4 faces) | 1.0 s | 0.5 s | one fixation plus subitizing; 4 common symbols plus a few rares and numbers, about 3 bits |
| Read a card met for the first time (name plus 10 to 15 words) | 3.5 s | none | 4 words per second |
| Recognise a known card by its art and name | 0.6 s | 0.3 s | one fixation |
| Choose which ready card to play (4 ready) | 1.1 s | 0.55 s | Hick: 0.2 + 0.15 × log2(5) |
| Choose an aim hex (about 7 sensible hexes) | 1.2 s | 0.65 s | Hick: 0.2 + 0.15 × log2(8) |
| Point and click | 0.8 s | 0.5 s | Fitts, about 2.5 bits |
| See that it landed | 0.3 s | 0.25 s | one fixation |

Expert costs are about 0.75 of practised. New costs are about 1.8 times practised.

**Composite steps (practised):**

| Composite | Steps | Time |
|---|---|---|
| Answer one telegraph with a card | notice + parse + choose card + choose hex + click + see it land | **3.0 s** (new 5.3 s) |
| Dodge one telegraph with a Move | notice + parse + choose hex + click | **2.2 s** (new 3.9 s) |
| One card play, on its own | choose card + choose hex + click, with half the click overlapping the next look, plus recognising the card that replaces it | **1.45 s** |
| Roll a dice group by hand (for comparison: dice roll themselves) | decide to roll + press + glance at the result | about 1.15 s per roll |

## 3. Attention load per Bell

The load is the share of a Bell a player spends taking things in and deciding. Above 1.0 the player falls behind; 0.9 at 100% is the target for a practised player, which keeps pressure without panic and leaves the first moments after a Bell for planning (vision: "Planning happens in the first second after a Bell").

Load = (telegraphs covering you per Bell × 1.05 s + 0.3 s watching the Bell dial and rings + card plays per Bell × 1.45 s + in multiplayer 0.5 s for allies and 0.3 s per play for ally-hit checks) ÷ Bell length. New and expert players scale every step cost by 1.8 and 0.75.

**Measured inputs.** Telegraphs: real simulation, standard encounter, `batch` bot, seed 42, 40 fights per row, attention cap switched off, counting every hostile intent covering a hero's hex just after each Bell:

| Party | Fathom | New telegraphs covering a hero per Bell | Bells with more than 3 on one hero |
|---|---|---|---|
| 1 hero | 0 | 2.17 (max 7) | 13% |
| 1 hero | 1 | 2.31 (max 6) | 19% |
| 6 heroes | 0 | 1.45 (max 7) | 9% |
| 6 heroes | 1 | 1.60 (max 9) | 10% |

With the attention cap (section 4.2) the averages drop to about 1.6 new telegraphs per hero per Bell solo and 1.3 at 6 players.

Card plays per hero per second (section 4.4): `batch` 0.27 to 0.78 across the ten classes, `asap` 0.32 to 0.92. A practised human sustains about **0.35 plays per second** next to a normal telegraph load; that is the play-rate target for 100%. New players manage about 0.25, experts about 0.45.

**Load at 100% speed with the 5 s Bell, and the fastest step that keeps it at or under 0.9:**

| Telegraph rule | Party | New | Practised | Expert |
|---|---|---|---|---|
| no cap | 1 | 1.59 (52%) | 1.03 (85%) | 0.88 (100%) |
| no cap | 6 | 1.66 (52%) | 1.10 (72%) | 0.95 (85%) |
| **attention cap** | **1** | **1.37 (61%)** | **0.90 (100%)** | **0.79 (100%)** |
| **attention cap** | **6** | **1.57 (52%)** | **1.05 (85%)** | **0.92 (85%)** |

What this says:

- The **attention cap** is what brings a practised solo player to 0.90 at 100%. Without it the same player sits at 1.03.
- Six players stay above 1.0 at 100%, so the lobby suggests 85% for 5 and 6 players (game-speed.md).
- New players need 52% to 61%. Game speed exists for exactly this.
- **Dice that roll themselves remove about 0.45 of load.** A class group and a bag rolling every 4 to 5 s is about 1.8 rolls per Bell at 1.15 s each by hand. Every figure above already assumes dice roll themselves; with hand rolling a practised solo player would sit at about 1.3.

## 4. Rules that follow from the model

### 4.1 Telegraph delays

- **Minimum telegraph delay:** the time a practised player needs to dodge (2.2 s) plus 0.3 s for the commit beat and host latency: **2.5 s**. No intent may resolve sooner than 2.5 s after it is declared. The Gloam Bell's minimum warning (core rules 2.3) and the projectile step (2.5 s per hex) are set to it.
- **Answerable delay:** an intent meant to be answered with a card, not only dodged, needs 3.0 s plus the same 0.3 s: 3.5 s. Standard intents (one Bell, 5 s) meet it.
- **Snap** resolves on the half-Bell, 2.5 s after the Bell: exactly the minimum.
- **Final-warning pulse:** the hexes pulse and the rising tick plays for the last **1 real second**, whatever the game speed, so the cue keeps its urgency when the game is slowed.
- **Answers:** playing a card into a live telegraph refunds half its cooldown (`answer_cooldown_percent` 50, core rules 5.3) and adds nothing to its effect. The refund pays for the 3.0 s an Answer costs over a plain play.

### 4.2 The attention cap and staggering

Telegraphs must not all land on one hero at once. The cap is a rule (core rules section 11, `attention_new_per_bell`, `attention_live`):

| Cap | Value | Why |
|---|---|---|
| New intents covering one hero, per Bell | at most **2** | 2 × 1.05 s parse leaves room for a play in the same Bell |
| Live intents covering one hero | at most **3** at Fathom 0 to 2, **4** from Fathom 3 | working memory of about 4, minus one for your own hand; matches telegraph checklist item 12 |
| Snaps per elite or boss | 1 per 3 Bells | core rules 16.1 |

- **How the cap is kept:** at step 7 of the Bell, monsters declare in order number. A monster whose intent would break a cap on some hero takes its best target that breaks none; if it has none, it moves but holds its intent until the next Bell. Slow intents count against the live cap for both Bells they are live. Another hero's Fuse that could hurt, push, pull or swap you counts as a telegraph on you ([fuse.md](fuse.md)).
- **Slots and dice come back on their own timers**, which already spreads them across the Bell; the pitched ready click (first-night 1.6) lets the ear do the noticing.

### 4.3 How many things a player tracks at once

At most about 4 to 5 chunks, by design:

| Thing | Most at once | Kept small by |
|---|---|---|
| Telegraphs covering you | 3 (4 from Fathom 3) | the attention cap |
| Your ready cards | hand of 4 to 6 slots (5 proposed, section 5.1) | ready outlines and the Answer glint |
| Tray faces | read when a card has sockets | faces only add to a card, never gate it ([dice.md](../rules/dice.md)) |
| Dice groups and bags | not tracked | they roll themselves |
| Your Move | 1 | one button |
| Allies (multiplayer) | those within 3 hexes | ally-hit preview while aiming (telegraph checklist item 9) |

### 4.4 Cooldowns

- **Hand throughput:** the rate at which a hero can play cards when firing on ready, as measured by the `asap` bot, should be **1.2 to 1.5 times the practised human rate**: 0.42 to 0.52 plays per second. Below 1.2 a player can fire everything the moment it is ready and the choice of what to hold disappears at full speed; above 1.5 most slots sit ready whatever the player does, so waiting is forced, not chosen.

  Measured (`tools/sim_runner.gd`, 30 solo standard fights per class and bot, seed 42, Fathom 0, live rules):

  | Class | Plays/s `batch` | Plays/s `asap` | Band |
  |---|---|---|---|
  | Affineur | 0.51 | 0.55 | just above |
  | Bellringer | 0.78 | **0.92** | above |
  | Kitchen Witch | 0.43 | 0.52 | in |
  | Lamplighter | 0.42 | 0.50 | in |
  | Lockkeeper | 0.34 | 0.41 | just below |
  | Notary | 0.35 | 0.39 | below |
  | Scrap Shepherd | 0.64 | **0.77** | above |
  | Stoker | 0.34 | 0.44 | in |
  | Half-Drowned | 0.27 | 0.32 | below |
  | Underwriter | 0.59 | **0.62** | above |

- **Minimum card cooldown:** 3.0 s for Arts, about two practised plays, so no slot is the only thing a player can do. No current card is below it.
- **Rites:** a Rite's cooldown is at least its duration plus one Bell. Otherwise it is up all the time and playing it stops being a timing choice. Every current Rite with a duration fails this (section 5.4).
- **Moves:** cooldown at most one Bell, so a hero can dodge once per Bell. All current Moves (2.5 to 4.0 s) pass.
- **Dice groups and bags:** they roll themselves, so their cooldown costs no attention, only face supply.

### 4.5 One player and six players

| | 1 player | 6 players |
|---|---|---|
| New telegraphs on you per Bell (measured, uncapped) | 2.2 | 1.5 |
| Extra work | none | about 0.5 s per Bell watching allies, 0.3 s per play checking ally hits |
| Load, practised, 5 s Bell with cap | 0.90 | 1.05 |
| Lobby suggestion | 100% (61% for a profile that has not cleared Night 1) | 85% |

Numbers in the simulation do not change with player count; only the suggested speed does.

## 5. Every current time value

"Now" is the value the code and data hold. "Proposed" is the value from this model. **Bold** marks a change. This document does not change any of them; the balance pass that applies them reruns the anti-spam and Night 1 checks.

### 5.1 Clock, telegraphs and rules

| Value | Where | Now | Proposed |
|---|---|---|---|
| Simulation tick | `tick_rate` | 30 per s | unchanged |
| Bell | `bell_seconds` | 5.0 s | unchanged |
| Half-Bell | `half_bell_seconds` | 2.5 s | unchanged |
| Standard intent delay | `standard_delay_bells` | 1 Bell (5 s) | unchanged |
| Slow intent delay | `slow_delay_bells` | 2 Bells (10 s) | unchanged |
| Snap intent delay | half-Bell | 2.5 s | unchanged |
| Snap limit | `snap_every_bells` | 1 per 3 Bells | unchanged |
| Attention cap | `attention_new_per_bell`, `attention_live` | 2 new, 3 live per hero (4 from Fathom 3) | unchanged |
| Routine tell | `routine_tell_seconds` | 0.6 s pose | unchanged |
| Projectile step | core rules 16.1 | 2.5 s per hex | unchanged |
| Final-warning pulse | view | last 1.0 s | **last 1.0 real s** |
| Answer refund | `answer_cooldown_percent` | half the card's cooldown | unchanged |
| Leviathan Surge (Night 5 only) | `surge_every_bells` | every 6 Bells (30 s) | unchanged |
| Carry on the Peal beat | `beat_seconds` | 1.0 s after a Bell | unchanged (a beat is anticipated, not reacted to) |
| Resume countdown | `resume_countdown_seconds` | 1.0 s | **1.0 real s** |
| Revive channel | `revive_seconds` | 2.0 s | unchanged |
| Bleed-out | `bleed_out_bells` | 3 Bells (15 s) | unchanged |
| Butter | `butter_bells` | 3 Bells (15 s) | unchanged |
| Threat surfacing | `surfacing_bells` | over 12 Bells (60 s) | unchanged |
| Quick Bells omen | modifier | 3.5 s Bell | unchanged (an Omen is a challenge above the practised load) |
| Steady Clock easing | modifier | 80% speed | unchanged |
| Tray face life | `face_lifetime_seconds` | 8.0 s | **10.0 s** (2 Bells) |
| Long Tray easing | modifier | 12.0 s | **15.0 s** (3 Bells) |
| Bag reload | `bag_reload_seconds` | 4.0 s after its last face leaves | unchanged |
| Bot aim time | `bot_aim_seconds` | 1.0 s | **2.0 s** (a practised dodge; sims only) |
| Bot batch telegraph trigger | `bot_batch_telegraph_seconds` | 1.5 s | unchanged |
| Bot drawback wait | `bot_drawback_wait_seconds` | 4.0 s | **5.0 s** (one Bell; sims only) |
| Hand size | `hand_size_max` | 4 to 6 | **4 to 5** |
| Upgrade | `upgrade_cooldown_seconds` | −0.5 s | unchanged |
| Lowest Arts cooldown | core rules 16.3 | 3.0 s | unchanged |

**Hand size:** Bellringer and Underwriter go from 6 to **5** slots. This is the lever for their throughput (0.92 and 0.62 plays per second with `asap`) and keeps every hand inside the 4-chunk budget. The Scrap Shepherd (0.77, 5 slots) needs card cooldowns instead: its Wind a Lamb is a 4.0 s Call. Notary, Lockkeeper and Half-Drowned sit below the band; recheck them after the Rite change before touching their cards.

### 5.2 Dice groups

Every class group and the Satchel bag roll themselves the moment they are ready ([dice.md](../rules/dice.md)). A bag is ready 4.0 s after its last face leaves the Tray. No change is proposed.

| Group | Class | Cooldown |
|---|---|---|
| Satchel (starter bag) | every hero | bag reload 4.0 s |
| Pantry | Kitchen Witch | 5.0 s |
| Wick | Lamplighter | 5.0 s |
| Sluice | Lockkeeper | 5.0 s |
| Seal | Notary | 5.0 s |
| Carillon | Bellringer | 6.0 s |
| Firebox | Stoker | 5.0 s |
| Cellar | Affineur | 5.0 s |
| Flock | Scrap Shepherd | 6.0 s |
| Ledger | Underwriter | 5.0 s |
| Undertow | Half-Drowned | 5.0 s |

### 5.3 Moves

All within one Bell; no change proposed.

| Move | Cooldown |
|---|---|
| Rules Step (classes without a Move) | 2.5 s |
| Butter Glide | 3.0 s |
| Carry on the Peal | 2.5 s |
| Drag Under | 3.0 s |
| Hedged Leap | 2.5 s |
| Lock Swim | 2.5 s |
| Ride the Wheel | 4.0 s |
| Shepherd's Crook | 3.0 s |
| Steam Dash | 4.0 s |
| Substitution | 4.0 s |
| Wick Jump | 3.0 s |

### 5.4 Cards

Only Rites with a duration change: each gets a cooldown of its duration plus one Bell. Every other card keeps its cooldown.

| Card | Class | Duration | Cooldown now | Proposed |
|---|---|---|---|---|
| Banked Coals | Stoker | 3 Bells | 10.0 s | **20.0 s** |
| Binding Contract | Notary | 2 Bells | 12.0 s | **15.0 s** |
| Change-Ringing | Bellringer | 2 Bells | 12.0 s | **15.0 s** |
| Flocking | Scrap Shepherd | 4 Bells | 11.0 s | **25.0 s** |
| High Water | Lockkeeper | 3 Bells | 12.0 s | **20.0 s** |
| Keen Eye | Stoker | 2 Bells | 10.0 s | **15.0 s** |
| Let It In | Half-Drowned | 2 Bells | 6.0 s | **15.0 s** |
| Pilot Flame | Lamplighter | 2 Bells | 8.0 s | **15.0 s** |
| Policy | Underwriter | 3 Bells | 12.0 s | **20.0 s** |
| Second Wind | shared | 2 Bells | 8.0 s | **15.0 s** |
| Simmer | Kitchen Witch | 3 Bells | 11.5 s | **20.0 s** |

Unchanged: Adjust the Odds 3.0 s, Aged Rind 12.0, Amend the Clause 5.0, Arc the Wick 4.5, Blow the Valve 8.0, Bowl 5.5, Brace 5.0, Brass Hound 10.0, Construct 10.0, Countersigned 10.0, Double or Nothing 12.0, Early Bell 14.0, Flash Powder 8.0, Grasp of the Deep 5.0, Heavy Swing 6.0, Jab 3.5, Ladle Lob 3.0, Light a Lamp 10.0, Lunge 5.0, Open the Sluice 4.5, Quill Flick 3.5, Roll Out a Wheel 8.0, Rusted Lock Gate 12.0, Shovel 5.0, Spore Bloom 10.0, Three-Course Supper 14.0, Toll 3.5, Whistle 3.0, Wind a Lamb 4.0.

Summons cap how many of each can be out, so a summon outliving its card's cooldown is not a free 100% uptime.

### 5.5 Durations in Bells

Statuses, Rites, summons, butter and bleed-out last a whole number of Bells (core rules section 2), so they follow the Bell and need no separate change.

## 6. Dice under this model

Dice roll themselves the moment their group or bag is ready, so the only dice work left to the player is noticing what landed. The face rules are in [dice.md](../rules/dice.md): symbol dice, Blanks reroll by themselves, and no face hurts its owner, so every landing is useful. Faces fill a card's sockets and only add to it; no card waits on a roll. A player who never looks at the Tray still plays every card at its baseline, which is what keeps the Tray out of the attention budget in section 4.3.

## 7. Pillar check

| Pillar | How timing serves it | Check |
|---|---|---|
| Turns on a clock: acting early against wasting reloads | Both sides of the trade are in simulated seconds (a locked slot when the next telegraph lands; a ready slot idling for I seconds costing I / C plays). Game speed scales real time only, so the trade is the same decision at every speed. | The hand throughput band (section 4.4) keeps waiting a choice at 100%; below 100% a player can always fire on ready, so holding must still pay through Answers and openings, which it does in simulated seconds. |
| Telegraphs you can exploit | Every intent gives at least a practised dodge plus margin; the attention cap keeps the ones on you readable. | Snap 2.5 s, Standard 5 s, cap 2 new and 3 live. |
| Skill over spamming | Slowing the game makes firing everything on ready easy to execute, so spam must lose on decisions (heavy Slow telegraphs, guards, drawbacks, Fuse timing, objectives), not on reaction speed. | Anti-spam targets are checked at 100% in the simulation, which is the same at every speed. |
| Co-op 1 to 6 | Six players carry more load per Bell; the lobby suggests 85% and the vote takes the median. | Section 4.5. |
