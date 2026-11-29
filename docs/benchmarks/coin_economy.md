# Coin economy bench (AD-271)

Average policy (`tests/bench/coin_economy_play.gd`: fight the nearest enemy with the starting bolt, take the currency reward when offered, buy every affordable item in stock order at each merchant, including the Divine Statue artifact offer) over the 10 `SEEDS` 20261022..20261031 of `tests/bench/coin_economy_bench.gd`. The run is played twice and must be identical (determinism check). The test `tests/test_ad_coin_economy.gd` asserts the targets on the first 5 seeds (20261022..20261026).

Regenerate: `/usr/local/bin/godot --headless --path . --script res://tests/bench/coin_economy_bench.gd` (prints `BENCH_MD_BEGIN` .. `BENCH_MD_END`).

## Targets

- b1) per map the player affords 1-2 merchant buys, or 1 Divine Statue blessing.
- b2) coins left at run end <= 30% of coins earned.

## Notes: Before / After

Tuned data only (no code): `world/data/vertical_slice_v1.json` `merchant.rune_price`. The bench plays `Flow.new(seed)`, i.e. this config; `run_v2.json` is unchanged (see Limits).

| value / result | Before | After |
|---|---|---|
| merchant.rune_price | 40 | 50 |
| max_hp_upgrade_price | 35 | 35 (unchanged) |
| Divine Statue artifact price (artifacts_v1.json) | 55 | 55 (unchanged) |
| coins earned per map (room reward 24 + boss 95) | 119 | 119 |
| merchant prices bought per map | 40, 35 | 50, 35 |
| Divine Statue offers used per map | 0 | 0 |
| coins spent per map | 75 | 85 |
| coins left at run end | 44 (37.0%) | 34 (28.6%) |
| target b2 (<= 30%) | FAIL | pass |
| target b1 (1-2 buys or 1 blessing) | pass (2 buys) | pass (2 buys) |

Why this lever: the leftover 44 coins could not reach the 55-coin statue offer and no cheaper item was left, so raising the rune price moves 10 more coins into spending without changing income (no drop-rate change) or the number of buys.

### AD-274 re-check (2026-11-29)

AD-274 (follow-up to AD-271 c) re-ran the bench and the test on master after AD-273 (hit feedback): results unchanged (10 seeds: 1190 earned, 850 spent, 340 left = 28.6%; 2 merchant buys per map, 0 statue offers). `tests/test_ad_coin_economy.gd` passes unchanged (63 passed). No further data tuning needed: `merchant.rune_price` 50 stays; coin drops (room reward 24, boss 95) unchanged.

### AD-275: coins at the end of every cleared room (2026-11-29)

Franklin decision: every cleared combat room (boss room included) leaves a visible coin pickup (`room_clear_currency`, scaled by `Difficulty` `coin_rate`), collected on walk-over or room exit; the boss keeps only a small `boss_currency` bonus. `room_reward_currency` (reward-card fallback) and merchant prices are unchanged. Bench: same average policy, 10 seeds.

| map / config (AD-275) | value / result | Before | After |
|---|---|---|---|
| map 1 (vertical_slice_v1.json) | room_clear_currency | - | 23 |
| map 1 (vertical_slice_v1.json) | boss_currency | 95 | 25 |
| map 1 (vertical_slice_v1.json) | coins earned per map | 119 | 118 (-0.8%, target 119 +-10%) |
| map 1 (vertical_slice_v1.json) | boss share of income | 80% | 21% (<= 25%) |
| map 1 (vertical_slice_v1.json) | coins spent / left per map | 85 / 34 (28.6%) | 85 / 33 (28.0%) |
| map 1 (vertical_slice_v1.json) | merchant buys per map | 2 (50, 35) | 2 (50, 35) |
| run_v2.json (all maps) | room_clear_currency / boss_currency | - / 95 | 23 / 25 (not benchable, see Limits) |

10 seeds: 1180 earned, 850 spent, 330 left (28.0%). The room-clear drops before the merchant cover at least one map-1 buy (AD-275 d).

## Limits

- The average policy (starting bolt only) dies in the first room of the `run_v2.json` route (10 seeds: 9 dead, 1 error; 95 coins earned in total), so the live v2 economy cannot be measured with it. `run_v2.json` prices (rune 40, hp 35, mana 35, dash 60, reroll 15) are therefore untouched; only the v1 slice config the bench and test play was tuned.
- All seeds give the same numbers: the v1 slice has one merchant map with fixed rewards; only the stock (which rune and artifact) varies by seed.

## After (BENCH_MD)

### Coins earned, spent and left per map

| seed | outcome | map | Coins earned | coins spent | Merchant prices bought | Divine Statue offers used | coins left | left % of earned |
|---|---|---|---|---|---|---|---|---|
| 20261022 | won | 1 | 119 | 85 | 50, 35 | 0 | 34 | 28.6% |
| 20261023 | won | 1 | 119 | 85 | 50, 35 | 0 | 34 | 28.6% |
| 20261024 | won | 1 | 119 | 85 | 50, 35 | 0 | 34 | 28.6% |
| 20261025 | won | 1 | 119 | 85 | 50, 35 | 0 | 34 | 28.6% |
| 20261026 | won | 1 | 119 | 85 | 50, 35 | 0 | 34 | 28.6% |
| 20261027 | won | 1 | 119 | 85 | 50, 35 | 0 | 34 | 28.6% |
| 20261028 | won | 1 | 119 | 85 | 50, 35 | 0 | 34 | 28.6% |
| 20261029 | won | 1 | 119 | 85 | 50, 35 | 0 | 34 | 28.6% |
| 20261030 | won | 1 | 119 | 85 | 50, 35 | 0 | 34 | 28.6% |
| 20261031 | won | 1 | 119 | 85 | 50, 35 | 0 | 34 | 28.6% |

### Per seed totals

| seed | outcome | coins earned (run) | coins left at run end | left % of earned |
|---|---|---|---|---|
| 20261022 | won | 119 | 34 | 28.6% |
| 20261023 | won | 119 | 34 | 28.6% |
| 20261024 | won | 119 | 34 | 28.6% |
| 20261025 | won | 119 | 34 | 28.6% |
| 20261026 | won | 119 | 34 | 28.6% |
| 20261027 | won | 119 | 34 | 28.6% |
| 20261028 | won | 119 | 34 | 28.6% |
| 20261029 | won | 119 | 34 | 28.6% |
| 20261030 | won | 119 | 34 | 28.6% |
| 20261031 | won | 119 | 34 | 28.6% |
| all | - | 1190 | 340 | 28.6% |

Maps 10, merchant buys 20 (2.00 per map), Divine Statue offers used 0 (0.00 per map), coins spent 850.

## Before (BENCH_MD, rune_price 40)

### Coins earned, spent and left per map

| seed | outcome | map | Coins earned | coins spent | Merchant prices bought | Divine Statue offers used | coins left | left % of earned |
|---|---|---|---|---|---|---|---|---|
| 20261022 | won | 1 | 119 | 75 | 40, 35 | 0 | 44 | 37.0% |
| 20261023 | won | 1 | 119 | 75 | 40, 35 | 0 | 44 | 37.0% |
| 20261024 | won | 1 | 119 | 75 | 40, 35 | 0 | 44 | 37.0% |
| 20261025 | won | 1 | 119 | 75 | 40, 35 | 0 | 44 | 37.0% |
| 20261026 | won | 1 | 119 | 75 | 40, 35 | 0 | 44 | 37.0% |
| 20261027 | won | 1 | 119 | 75 | 40, 35 | 0 | 44 | 37.0% |
| 20261028 | won | 1 | 119 | 75 | 40, 35 | 0 | 44 | 37.0% |
| 20261029 | won | 1 | 119 | 75 | 40, 35 | 0 | 44 | 37.0% |
| 20261030 | won | 1 | 119 | 75 | 40, 35 | 0 | 44 | 37.0% |
| 20261031 | won | 1 | 119 | 75 | 40, 35 | 0 | 44 | 37.0% |

### Per seed totals

| seed | outcome | coins earned (run) | coins left at run end | left % of earned |
|---|---|---|---|---|
| 20261022 | won | 119 | 44 | 37.0% |
| 20261023 | won | 119 | 44 | 37.0% |
| 20261024 | won | 119 | 44 | 37.0% |
| 20261025 | won | 119 | 44 | 37.0% |
| 20261026 | won | 119 | 44 | 37.0% |
| 20261027 | won | 119 | 44 | 37.0% |
| 20261028 | won | 119 | 44 | 37.0% |
| 20261029 | won | 119 | 44 | 37.0% |
| 20261030 | won | 119 | 44 | 37.0% |
| 20261031 | won | 119 | 44 | 37.0% |
| all | - | 1190 | 440 | 37.0% |

Maps 10, merchant buys 20 (2.00 per map), Divine Statue offers used 0 (0.00 per map), coins spent 750.
