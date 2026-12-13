import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
from budget import *
import time
STAR=PRICE['S']; RESET=4.0
def dtax(d):
    T=sum(w for _,w in d); p=defaultdict(float)
    for f,w in d:
        if isinstance(f,int) and f>=3: p[f]+=w/T
    P3=sum(x**3 for x in p.values()); P2=sum(3*x*x*(1-x) for x in p.values())
    return (P2*STAR+P3*(2*STAR+RESET))/3, P2, P3
def mprice(d):
    T=sum(w for _,w in d); return sum(w*PRICE[f] for f,w in d)/T
def price(d): return mprice(d)+dtax(d)[0]
BASE=die([1,2,3,4,5,6]); B0=price(BASE)
print('std d6 mean-price %.2f dtax %.2f total %.2f'%(mprice(BASE),dtax(BASE)[0],B0))
base_ctx={c:ctx_value(c,BASE) for c in classes}
def delta(d): return {c:(ctx_value(c,d)-base_ctx[c])/U for c in classes}
if __name__=='__main__':
    t0=time.time(); out=[]
    for ws in itertools.product(range(4),repeat=6):
        T=sum(ws)
        if T<4 or T>8: continue
        d=[(i+1,w) for i,w in enumerate(ws) if w>0]
        pr=price(d); 
        out.append((ws,pr,mprice(d),dtax(d)[0],stats(d)[0]))
    print(len(out),'candidates'); legal=[o for o in out if o[1]<=B0+1e-9]
    print(len(legal),'legal under budget',round(B0,2))
    res=[]
    for ws,pr,mp,dt,m in legal:
        d=[(i+1,w) for i,w in enumerate(ws) if w>0]
        dl=delta(d); v=list(dl.values())
        res.append((ws,pr,mp,dt,m,min(v),max(v),np.mean(v),max(dl,key=dl.get)))
    pickle.dump(res,open(HERE+'/scan_legal.pkl','wb'))
    print('time',time.time()-t0)
    strict=[r for r in res if r[5]>=-1e-9 and r[6]>0.05]
    print('strictly-better-or-equal in ALL classes (min dv>=0, max>0.05):',len(strict))
    for r in sorted(strict,key=lambda r:-r[6])[:8]: print(r[0],'price %.2f mean %.2f minDv %.2f maxDv %.2f cls %s'%(r[1],r[4],r[5],r[6],r[8]))
    big=[r for r in res if r[6]>=1.0]
    print('legal dice with >=+1.0 pip advantage in some class:',len(big))
    for r in sorted(big,key=lambda r:-r[6])[:10]: print(r[0],'price %.2f mean %.2f minDv %.2f maxDv %.2f cls %s'%(r[1],r[4],r[5],r[6],r[8]))
