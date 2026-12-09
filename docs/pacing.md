# Pacing: how long the game takes

Target from the design brief: a **solo player who spends no Robux** takes
**7-10 hours** to reach 100% drained.

## The model

`docs/pacing_sim.py` simulates a solo free player second by second:

* plunges at the equipped plunger's speed (with the Plunge Speed upgrade),
  only **80% of the time** (`ACT = 0.8`); the other 20% is walking, diving
  down to the next stage, selling and reading menus
* drain per plunge = plunger power x (1 + 15% per Plunge Power level)
* coins per plunge = stage multiplier (1, 2, 4, 9, 20, 45) x plunger coin
  multiplier x (1 + 10% per Coin Bonus level), plus **35% on top** for
  finds, clog bonuses, quests and the daily reward
* spends coins greedily: the next plunger as soon as it's affordable,
  otherwise the cheapest upgrade level
* stage bonuses paid on each clear

Each stage's `Work` in `Config.Stages` is what that player drains in the
target time for that stage. Run it with `python3 docs/pacing_sim.py`.

## Result (stage work 1,300 / 9,000 / 56,000 / 300,000 / 1,430,000 / 7,500,000)

| Stage | Minutes | Plunger by the end |
|---|---|---|
| 1 The Bowl | 8 | Basic |
| 2 Pipe Junction | 25 | Wooden |
| 3 The Sewer | 50 | Professional |
| 4 Underground Caverns | 85 | Professional |
| 5 Deep Drainage | 120 | Golden |
| 6 The Bottom | 150 | Legendary |
| **Total plunging** | **7.3 h** | |

Exploring on top of that (the treasures, the secret grotto and pipe, the
Throne Vault) adds roughly 45-75 minutes, so **about 8-8.5 hours** in
total for a typical player.

How sensitive it is to play style:

| Time spent actually plunging | Total |
|---|---|
| 100% (never stops) | 5.8 h |
| 80% (typical) | 7.3 h |
| 60% (relaxed) | 9.7 h |

## Where Robux fits (not pay-to-win)

* Everything that changes power can also be earned with coins; a free
  player finishes in the times above.
* 2x Power / 2x Coins passes and boosts shorten the grind; with both
  passes the whole game is roughly 3.5-4 hours. They never unlock content
  free players can't reach.
* Super Plunge drains 3% of a stage; Emergency Drain 10% of what's left.
  Helpful in a pinch, too small to skip a stage.
* Cosmetics, skins and lobby customisation never change power.
* In a 4-player lobby the work is shared, so a full party finishes much
  faster; the pacing above is for the slowest case (solo).

## Things to tune after real playtests

* `Config.Stages[i].Work`: stage length.
* `Config.Plungers[*].Cost` / `.Power`: the main progression steps.
* `Economy.Upgrades`: cost growth (1.45 = each level costs 45% more).
* `Config.StageCoinMultiplier`: how much richer each deeper stage is.
