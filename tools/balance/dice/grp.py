import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
from ctx import *
import json
P=json.load(open(HERE+'/face_prices.json'))['avg']
def mp(d):
    T=sum(w for _,w in d); return sum(w*P[str(f)] for f,w in d)/T
for c,(dl,att,cd,names) in GROUPS.items(): print(c,names,'group mean-price %.2f'%sum(mp(d) for d in dl),'per die %.2f'%(sum(mp(d) for d in dl)/len(dl)),'cd',cd)
