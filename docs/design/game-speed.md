# Game speed

One setting slows the whole fight down evenly, for players who need more time to read and decide. It is a percentage of full speed, chosen in the lobby and changeable during a fight. The model behind it is in [timing.md](timing.md).

## 1. What it scales

Game speed sets how many simulated seconds pass per real second. The simulation always runs in ticks (30 per simulated second), and every time-based rule is measured in ticks, so one scale covers all of them together:

- the Bell and half-Bell, and every telegraph delay (Standard, Slow, Snap);
- every cooldown: hand slots, dice groups and bag reloads, Moves, Fuse countdowns;
- Tray face life;
- status, Rite, summon, butter, bleed-out and revive durations;
- the Gloam Bell, projectile steps and monster movement.

The ratio between any two of them never changes, so every decision is the same decision at every speed. At 50% a 5 s Bell takes 10 real seconds and a 4 s cooldown takes 8 real seconds.

**Not scaled** (real time, the same at every speed):

- game feel on each player's screen: hit-stop, shake, card commit and travel beats, pops, the card-name glance (first-night 1.2 to 1.7);
- the final-warning pulse and rising tick on a telegraph: the last **1 real second** before it resolves;
- the 1 s resume countdown after a pause;
- speed votes, the vote cooldown and the speed-change notice;
- menus, story panels and the Codex.

**Simulation, tests and balance reports always run at 100%.** Because speed only changes how fast ticks arrive, a fight replayed tick by tick gives the same result at any speed.

## 2. Steps

Speed moves in fixed steps, each about 15% slower than the one before, so there are more fine steps near full speed where most players will sit:

| Step | 100% | 85% | 72% | 61% | 52% | 44% | 38% | 32% | 27% | 23% | 20% |
|---|---|---|---|---|---|---|---|---|---|---|---|
| A 5 s Bell lasts (real s) | 5.0 | 5.9 | 6.9 | 8.2 | 9.6 | 11.4 | 13.2 | 15.6 | 18.5 | 21.7 | 25.0 |

20% is the floor. There is no speed above 100%.

**Shown:** the lobby shows every player's vote and the result. The HUD shows the current speed next to the Bell dial whenever it is below 100% (for example "72%"), and a pending change with the Bell it applies on.

**Countdowns** on the HUD (Bell dial, slot rings, dice rows, Move, captions such as "Lamprey, 1 s") show real seconds left at the current speed. Card text, tooltips and the Codex show values at 100%.

**Rewards** do not change with game speed. Speed is an accessibility setting, not a difficulty.

**Steady Clock.** The Steady Clock easing (core rules 12.3) runs the whole game at 80% of the chosen step: at 72% with Steady Clock a 5 s Bell lasts 5 ÷ (0.72 × 0.8) = 8.7 real seconds. The HUD badge shows the combined speed. Steady Clock is a fight modifier, so it is set before the fight; the steps above are what players vote on.

## 3. Solo

- The lobby offers the steps with the player's last choice selected. A profile that has not yet cleared Night 1 starts at 61%, the speed the timing model gives a new player (timing.md section 4.5).
- During a fight, the pause menu has a speed selector. A change applies **at once**, while the game is still paused.
- The Road at Dusk ([road-at-dusk](../campaign/road-at-dusk/README.md)) runs at the chosen speed like any fight.

## 4. Multiplayer

The host runs the simulation and is the authority over the speed. Clients never change it themselves; they send votes, and the host applies the result.

### 4.1 Starting speed

1. In the lobby every player picks a step. Each player's default is their last vote.
2. When the host starts the fight, the speed is the **median vote, rounded towards slower**. Votes are compared by step position. With an even number of players the result is the midpoint of the two middle positions, rounded to the slower step: votes of 100% and 61% (positions 0 and 3) give 72% (position 2).
3. The lobby suggests 85% to parties of 5 or 6 (timing.md section 4.5), shown as a hint on each player's picker.

### 4.2 Changing speed in a fight

- **Any player can call a vote** for any other step from the pause menu or the HUD speed badge. Each player can call at most **one vote per 60 real seconds**.
- The vote shows to everyone as a small panel (not a pause): "(player) wants 72%. Yes / No", with a 10 s real-time timer. The caller counts as a yes.
- It **passes on a simple majority of all players** in the fight: more than half must vote yes. Ties fail. Players who do not answer in time count as no.
- Only one vote runs at a time; a call while one is open is refused with a short notice.
- A passed change applies **at the next Bell**, so no telegraph or cooldown changes pace in the middle of a Bell. A notice shows to everyone for 2 real seconds as it applies: "Speed 72%", with a soft chime.
- Votes can be called while the host has the game paused; a passed change still waits for the next Bell after the resume.
- A downed hero or a Lantern Ghost still votes.

### 4.3 Host

- In host-IP multiplayer, the host machine decides: it counts votes, applies the lobby median, and is the only sender of a speed change to the simulation.
- The host's own speed selector in the pause menu calls a vote like anyone else's; the host has no override in a fight. Before the fight, the host can see the votes and start the fight, nothing more.

## 5. Implementation

- **Rules data** (`RulesData`, Game speed group): `game_speed_steps` (the step list above), `speed_vote_cooldown_seconds` (60), `speed_vote_seconds` (10), `speed_notice_seconds` (2). `ModifierData.game_speed_percent` (80 for Steady Clock) multiplies on top.
- **`GameSpeed`** (`core/sim/game_speed.gd`): step lookup, `lobby_result()` (median rounded towards slower), `vote_passes()` (strict majority of players), `can_call_vote()`, and the conversions `sim_seconds()` and `real_seconds()`.
- **The one hook point** is `FightSession.advance()`: it scales the real frame time by `Battle.effective_speed_percent()` (the step times any modifier speed) before turning it into ticks. Nothing in the simulation reads the speed.
- **`Battle`** holds `speed_percent` (start value from `BattleSetup.speed_percent`) and `pending_speed_percent`. The host sends `BattleCommand.set_speed(player, percent, now)`:
  - `now = true` (solo pause menu) applies at once and emits `SPEED_CHANGED`;
  - `now = false` (a passed vote) emits `SPEED_QUEUED` and applies at the start of the next Bell, emitting `SPEED_CHANGED` there.
  - Only the host's player id is accepted, only a step from the list, and it is accepted while paused.
- **Still to build:** the lobby picker and median, the vote panel and its network messages, the HUD speed badge and change notice, the pause-menu selector, real-time final-warning pulse and resume countdown, and the HUD badge showing the Steady Clock product. Network messages carry votes from clients to the host; the host turns a passed vote into one `set_speed` command, so replays and the event log record every change.
