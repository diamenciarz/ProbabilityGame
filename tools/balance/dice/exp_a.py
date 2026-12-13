import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
from sim import *
import pickle,sys
N=400; B=6.0
def Rc(r2,r3): return {1:4.0,2:4.0*r2,3:4.0*r3}
res={}
def special(k): return [(1,B/4.0)]*k
def plain(n,k): return [(n,B/n/4.0)]*k
with Pool() as p:
    cap={}
    for u in [0.1,0.2,0.35,0.5,0.75,1.0]:
        c=evaluate(dict(bags=[(3,B/12),(3,B/12)],R={1:.25,2:.25,3:.25},pen=0,q=0,use=u),N,p)
        cap[u]=c['dice_rate']
    print('capacity dice/s',{u:round(v,2) for u,v in cap.items()},flush=True)
    for k in [1,2]:
      for r3 in [1.0,0.9,0.8,0.7,0.6,0.5]:
        r2=(1+r3)/2
        for u in cap:
            sp=evaluate(dict(bags=special(k),R=Rc(r2,r3),pen=0.05,q=0,use=u),N,p)
            p3=evaluate(dict(bags=plain(3,k),R=Rc(r2,r3),pen=0.05,q=0,use=u),N,p)
            p2=evaluate(dict(bags=plain(2,k),R=Rc(r2,r3),pen=0.05,q=0,use=u),N,p)
            res[(k,r3,u)]=(sp,p3,p2)
        print('k=%d r3=%.1f'%(k,r3),'DPS p3/sp by u:',['%.2f'%(res[(k,r3,u)][1]['dps']/res[(k,r3,u)][0]['dps']) for u in cap],'react(any) p3-sp:',['%+.2f'%(res[(k,r3,u)][1]['ra']-res[(k,r3,u)][0]['ra']) for u in cap],flush=True)
pickle.dump((cap,res),open(HERE+'/exp_a.pkl','wb'))
