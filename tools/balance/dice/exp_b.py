import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
from sim import *
import pickle
N=400
def Rc(r2,r3): return {1:4.0,2:4.0*r2,3:4.0*r3}
res={}
with Pool() as p:
    for Bv in [4.0,6.0,8.0,10.0]:
      for r3 in [1.0,0.85,0.7]:
        for k in [2,3,4]:
            out=[]
            for u in [0.5,1.0]:
                R=Rc((1+r3)/2,r3)
                sp=evaluate(dict(bags=[(1,Bv/4)]*k,R=R,pen=0.05,q=0,use=u),N,p)
                p3=evaluate(dict(bags=[(3,Bv/12)]*k,R=R,pen=0.05,q=0,use=u),N,p)
                res[(Bv,r3,k,u)]=(sp,p3)
                out.append('%.2f/%+.2f'%(p3['dps']/sp['dps'],p3['ra']-sp['ra']))
            print('B=%g r3=%.2f k=%d  u=.5 %s  u=1 %s'%(Bv,r3,k,out[0],out[1]),flush=True)
pickle.dump(res,open(HERE+'/exp_b.pkl','wb'))
