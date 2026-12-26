# Repeat the Deane transport tests

Use an imported Linux working copy at fbad3133 with this review tree. Follow the [original export instructions](../replay/README.md) for the Vulkan market.glb and slots.json in .godot/ceiling. The camera replay reads the preserved [trace](../A.csv). Keep original evidence separate. The commands below write new results in a disposable copy. Local dependencies include Flathub Godot 4.7.2, Blender 5.3.1, Python with OpenEXR, Pillow and NumPy, FFmpeg and Xvfb. Set XVFB to the executable if the local path in the launchers differs. The scripts use CPUs 2–13, private displays 231 and 241, and an isolated user data folder.

~~~bash
set -eu
d="$PWD/Documentation/Woodlands/DeaneCeiling/transport"
g="$PWD/.godot/transport"
python3 "$d/prepare.py"
for option in regular detail near; do
    bash "$d/gpu" res://.godot/transport/chart.tscn -- "$option"
done
(
    cd "$g"
    blender -b -t 4 --python-exit-code 1 -P "$d/chart.py"
    blender -b -t 4 --python-exit-code 1 -P "$d/chart.py" -- --detail
    python3 "$d/compare.py" >scores
    python3 "$d/cavity.py"
)
(
    cd .godot/ceiling
    OPENBLAS_NUM_THREADS=2 blender -b -t 4 --python-exit-code 1 -P "$d/field.py"
)
python3 "$d/local.py"
bash "$d/run" initial
bash "$d/run" final
mkdir -p "$g/review"
cp "$d"/{measure.py,video} "$g/review/"
python3 "$g/review/measure.py" "$g/final"
bash "$g/review/video" "$g/final"
~~~

The final chart files use NVIDIA. The optional cpu launcher uses llvmpipe for preliminary comparisons. The first live timing sequence originally ran before adding the local texture. The replay reproduces the mode order using the final harness with both textures resident. Confirm 125 bindings, eleven resident cells at the entry, 144 rows per series and three sets of 52 replay frames. Timings include the current local hardware and driver conditions.

The default architecture verification encountered a missing Documentation/Architecture/phase2/before/perimeter.json. The history-backed verification passed with the commands below, along with 15 regression tests.

~~~bash
python3 tools/architecture/verify.py --phase2-from 0cb14b49
PYTHONPATH=tools/architecture python3 -m unittest tools.architecture.puas.test_corner_store tools.architecture.puas.cove_sites_test tools.architecture.test_woodlands_kits
~~~
