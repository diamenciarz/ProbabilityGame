import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
from sim import *
import pickle
N=400; B=6.0
R={1:4.0,2:4.0*0.925,3:4.0*0.85}
out={}
with Pool() as p:
    # (b) hoarding
    for name,mk in [('special1',lambda k:[(1,B/4)]*k),('plain2',lambda k:[(2,B/8)]*k),('plain3',lambda k:[(3,B/12)]*k)]:
        for pen in [0.03,0.05,0.08,0.10]:
            row=[]
            for k in range(1,9):
                e=evaluate(dict(bags=mk(k),R=R,pen=pen,q=0.125,use=1.0),N,p); out[('b',name,pen,k)]=e; row.append(e)
            best=max(range(8),key=lambda i:row[i]['dps'])+1
            print('(b)',name,'pen %.2f'%pen,'DPS',['%.2f'%e['dps'] for e in row],'react',['%.2f'%e['ra'] for e in row],'bestk',best,flush=True)
    # (c) sinks
    for q in [0,1/12,1/10,1/8,1/6,1/4]:
        for name,bags in [('2xplain3',[(3,B/12)]*2),('3xplain3',[(3,B/12)]*3),('2xspecial1',[(1,B/4)]*2),('2xplain2',[(2,B/8)]*2),('1xplain3',[(3,B/12)])]:
            e=evaluate(dict(bags=bags,R=R,pen=0.05,q=q,use=1.0),N,p); out[('c',name,q)]=e
        a=out[('c','2xplain3',q)]; s=out[('c','2xspecial1',q)]
        print('(c) q=%.3f'%q,'2xplain3: dps %.2f react %.2f lock med/p90 %.1f/%.1f partial med/p90 %.1f/%.1f sinks %.1f duds %.1f'%(a['dps'],a['ra'],a['lock_med'],a['lock_p90'],a['part_med'],a['part_p90'],a['sink'],a['duds']),'| 2xspecial1 dps %.2f react %.2f duds %.1f'%(s['dps'],s['ra'],s['duds']),flush=True)
pickle.dump(out,open(HERE+'/exp_c.pkl','wb'))
