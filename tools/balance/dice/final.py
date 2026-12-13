import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
from scan import *
import pickle
from sim import evaluate, Pool
import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
B=6.0
# --- top special die at 1-die budget B (mean face price, no Doubles tax: 1-die bag cannot double)
best=[]
for ws in itertools.product(range(4),repeat=6):
    T=sum(ws)
    if T<4 or T>8: continue
    d=[(i+1,w) for i,w in enumerate(ws) if w>0]
    if mprice(d)<=B+1e-9:
        dl=delta(d); best.append((np.mean(list(dl.values())),min(dl.values()),max(dl.values()),ws,mprice(d),stats(d)[0]))
best.sort(reverse=True)
print('top legal 1-die specials @B=6 (class-avg adv vs std d6, min, max, weights over faces 1..6, price, mean):')
for b in best[:5]: print(' %.2f %.2f %.2f'%b[:3],b[3],'price %.2f mean %.2f'%b[4:])
# plain dice at B/3
for name,faces,w in [('Brass d6',[1,2,3,'E','W','B'],[1]*6),('plain A',[1,2,3,'E'],[2,2,1,1]),('plain B',[1,1,2,2,3,'E'],[1]*6),('plain C',[1,2,3,'M','W','E'],[1]*6)]:
    d=die(faces,w); print(name,faces,w,'price %.2f'%mprice(d))
# --- sink tilt with special-bag budget premium
N=400
R={1:4.0,2:4.0*0.925,3:4.0*0.85}
prem={}
with Pool() as p:
    for q in [0,1/12,1/8,1/6]:
        row=[]
        p3=evaluate(dict(bags=[(3,B/12)]*2,R=R,pen=0.05,q=q,use=1.0),N,p)
        for m in [1.0,1.1,1.2,1.3,1.4]:
            sp=evaluate(dict(bags=[(1,m*B/4)]*2,R=R,pen=0.05,q=q,use=1.0),N,p)
            prem[(q,m)]=(sp,p3); row.append('%.2f/%+.2f'%(p3['dps']/sp['dps'],p3['ra']-sp['ra']))
        print('q=%.3f p3/special DPS ratio/react diff by special budget multiplier [1,1.1,1.2,1.3,1.4]:'%q,row,flush=True)
pickle.dump(prem,open(HERE+'/prem.pkl','wb'))
