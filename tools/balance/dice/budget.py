import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
from ctx import *
import numpy as np, itertools, pickle, json
# --- class-specific face prices (pip-equivalents: damage-equiv / value of 1 pip on P+ sockets)
face_price_by_class={}
for c in classes:
    dm=DEM[c]; U=sum(w for (t,p),w in dm.items() if t=='Pplus')
    def fv(f):
        d=die([f]); return sum(w*u1(d,t,p) for (t,p),w in dm.items())/U
    face_price_by_class[c]={str(f):round(fv(f),2) for f in [1,3,4,6,'E','M','W','S']}
avg=defaultdict(float)
for c in classes:
    for k,v in DEM[c].items(): avg[(k[0],k[1] if k[0]=='Pge' else 0)]+=v/10
U=avg[('Pplus',0)]
def fvavg(f):
    d=die([f]); return sum(w*u1(d,t,p) for (t,p),w in avg.items())/U
PRICE={f:fvavg(f) for f in [1,2,3,4,5,6,'E','M','W','S','B']}; PRICE['C']=-1.5
json.dump(dict(by_class=face_price_by_class,avg={str(k):round(v,3) for k,v in PRICE.items()}),open(HERE+'/face_prices.json','w'),indent=1)
print('avg face prices',{str(k):round(v,2) for k,v in PRICE.items()})
for c,v in face_price_by_class.items(): print(c,v)
