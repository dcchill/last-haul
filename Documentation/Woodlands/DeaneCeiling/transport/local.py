"""Build local angular normalization from the baked diffuse field."""
import numpy as np
from pathlib import Path
p=Path('.godot/transport/field.bin')
data=np.fromfile(p,'<f2').reshape(9,25,18,36,4).astype('f')
lobes=data[:,:,:6,:,:3]
# Preserve the six-direction sum around each probe. Black probes give no evidence.
mean=lobes.mean(axis=2,keepdims=True)
data[:,:,6:12,:,:3]=(lobes+.001)/(mean+.001)
np.testing.assert_allclose(data[:,:,6:12,:,:3].mean(2),1.,atol=1e-6)
data.astype('<f2').tofile(p.with_name('local.bin'))
