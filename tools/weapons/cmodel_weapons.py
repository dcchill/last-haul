"""
Weapon models from real firearms through the cmodel pipeline (C:/Users/daria/Desktop/cmodel by default).

  python tools/weapons/cmodel_weapons.py concept <model> [--seeds 1,2,3]   # stage 1: concept images to pick from
  python tools/weapons/cmodel_weapons.py mesh <model> --concept <png> [--seed N] [--faces N]
                                                                            # stages 2+3: Trellis2 + faceted low-poly
  python tools/weapons/cmodel_weapons.py parts <model> [--glb <faceted glb>] # stage 4: orient, scale, split, export

  <model> is one of rifle, smg, shotgun, pistol (WeaponModels ids).

Stage 1 takes the game's procedural model, rendered in a three-quarter view with the muzzle to the right
(`godot --path . res://tests/screenshot.tscn -- weaponref:<model> <cmodel>/input/weapons/ref_<model>.png`),
and has Qwen-Image-Edit redraw it as the real firearm in the faceted low-poly style. The render fixes the
orientation and framing; the prompt replaces the design.
Stage 2 is TRELLIS.2 (cmodel's graph); stage 3 is cmodel's blender_process.py with --no-rig --no-symmetry
(firearms are not mirror-symmetric, so the X-symmetric decimation used for characters is off).
Stage 4 is tools/weapons/weapon_parts.py: orients the mesh to the weapon frame, scales it to the real
firearm's length, cuts the magazine / action out as separate objects and writes assets/weapons/<model>/.
"""
import argparse
import importlib.util
import os
import shutil
import subprocess
import sys
import time

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CMODEL = os.environ.get("CMODEL_DIR", r"C:\Users\daria\Desktop\cmodel")

LOWPOLY = ("Render it as a stylised low-poly 3D game asset: simplified chunky shapes, large flat planes, solid flat "
           "colours without gradients, noise or fine texture, no text, no logos, no markings, no engraving. ")
FRAME = ("Keep the same orientation and camera angle as the input: the muzzle points to the right and the weapon is "
         "seen from its right side in a slight three-quarter view from above. The whole weapon is inside the image "
         "with empty margin on every side, centered, even flat studio lighting, no cast shadows, no floor, plain pure "
         "white background, the weapon alone: no hands, no people, no sling, no other objects.")

BLANK_FRAME = ("Product shot for 3D modeling: the muzzle points to the right, the weapon is seen from its right side in "
               "a slight three-quarter view from above, the whole weapon fits inside the image with empty margin on "
               "every side, centered, even flat studio lighting, no cast shadows, no floor, plain pure white "
               "background, the weapon alone: no hands, no people, no sling, no other objects.")

# Real firearm each game weapon is based on. length = overall length in metres (stock extended) used to scale.
WEAPONS = {
    "rifle": {
        "real": "M14 / M1A rifle",
        "length": 1.12,
        "prompt": "Redraw this as a realistic M14 (M1A) semi-automatic battle rifle: a traditional one-piece "
                  "walnut wood stock with no separate pistol grip, the wood runs continuously from the buttplate "
                  "under the receiver and along the barrel to just behind the muzzle; a short black upper handguard "
                  "on top of the barrel; black steel receiver with the operating rod handle on the right side; a "
                  "black 20-round box magazine sticking straight down just in front of the trigger guard; only the "
                  "last few centimetres of black barrel exposed, ending in a slotted flash suppressor with the "
                  "front sight; a black hunting rifle scope on top in low rings. ",
    },
    "smg": {
        "real": "H&K UMP45",
        "length": 0.69,
        "prompt": "Redraw this as a realistic Heckler & Koch UMP45 submachine gun: all-black polymer receiver with its "
                  "boxy slab-sided shape, one angular pistol grip with a large integrated trigger guard, exactly one "
                  "straight 25-round .45 magazine in front of the trigger guard, a short barrel stub just past the "
                  "front of the receiver, a solid black polymer skeleton stock extended to the rear, a top rail with "
                  "a small black red-dot reflex sight. No foregrip, no second grip. ",
    },
    "shotgun": {
        "real": "Remington 870",
        "length": 1.0,
        "prompt": "Redraw this as a realistic Remington 870 pump-action shotgun: walnut wood buttstock with a black "
                  "recoil pad, black steel receiver, a ribbed walnut wood pump forend around the magazine tube, an "
                  "18-inch black steel barrel with the magazine tube underneath it ending near the muzzle, and a "
                  "small brass bead front sight. ",
    },
    "pistol": {
        "real": "Glock 17",
        "length": 0.186,
        "prompt": "Redraw this as a realistic Glock 17 9mm pistol: one black polymer frame with the grip, finger "
                  "grooves and trigger guard, a squared black steel slide on top of the frame with rear slide "
                  "serrations and white-dot sights, the magazine fully inserted in the grip, the slide and frame "
                  "joined as one pistol with no gap. ",
    },
    # ---- added weapons (concepts drawn with --blank: there is no procedural layout guide for these)
    "m4": {
        "real": "M4A1 carbine",
        "length": 0.84,
        "prompt": "Redraw this as a realistic M4A1 carbine: black aluminium flat-top upper receiver with a top "
                  "picatinny rail and a small black red-dot reflex sight, black lower receiver with pistol grip and "
                  "trigger guard, a curved black 30-round STANAG magazine, a black quad-rail handguard, 14.5-inch "
                  "black barrel with an A2 front sight post and birdcage flash hider, collapsible black M4 stock "
                  "extended, charging handle at the rear of the upper. ",
    },
    "m16": {
        "real": "M16A4 rifle",
        "length": 1.0,
        "prompt": "Redraw this as a realistic full-length M16A4 service rifle, a long rifle not a carbine: fixed solid black "
                  "A2 triangular buttstock (not collapsible, no adjustment notches), black lower receiver with pistol "
                  "grip and trigger guard, a curved black 30-round magazine, black upper receiver with a carry handle "
                  "rear sight on top, a long round ribbed black handguard, a long 20-inch black barrel extending well "
                  "past the handguard with a tall triangular front sight post and a birdcage flash hider. No optic. ",
    },
    "ak47": {
        "real": "AK-47",
        "length": 0.88,
        "prompt": "Redraw this as a realistic AK-47 assault rifle: stamped black steel receiver with the dust cover and "
                  "the charging handle on the right side, a strongly curved orange-brown 30-round magazine, warm "
                  "brown wooden buttstock, wooden pistol grip, wooden lower handguard and upper handguard around the "
                  "gas tube, black steel barrel with the front sight post and a slant muzzle brake, tangent rear sight. ",
    },
    "mp5": {
        "real": "MP5A2",
        "length": 0.68,
        "prompt": "Redraw this as a realistic Heckler & Koch MP5A2 submachine gun with plain iron sights: no optic, no "
                  "red dot, no scope, no rails. Black stamped steel receiver with a slim cocking tube running above "
                  "the barrel, a small round ring rear sight and a hooded ring front sight, a slim strongly curved "
                  "black 30-round 9mm magazine, a slim black ribbed rounded handguard, black pistol grip and trigger "
                  "group, a fixed solid black buttstock, a short barrel. ",
    },
    "m1911": {
        "real": "M1911",
        "length": 0.216,
        "prompt": "Redraw this as a realistic Colt M1911 .45 pistol in dark gunmetal black steel (no blue): slide with rear "
                  "slide serrations and small fixed sights, the frame with an exposed hammer, grip safety and thumb "
                  "safety, brown wooden grip panels, magazine fully inserted, slide and frame joined as one pistol. ",
    },
    "rem700": {
        "real": "Remington 700",
        "length": 1.06,
        "prompt": "Redraw this as a realistic Remington Model 700 bolt-action hunting rifle: brown walnut sporter stock "
                  "with a curved pistol-grip wrist and a black recoil pad, a dark gunmetal black steel round receiver "
                  "(no blue) with a bolt handle with a round knob sticking out sideways at the rear right of the "
                  "receiver, a long slim black steel barrel with no sights, a black hunting scope in two low rings on "
                  "top, no detachable magazine, no lever. ",
    },
    "m249": {
        "real": "M249 SAW",
        "length": 1.04,
        "prompt": "Redraw this as a realistic M249 SAW light machine gun: black boxy steel receiver with a flat hinged feed "
                  "tray cover on top, a square black plastic 200-round ammunition box (not a drum) hanging under the "
                  "receiver in front of the trigger guard with a short belt of brass cartridges entering the side, "
                  "black pistol grip, a carrying handle above the barrel, black ribbed handguard, the bipod folded "
                  "flat forward against the underside of the barrel, black solid buttstock, flash hider. No optic. ",
    },
    "mini14": {
        "real": "Ruger Mini-14 Ranch Rifle",
        "length": 0.946,
        "prompt": "Redraw this as a realistic Ruger Mini-14 Ranch Rifle: light brown hardwood stock with a straight "
                  "wrist and no separate pistol grip, the stainless or silver steel receiver and slide with the "
                  "operating handle on the right side, a short black 20-round box magazine just in front of the "
                  "trigger guard, short brown wooden handguard on top, silver barrel with a front sight, a small "
                  "black ghost-ring rear sight. ",
    },
    "coachgun": {
        "real": "side-by-side coach gun",
        "length": 0.94,
        "prompt": "Redraw this as a realistic side-by-side double-barrel coach shotgun: two dark gunmetal black steel "
                  "barrels (no blue) joined side by side and clearly visible as two parallel tubes from above, a "
                  "brass bead at the muzzle, a short walnut splinter forend under the barrels, a dark steel break "
                  "action with two external hammers, two triggers and a top lever, a straight walnut buttstock. "
                  "No pump, no magazine tube. ",
    },
}


# Bare (no attachments) remakes of the Quaternius "Ultimate Gun Pack" (CC0, see assets/weapons/README.md):
# model -> (cmodel output name, source OBJ in <cmodel>/input/weapons_cc0/_src/pack/.../OBJ, game length in m).
# `remake` runs cmodel on the OBJ (accessories stripped in 3D first); `parts` then uses that output's GLB.
CC0_OBJ = os.path.join(CMODEL, "input", "weapons_cc0", "_src", "pack", "Ultimate Gun Pack - July 2019", "OBJ")
CC0 = {
    "pistol": ("qt_pistol3", "Pistol_3", 0.19),
    "m1911": ("qt_pistol1", "Pistol_1", 0.21),
    "smg": ("qt_smg1", "SubmachineGun_1", 0.50),
    "m4": ("qt_carbine1", "AssaultRifle2_1", 0.84),
    "ak47": ("qt_ak2", "AssaultRifle_2", 0.88),
    "rem700": ("qt_sniper1", "SniperRifle_1", 1.10),
    "rifle": ("qt_sniper4", "SniperRifle_4", 1.10),
    "shotgun": ("qt_shotgun1", "Shotgun_1", 1.00),
    "coachgun": ("qt_sawedoff", "Shotgun_SawedOff", 0.72),
}


def cc0_glb(model):
    name = CC0[model][0]
    return os.path.join(CMODEL, "output", name, f"{name}_rigged.glb")


def length_of(model):
    return CC0[model][2] if model in CC0 else WEAPONS[model]["length"]


def remake(a):
    name, obj, length = CC0[a.model]
    cmd = [sys.executable, os.path.join(CMODEL, "pipeline", "cmodel.py"), "run", os.path.join(CC0_OBJ, obj + ".obj"),
           "--name", name, "--subject", "weapon", "--style", "lowpoly", "--seed", str(a.seed), "--length", str(length),
           "--accessories", os.path.join(CC0_OBJ, "Accessories")]
    subprocess.run(cmd, cwd=CMODEL, check=True)


def _cm():
    spec = importlib.util.spec_from_file_location("cmodel", os.path.join(CMODEL, "pipeline", "cmodel.py"))
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def out_dir(model):
    d = os.path.join(CMODEL, "output", f"wpn_{model}")
    os.makedirs(d, exist_ok=True)
    return d


def concept(a):
    cm = _cm()
    cm.ensure_server()
    w = WEAPONS[a.model]
    ref = a.ref or os.path.join(CMODEL, "input", "weapons", f"ref_{a.model}.png")
    prompt = w["prompt"] + LOWPOLY + FRAME
    if a.blank:
        # No layout guide: the edit model draws the firearm from the description alone. Used when the
        # procedural layout pulls the redraw too far from the real weapon (different stock / grip layout).
        ref = os.path.join(CMODEL, "input", "weapons", "blank.png")
        if not os.path.exists(ref):
            subprocess.run([cm.COMFY_PY, "-c", "from PIL import Image; Image.new('RGB', (1280, 720), 'white')"
                            f".save(r'{ref}')"], check=True)
        prompt = (w["prompt"].replace("Redraw this as", "Draw") + LOWPOLY + BLANK_FRAME)
    if not os.path.exists(ref):
        raise SystemExit(f"missing reference render {ref} (see the docstring, or use --blank)")
    name = cm.upload(ref)
    cm.free_vram()
    for seed in [int(s) for s in a.seeds.split(",")]:
        g = cm.pose_graph(name, "none", seed)
        g["9"]["inputs"]["prompt"] = prompt
        t0 = time.time() - 1
        cm.run_prompt(g, f"concept {a.model} seed {seed}")
        img = cm.newest(os.path.join(cm.COMFY_OUT, "cmodel"), "posed", ".png", t0)
        dst = os.path.join(out_dir(a.model), f"concept_{'b' if a.blank else 's'}{seed}.png")
        shutil.copyfile(img, dst)
        print("  ->", dst)


def mesh(a):
    cm = _cm()
    cm.ensure_server()
    name = f"wpn_{a.model}"
    od = out_dir(a.model)
    cm.free_vram()
    t0 = time.time() - 1
    cm.run_prompt(cm.trellis_graph(cm.upload(a.concept), a.seed, name), "Trellis2")
    glb = cm.newest(os.path.join(cm.COMFY_OUT, "cmodel"), name, ".glb", t0)
    raw = os.path.join(od, f"{name}_trellis.glb")
    shutil.copyfile(glb, raw)
    shutil.copyfile(a.concept, os.path.join(od, f"{name}_concept.png"))
    cm.free_vram()
    fac = os.path.join(od, f"{name}_f{a.faces}")
    cmd = [cm.BLENDER, "-b", "--factory-startup", "-P", cm.BLENDER_SCRIPT, "--", "--input", raw, "--outdir", fac,
           "--name", f"{name}_f{a.faces}", "--faces", str(a.faces), "--height", "0", "--style", "faceted",
           "--palette", str(a.palette), "--no-rig", "--no-symmetry", "--simplify-voxel", str(a.simplify_voxel)]
    r = subprocess.run(cmd, capture_output=True, text=True)
    for line in (r.stdout + r.stderr).splitlines():
        if "[cmodel]" in line or "Error" in line or "Traceback" in line:
            print("  ", line)
    if r.returncode:
        raise SystemExit("Blender stage failed")
    print("faceted ->", fac)


def parts(a):
    od = out_dir(a.model)
    glb = a.glb or (cc0_glb(a.model) if a.model in CC0 else None)
    if glb and not os.path.exists(glb):
        raise SystemExit(f"missing {glb}: run `remake {a.model}` first")
    if not glb:
        cands = sorted([d for d in os.listdir(od) if d.startswith(f"wpn_{a.model}_f")])
        if not cands:
            raise SystemExit("no faceted output; run `mesh` first")
        d = os.path.join(od, cands[-1])
        glb = os.path.join(d, f"{cands[-1]}_rigged.glb")
    dst = os.path.join(REPO, "assets", "weapons", a.model)
    os.makedirs(dst, exist_ok=True)
    blender = os.path.join(CMODEL, "blender", "blender.exe")
    cmd = [blender, "-b", "--factory-startup", "-P", os.path.join(REPO, "tools", "weapons", "weapon_parts.py"), "--",
           "--input", glb, "--model", a.model, "--length", str(length_of(a.model)), "--out", dst]
    if a.preview:
        cmd += ["--preview", a.preview]
    if a.flip:
        cmd += ["--flip"]
    r = subprocess.run(cmd, capture_output=True, text=True)
    for line in (r.stdout + r.stderr).splitlines():
        if "[weapon]" in line or "Error" in line or "Traceback" in line:
            print("  ", line)
    if r.returncode:
        raise SystemExit("weapon_parts failed")


def main():
    p = argparse.ArgumentParser()
    sub = p.add_subparsers(dest="cmd", required=True)
    c = sub.add_parser("concept")
    c.add_argument("model", choices=WEAPONS)
    c.add_argument("--seeds", default="1,2,3")
    c.add_argument("--ref")
    c.add_argument("--blank", action="store_true", help="draw from the description only (no layout guide)")
    m = sub.add_parser("mesh")
    m.add_argument("model", choices=WEAPONS)
    m.add_argument("--concept", required=True)
    m.add_argument("--seed", type=int, default=7)
    m.add_argument("--faces", type=int, default=3000)
    m.add_argument("--palette", type=int, default=16)
    m.add_argument("--simplify-voxel", type=float, default=0.004)
    rm = sub.add_parser("remake", help="cmodel remake of the model's CC0 source gun, attachments stripped")
    rm.add_argument("model", choices=CC0)
    rm.add_argument("--seed", type=int, default=5)
    pr = sub.add_parser("parts")
    pr.add_argument("model", choices=WEAPONS)
    pr.add_argument("--glb")
    pr.add_argument("--preview")
    pr.add_argument("--flip", action="store_true", help="muzzle came out at the wrong end")
    a = p.parse_args()
    {"concept": concept, "mesh": mesh, "parts": parts, "remake": remake}[a.cmd](a)


if __name__ == "__main__":
    main()
