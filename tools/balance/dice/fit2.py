import pickle, numpy as np, sys
import model
from model import *
def run(pge_pay):
    model.PAY['Pge']=pge_pay
    import importlib, ctx; importlib.reload(ctx)
    from ctx import ctx_value, classes, STD_D6, DEM
    import itertools
    avg=defaultdict(float)
    for c in classes:
        for k,v in ctx.demand(c).items(): avg[k[0]]+=v/10
    U=avg['Pplus']
    base={c:ctx_value(c,STD_D6) for c in classes}
    rows=[]
    for ms in itertools.combinations_with_replacement(range(1,7),6):
        d=die(list(ms)); m,var=stats(d)
        pc=[(ctx_value(c,d)-base[c])/U for c in classes]
        rows.append((ms,m,var,np.mean(pc),min(pc),max(pc)))
    A=np.array([[r[1],r[2],r[3]] for r in rows])
    X=np.c_[A[:,0],A[:,1],np.ones(len(A))]; b=np.linalg.lstsq(X,A[:,2],rcond=None)[0]
    X1=np.c_[A[:,0],np.ones(len(A))]; b1=np.linalg.lstsq(X1,A[:,2],rcond=None)[0]
    res=A[:,2]-X1@b1
    return rows,b,b1,res
for pay in [3,6,12]:
    rows,b,b1,res=run(pay)
    print('Pge payoff',pay,'mean+var fit: dv=%.3f*mean%+.4f*var'%(b[0],b[1]),' k=var/mean=%.4f'%(b[1]/b[0]),' mean-only resid sd %.3f max|res| %.3f'%(res.std(),abs(res).max()))
    if pay==3:
        idx=np.argsort(res)
        print('lowest resid',[(rows[i][0],round(res[i],2)) for i in idx[:3]]); print('highest resid',[(rows[i][0],round(res[i],2)) for i in idx[-5:]])
