# Balance (current state)

Baseline from the Godot `sim_runner` on main **818db0f** (PR 44), pinned Godot 4.8-stable, `batch` bot. It predates PR 45 (Bell 5 s), which will move every DPS number, so treat it as a baseline only. Regenerate with `tools/balance/sr_report.py` (see its docstring).

**Cells.** 50 fights per cell. Solo: each class at Fathom 0 and 1. Mixed parties: ten windows of consecutive classes (alphabetical, wrapping) so every class sits in the same number of parties; 4 players at Fathom 0 and 1, 6 players at Fathom 0 only; 5 fights per window. A class's win rate and clear time in a mixed party are those of the parties it sat in; its HP lost, cards/s and DPS are its own hero rows (PR 33 credit). Encounters: `standard` (the encounter the targets are written for; Night 1's three ordinary fights are tide data that sim_runner cannot select) and `old_gloam` (the Night 1 boss on sunken_steps). 50 fights per cell is a smoke-level sample: about ±14 points on a win rate.

## Targets

| Measure | Target |
|---|---|
| Solo clear, Fathom 0 | 60 s (55-65 s) |
| 4-player clear | 70-95 s |
| HP lost, solo | 15-25 |
| Cards per second | 0.7-0.9 |
| DPS | within ±15% of the class goal (core rules 16.8) |
| Old Gloam win rate, solo | about 85% |
| Old Gloam win rate, 4 players | about 80% |
| Old Gloam win rate, 6 players | about 75% |

## Standard encounter

| Class | Solo F0 win | Solo F1 win | 4p F0 win | 4p F1 win | 6p F0 win | Solo clear (s, won) | Solo HP lost | Cards/s | Solo DPS (goal, diff) |
|---|---|---|---|---|---|---|---|---|---|
| affineur | 46% | 52% | 100% | 95% | 100% | 68 | 24.3 | 0.42 | 0.99 (1.75, -44%) |
| bellringer | 46% | 80% | 100% | 100% | 100% | 73 | 1.4 | 0.36 | 0.52 (1.65, -69%) |
| kitchen witch | 100% | 100% | 100% | 100% | 100% | 68 | 3.5 | 0.38 | 1.06 (1.90, -44%) |
| lamplighter | 96% | 84% | 90% | 80% | 100% | 76 | 13.1 | 0.36 | 0.83 (1.85, -55%) |
| lockkeeper | 64% | 20% | 90% | 75% | 90% | 100 | 26.6 | 0.32 | 0.58 (1.90, -69%) |
| notary of the deep | 36% | 48% | 90% | 75% | 90% | 71 | 26.0 | 0.32 | 0.95 (1.70, -44%) |
| scrap shepherd | 34% | 14% | 90% | 70% | 90% | 83 | 27.3 | 0.34 | 0.63 (1.90, -67%) |
| stoker | 88% | 98% | 100% | 85% | 90% | 61 | 10.5 | 0.33 | 1.11 (1.90, -41%) |
| the half drowned | 50% | 38% | 100% | 90% | 90% | 64 | 32.5 | 0.31 | 0.76 (1.85, -59%) |
| underwriter | 88% | 90% | 100% | 90% | 90% | 84 | 20.5 | 0.52 | 0.73 (1.65, -55%) |


Mixed parties, Fathom 0:

| Class | 4p clear (s, won) | 4p HP lost per hero | 4p DPS (goal, diff) | 6p clear (s, won) |
|---|---|---|---|---|
| affineur | 108 | 14.4 | 0.78 (1.70, -54%) | 133 |
| bellringer | 103 | 5.1 | 1.07 (1.40, -23%) | 127 |
| kitchen witch | 97 | 3.5 | 1.31 (1.50, -13%) | 124 |
| lamplighter | 101 | 22.6 | 0.63 (1.80, -65%) | 124 |
| lockkeeper | 113 | 13.3 | 0.51 (1.90, -73%) | 124 |
| notary of the deep | 114 | 23.3 | 0.74 (1.90, -61%) | 124 |
| scrap shepherd | 115 | 17.1 | 0.39 (1.90, -79%) | 131 |
| stoker | 117 | 15.8 | 1.33 (2.10, -37%) | 134 |
| the half drowned | 117 | 8.2 | 0.13 (2.10, -94%) | 135 |
| underwriter | 117 | 25.1 | 0.55 (1.30, -58%) | 135 |


## Old Gloam (Night 1 boss)

Same columns, `old_gloam` encounter; 300 s cap.

| Class | Solo F0 win | Solo F1 win | 4p F0 win | 4p F1 win | 6p F0 win | Solo clear (s, won) | Solo HP lost | Cards/s | Solo DPS (goal, diff) |
|---|---|---|---|---|---|---|---|---|---|
| affineur | 28% | 0% | 85% | 85% | 90% | 76 | 35.2 | 0.54 | 1.49 (1.75, -15%) |
| bellringer | 66% | 80% | 100% | 95% | 93% | 113 | 12.8 | 0.43 | 0.81 (1.65, -51%) |
| kitchen witch | 88% | 78% | 90% | 85% | 93% | 113 | 20.6 | 0.33 | 1.00 (1.90, -47%) |
| lamplighter | 90% | 84% | 90% | 70% | 93% | 121 | 17.8 | 0.34 | 0.90 (1.85, -51%) |
| lockkeeper | 48% | 12% | 85% | 45% | 93% | 203 | 30.8 | 0.28 | 0.54 (1.90, -72%) |
| notary of the deep | 0% | 0% | 80% | 35% | 90% | - | 31.0 | 0.44 | 1.21 (1.70, -29%) |
| scrap shepherd | 10% | 0% | 90% | 45% | 90% | 164 | 26.9 | 0.26 | 0.56 (1.90, -70%) |
| stoker | 22% | 50% | 75% | 55% | 90% | 180 | 22.6 | 0.12 | 0.32 (1.90, -83%) |
| the half drowned | 100% | 90% | 80% | 80% | 93% | 65 | 16.5 | 0.37 | 1.48 (1.85, -20%) |
| underwriter | 38% | 40% | 85% | 85% | 93% | 132 | 28.8 | 0.51 | 0.81 (1.65, -51%) |


**Boss tuning.** Old Gloam stays at 90 HP (solo base). Its difficulty comes from a telegraph 30% shorter than normal on each Gloam toll's big hit, and from adds that attack instead of only blocking. Win-rate targets: solo about 85%, 4 players about 80%, 6 players about 75%.

**Current on main 3c87e2a** (200 fights each, 90 HP):

| Party | Win | Median fight (s) |
|---|---|---|
| Solo Stoker | 100% | 88 |
| Solo Kitchen Witch | 98.5% | 91 |
| 4 players | 98.5% | 68 |
| 6 players | 95.5% | 71 |

These fights are too easy. A rerun is pending the Gloam timer and monster routines.

Charts: `docs/balance/dps_vs_goal.png`, `ttk_distribution.png`, `win_rates.png`.

## Swarms

Swarms and boss adds: at most 4 + 2 × players alive at once, and at most 6 per player surfacing in one fight (6, 24 and 36 at 1, 4 and 6 players).

Current Brinebloat swarm on main, which breaks the cap:

| Party | Peak alive | Total surfaced | Cap alive / surfaced | Win rate |
|---|---|---|---|---|
| 1 player | 11 | 6 | 6 / 6 | Solo Stoker 33%, solo Kitchen Witch 96% |
| 4 players | 20 | 48 | 12 / 24 | 27% |
| 6 players | 26 | 169 | 16 / 36 | 78% |

## Reading it

- **DPS is 40-70% under goal for every class** (Kitchen Witch, Affineur and Stoker 41-44% under solo; Lockkeeper, Scrap Shepherd, Bellringer 67-69%). Cards/s is 0.31-0.54 against 0.7-0.9: the bot spends its time answering Dread, guards and drawbacks, so the section 16.8 goals no longer describe this build.
- **Solo is the weak spot.** Half-Drowned 50%, Notary 36%, Scrap Shepherd 34% and Affineur 46% win solo at Fathom 0, with 24-33 HP lost against the 15-25 target. Four players win 90-100% but clear in 97-117 s against 70-95 s.
- **Strongest:** Kitchen Witch (100% solo, 3.5 HP lost; Butter Glide dodges Dread), then Stoker and Underwriter (88%). **Weakest at Fathom 1:** Scrap Shepherd 14%, Lockkeeper 20%, Half-Drowned 38%, Notary 48%.
- **Bellringer still times out:** median over all solo Fathom 0 fights is 300 s (46% wins), and 10 of 50 Fathom 1 fights time out. DPS 0.52 against 1.65, and two of its cards (Change Ringing, Early Bell) deal no damage.
- **Old Gloam solo:** Half-Drowned 100%, Lamplighter 90%, Kitchen Witch 88%; Notary 0%, Scrap Shepherd 10%, Stoker 22%, Affineur 28%.

## Dead or effectless cards (solo, standard, Fathom 0)

- Scrap Shepherd's Flocking is played when a lamb or an ally stands in a live telegraph.
- Played often, no damage: Spore Bloom (150 plays) and Let It In (214 plays, 7 damage) on the Half-Drowned; Change Ringing and Early Bell on the Bellringer (525 and 604 plays); Banked Coals and Keen Eye on the Stoker. Brace, Simmer, Aged Rind, Adjust the Odds and Policy are support cards.

## Utility card value per play

50 solo fights per class, seed 61, from `tools/balance/card_credit.py`.

| Card | Value per play | Status |
|---|---|---|
| Spore Bloom | 0.12 damage | being reworked |
| Let It In | 0.05 heal | being reworked |
| Early Bell | 0.54 s saved on 50% of plays | being reworked |
| Flocking | 0.03 Bump damage avoided | being reworked |
| Banked Coals | 0.89 damage prevented (75% of it the Stoker's own self-damage) | being reworked |
| Keen Eye | +0.85 damage | useful |
| Change Ringing | 7.8 s cooldown refunded | useful |

## Open issues

1. **Half-Drowned and Scrap Shepherd at Fathom 1** (100-fight reruns: 40% and 15%). They lose to ordinary hits (Citizen swing, Lamprey lunge, Choir dirge, about 20 HP per fight) while dealing 0.65-0.85 DPS. Max HP alone barely helps (Scrap Shepherd 18 to 24: 23%; Half-Drowned at 30 max HP: 50%). Tin Lamb damage 1 to 2 gives Scrap Shepherd 20%, and with 24 HP 27%; Half-Drowned at 30 max HP with Let It In on a 6 s cooldown: 59%. Both classes need more damage.
2. **Dread does not punish card spam yet.** Fathom 1 solo, `asap` vs `batch`: Stoker 90% vs 93%, Lockkeeper 22% vs 31%, Kitchen Witch 99% vs 99%; Staggers are 0-0.9 per fight and HP lost is within 2. The rules expect the asap bot to lose most Fathom 1 fights.

## Dice bags

Model and sim: `tools/balance/dice/` (see its README). Charts: `docs/balance/bag_hoarding.png`, `docs/balance/bag_reload_sinks.png`.

### Price and budget

Bag price = sum over its dice of the weighted mean face price, plus a Doubles/Jackpot term for each bag with more than one die. The real price is the sim's exact Doubles pricing (pair and triple odds), which the example dice table below uses. 7.2·Σ_{pips v≥3}(w_v/Σw)² is a quick estimate of that term, accurate to about ±0.2; e.g. the plain d6 comes out at 4.78 against 4.83. Weights are whole numbers per face.

| Face | Pips 1 | 2 | 3 | 4 | 5 | 6 | Essence | Motion | Ward | Star | Blank | Crack |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Price | 1.2 | 2.2 | 3.4 | 4.7 | 5.7 | 6.7 | 1.9 | 1.0 | 0.5 | 7.8 | 0 | −1.5 |

- Per-bag budget: 6.0. A bag is legal when its price is at most 6.0.
- 1-die bags get the same 6.0 budget, with no 4.83 cap, so a 1-die bag can hold a strong special die up to about 1.4 pips ahead of a plain d6. This is intended. "Tuned dice are never strictly better" compares dice at the same price, and it doesn't apply across bag sizes. A 1-die bag pays for its special die by not feeding sinks and by reloading at ×1.0.
- Baseline die: plain d6 [1,2,3,4,5,6], price 4.83.

### Rules

- A Jackpot cooldown reset happens at most once per Bell per bag.
- Each bag after the first makes card cooldowns 10% slower, additive.
- Reload multipliers: 1.0, 0.93 and 0.85 for 1, 2 and 3 dice.
- A sink card pays its base 3 plus 0.5× the summed face value. Target sink share: about 1 in 8 cards.

### Example dice

Prices are the real prices from the sim's exact Doubles pricing.

| Die | Weights | Price | Status |
|---|---|---|---|
| [1,2,3,4,5,6] | [1,1,1,1,1,1] | 4.83 | baseline |
| [1,2,3,4,5,6] | [2,1,1,1,1,1] | 4.22 | legal |
| [1,2,3,4,5,6] | [2,2,1,1,1,1] | 3.90 | legal |
| [1,1,2,4,5,6] | flat | 4.26 | legal |
| [2,3,4,5,6,6] | flat | 6.35 | over budget |
| [1,2,3,4,5,6] | [1,1,1,1,1,2] | 5.45 | over baseline, under budget |
| [3,4] | [2,4] | 8.16 | illegal |
| [1,6] | [1,1] | 5.75 | over baseline, under budget |
| [3,5] | [3,1] | 8.29 | illegal |
| [4,5,6] (1-die special) | [1,3,3] | 5.98 | legal |
| [1,2,3,E] (plain, three to a bag) | [2,2,1,1] | 2.04 | plain |
| [1,1,2,2,3,E] (plain, three to a bag) | flat | 2.04 | plain |

"Over baseline" means the die costs more than the plain d6 (4.83); "over budget" means it costs more than 6.0.

### Current results

- With Doubles priced, no die priced at or below 4.83 beats the plain d6 by more than 0.27 pips in any class.
- At a 10% penalty per extra bag, 6 bags reach 0.96 and 8 bags 0.87 of the best DPS; the best is 4 bags.
- A plain 3-dice bag matches a 1-die special only at about 0.8 dice/s spent, and is 4-10% behind at 0.1-0.4 dice/s.
- With sinks at 1 in 8, a partly spent bag stays locked for a median of 1.5 s and a p90 of about 4.8 s.

Model limits: Doubles are only priced, not simulated, and Answer refunds, combos and the Bell are not modelled.
