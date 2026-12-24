# Aldermen Hall foundation and infill checkpoint

Private work against the 51-site district at `1a6f1a83`. No additional sites accepted. The playable district, saved identifiers and coverage ledger stay unchanged. The [two trial rows](coverage.csv) belong to this experiment.

The earlier rear wall at Main Meridian overhung a low point by 1.718 m. The original method sized both foundations from the lobby. The [generator repair](generator.patch) uses the minimum clipped terrain height over the complete upper footprint for the rear foundation. The lobby, public threshold and upper bearing stay fixed. The separate support check on the exported concrete found 0.39065 m of embedment at the lowest point and 0.775 m of overhead clearance at the highest. A regression test independently clips the area behind the lobby.

Compare the original [rear](../service_and_civic/photos/10/main_meridian/day/rear.jpg) with the revised [rear](rear.jpg) and [approach](approach.jpg). The standalone east camera entered the neighboring hall. The paired [east elevation](east.jpg) and [overhead](joint_east_seam.jpg) clear the wall. The comparison uses the same civic reference set as the earlier study, the General Store, Checkpoint B bank and Station 07 office. Camera schedules checked across day, dusk, night and fog. Full artistic review in the final streets remains open.

Godot 4.7.2 tested the [issuer](bank_court.txt) and [secured destination](main_meridian.txt) with 363 checks over 613.49 m and 5,652 separate barrier rays. The private control project regenerated stale assemblies and lot records. All 55 targeted tests passed including the four previous failures. The full 200-site support audit, gameplay and release remain open.

## Resume with one agent

The repaired study archive in Downloads includes the generator fixes. Keep its draft in an isolated study. The older study archive is unchanged. Do not overlay the live game. From this revision of the imported project run the following once to reconstruct the private inputs.

```bash
set -e
src=$(mktemp -d)
unzip -q "$HOME/Downloads/Last_Haul_Richmond_infill_repaired.zip" -d "$src"
py=(uv run --python 3.13 --with-requirements tools/geo/requirements.txt python -B)
work=$("${py[@]}" -c 'from tools.architecture.puas.district_trial import prepare; print(prepare([],51))' | tail -1)
test -f "$work/district_input.json"
cp -r "$src/draft/." "$work/"
cp -r "$src/lots2" "$work/briefs"
cd "$work"
"${py[@]}" -m tools.architecture.puas.infill_review briefs
```

Keep the printed project. Repeat the last command after edits. It checks the 149 designs together with the installed controls, validates credentials, checks repetition and reports changes from the last successful check. [Six batches](batches.json) keep new issuers with their dependent lots. The full report stays in `temp/infill/progress.json` and detailed output in `temp/infill/checks.log`. The first check indexes all proposals. Any Python module edit in the generator directory conservatively flags all briefs. A change count measures design inputs only. Recheck neighbors, assets and credentials before admission.

Use `city_compile --changed` and `lots --write` on the private register after generator edits. For an isolated civic retest run `"${py[@]}" -m tools.architecture.puas.site_trial briefs/{bank_court,main_meridian}.json`. Review matched gameplay views before expanding. Keep existing gates for the full deployment. Use one short progress report per batch, include measured usage when available and get a budget before a new full rollout.
