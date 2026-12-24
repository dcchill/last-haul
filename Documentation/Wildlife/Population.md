# Wildlife population checks

The [wildlife tests](../../tests/test_wildlife.gd) use the production [habitat rolls](../../scripts/wildlife/habitat.gd) and [species settings](../../data/wildlife.json). On 23 December 2026 the suite ran under Linux Godot 4.7.2 with the native debug extension in an isolated project and profile.

## Site rolls

Each region used seeds 0 through 4,095 at every named site, in daylight with no heat, precipitation or local exposure modifier. A pack or herd counts as one group at the stage of its lead member. Individual totals include ordinary animals in altered groups. The last column counts seeds where all occupied named sites were ordinary, including seeds with no occupied sites.

| Region | Ordinary groups | Early | Advanced | Extreme | Ordinary share | Ordinary animals / all animals | Seeds without altered groups |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Everglades | 22,211 | 1,367 | 628 | 97 | 91.39% | 35,841 / 37,933 | 2,447 |
| Whiteout | 16,932 | 1,066 | 491 | 209 | 90.56% | 40,520 / 42,286 | 2,635 |
| Badlands | 12,345 | 753 | 374 | 51 | 91.29% | 25,471 / 27,074 | 3,070 |
| Woodlands | 28,608 | 1,755 | 803 | 149 | 91.36% | 69,923 / 72,864 | 2,057 |

Of 87,839 groups, 135 were apex wolves, all at Whiteout's single den. The den produced one apex in **3.30% of Whiteout seeds**. Those wolves account for 135 of the 209 extreme Whiteout groups. Across the four regions, the 7,608 other altered groups split into early 64.94%, advanced 30.18% and extreme 4.88%.

These frequencies describe the roll before placement. They exclude the additional Woodlands terrain grid. Route choice, streaming, visibility, obstruction, pack movement and the active body cap affect how often a player actually meets a group.

## EDEN margin

The same 4,096 seeds produced 3,003 occupied groups at the outdoor margin in clear daylight. The real Everglades scene supplied an exposure weight of 0.706 at the site. Applying that weight changed the number of altered groups from 282 to 748, or **9.39% to 24.91%**. At the maximum weight, 942 groups were altered (31.37%). All three runs kept the same occupancy count.

At zero exposure, changing one condition at a time produced 1,911 occupied groups at precipitation rate 1, 2,133 at 32 °C and 3,895 at dusk. These are the activity settings for this particular boar habitat.

## In-raid checks

The [raid](../../scripts/raid/raid.gd) initializes its own [wildlife director](../../scripts/wildlife/director.gd) on both maps. The tests isolate the selected site, move a stationary observer between probes and advance decisions explicitly. They clear unrelated NPCs. [Contact tests](Contacts.md) cover shared combat systems separately.

* **Whiteout, seed 4.** The extreme gray wolf appeared at fir hollow near (−468.12, 186.33, −303.65). It called, watched, circled and warned. Loss of contact with expired memory ended the warning. A controlled lethal head hit, 90 ticks of settling, harvest and a call at the Northern Ridge Trail exit put one Apex Wolf Sample worth 1,550 on the extraction manifest. The test moves the survivor to an available exit and advances its countdown. It found exactly one sample after profile settlement and reload.
* **Everglades, seed 58.** An advanced boar appeared at pond bank near (−272.92, 0.003, −84.12). Its wounds and home position survived retirement and reactivation. Reentry waited while the saved location was in the camera's field. A nearby deer could not redirect the warning. The boar covered 5.53 m across two path requests and missed a sidestepping player before recovering. A separate decision at the territory edge declined the same six-metre challenge.
* **Both sites.** The observer's position blocked a spawn. At 148 m from the site the director could activate the body with its collision and ballistic hitboxes disabled. Approaching restored contact. Teardown removed the bodies and hearing listeners.
* **Additional Everglades checks.** An ordinary deer fled from the altered boar. The same six-metre footstep triggered flight in calm conditions and went unheard with severe masking. Three animals due for decisions exercised the one-decision and two-decision budgets. The boar's remains settled, offered evidence and expired without creating a replacement.

## Reproduction and limits

Run from an imported project with the native extension available.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
LH_SUITES=wildlife LH_TEST_TRACE=1 godot --headless --fixed-fps 60 --path . res://tests/test_runner.tscn
```

All **221 checks passed** without script errors. The runner prints the raw counts on lines beginning with `WILDLIFE`. Linux reported existing latency upscaling extension and navigation warnings. The headless checks cover decisions, hitboxes and persistence within a deployment. They leave visible transitions, actual route encounter frequencies and CPU/GPU costs under representative raid load to field review.
