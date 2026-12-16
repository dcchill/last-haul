import contextlib
import io
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

import numpy as np
from PIL import Image

sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import cli
import core
import delivery
import geometry
import jobs
import materials


class Factory(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.path = Path(tmp.name)
        self.recipes = materials.catalog()

    def test_catalog(self):
        for row in self.recipes.values():
            with self.subTest(row['id']):
                materials.generate(row,self.path,64)
        self.assertTrue({'paint','aluminum','wood','weave','concrete','glass','paper','plastic'}
                        <= {r['family'] for r in self.recipes.values()})

    def test_seed(self):
        recipe = self.recipes['field_paint']
        def render(seed):
            return materials.generate(recipe,self.path,128,seed)
        self.assertEqual(render(42),render(42))
        self.assertNotEqual(render(42)['wear'],render(43)['wear'])

    def test_normal_opengl(self):
        ramp = np.tile(np.arange(10,dtype='f'),(10,1))
        self.assertLess(materials.normal(ramp)[5,5,0],.5)
        self.assertGreater(materials.normal(ramp.T)[5,5,1],.5)

    def test_bad_map(self):
        materials.generate(self.recipes['ceramic'],self.path,64)
        Image.new('RGB',(64,64)).save(self.path/'normal.png')
        with self.assertRaisesRegex(ValueError,'E_NORMAL'):
            materials.validate(self.path,64)

    def test_polymer(self):
        r = self.recipes['molded']
        m = materials.generate(r,self.path,128,environment='everglades',history='neglected')
        self.assertEqual(m['metallic']['max'],0)
        with self.assertRaisesRegex(ValueError,'E_CONTROL'):
            materials.parameters({'roughness_offset':float('nan')})

    def test_assets_and_masks(self):
        for a in jobs.assets().values():
            core.schema('asset',a)
            deps,g = geometry.inspect(a)
            self.assertEqual(g['source_sha256'],deps[a['source']])
            self.assertGreater(g['triangles'],0)
        masks = geometry.masks(jobs.assets()['lamp'],self.path)
        self.assertTrue(all(c.max()>.1 for c in masks))
        with self.assertRaisesRegex(ValueError,'E_UNIQUE'):
            geometry.masks(jobs.assets()['roadblock'],self.path)

    def test_presets(self):
        a = jobs.assets()['medical_case']
        with self.assertRaisesRegex(ValueError,'E_BUDGET'):
            jobs.resolve(a | {'size':2048})
        with self.assertRaisesRegex(ValueError,'E_SCHEMA'):
            jobs.resolve(a | {'seed':-1})
        with self.assertRaisesRegex(ValueError,'E_PATH'):
            core.confined(self.path,'../foreign')

    def test_pressure_and_missing_tool(self):
        with patch('core.gpu',return_value=[[24576,8400]]):
            with self.assertRaisesRegex(ValueError,'E_PRESSURE'):
                core.headroom(256)
        with patch('jobs.locate',return_value=None):
            self.assertIsNone(jobs.material_maker()[0])

    def test_cache_and_recovery(self):
        a = jobs.assets()['medical_case']
        with patch.object(jobs,'STAGE',self.path), patch('jobs.versions',return_value={'instamat':None}):
            folder,j = jobs.prepare(a)
            self.assertEqual(jobs.prepare(a)[0],folder)
            (folder/'input/model.glb').write_bytes(b'changed')
            with self.assertRaisesRegex(ValueError,'E_SOURCE'):
                jobs.verify_inputs(folder,j)
            self.assertNotEqual(jobs.prepare(a | {'seed':1})[0],folder)

    def test_studio_wait(self):
        j = dict(asset=jobs.assets()['kestrel'],state='AWAITING_STUDIO')
        with patch('jobs.verify_inputs'), patch('jobs.run') as external:
            jobs.texture(self.path,j)
            external.assert_not_called()
            core.write(self.path/'studio/return/rights.json',dict(confirmed=False))
            with self.assertRaisesRegex(ValueError,'E_LICENSE'):
                jobs.texture(self.path,j)

    def test_cache_changed_only(self):
        r = self.recipes['rubber']
        with patch.object(materials,'STAGE',self.path), patch('materials.catalog',return_value={'rubber':r}):
            materials.library(True,64,None)
            with patch('materials.generate',wraps=materials.generate) as generate:
                materials.library(True,64,None)
                generate.assert_not_called()
                r['relief'] += .01
                materials.library(True,64,None)
                generate.assert_called_once()

    def test_release_and_rollback_in_temp_only(self):
        # Exercise the real file and approval operations with a synthetic validated report.
        a = jobs.assets()['medical_case']
        with patch.object(jobs,'STAGE',self.path), patch('jobs.versions',return_value={'instamat':None}), \
                patch.object(delivery,'ROOT',self.path):
            folder,j = jobs.prepare(a)
            j['runtime'] = ['basecolor','normal','orm']
            j['validation']['maps'] = materials.generate(self.recipes[a['recipe']],folder/'maps',a['size'])
            j['outputs'] = {'maps/'+k+'.png':m['sha256'] for k,m in j['validation']['maps'].items()}
            (folder/'import_check').mkdir()
            for k in j['runtime']:
                (folder/'import_check'/(k+'.png.import')).write_text('[params]\nmipmaps/generate=true')
            j['validation']['import'] = {k:{'width':a['size']} for k in j['runtime']}
            j['validation']['runtime_hash'] = delivery.runtime_hash()
            metrics = dict(draws=3,primitives=10)
            result = dict(geometry_equal=True,bindings=1,before=metrics,after=metrics,renderer='forward_plus')
            j['validation']['engine'] = result
            core.write(folder/'performance.json',result)
            Image.new('RGB',(64,64)).save(folder/'comparison.jpg')
            jobs.record(folder,j,'NEEDS_REVIEW')
            token = delivery.approval_token(folder,j)
            with self.assertRaisesRegex(ValueError,'E_APPROVAL'):
                delivery.publish(folder,j,token)
            delivery.approve(folder,j,token,'test','synthetic')
            delivery.publish(folder,j,token)
            target = delivery.target(j)
            base = target/'basecolor.png'
            original = base.read_bytes()
            base.write_bytes(b'foreign change')
            with self.assertRaisesRegex(ValueError,'E_CONFLICT'):
                delivery.rollback(folder,j)
            base.write_bytes(original)
            delivery.rollback(folder,j)
            self.assertFalse(target.exists())
            self.assertEqual((folder/'withdrawn/basecolor.png').read_bytes(),original)

    def test_batch_requires_dry_run(self):
        with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit):
            cli.parser().parse_args(['batch','--class','all'])


if __name__=='__main__':
    unittest.main()
