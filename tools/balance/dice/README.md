# Dice bag balance sim

Python model and Monte Carlo sim behind the "Dice bags" section of [docs/balance.md](../../../docs/balance.md). It reads the card, class and dice-group data in `data/`, so run it from the repo root.

Needs Python 3 with numpy and matplotlib (`pip install numpy matplotlib`). Every script finds its own folder and the repo root, so it works from any directory. `data.json`, `face_prices.json` and the `*.pkl` files are generated and not committed.

## Symbol dice

```sh
python3 tools/balance/dice/symbols.py     # exact odds: Force per roll per die, class group odds, Doubles/Jackpot, card fills, prices
python3 tools/balance/dice/fuse_fill.py   # Fuse open-socket fill rates (docs/design/fuse.md section 5), about 1 min
```

`symbols.py` holds the shipped six-faced dice, the symbol prices and the timed Blank model behind the Blank factor of [docs/rules/dice.md](../../../docs/rules/dice.md), and needs only the Python standard library. `fuse_fill.py` uses the same dice and lets waiting Blanks reroll once the rest of their roll is spent. The scripts below still model numbered faces with weights and no Blanks; their bag results (spending, reloads, bag count) are due a rerun on six-faced symbol dice.

## Run order

```sh
python3 tools/balance/dice/parse.py     # data/cards, data/moves, data/classes -> data.json
python3 tools/balance/dice/budget.py    # face prices per class and averaged -> face_prices.json
python3 tools/balance/dice/cmp.py       # every tuned pip die (weights 0-3 per face) with the Doubles price -> cmp.pkl
python3 tools/balance/dice/table.py     # price table: example dice, legal/illegal, class advantage vs the plain d6
python3 tools/balance/dice/scan.py      # legal tuned dice scan: strictly-better dice, big advantages
python3 tools/balance/dice/final.py     # best legal 1-die specials at budget 6.0, plain dice at about 2.0, sink tilt vs 1-die budget premium
```

Bag experiments (each writes `exp_*.pkl` or `sk.pkl` next to the scripts, about 10-15 s each):

```sh
python3 tools/balance/dice/exp_a.py     # (a) 3-dice plain bag vs 1-die special by spend rate and reload multiplier
python3 tools/balance/dice/exp_b.py     # (a) same, across bag budgets 4-10 and 2-4 bags
python3 tools/balance/dice/exp_c.py     # (b) hoarding: 1-8 bags at 3/5/8/10% penalty per extra bag; (c) sink share 0-25% and lock times
python3 tools/balance/dice/exp_d.py     # (b) DPS relative to the best bag count; (c) sink share vs reload multiplier (needs exp_c)
python3 tools/balance/dice/sk.py        # (c) sink payoff multiplier 0-1.5x
DICE_CHART_DIR=docs/balance python3 tools/balance/dice/charts.py   # bag_hoarding.png, bag_reload_sinks.png (needs exp_a, exp_c, exp_d, sk)
```

Supporting checks: `fit.py` and `fit2.py` fit die value against mean pips and variance; `grp.py` prices each class's current dice group (needs `face_prices.json`); `sim.py` alone runs a few sample bag configs.

## Files

- `parse.py`: reads cards, moves and class decks from `data/`.
- `model.py`: die faces, socket demand per class, exact per-die socket odds.
- `ctx.py`: exact group value of a tuned die in each class's dice group.
- `budget.py`: face prices in pip-equivalents, averaged over the ten classes.
- `scan.py`, `cmp.py`, `table.py`: die price = weighted mean face price + Doubles/Jackpot term (pair and triple odds, Star 7.8, cooldown reset 4.0). `docs/balance.md` gives this exact price as the real price, and 7.2·Σ(w_v/Σw)² as a quick estimate.
- `sim.py`: time-stepped bag sim (0.25 s steps, 120 s fights, real class decks and hand sizes, tray of 6, faces last 8 s). Bags reroll only when empty; each bag after the first slows card cooldowns; sink cards spend 2 or 3 dice from one bag.
- `exp_a.py`-`exp_d.py`, `sk.py`, `final.py`: the sweeps above.
- `charts.py`: the two charts in `docs/balance/`.

Limits: Doubles/Jackpot is priced, not simulated; Answer refunds, combos and the Bell are not modelled.
