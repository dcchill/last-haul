"""Create a new review pass in an external folder using Blender 4.3 bpy."""

import argparse
import shutil

import bpy
import evidence as ev
import pilot
import studio
from forms import empty


def check_block(base, interface):
    """Rebuild the low-resolution recipe, then compare to the actual reviewed coordinates."""
    bpy.ops.wm.open_mainfile(filepath=str(base / "study.blend"), use_scripts=False, load_ui=False)
    approved = {o.name: [tuple(v.co) for v in o.data.vertices] for o in bpy.context.scene.objects}
    empty()
    draft = pilot.build(interface)
    if set(approved) != set(draft.report):
        raise ValueError("Changed region list. Review a new blockout")
    for obj in draft.objects:
        previous = approved[obj.name]
        current = obj.data.vertices
        if len(current) != len(previous) or any(
            abs(x - y) > 0.1 * draft.project.unit
            for a, b in zip(previous, current, strict=True)
            for x, y in zip(a, b.co, strict=True)
        ):
            raise ValueError(f"Changed outline in {obj.name}. Review a new blockout")


def create(stage, out, base=None):
    ev.capture.check_benchmark()
    if base:
        ev.reviewed_block(base)
    out.mkdir(parents=True, exist_ok=False)
    ev.register(out, ev.PILOT, ev.read(ev.HERE / "pilot.json"))
    interface = ev.read(stage / "before/interfaces.json")[ev.PILOT]
    ev.write(out / "bounds.json", interface)
    if base:
        for name in ("references.json", "bounds.json"):
            if ev.read(base / name) != ev.read(out / name):
                raise ValueError("Inputs differ from the reviewed blockout")
        check_block(base, interface)
        shutil.copy2(base / "review.json", out / "block-review.json")
    empty()
    art = pilot.build(interface, detail=bool(base))
    ev.write(out / "components.json", art.report)
    print(
        "Regions", len(art.objects), "triangles", sum(x["triangles"] for x in art.report.values()), flush=True
    )
    if base:
        from package import export
        from surfaces import texture

        texture(art, out)
        export(art, out)
    bpy.ops.wm.save_as_mainfile(filepath=str(out / "study.blend"))
    studio.render(out, bool(base))
    ev.capture.check_benchmark()
    ev.seal(
        out,
        ev.BASE + ev.FINISH if base else ev.BASE,
        [p for p in out.rglob("*") if p.is_file() and p.suffix in (".png", ".glb", ".blend", ".json")],
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stage", type=ev.external)
    parser.add_argument("pass_name")
    parser.add_argument("--from-block", type=ev.external)
    args = parser.parse_args()
    if not args.pass_name.isidentifier():
        parser.error("Use a new simple pass name")
    create(args.stage, args.stage / args.pass_name, args.from_block)
