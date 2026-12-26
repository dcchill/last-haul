# Local reproduction

From the imported repository at fbad3133, preserve existing results or use a separate working copy. Use the prior [replay](../replay/README.md) to create the walk source and the 642-instance store export under .godot/ceiling. It is required for the neutral and ceiling tests. A headless dummy display loses MultiMesh positions. Use a dedicated virtual X11 display at the selected resolution on idle hardware. The local runs used Xvfb, Flathub Godot 4.7.2 and Blender 5.3.1. Keep all intermediate GLB, linear EXR, compiled scenes and frame folders local. The worker uses disposable data, serial execution and CPUs 2–13. The driver and display can change timings.

Run the following in order. The shell function reserves a fresh virtual display per invocation with the local Xvfb tools on PATH. Preserve the original capture folder because the projection test uses its actual 1080p market frontage.

```bash
set -eu
d="$PWD/Documentation/Woodlands/DeaneCeiling/block"
g="$PWD/.godot/gap"
python3 "$d/prepare.py"
python3 "$d/fixture.py"
python3 "$d/walk.py"
deane_survey() {
    xvfb-run -a -s "-screen 0 ${2}x24 -nolisten tcp -noreset" bash "$d/worker.sh" "$1"
}
deane_survey export 1920x1080
(
    cd "$g"
    nice -n 15 blender -b -t 10 --python-exit-code 1 -P "$d/render.py" -- --control
    nice -n 18 blender -b -t 6 --python-exit-code 1 -P "$d/render.py"
)
(
    cd .godot/ceiling
    blender -b -t 3 --python-exit-code 1 -P "$d/trace.py"
    blender -b -t 3 --python-exit-code 1 -P "$d/transfer.py"
)
deane_survey fixture 960x540
deane_survey pilot 2560x1440
deane_survey uhd 3840x2160
deane_survey tiles 2560x1440
deane_survey tiles4k 3840x2160
for mode in portal reflection transfer; do
    deane_survey "$mode" 1440x810
    ffmpeg -framerate 10 -pattern_type glob -i "$g/$mode/step_*.jpg" -c:v libx264 -threads 4 \
        -crf 16 -preset fast -pix_fmt yuv420p -movflags +faststart "$g/$mode.mp4"
done
(cd "$d" && python3 score.py)
```

The scoring command checks archived evidence with NumPy and Pillow. To score fresh captures use a copy of this directory with its sibling baseline A.csv. Copy the probe PNGs and CSVs from .godot/gap/probes, neutral PNGs from .godot/gap, each UHD CSV with a 4k suffix from .godot/gap/uhd, and each walk's eyes.csv under the mode name. Preserve each manifest before running tiles, which reuses the survey output directory. Check that there are no shader or script errors. The neutral fixture here ran via CPU llvmpipe. Timed tests ran on NVIDIA. Both use Forward+.

[Export hook](capture) · [Mesh adapter](extract) · [Cycles](render.py) · [Trial generator](prepare.py) · [Neutral control](fixture.py) · [Walk generator](walk.py) · [Worker](worker.sh) · [Metrics](score.py)
