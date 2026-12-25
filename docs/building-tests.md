# Building and digging: test table (25 December 2026)

Tested in Studio on a throw-away save. "pass" = placed in all four turns. Pictures: [building-sheet.jpg](building-sheet.jpg).

| Piece | Flat ground | Slope | Block top | Wall side | Town house | Tunnel | Save and load |
|---|---|---|---|---|---|---|---|
| frame | pass | pass | pass | pass | pass | pass | pass |
| window | pass | pass | pass | pass | pass | pass | pass |
| panel | pass | pass | pass | 3 of 4 (1) | pass | pass | pass |
| stairs | pass | pass | pass | pass | pass | one turn in the last run, four earlier | pass |
| ladder | pass | pass | pass | 1 of 4 (1) | pass | pass | pass |
| door | pass | pass | pass | refused (2) | pass | pass | pass |
| bars | pass | pass | pass | 3 of 4 (1) | pass | pass | pass |
| barricade | pass | pass | pass | 3 of 4 (1) | pass | not tested | pass |
| shutters | - | - | - | - | pass, in a window | - | not tested here |
| crate | pass | pass | pass | pass | pass | pass | pass |
| bedroll | pass | pass | pass | pass | pass | pass | pass |
| campfire | pass | pass | pass | pass | pass | pass | pass |
| lantern | pass | pass | pass | pass | pass | pass | pass |
| walltorch | - | - | - | one turn tried, pass | pass, on a wall | one turn tried, pass | pass, in a tunnel |
| spikes | pass | pass | pass | pass | pass | pass | pass |
| sandbag | pass | pass | pass | pass | refused (3) | pass | pass |
| palisade | pass | pass | pass | 2 of 4 (3) | refused (3) | pass | pass |
| wire | pass | pass | pass | pass | refused (3) | pass | pass |
| turret | pass | pass | pass | pass | pass | pass | pass |
| floodlight | pass | pass | pass | pass | pass | pass | pass |
| darttrap | pass | pass | pass | pass | pass | pass | pass |
| efence | pass | pass | pass | pass | pass | pass | pass |
| bladetrap | pass | pass | pass | pass | pass | pass | pass |
| generator | pass | pass | pass | pass | pass | pass | pass |
| workbench | pass | pass | pass | 2 of 4 (3) | 2 of 4 (3) | pass | pass |
| forge | pass | pass | pass | 2 of 4 (3) | refused (3) | pass | pass |
| claimblock | pass | pass | pass | pass | pass | pass | pass |

`-`: the piece only goes on walls or into openings.

1. The other turns would hang free: "Nothing holds it up".
2. The spot aimed at was up on the wall: "Needs a floor under it".
3. Something was really in the way there (chairs, the next block, the player).

Window bars, boards and shutters fit a house window, and a door fits a house doorway, in all four turns. In a front doorway with a mailbox outside, the two turns facing the mailbox are refused.

Damage, upgrade and pick up were tested in the first stage (commit 2618f92), before digging was added, and not repeated.

## Digging

| Check | Result |
|---|---|
| Stairs down and a flat tunnel, walked both ways without jumping | pass |
| Straight shaft down to bedrock | pass, stops at bedrock |
| Ladder up a shaft one cell wide | pass, climbs to the top of the ladder |
| Digging at the spawn, a trader and a town house is refused | pass, tried with the auger |
| Under a tree and next to water | the rule says no; not tried with a tool |
| Dirt goes back into a hole | pass |
| Auger uses fuel, fills up from a gas can | pass |
| Zombie walks in, claws through dirt, digs down from above and hits | pass, one ordinary zombie |
| Tunnel with door, torch, lantern, crate saved and loaded | pass, identical |
| 11,200 dug cells | 48 KB, loads in 0.4 s |
| Two test players dig one cell, then side by side, and build next to each other | pass |
| Holding the mouse button keeps digging | pass |
| Controller and phone | not tested on a device; they call the same functions as mouse and R |

## Models still made of simple parts

Shovel, pickaxe, auger, wall torch, window frames, shutters.
