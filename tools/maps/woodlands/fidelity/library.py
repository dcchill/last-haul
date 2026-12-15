"""Build every shared Woodlands prop override. No edits to source GLBs."""
import sys
from pathlib import Path
sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).resolve().parent))
import json
from families import FLEET
from forms import ROOT,groups,save
import rooms,equipment,dress,workshop

rooms.build()
equipment.build()
dress.build()
workshop.build()
census = json.loads((ROOT/'Documentation/Woodlands/fidelity/before/census.json').read_text())
keys = {Path(path).stem for path in census['assets'] if path.startswith('res://')}
expected = (keys - FLEET) | {'shopbench'}
assert FLEET <= keys and set(groups)==expected, expected.symmetric_difference(groups)
save('valley_props.glb')
