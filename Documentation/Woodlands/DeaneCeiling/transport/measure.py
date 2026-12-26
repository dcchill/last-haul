"""Run with the pilot output folder as argument. Keep full source captures local."""
from pathlib import Path
import numpy as np
from PIL import Image
import sys,csv
src=Path(sys.argv[1])
out=Path(__file__).parent
def luminance(im):
    a=np.array(im.convert('RGB'),dtype='f')
    return .2126*a[:,:,0]+.7152*a[:,:,1]+.0722*a[:,:,2]
modes='base visibility bounce spec local joint'.split()
with (out/'views.csv').open('w') as f:
    w=csv.writer(f,lineterminator='\n')
    w.writerow('pose mode mean p10 under16_pct brighter4_pct darker4_pct mean_abs_delta'.split())
    for pose in ['entry','aisle','return']:
        for mode in modes:
            path=pose+'_'+mode
            im=Image.open(src/(path+'.png'))
            assert im.size==(2560,1440)
            y=luminance(im)
            if mode=='base': base=y
            delta=y-base
            im.convert('RGB').save(out/(path+'.jpg'),quality=96,subsampling=0)
            w.writerow([pose,mode,*np.round([y.mean(),np.percentile(y,10),100*(y<16).mean(),100*(delta>=4).mean(),100*(delta<=-4).mean(),np.abs(delta).mean()],3)])
with (out/'time.csv').open('w') as f:
    w=csv.writer(f,lineterminator='\n')
    w.writerow('series mode gpu50 gpu95 cpu50 elapsed50 elapsed95 calls_min calls_max'.split())
    for label,path in [('initial',src.parent/'initial'),('final',src)]:
        samples=list(csv.DictReader((path/'samples.csv').open()))
        assert len(samples)==144
        (out/(label+'.csv')).write_bytes((path/'samples.csv').read_bytes())
        for mode in sorted(set(r['mode'] for r in samples)):
            def col(k):return np.array([float(r[k]) for r in samples if r['mode']==mode])
            w.writerow([label,mode,*np.round([*np.percentile(col('gpu'),[50,95]),np.median(col('cpu')),*np.percentile(col('us')/1000,[50,95]),min(col('calls')),max(col('calls'))],3)])
with (out/'motion.csv').open('w') as f:
    w=csv.writer(f,lineterminator='\n')
    w.writerow('tick mode mean under16_pct mean_abs_delta'.split())
    for tick in range(450,757,6):
        for mode in ['base','local','joint']:
            y=luminance(Image.open(src/f'{mode}_{tick}.jpg'))
            if mode=='base': base=y
            w.writerow([tick,mode,*np.round([y.mean(),100*(y<16).mean(),np.abs(y-base).mean()],3)])
