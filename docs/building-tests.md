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
| shutters | - | - | - | - | pass, in a window | - | pass, open and shut |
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

## Damage, repair, upgrade, pick up

Repeated after digging was added, on all 27 pieces: each was hit once, repaired to full, upgraded as far as it goes (frame to plank, cobble, concrete, steel; panel, stairs, window and door one step) and hit and repaired again at every step. All pass. Wall torch, lantern, bedroll, claim block, fence post, blade trap, dart trap and turret were picked up again; doors and shutters open.

The forge, workbench and generator cannot be picked up: E opens or starts them instead.

## Digging

| Check | Result |
|---|---|
| Stairs down and a flat tunnel, walked both ways without jumping | pass |
| Straight shaft down to bedrock | pass, stops at bedrock |
| Ladder up a shaft one cell wide | pass, climbs to the top of the ladder |
| Digging at the spawn, a trader and a town house is refused | pass, tried with the auger |
| Under a tree | pass: a tunnel right under a pine; the tree stays. Its own foot cannot be dug |
| Next to water | pass: refused up to about 12 studs from the shore, dry holes from 16 on, nothing flooded |
| Door in a tunnel | pass: nothing gets through or sees through, shut, opened and shut again, wood and steel (4,880 rays) |
| 8 mixed zombies, open tunnel | pass: all reached the player in 15 s, 2 cells dug in 60 s, no script errors |
| 8 mixed zombies, tunnel shut by a door | dug down in 10 s with 9 cells, then stopped digging; one stood on the player and the others waited above it. When the player moved, all 8 were down within 10 s. 79 frames a second, worst frame 0.11 s |
| Zombies near towns, traders and the spawn | their digging goes through the same refusal as the player's; not run with zombies there |
| Dirt goes back into a hole | pass |
| Auger uses fuel, fills up from a gas can | pass |
| Zombie walks in, claws through dirt, digs down from above and hits | pass, one ordinary zombie |
| Tunnel with door, torch, lantern, crate saved and loaded | pass, identical |
| 11,200 dug cells | 48 KB, loads in 0.4 s |
| Two test players dig one cell, then side by side, and build next to each other | pass |
| Holding the mouse button keeps digging | pass |
| Controller and phone | not tested on a device; they call the same functions as mouse and R |

## New models

![models](building-models.jpg)

Shovel, pickaxe, auger, wall torch, both window frames and the two shutter leaves are made (`blender/models/building_tools.py`) and wait to be imported. Until then the game shows stand-ins made of simple parts; the real ones replace them by name.
