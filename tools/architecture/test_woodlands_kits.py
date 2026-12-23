"""Roll back individual Woodlands connections without changing the checkout."""
import unittest
from unittest.mock import patch

import woodlands
from woodlands_kits import check_kits


class WoodlandsKits(unittest.TestCase):
    def test_live_kits(self):
        check_kits()

    def test_source_rollback(self):
        read_text = woodlands.Path.read_text
        changes = [
            ("cove_grange.gd", 'fitting("grange","tackle"', 'fitting("grange","pull"', "tackle"),
            ("cove_building.gd", 'load(CAST+"_nor_gl.jpg")', 'load(CAST+"_diffuse.jpg")', "fracture"),
            ("cove_thresh.gdshader", "texture(stem,", "texture(fracture,", "stem"),
            ("cove_building.gd", 'fittings("fleet").fit', 'fittings("valley_props").fit', "fleet"),
            ("fleet.py", "from road_fleet import sedan", "from legacy import sedan", "road_fleet"),
            ("campus.gd", 'mat.resource_name=="road_red"', 'mat.resource_name=="fleet_red"', "road_red"),
            ("cove_fittings.gd", "i,_motor_finish(slot)", "i,finish(slot)", "_motor_finish"),
            ("cove_fittings.gd", 'set_shader_parameter("relief",paint.normal_texture)',
             'set_shader_parameter("relief",paint.albedo_texture)', "input relief"),
            ("cove_motor.gdshader", "pitting : hint_normal", "pitting : source_color", "pitting"),
            ("cove_town.gd", 'fitting(SERVICE,"hydraulic_lift"', 'fitting(SERVICE,"stack"', "hydraulic_lift"),
            ("cove_commerce.gd", '"dispensary_sign"', '"post_sign"', "Merchant sign for Pharmacy"),
            ("cove_commerce.gd", 'fitting(SHOPS,"sundry"+str(product)',
             'fitting(GLAZIER,"remedy"+str(product)', "sundry"),
            ("cove_frontage.gd", "HOUSE.cabin(lot)", "pass # HOUSE.cabin(lot)", "HOUSE.cabin"),
            ("cove_fittings.gd", 'load(ROOT+"homestead/"', 'load(ROOT+"lunch/"', "homestead"),
            ("homestead.glb.import", "meshes/generate_lods=true", "meshes/generate_lods=false", "generate_lods"),
            ("merchant_print.png.import", "mipmaps/generate=true", "mipmaps/generate=false", "mipmaps"),
        ]
        for file, before, after, expected in changes:
            def edited(path, **kwargs):
                text = read_text(path, **kwargs)
                return text.replace(before, after) if path.name == file else text

            with self.subTest(file=file, before=before), patch.object(woodlands.Path, "read_text", edited):
                with self.assertRaisesRegex(ValueError, expected):
                    check_kits()

    def test_swapped_mesh(self):
        # Keep both geometries and all materials in the file. Only change
        # the root node's reference, as a misnamed re-export would do.
        read_glb = woodlands.glb
        for kit, node, other in [
            ("grange", "hay_fork", "pull"),
            ("fleet", "car_rust", "car_green"),
            ("motor_service", "hydraulic_lift", "shop_crane"),
            ("merchants", "script_awning", "barber_awning"),
            ("homestead", "dining", "breakfast"),
        ]:
            def swapped(path):
                model = read_glb(path)
                if path.stem == kit:
                    nodes = {item["name"]: item for item in model["nodes"]}
                    nodes[node]["mesh"] = nodes[other]["mesh"]
                return model

            with self.subTest(kit=kit), patch.object(woodlands, "glb", swapped):
                with self.assertRaisesRegex(ValueError, f"{kit}/{node}"):
                    check_kits()
