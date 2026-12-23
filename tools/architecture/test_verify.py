"""Mutate private copies of the deployed fixtures. No GIS dependencies."""
from copy import deepcopy
import unittest
from unittest.mock import patch

import woodlands
from verify import BEND, checked_surveys, read, validate_bend, validate_property


class RecoverySources(unittest.TestCase):
    def test_regional_rollback(self):
        read_text = woodlands.Path.read_text
        for file, before, after, error in [
            ("dem_terrain.gd", "CANOPY.SPECIES.size()", "2", "CANOPY"),
            ("dem_terrain.gd", "_tree_kinds[species][1]", "_tree_kinds[species][0]", "_dress_far_tree"),
            ("dem_terrain.gd", "_plants.meshes.pasture_far", "_far_tuft", "pasture_far"),
            ("cove_recovery.gd", "const FIRST := 8", "const FIRST := 23", "FIRST"),
            ("cove_recovery.gd", '"forest_leaves_04"', '"forest_leaves_02"', "Woodlands soil"),
            ("cove_recovery.gdshaderinc", "course(turf_diffuse", "course(loam_diffuse", "turf_diffuse"),
            ("cove_outcrop.gd", '"talus3"', '"talus2"', "talus3"),
            ("canopy.glb.import", "meshes/generate_lods=true", "meshes/generate_lods=false", "generate_lods"),
            ("cove_understory.gdshader", "texture(relief,", "texture(pigment,", "relief"),
            ("cove_building.gd", 'fittings("lunch_room")', 'fittings("main_street")', "lunch_room"),
            ("cove_fittings.gd", "_tractor_finish(slot)", "finish(slot)", "_tractor_finish"),
            ("serrate_nor_gl.jpg.import", "compress/normal_map=1", "compress/normal_map=2", "normal packing"),
            ("oxblood.jpg.import", "mipmaps/generate=true", "mipmaps/generate=false", "mipmaps"),
        ]:
            def changed(path, **kwargs):
                text = read_text(path, **kwargs)
                return text.replace(before, after) if path.name == file else text

            with self.subTest(file=file, change=before), patch.object(woodlands.Path, "read_text", changed):
                with self.assertRaisesRegex(ValueError, error):
                    woodlands.check_recovery()

    def test_orphaned_slots(self):
        # Leave every material and mesh in the file but point the site at another mesh.
        glb = woodlands.glb
        for asset, name, other in [("fleet", "tractor", "pickup_truck"),
                                   ("lunch_room", "diner_booth", "stool")]:
            def changed(path):
                model = glb(path)
                if path.stem == asset:
                    nodes = {n["name"]: n for n in model["nodes"]}
                    nodes[name]["mesh"] = nodes[other]["mesh"]
                return model

            with self.subTest(name=name), patch.object(woodlands, "glb", changed):
                with self.assertRaisesRegex(ValueError, name+" material slots"):
                    woodlands.check_recovery()


class PropertyContract(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.land=read(BEND)

    def setUp(self):
        self.house=deepcopy(self.land["blocks"]["block_164"])

    def reject(self,fragment):
        with self.assertRaisesRegex(ValueError,fragment):
            validate_property("house",self.house)

    def test_missing_program(self):
        del self.house["family"]
        self.reject("missing family")

    def test_wrong_room(self):
        self.house["searches"][0]["room"]="Stairwell"
        self.reject("wrong room")

    def test_luggage(self):
        row=self.house["searches"][0]
        self.house["furniture"][row["index"]][0]="duffel_bag"
        self.house["searches"]=[row]
        self.reject("unjustified fallback")

    def test_required_nav_footprint(self):
        del self.house["site_cuts"]
        self.reject("missing site_cuts")

    def test_damage_to_pier(self):
        self.house["site_cuts"][0][2]=float("nan")
        self.reject("invalid support")

    def test_double_support(self):
        self.house["site_cuts"].append(self.house["site_cuts"][0])
        self.reject("repeated site")

    def test_cafe_splashback(self):
        self.house=deepcopy(self.land["blocks"]["block_150"])
        west=next(w for w in self.house["walls"] if w[0]=="z" and w[5]==-1)
        west[6][0][2]=1.8
        self.reject("range hood")

    def test_double_budget(self):
        self.house["containers"]["stores"]="quick_bag"
        self.reject("obsolete single")

    def test_single_crate(self):
        self.house["searches"]=self.house["searches"][:1]
        self.reject("distributed storage")

    def test_occupied_tabletop(self):
        target=next(s for s in self.house["searches"] if s["role"]=="surface")
        target["at"][1]+=.03
        self.reject("unsupported")

    def test_inaccessible(self):
        self.house["searches"][0]["stand"][0]+=4
        self.reject("interaction range")

    def test_duplicate_handle(self):
        self.house["searches"].append(self.house["searches"][0])
        self.reject("duplicated fixture")

    def test_unclassified_fixture(self):
        self.house["searches"][0]["role"]="anything"
        self.reject("unjustified fallback")

    def test_duplicate_layout(self):
        blocks=self.land["blocks"].copy()
        clone=deepcopy(blocks["block_164"])
        for field in ("rooms","furniture","bays","searches"):
            clone[field]=blocks["block_162"][field]
        blocks["block_164"]=clone
        with self.assertRaisesRegex(ValueError,"duplicates"):
            validate_bend(dict(self.land,blocks=blocks))

    def test_bake_and_budget(self):
        validate_bend(self.land)
        a,b=checked_surveys("badlands",self.land)
        self.assertEqual(a["items"],b["items"])
        self.assertGreater(b["searches"],a["searches"])
