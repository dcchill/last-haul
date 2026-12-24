"""Replay alternate Millrace arrangements on the same street in separate projects."""
import argparse
import sys

from . import city_study
from .market_hall import KEY, WAY, compiled
from .plan import require
from .site_frame import SiteFrames

DIMENSIONS = {"exchange": (22.,21.5), "narrow": (19.,18.5)}


def study(name, lighting):
    width,depth = DIMENSIONS[name]
    frame = SiteFrames().resolve(WAY,width=width,depth=depth)
    p = compiled(frame)
    require(p["review_only"] and p["id"]==KEY and p["parcel_id"]==WAY,"off-site trial")
    work = city_study.prepare([KEY])
    # Bind only the copied project's entry point to the exact GIS result, so
    # Blender and the standard-library checks replay the same room decisions.
    recipe = work/city_study.TOOLS/"market_hall.py"
    needle = "def compiled(frame=None,**settings):"
    text = recipe.read_text()
    require(text.count(needle)==1,"trial recipe changed")
    recipe.write_text(text.replace(needle,needle+f"\n    frame={frame!r}"))
    camera = work/"scripts/world/puas/market_hall_poses.gd"
    text = camera.read_text().replace("const VIEWS :=", "const MAIN :=")
    camera.write_text(text+f"\nconst VIEWS := {name.upper()}\n")
    city_study.build(work,"compile")
    for module,params in (("lots",["--write"]),("city_check",[])):
        print(city_study.invoke(work,module,[sys.executable,"-m","tools.architecture.puas."+module,*params]))
        if module=="lots":
            city_study.run_engine(work,KEY,"bake")
    city_study.run_engine(work,KEY,"walk")
    for mode in lighting:
        city_study.run_engine(work,KEY,mode)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("variant",choices=sorted(DIMENSIONS))
    parser.add_argument("--light",nargs="+",choices=["day","night","fog"],default=[])
    args=parser.parse_args()
    study(args.variant,args.light)
