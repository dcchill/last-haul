"""
HD weapon models through the hymodel pipeline (Hunyuan3D-2.1 + Qwen-Image-Edit-2511, C:/Users/daria/hymodel by
default, override with HYMODEL_DIR). The HD counterpart of cmodel_weapons.py: same stages, same parts step.

  python tools/weapons/hy_weapons.py ref <model>                       # 1. Godot render of the current asset
  python tools/weapons/hy_weapons.py concept <model> [--seeds 1,2,3]   # 2. Qwen redraw: photoreal, high detail
  python tools/weapons/hy_weapons.py mesh <model> [--concept <png>]    # 3. Hunyuan shape + PBR paint + normal bake
  python tools/weapons/hy_weapons.py parts <model> [--preview <dir>]   # 4. orient, scale, cut, export
  python tools/weapons/hy_weapons.py all <model>                       # 1-4 with seed 1 (preview only if no layout)

Stage 1 renders assets/weapons/<model> (the bare CC0 remake) side-on on white, so the HD gun keeps the game
weapon's silhouette and proportions. Stage 2 has Qwen-Image-Edit redraw that render as a detailed real firearm.
Stage 3 runs Hunyuan3D-2.1 shape (DiT flow matching, ~700k faces) and paint (PBR multiview, remeshed to --faces
with xatlas UVs, 2K albedo / metallic / roughness), then tools/weapons/hy_assemble.py bakes a normal map from the
full-resolution shape onto the remeshed one in Blender and writes one PBR GLB. Stage 4 is weapon_parts.py with
the layout in tools/weapons/parts_hd.json (same format as parts.json, without cmodel sockets) and smooth shading,
written to assets/weapons_hd/<model>/.

Outputs per weapon are in <hymodel>/output/hd_<model>/. Each engine stage runs in its own process so the GPU
memory is released between them.
"""
import argparse
import os
import shutil
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HERE = os.path.join(REPO, "tools", "weapons")
HYMODEL = os.environ.get("HYMODEL_DIR", r"C:\Users\daria\hymodel")
GODOT = os.environ.get("GODOT", r"C:\Users\daria\Downloads\Godot_v4.7.2-stable_win64.exe"
                                r"\Godot_v4.7.2-stable_win64_console.exe")
PY_HY = os.path.join(HYMODEL, "venv-hy", "Scripts", "python.exe")
PY_IMG = os.path.join(HYMODEL, "venv-img", "Scripts", "python.exe")
BLENDER = os.path.join(HYMODEL, "blender", "blender.exe")

STYLE = ("Turn this low-poly game model into a photorealistic, highly detailed 3D render of a real {real}: {desc} "
         "Keep exactly the same silhouette, proportions, parts layout, orientation and camera angle as the input: "
         "the muzzle points to the right and the weapon is seen from its right side. Realistic materials with fine "
         "machined detail: crisp edges, pins, screws, serrations, subtle wear on the edges. The whole weapon is "
         "inside the image with empty margin on every side, centered, plain pure white background, soft even "
         "studio lighting, no cast shadows, no floor. The weapon alone and bare: no scope, no optic, no red dot, "
         "no suppressor, no flashlight, no sling, no hands, no text, no logos, no markings.")

# model -> (real firearm, description, overall length in m: the same lengths as the CC0 assets).
HD = {
    "pistol": ("Glock 17 pistol", "a matte black polymer frame with a textured grip, a black steel slide with rear "
               "serrations and plain fixed sights, a trigger guard, the magazine fully inserted.", 0.19),
    "m1911": ("Colt M1911 pistol", "dark gunmetal steel slide and frame, rear slide serrations, small fixed "
              "sights, exposed hammer, grip safety, thumb safety, brown checkered wooden grip panels.", 0.21),
    "smg": ("compact submachine gun", "a boxy black polymer receiver, an angular pistol grip with an integrated "
            "trigger guard, a straight black box magazine in front of the trigger guard, a short barrel stub, a "
            "black folding skeleton stock extended, plain iron sights.", 0.50),
    "m4": ("M4A1 carbine", "black anodised aluminium flat-top upper receiver with a folding rear iron sight, lower "
           "receiver with pistol grip and trigger guard, a curved black 30-round magazine, a ribbed round black "
           "handguard, a black barrel with an A2 front sight post and birdcage flash hider, collapsible black "
           "stock, charging handle at the rear of the upper.", 0.84),
    "ak47": ("AK-47 assault rifle", "stamped dark steel receiver with the dust cover and the charging handle on "
             "the right side, a strongly curved 30-round steel magazine, warm brown varnished wooden buttstock, "
             "wooden pistol grip, wooden lower and upper handguards with visible grain, black steel barrel with "
             "the front sight post and a slant muzzle brake, tangent rear sight.", 0.88),
    "rem700": ("Remington 700 bolt-action hunting rifle", "a brown walnut sporter stock with a curved pistol-grip "
               "wrist and a black recoil pad, a dark blued steel round receiver with the bolt handle and round knob "
               "at the rear right, a long slim dark steel barrel, no scope.", 1.10),
    "rifle": ("M14 battle rifle", "a one-piece walnut stock running from the buttplate to just behind the muzzle, a "
              "short black upper handguard, a dark steel receiver with the operating rod handle on the right side, "
              "a black 20-round box magazine in front of the trigger guard, a slotted flash suppressor with the "
              "front sight, aperture rear sight, no scope.", 1.10),
    "shotgun": ("Remington 870 pump-action shotgun", "walnut buttstock with a black recoil pad, dark blued steel "
                "receiver, a ribbed walnut pump forend around the magazine tube, a dark steel barrel with the "
                "magazine tube underneath, a small brass bead front sight.", 1.00),
    "coachgun": ("side-by-side double-barrel coach shotgun", "two dark steel barrels side by side, a brass bead at "
                 "the muzzle, a short walnut splinter forend, a dark steel break action with two external hammers, "
                 "two triggers and a top lever, a straight walnut buttstock.", 0.72),
}


def out_dir(model):
    d = os.path.join(HYMODEL, "output", f"hd_{model}")
    os.makedirs(d, exist_ok=True)
    return d


def run(cmd, tag=None):
    """Runs a stage; streams only the stage's own log lines (tag) plus errors."""
    print(">", " ".join(os.path.basename(c) if i == 0 else c for i, c in enumerate(cmd)), flush=True)
    p = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace")
    tail = []
    for line in p.stdout:
        tail = (tail + [line.rstrip()])[-40:]
        if (tag and tag in line) or "Error" in line or "Traceback" in line:
            print("  ", line.rstrip(), flush=True)
    if p.wait():
        print("\n".join(tail))
        raise SystemExit(f"stage failed: {os.path.basename(cmd[0])}")


def ref(a):
    dst = os.path.join(out_dir(a.model), "ref.png")
    run([GODOT, "--path", REPO, "--position", "-4000,-4000", "res://tests/screenshot.tscn", "--",
         f"weaponref:asset:{a.model}", dst])
    print("ref ->", dst)


def concept(a):
    od = out_dir(a.model)
    src = os.path.join(od, "ref.png")
    if not os.path.exists(src):
        ref(a)
    real, desc, _ = HD[a.model]
    run([PY_IMG, os.path.join(HYMODEL, "qwen_edit.py"), "--image", src, "--out", os.path.join(od, "concept.png"),
         "--prompt", STYLE.format(real=real, desc=desc), "--seeds", a.seeds, "--steps", str(a.steps)], "[qwen]")


def pick_concept(a):
    if a.concept:
        return a.concept
    od = out_dir(a.model)
    for name in ("concept.png", "concept_s1.png"):
        if os.path.exists(os.path.join(od, name)):
            return os.path.join(od, name)
    raise SystemExit("no concept: run `concept` first or pass --concept")


def mesh(a):
    od = out_dir(a.model)
    con = pick_concept(a)
    if os.path.abspath(con) != os.path.abspath(os.path.join(od, "concept_used.png")):
        shutil.copyfile(con, os.path.join(od, "concept_used.png"))
    shape = os.path.join(od, "shape.glb")
    paint = os.path.join(od, "paint", "textured.obj")
    run([PY_HY, os.path.join(HYMODEL, "hy_run.py"), "shape", "--image", con, "--out", shape,
         "--seed", str(a.seed), "--octree", str(a.octree)], "[hy]")
    # Paint from the background-removed cut-out the shape stage saved.
    run([PY_HY, os.path.join(HYMODEL, "hy_run.py"), "paint", "--image", os.path.join(od, "shape_input.png"),
         "--mesh", shape, "--out", paint, "--faces", str(a.faces)], "[hy]")
    run([BLENDER, "-b", "--factory-startup", "-P", os.path.join(HERE, "hy_assemble.py"), "--", "--obj", paint,
         "--high", shape, "--out", os.path.join(od, f"hd_{a.model}.glb")], "[hd]")


def parts(a):
    od = out_dir(a.model)
    glb = a.glb or os.path.join(od, f"hd_{a.model}.glb")
    if not os.path.exists(glb):
        raise SystemExit(f"missing {glb}: run `mesh {a.model}` first")
    dst = os.path.join(REPO, "assets", "weapons_hd", a.model)
    os.makedirs(dst, exist_ok=True)
    cmd = [BLENDER, "-b", "--factory-startup", "-P", os.path.join(HERE, "weapon_parts.py"), "--",
           "--input", glb, "--model", a.model, "--length", str(HD[a.model][2]), "--out", dst,
           "--parts", os.path.join(HERE, "parts_hd.json"), "--smooth",
           "--preview", a.preview or os.path.join(od, "preview")]
    if a.flip:
        cmd += ["--flip"]
    run(cmd, "[weapon]")


def all_stages(a):
    ref(a)
    a.seeds = "1"
    concept(a)
    a.concept = None
    mesh(a)
    a.glb, a.preview, a.flip = None, None, False
    parts(a)


def main():
    p = argparse.ArgumentParser()
    sub = p.add_subparsers(dest="cmd", required=True)
    for name in ("ref", "concept", "mesh", "parts", "all"):
        s = sub.add_parser(name)
        s.add_argument("model", choices=HD)
        if name in ("concept", "all"):
            s.add_argument("--seeds", default="1")
            s.add_argument("--steps", type=int, default=40)
        if name in ("mesh", "all"):
            s.add_argument("--concept")
            s.add_argument("--seed", type=int, default=7)
            s.add_argument("--octree", type=int, default=384)
            s.add_argument("--faces", type=int, default=40000)
        if name == "parts":
            s.add_argument("--glb")
            s.add_argument("--preview")
            s.add_argument("--flip", action="store_true")
    a = p.parse_args()
    {"ref": ref, "concept": concept, "mesh": mesh, "parts": parts, "all": all_stages}[a.cmd](a)


if __name__ == "__main__":
    main()
