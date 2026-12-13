import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
from sim import *
import pickle
N=400;B=6.0;R={1:4.0,2:4.0*0.925,3:4.0*0.85}
out={}
with Pool() as p:
    for q in [1/12,1/8,1/6]:
        row=[]
        for sk in [0.0,0.5,0.75,1.0,1.5]:
            sp=evaluate(dict(bags=[(1,B/4)]*2,R=R,pen=0.05,q=q,use=1.0,sk=sk),N,p)
            p3=evaluate(dict(bags=[(3,B/12)]*2,R=R,pen=0.05,q=q,use=1.0,sk=sk),N,p)
            out[(q,sk)]=(sp,p3); row.append('%.2f'%(p3['dps']/sp['dps']))
        print('q=%.3f p3/sp DPS by sink multiplier [0,.5,.75,1,1.5]'%q,row,flush=True)
pickle.dump(out,open(HERE+'/sk.pkl','wb'))
