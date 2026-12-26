# Repeating the Deane trial

Start in the imported project at `fbad3133bac65a8c1c1fb6af89b42eb8f84a83ab` with this review folder. Use an idle GPU for acceptance. The local runs used the Daylight worker's virtual X11 display, one serialized graphics job, dummy audio, disposable user data, nice 15 and CPUs 2–13. Use a fresh working copy or preserve earlier .godot/ceiling outputs before reusing their names. No game script edits or new asset imports are needed.

[prepare.py](prepare.py) makes disposable copies of [regional.gd](../../../../tools/environment/regional.gd) and [cove_check.gd](../../../../tools/architecture/puas/cove_check.gd). It checks the hooks before writing. All trials operate only in those copies. Use a dedicated virtual DISPLAY with Xvfb already running. The following shell example uses the installed Flatpak. Keep the default project renderer.

```bash
set -e
d="$PWD/Documentation/Woodlands/DeaneCeiling/replay"
out="$PWD/.godot/ceiling"
python3 "$d/prepare.py"
run_deane_review() {
  nice -n 15 taskset -c 2-13 flatpak run --filesystem="$PWD" --nosocket=wayland --socket=x11 \
    --env=DISPLAY="$DISPLAY" --command=env org.godotengine.Godot XDG_DATA_HOME="$out/user" \
    APPDATA="$out/user" /app/bin/godot-bin --path . --audio-driver Dummy --display-driver x11 \
    --disable-vsync --max-fps 45 "$@"
}
for mode in export trial perf high4k; do
  extra=()
  if [[ $mode == trial ]]; then extra=(market_out market_aisles); fi
  run_deane_review --resolution 2560x1440 "res://.godot/ceiling/$mode.tscn" -- "$out/$mode" \
    woodlands high range select district town sites city-profile regional-roads redevelopment \
    fidelity roads deane-review preview deane_corner market_front market_in "${extra[@]}"
done
run_deane_review --resolution 2560x1440 res://.godot/ceiling/grey.tscn
for mode in baseline occluded; do
  run_deane_review --resolution 1440x810 --fixed-fps 60 res://.godot/ceiling/walk.tscn -- \
    district-walk market-walk walk-frames district-meter deane-review daylight "$mode"
done
(
  cd "$out"
  blender -b -t 6 --python-exit-code 1 -P "$d/render.py"
  blender -b -t 6 --python-exit-code 1 -P "$d/render.py" -- --neutral
  blender -b -t 4 --python-exit-code 1 -P "$d/sun.py"
  for side in A B; do
    ffmpeg -framerate 10 -pattern_type glob -i "${side}walk/step_*.jpg" -c:v libx264 -threads 4 \
      -crf 16 -preset fast -pix_fmt yuv420p -movflags +faststart "$side.mp4"
  done
)
python3 "$d/score.py"
```

The survey sets the final window size and clears the launch frame cap. Check resolution, seed, scale, cell count and camera basis in each output manifest. The still pair adds two cast flags after the current still and restores them before moving. The timing copy uses the same flags in six blocks. The walk repeats the first five market waypoints and retraces the last four segments. The CSV captures player feet plus yaw. The camera is 1.64 m above those positions. Check for zero airborne ticks and identical trace columns 1–10. The exported geometry requires a rendering device. A dummy headless export collapsed MultiMesh transforms. Check for 642 instances and positioned gondolas in Blender. Do not distribute the intermediate GLB.

The scoring script checks the archived files. For rescoring a new run use a separate copy of this review and replace the trial JPEGs and manifest, A.csv and B.csv from each walk's eyes.csv, and samples.csv and samples4k.csv from the two performance folders. Other checks used the headless district-sites, fidelity-peds and daylight-check arguments from the Deane review, plus the commands below.

```bash
python3 tools/architecture/verify.py --phase2-from 0cb14b49
PYTHONPATH=tools/architecture python3 -m unittest tools.architecture.puas.test_corner_store tools.architecture.puas.cove_sites_test tools.architecture.test_woodlands_kits
```
