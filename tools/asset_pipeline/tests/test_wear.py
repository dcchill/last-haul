"""Regression tests for the mixed-substrate study and shared controls."""
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

import numpy as np
from PIL import Image

sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import atlas
import core
import delivery
import geometry
import jobs
import materials


class WearTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.folder = Path(tmp.name)
        (self.folder/'input').mkdir()
        self.asset = jobs.assets()['rifle_m4_carbine']
        self.asset.update(size=256,negative_normal_limit=0)
        self.job = dict(asset=self.asset,geometry=dict(skipped_uv=0,atlas={
            'basecolor':'a.png','normal':'n.png','orm':'r.png'}))
        self.image('a',(54,58,63))
        self.image('r',(231,143,0))
        self.image('n',(128,128,255))

    def image(self,name,color):
        Image.new('RGB',(256,256),color).save(self.folder/'input'/(name+'.png'))

    def bake(self):
        metal = np.zeros((256,256),dtype='f')
        metal[:,:128] = 1
        edges = np.zeros_like(metal)
        edges[100:104,:] = 1
        with patch.object(atlas,'raster',return_value=[metal,1-metal,edges]):
            self.job['validation'] = {}
            atlas.generate(self.folder,self.job,None)
        return atlas.verify(self.folder,self.job)

    def test_materials_and_ao(self):
        first = self.bake()
        self.assertEqual(first,self.bake())
        packed = atlas.read_rgb(self.folder/'maps/orm.png',256)
        self.assertTrue((packed[:,:,0]==231).all())
        self.assertGreater(packed[100:104,:128,2].max(),140)
        self.assertEqual(packed[:,128:,2].max(),0)
        self.image('r',(220,143,0))
        with self.assertRaisesRegex(ValueError,'E_ATLAS authored AO'):
            atlas.verify(self.folder,self.job)

    def test_protected_marking(self):
        self.image('a',(197,36,14))
        self.bake()
        self.assertTrue((atlas.read_rgb(self.folder/'maps/basecolor.png',256)==[197,36,14]).all())

    def test_negative_normal_exception(self):
        path = self.folder/'input/n.png'
        with Image.open(path) as im:
            im.putpixel((2,3),(255,128,127))
            im.save(path)
        with self.assertRaisesRegex(ValueError,'negative source normals'):
            self.bake()
        self.asset['negative_normal_limit'] = 1
        self.bake()
        self.assertEqual(self.job['validation']['atlas']['negative_normals'],1)
        self.image('n',(128,128,128))
        with self.assertRaisesRegex(ValueError,'invalid source normals'):
            self.bake()

    def test_controls_and_substrate_schema(self):
        self.asset['controls'].update(density=0,edge=0)
        self.bake()
        result = self.job['validation']['atlas']
        self.assertEqual((result['scored_pixels'],result['exposed_metal_pixels']),(0,0))
        with self.assertRaisesRegex(ValueError,'E_SCHEMA'):
            core.schema('asset',self.asset | {'substrates':{'body':'unknown'}})
        with self.assertRaisesRegex(ValueError,'E_SUBSTRATE'):
            geometry.atlas_maps({},self.asset | {'substrates':{}})

    def test_map_contract(self):
        a = jobs.assets()['rifle_m4_carbine']
        _,g = geometry.inspect(a)
        self.assertEqual(g['skipped_uv'],17)
        self.assertEqual(set(g['atlas']),{'basecolor','normal','orm'})
        with self.assertRaisesRegex(ValueError,'E_UV'):
            geometry.inspect(a | {'collapsed_uv_limit':0})

    def test_render_gate_and_review_only(self):
        self.job.update(validation={},geometry={'uv':[{},{}]})
        metrics = dict(draws=2,primitives=1,texture_bytes=1,gpu_ms=2,cpu_ms=1)
        perf = dict(bindings=2,inventory_bindings=2,geometry_equal=True,before=metrics,after=metrics)
        jobs.check_render(self.job,perf)
        with self.assertRaisesRegex(ValueError,'E_BINDING'):
            jobs.check_render(self.job,perf | {'inventory_bindings':1})
        with self.assertRaisesRegex(ValueError,'E_PERF'):
            jobs.check_render(self.job,perf | {'after':metrics | {'draws':3}})
        with self.assertRaisesRegex(ValueError,'E_REVIEW_ONLY'):
            delivery.approve(self.folder,self.job,'','','')
        with self.assertRaisesRegex(ValueError,'E_REVIEW_ONLY'):
            delivery.publish(self.folder,self.job,'')

    def test_tile_marks(self):
        def pattern(**controls):
            return materials.scores(512,np.random.default_rng(7),materials.parameters(controls),.6)
        self.assertEqual(pattern(density=0).max(),0)
        self.assertTrue(np.array_equal(pattern(),pattern()))
        self.assertGreater(pattern(scratch_mm=.7).sum(),pattern(scratch_mm=.1).sum())
        self.assertFalse(np.array_equal(pattern(),pattern(degrees=90)))
