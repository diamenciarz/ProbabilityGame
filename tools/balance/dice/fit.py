import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
from ctx import *
import numpy as np, itertools, pickle
avg=defaultdict(float)
for c in classes:
    for k,v in demand(c).items(): avg[(k[0],k[1] if k[0]=='Pge' else 0)]+=v/10
def fv(f):
    d=die([f]); return sum(w*u1(d,t,p) for (t,p),w in avg.items())
U=avg[('Pplus',0)]
PRICE={f:fv(f)/U for f in [1,2,3,4,5,6,'E','M','W','S','B']}; PRICE['C']=-1.5
def price(d):
    T=sum(w for _,w in d); return sum(w*PRICE[f] for f,w in d)/T
rows=[]
base={c:ctx_value(c,STD_D6) for c in classes}
for ms in itertools.combinations_with_replacement(range(1,7),6):
    d=die(list(ms)); m,var=stats(d)
    dv=np.mean([ (ctx_value(c,d)-base[c]) /U for c in classes])
    # per class dv min/max
    pc=[(ctx_value(c,d)-base[c])/U for c in classes]
    rows.append((ms,m,var,price(d),dv,min(pc),max(pc)))
pickle.dump((rows,PRICE,dict(avg)),open(HERE+'/fit.pkl','wb'))
A=np.array([[r[1],r[2],r[3],r[4]] for r in rows])
mean,var,pr,dv=A.T
def r2(X,y):
    X=np.c_[X,np.ones(len(y))]; b,res,_,_=np.linalg.lstsq(X,y,rcond=None); p=X@b; return 1-((y-p)**2).sum()/((y-y.mean())**2).sum(), b
print('PRICE',{k:round(v,3) for k,v in PRICE.items()})
print('dv~mean',r2(mean[:,None],dv)); print('dv~mean,var',r2(np.c_[mean,var],dv)); print('dv~price',r2(pr[:,None],dv)); print('dv~price,var',r2(np.c_[pr,var],dv))
