"""Trace the installed Richmond review geometry to local credit and print records.

Read actual GLB material slots and fixture IDs, including their stock. This is
an offline source check, independent of approval and release decisions. Pass
--fonts on a build machine to inspect the fonts used for the open print jobs.
"""
import argparse
import ast
from collections import Counter, defaultdict
from hashlib import sha256
import json
from pathlib import Path
import re
import struct
import subprocess

from . import city_compile, city_transfers, furnish
from .city_plan import OUT, ROOT
from .plan import require

ASSETS = ROOT/"assets"
COVE = ASSETS/"terrain/cove"
WOOD = ROOT/"tools/maps/woodlands"
WORLD = ROOT/"scripts/world"
SCRIPTS = WORLD/"puas"
SHARED = ASSETS/"materials"
PHOTO = ROOT/"Documentation/Environment/Photoreal/Woodlands/Pass"
AMBIENT = dict(metal_painted="Metal046B",steel="Metal032",stainless="Metal009",
               concrete="Concrete034",drywall="PaintedPlaster017",tile="Tiles107",
               plastic="Plastic010",rubber="Rubber004",fabric="Fabric030",rust="Rust009",
               wood="Planks023A",soil="Ground079S",asphalt="Asphalt025C")
ORIGINAL = {"stainless_brushed","plastic_moulded","fabric_canvas"}
# Lock the reviewed printed content, including the Richmond masthead and labels.
# A changed transfer needs its source and font record checked with the image.
PRINT = {
    "richmond_transfer": (city_transfers.OUTPUT,Path(__file__).with_name("city_transfers.py"),
                 "d1be3a285b539694cce2d16e83589b0779990dab84c9cadbc8822732300c1ecc"),
    "transfer": (COVE/"transfers.png",WOOD/"fidelity/decals.py",
                 "a4c827850b9f207287eb8287621ebafb86976e8399dd1995e748c5a5e6b990be"),
    "main_street_print": (COVE/"main_street_print.png",WOOD/"main_street_print.py",
                 "da81aee7ea286b9fe1501d8696c360acaa165ad48c84c1b3544c1663be9d23c4"),
    "market_print": (COVE/"market_print.png",WOOD/"market_print.py",
                 "8eec879c494e7e522ae862972a0351d2bb5ded8ac3d3e5e04d429edcc95c47fe"),
    "merchant_print": (COVE/"merchant_print.png",WOOD/"merchant_print.py",
                 "c40cb1c78373f15ddd418d5db5da8fedf82a83f1232f5294b7aad535d2b31ec6"),
    "imprint": (COVE/"lunch/imprint.png",WOOD/"lunch_finishes.py",
                 "2cc95209148598e5f7aa787084282c6e42b4f130883358316c9e53fc6e44d9b5"),
    "road_ink": (COVE/"motor_print.png",WOOD/"motor_print.py",
                 "47550b9a53fc0a4ef60baef800a5bb4475dfaa1afeba780930826973c1f083e7"),
    "masthead": (OUT/"juniper_cover.png", Path(__file__).with_name("lunch_label.py"),
                 "3471566cec429379b8197b0957aca07d76ce387ed3a2e2060c834d8963fe4795"),
}


def _file(path):
    require(path.is_file() and path.stat().st_size>0, "missing source "+str(path))
    return path


def _json(path):
    return json.loads(_file(path).read_text(encoding="utf-8"))


def _glb(path, images=0):
    with _file(path).open("rb") as f:
        magic,version,length,n,tag=struct.unpack("<4sIII4s",f.read(20))
        require((magic,version,length,tag)==(b"glTF",2,path.stat().st_size,b"JSON"),"invalid GLB "+str(path))
        g=json.loads(f.read(n))
    require(len(g.get("images",[]))==images and
            all("uri" not in d for d in g.get("images",[])+g["buffers"]),
            "unexpected embedded or linked image at "+str(path))
    return g


def _dict(script,name):
    # Only the literal dictionary is consumed. No Godot execution or eval.
    start="const "+name+" := "
    require(script.count(start)==1,"unresolved binding "+name)
    return ast.literal_eval(script.split(start)[1].split("}",1)[0]+"}")


def _slots(path,names):
    g=_glb(path)
    meshes={node["name"]:g["meshes"][node["mesh"]] for node in g["nodes"] if "mesh" in node}
    require(names<=meshes.keys(),"missing models "+str(names-meshes.keys())+" in "+str(path))
    return {name:{g["materials"][p["material"]]["name"] for p in meshes[name]["primitives"]}
            for name in names}


def _collect():
    stationary=(SCRIPTS/"city_furnish.gd").read_text()
    joinery=_dict(stationary,"STATIONARY")
    groups=_dict(stationary,"GROUPS")
    counts=Counter()
    materials=set()
    stage=city_compile.stage()
    plans=stage["properties"]
    require(plans and stage["review_only"] and len(plans)==len(set(plans)), "invalid downtown registry")
    for key in plans:
        p=_json(OUT/(key+".json"))
        model=_glb(OUT/(key+".glb"))
        actual={m["name"] for m in model["meshes"]}
        materials.update(m["name"] for m in model["materials"])
        require(p["id"]==key and p["review_only"],"mismatched downtown source")
        for f in p["fixtures"]:
            counts[f["asset"]]+=1
            for item in f["stock"]:
                require(not item[0].startswith("joinery/"),"stationary goods without display")
                counts[item[0]]+=1
            if f["asset"].startswith("joinery/"):
                family=p["archetype"]
                require(f["asset"] in joinery.get(family,[]) and set(groups[family])<=actual,
                        "missing authored fitting "+f["asset"])
        if p.get("streetscape"):
            require((key=="main_1801" or p.get("survey_frame")) and set(r["kind"] for r in p["streetscape"])<={
                "forked_maple","pasture_maple","lamp","bin","hoop","hydrant","grass","weeds",
                "car_rust","delivery_van"},"unreviewed frontage asset")
    return plans,counts,materials


def _catalogue(counts):
    # Also include Deane's four side services and the model-backed foreground props.
    bounds=furnish._sources()
    active=defaultdict(set)
    for expr in counts:
        if not expr.startswith("joinery/"):
            require(expr in bounds or expr in furnish.LICENSED and expr!="tubes","unrecorded model "+expr)
        bank,name=expr.split("/")
        active[bank].add(name)
    banks={name:set(active[name]) for name in furnish.BANKS}
    banks["merchants"].update(["gas_service","vent","service_bell","pipe_switch"])
    banks["valley_props"].update(["foundation_broadleaf_weeds","dry_grass_tufts"])
    banks["fleet"]={"car_rust","delivery_van"}
    surfaces=defaultdict(set)
    for bank,names in banks.items():
        _file(WOOD/("fidelity/library.py" if bank=="valley_props" else bank+".py"))
        for name,keys in _slots(COVE/(bank+".glb"),names).items():
            for key in keys:
                surfaces[key].add(bank+"/"+name)
    _file(WOOD/"fidelity/road_fleet.py")
    sources=_json(ROOT/"Documentation/Woodlands/fidelity/manifest.json")
    registry=_json(ROOT/"data/kit.json")
    reworked=ast.literal_eval(next(n.value for n in ast.parse(
        (WOOD/"fidelity/workshop.py").read_text()).body if isinstance(n,ast.Assign)
                            and n.targets[0].id=="REWORK"))
    for name in banks["valley_props"] & reworked.keys():
        path=registry[name]["path"]
        require(path=="res://assets/realism_props/"+name+".glb" and any(
            row["id"]==name and row["path"].endswith("valley_props.glb#"+name)
            for row in sources["asset_variants"]),"missing refit evidence "+name)
        _file(ROOT/path.removeprefix("res://"))
    for record in ("Fleet","Homes","Shops"):
        _file(PHOTO/(record+".md"))
    desk=registry["office_desk"]
    require(desk.get("source")=="polyhaven:metal_office_desk" and
            desk["path"]=="res://assets/"+furnish.LICENSED["kit/office_desk"][0],
            "office adaptation source changed")
    _glb(ROOT/desk["path"].removeprefix("res://"),3)
    leaf=registry["kit_inst_doorleaf_security_155"]
    require(leaf["path"]=="res://assets/kit/inst/kit_inst_doorleaf_security_155.glb","unknown door source")
    _file(ROOT/"tools/kit/blender/arch.py")
    _file(ROOT/"tools/kit/blender/build.py")
    door=_glb(ROOT/leaf["path"].removeprefix("res://"))
    require(set(leaf["materials"])=={m["name"] for m in door["materials"]}
            and leaf["surface"]=="metal" and leaf["projection"]=="uv"
            and leaf["min"]==[.005,.008,-.0677] and leaf["max"]==[1.535,2.113,.0677]
            and leaf["tris"]==268 and sha256((ROOT/leaf["path"].removeprefix("res://")).read_bytes()
            ).hexdigest()=="3ba24b4ea7729272abdb87925d0fa23334cb81c1cb6cc1c3f4a65417320d0542",
            "security door source changed")
    return surfaces,leaf["materials"],len(banks["valley_props"] & reworked.keys())


def _credit(text,id):
    require("CC0 1.0" in text and ("polyhaven.com/a/"+id+")" in text or
            "ambientcg.com/view?id="+id+")" in text or "ambientcg.com/a/"+id+")" in text),
            "missing credit "+id)


def _binding(slots,door):
    local=city_transfers.OUTPUT
    path="res://"+local.relative_to(ROOT).as_posix()
    side=_file(local.with_suffix(".png.import")).read_text().splitlines()
    require({f'source_file="{path}"','mipmaps/generate=true','compress/mode=0',
             'detect_3d/compress_to=0'}<=set(side),"Richmond transfer import changed")
    finish=_file(SCRIPTS/"city_finish.gd").read_text()
    shader="res://"+_file(SCRIPTS/"city_leaf.gdshader").relative_to(ROOT).as_posix()
    require(f'preload("{path}")' in finish and f'preload("{shader}")' in finish
            and "label.albedo_texture = PRINT" in finish
            and all(f'"{name}"' in finish for name in door),"unresolved local finish")
    setup=_file(SCRIPTS/"city_furnish.gd").read_text()
    access=_file(SCRIPTS/"city_access.gd").read_text()
    streamed=_file(SCRIPTS/"city_cells.gd").read_text()
    street=_file(SCRIPTS/"city.gd").read_text()
    require("Finish.valley()" in setup and 'preload("city_finish.gd").valley()' in street
            and 'bank.palette["transfer"] = label' in finish and 'bank.load_set("valley_props")' in finish
            and "Finish.dress(" in access
            and "Interior.Installation.new()" in streamed and "build.finish()" in streamed,
            "recheck installation of local finishes")
    require(len(city_transfers.captions())==32 and slots["transfer"]
            and all(k.startswith("valley_props/") for k in slots["transfer"]),
            "uncovered Valley transfer")


def _maps(shell,slots,door):
    maps=set()
    shared=set()
    poly=set()
    def image(p):
        if p in maps:
            return
        with _file(p).open("rb") as f:
            require(f.read(8).startswith(b"\x89PNG\r\n\x1a\n" if p.suffix==".png" else b"\xff\xd8\xff"),
                    "invalid texture "+str(p))
        _file(p.with_suffix(p.suffix+".import"))
        maps.add(p)
    def triplet(stem,channels=("_diffuse","_nor_gl","_arm")):
        for name in channels:
            image(stem.parent/(stem.name+name+".jpg"))
    credits=(COVE/"CREDITS.md").read_text()
    surfaces=(SHARED/"CREDITS.md").read_text()
    image(SHARED/"shared/wear_mask.jpg")
    for asset in ("PaintedMetal004","PaintedMetal006","SurfaceImperfections003"):
        _credit(surfaces,asset)
    # Identify active palettes by the material names in each building file.
    library=_dict((SCRIPTS/"wharf.gd").read_text(),"FINISH")
    market={"brick","wash","wood","paving","asphalt","lot_grit"}
    for slot in shell:
        if slot in ("tile","checkers"):
            shared.add("tile")
        elif slot not in ("glass","stucco","awning"):
            require(slot in library,"unbound shell material "+slot)
            (poly if slot in market else shared).add(library[slot][0])
    if "awning" in shell:
        shared.add(library["linen"][0])
    if "stucco" in shell:
        poly.update(library[k][0] for k in ("brick","wash"))
    # Richmond blends fine asphalt with the cracked Woodlands scan.
    street=(SCRIPTS/"streets.gd").read_text()
    street_sources=set(re.findall(r'MARKET \+ "([a-z0-9_]+)"',street))
    require(street_sources=={"asphalt_02","cracked_concrete_02","leaf_scattered_gravel"},
            "street palette changed")
    poly.update(street_sources)
    for name in poly:
        _credit(credits,name)
        triplet(COVE/"market"/name)
    for name in ("sparse_grass","worn_asphalt","stony_dirt_path"):
        _credit(credits,name)
        require('"'+name+'"' in street,"missing street mapping")
        triplet(COVE/"woodlot/recovery"/name)
    require("res://assets/materials/asphalt/asphalt_" in street,"missing fine asphalt binding")
    shared.update(("wood","steel","rust","asphalt"))
    # The kit material library remaps plastic and stainless to authored sets.
    # Direct Cove material slots still use the scanned families of those names.
    pbr=_json(ROOT/"data/pbr_materials.json")
    keys=set(door)
    for name in ("runtime","city_furnish","furnish","streets_fittings"):
        keys.update(re.findall(r'"(pbr_[a-z0-9_@]+)"',(SCRIPTS/(name+".gd")).read_text()))
    for key in keys:
        color,_,variant=key[4:].partition("@")
        family=max((k for k in pbr["families"] if color.startswith(k+"_")),key=len)
        spec=pbr["families"][family]
        require(color[len(family)+1:] in spec["colours"] and (not variant or variant in pbr["variants"]),
                "unresolved procedural finish "+key)
        shared.add(spec["maps"])
    fixtures=_dict((WORLD/"terrain/cove_fittings.gd").read_text(),"SURFACE")
    for slot in slots:
        if slot in PRINT:
            continue
        if slot in ("oxblood","linen_top"):
            triplet(COVE/"lunch"/slot,("","_nor_gl","_arm"))
        elif slot.startswith("road_"):
            require(slot in ("road_blue","road_glass","road_oxide","road_tread","road_white"),
                    "unreviewed fleet channel "+slot)
            shared.update(("metal_painted","rust","rubber"))
        else:
            require(slot in fixtures and fixtures[slot][0],"unresolved binding "+slot)
            shared.add(fixtures[slot][0])
            if slot in ("homestead_check","homestead_spruce","homestead_coverlet","homestead_ridge","homestead_dogwood"):
                image(COVE/"homestead"/(slot.removeprefix("homestead_")+".jpg"))
                _file(WOOD/"homestead_textiles.py")
            if slot=="rind":
                _credit(credits,"pine_bark")
                # Exact 1K Poly Haven source conversions, reverified 2026-12-23.
                for file,digest in (("pine.jpg","ebbbbf078ac1979f0f643d92d70375eacbe90ad9a0ed88d176706640b0898ae4"),
                                    ("pine_n.jpg","ac99f0967ac8a185f9174ecd231a0bf401d1c661bbf602aad7ae394cda31867c")):
                    image(COVE/file)
                    require(sha256((COVE/file).read_bytes()).hexdigest()==digest,"unreviewed Pine Bark input")
                _file(WOOD/"canopy.py")
    for name in shared:
        if name in ORIGINAL:
            require("`"+name+"`" in surfaces,"missing authored surface "+name)
            _file(ROOT/"tools/textures/author_maps.py")
        else:
            require(name in AMBIENT,"unreviewed shared finish "+name)
            _credit(surfaces,AMBIENT[name])
        triplet(SHARED/name/name,("_albedo","_normal","_orm"))
    for key,(path,source,digest) in PRINT.items():
        image(path)
        _file(source)
        require(sha256(path.read_bytes()).hexdigest()==digest,"recheck printed source "+key)
    canopy=COVE/"canopy"
    _file(WOOD/"canopy_scans.py")
    _file(WOOD/"cove_canopy.py")
    _credit(credits,"trident_maple_bark")
    _credit(credits,"LeafSet010")
    for tree in ("forked_maple","pasture_maple"):
        far=tree+"_far"
        require(_slots(canopy/"canopy.glb",{tree,far})=={
            tree:{"trident_maple_bark","palmate"},far:{far}},"unreviewed canopy source")
        image(canopy/(far+".png"))
        image(canopy/(far+"_field.jpg"))
    triplet(canopy/"trident_maple_bark",("_Diffuse","_nor_gl","_arm"))
    image(canopy/"palmate_Diffuse.png")
    triplet(canopy/"palmate",("_nor_gl","_arm"))
    return len(maps),sorted(shared),sorted(poly)


def _typefaces(fonts):
    ttf=[]
    for family,stem in (("chakrapetch","ChakraPetch-Bold"),("ibmplexmono","IBMPlexMono-Medium")):
        folder=ASSETS/"ui/type"/family
        ttf.append(_file(folder/(stem+".ttf")))
        require("SIL Open Font License, Version 1.1" in (folder/"OFL.txt").read_text(),"missing font licence")
    if not fonts:
        return []
    from fontTools.ttLib import TTFont
    # Only a generator workstation needs the locally installed fonts.
    for family,style in (("Serif","Bold"),("Serif","Bold Italic"),("Sans","Bold")):
        p=subprocess.check_output(["fc-match","-f","%{file}",f"Liberation {family}:style={style}"],text=True)
        require(Path(p).name=="Liberation"+family+"-"+style.replace(" ","")+".ttf","font substitution")
        ttf.append(_file(Path(p)))
    for face in ("Sans-Black","Sans-BlackItalic","Sans-Bold","Serif-Bold"):
        ttf.append(_file(Path("/usr/share/fonts/noto/Noto"+face+".ttf")))
    for path in ttf:
        if path.name=="LiberationSans-Bold.ttf":
            require(sha256(path.read_bytes()).hexdigest()==city_transfers.FONT_HASH,
                    "recheck transfer font")
        with TTFont(path,lazy=True) as font:
            meta=font["name"]
            licence=(meta.getDebugName(13) or "")+" "+(meta.getDebugName(14) or "")
            require("Open Font License" in licence or "scripts.sil.org/OFL" in licence,
                    "unresolved face "+path.name)
    return [p.name for p in ttf]


def transfer_trial():
    """Measure the 32 original plate cells without executing the atlas generator.

    The original script writes transfers.png and endgrain.jpg on import.
    Only parse its caption data. No image or shared asset is changed.
    """
    from fontTools.ttLib import TTFont
    from PIL import ImageFont
    source=PRINT["transfer"][1]
    labels=ast.literal_eval(next(n.value for n in ast.parse(source.read_text()).body
                if isinstance(n,ast.Assign) and getattr(n.targets[0],"id","")=="plates"))
    require(len(labels)==32 and all(len(row)==2 for row in labels),"transfer layout changed")
    all_chars={character for lines in labels for line in lines for character in line}
    report={}
    for path in (ASSETS/"ui/type/chakrapetch/ChakraPetch-Bold.ttf",
                 ASSETS/"ui/type/ibmplexmono/IBMPlexMono-Medium.ttf",
                 Path(subprocess.check_output(
                      ["fc-match","-f","%{file}","Liberation Sans:style=Bold"],text=True)),
                 Path("/usr/share/fonts/noto/NotoSans-Bold.ttf")):
        with TTFont(path) as font:
            missing=sorted(all_chars-{chr(u) for u in font.getBestCmap()})
        base=ImageFont.truetype(str(path),110)
        sizes=[]
        margins=[]
        for lines in labels:
            previous=21
            for j,text in enumerate(lines):
                if not text:
                    continue
                px=int(min(146 if not lines[1] else 91-j*32,110*427/base.getlength(text)))
                l,t,r,b=base.font_variant(size=px).getbbox(text,anchor="mm")
                y=128 if not lines[1] else 87+92*j
                margins.append(min(256+l-22,y+t-21,489-(256+r),234-(y+b),y+t-previous))
                previous=y+b
                sizes.append(px)
        report[path.name]=dict(missing=missing,lines=len(sizes),minimum_px=min(sizes),
                              minimum_clearance_px=min(margins))
    return report


def verify(fonts=False):
    plans,counts,shell=_collect()
    slots,door,reworks=_catalogue(counts)
    images,shared,market=_maps(shell,slots,door)
    _binding(slots,door)
    return dict(properties=len(plans),unique_assets=len(counts),placements=sum(counts.values()),
                joinery=sum(k.startswith("joinery/") for k in counts),refits=reworks,
                shell_materials=len(shell),fixture_materials=len(slots),texture_files=images,
                shared=shared,market=market,print_sheets=len(PRINT),valley_transfers=sorted(slots["transfer"]),
                transfer_placements=sum(counts[k] for k in slots["transfer"]),
                font_metadata=_typefaces(fonts))


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--fonts",action="store_true")
    parser.add_argument("--transfer-trial",action="store_true",help="measure alternate lettering with Pillow")
    args=parser.parse_args()
    report=verify(args.fonts or args.transfer_trial)
    if args.transfer_trial:
        report["transfer_trial"]=transfer_trial()
    print(json.dumps(report,indent=2,ensure_ascii=False))
