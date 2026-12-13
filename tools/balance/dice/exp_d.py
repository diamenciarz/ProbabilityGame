import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
from sim import *
import pickle
N=400; B=6.0
out=pickle.load(open(HERE+'/exp_c.pkl','rb'))
print('(b) slot-only reaction, special1:')
for pen in [0.05,0.10]: print(' pen',pen,['%.2f'%out[('b','special1',pen,k)]['rs'] for k in range(1,9)])
for pen in [0.05,0.10]: print(' dps/peak special1 pen',pen,['%.2f'%(out[('b','special1',pen,k)]['dps']/max(out[('b','special1',pen,j)]['dps'] for j in range(1,9))) for k in range(1,9)])
res={}
with Pool() as p:
    for q in [0,1/12,1/8,1/6]:
        for r3 in [0.7,0.85,1.0,1.15,1.3]:
            R={1:4.0,2:4.0*(1+r3)/2,3:4.0*r3}
            sp=evaluate(dict(bags=[(1,B/4)]*2,R=R,pen=0.05,q=q,use=1.0),N,p)
            p3=evaluate(dict(bags=[(3,B/12)]*2,R=R,pen=0.05,q=q,use=1.0),N,p)
            res[(q,r3)]=(sp,p3)
        print('q=%.3f'%q,'ratio DPS p3/sp by r3 [.7,.85,1,1.15,1.3]:',['%.2f'%(res[(q,r)][1]['dps']/res[(q,r)][0]['dps']) for r in [0.7,0.85,1.0,1.15,1.3]],'react diff',['%+.2f'%(res[(q,r)][1]['ra']-res[(q,r)][0]['ra']) for r in [0.7,0.85,1.0,1.15,1.3]],'partial med/p90 p3',['%.1f/%.1f'%(res[(q,r)][1]['part_med'],res[(q,r)][1]['part_p90']) for r in [0.7,1.0,1.3]],flush=True)
pickle.dump(res,open(HERE+'/exp_d.pkl','wb'))
