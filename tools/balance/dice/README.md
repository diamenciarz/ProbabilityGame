# Dice balance scripts

Python models behind the "Dice symbols" and "Dice bags" sections of [docs/balance.md](../../../docs/balance.md) and the Fuse fill table in [docs/design/fuse.md](../../../docs/design/fuse.md#5-open-sockets-fill-rates). Every script finds its own folder and the repo root, so it works from any directory.

## Symbol dice

```sh
python3 tools/balance/dice/symbols.py     # exact odds per die and per class group, welds, card fills, Blank factor, prices
python3 tools/balance/dice/fuse_fill.py   # Fuse open-socket fill rates, about 1 min
```

`symbols.py` holds the shipped six-faced dice, the symbol prices and the timed Blank model behind the Blank factor of [docs/rules/dice.md](../../../docs/rules/dice.md). It enumerates every roll exactly and prints every table in the "Dice symbols" section and the price examples. `fuse_fill.py` is a Monte Carlo of the same dice in a fight Tray: groups roll themselves, faces last 8 s, other plays spend faces at a light or heavy rate, and waiting Blanks reroll once the rest of their roll is spent. Both need only the Python standard library.

## Bag rarity and generation

```sh
python3 tools/balance/dice/bag_gen.py                                   # a few example bags and the starter anchor
python3 tools/balance/dice/bag_rarity_sim.py --charts docs/balance      # every table in docs/balance.md "Bag rarity", about 5 min
```

`bag_gen.py` is the reference implementation of [docs/rules/dice.md](../../../docs/rules/dice.md) sections 3.1 and 8: the value model (useful symbols per second, in Force units), the score curve and drift, and the generator. `bag_rarity_sim.py` generates many bags and checks value against score, higher class against lower class under random playstyles, splits at equal score, drop rates over a campaign, lever prices, and the analytic value against a timed event sim. Both need only the standard library; `--charts` needs matplotlib and writes `bag_value_score.png` and `bag_rarity_drift.png`. `--bags`, `--styles` and `--seed` set the run size.

## Bag timing sweeps

These model how fast a hero spends faces and when bags reload, to set the extra-bag card cooldown penalty and the sink share. They give every bag a fixed reload of 4.0 s × 1.0 / 0.93 / 0.85 by size, not the per-bag cooldowns of generated bags. They need Python 3 with numpy and matplotlib (`pip install numpy matplotlib`). `data.json` and the `*.pkl` files are generated and not committed.

```sh
python3 tools/balance/dice/parse.py     # data/cards, data/moves, data/classes -> data.json
python3 tools/balance/dice/exp_a.py     # 3-dice plain bag against a 1-die special, by spend rate and reload
python3 tools/balance/dice/exp_b.py     # the same across bag budgets 4-10 and 2-4 bags
python3 tools/balance/dice/exp_c.py     # hoarding: 1-8 bags at 3/5/8/10% penalty per extra bag; sink share 0-25% and lock times
python3 tools/balance/dice/exp_d.py     # DPS against the best bag count; sink share against reload multiplier (needs exp_c)
python3 tools/balance/dice/sk.py        # sink payoff multiplier 0-1.5x
DICE_CHART_DIR=docs/balance python3 tools/balance/dice/charts.py   # bag_hoarding.png, bag_reload_sinks.png (needs exp_a, exp_c, exp_d, sk)
```

## Files

- `symbols.py`, `fuse_fill.py`: the symbol dice models above.
- `parse.py`: reads cards, moves and class decks from `data/` into `data.json`.
- `sim.py`: time-stepped bag sim (0.25 s steps, 120 s fights, real class decks and hand sizes, Tray of 6, faces last 8 s). Each bag reloads only once all its faces are spent; each bag after the first slows card cooldowns; sink cards spend 2 or 3 faces from one bag. A face is one abstract value scaled by the bag's price, not a symbol face, and the sim has no Blanks.
- `exp_a.py` to `exp_d.py`, `sk.py`: the sweeps above.
- `charts.py`: the two bag timing charts in `docs/balance/`.
- `bag_gen.py`, `bag_rarity_sim.py`: bag value, generation and rarity (above).

Limits: the bag timing sim does not roll symbol faces or model waiting Blanks, welds, basic uses, Answer refunds or the Bell, so its three results in `docs/balance.md` are due a rerun on six-faced symbol dice.
