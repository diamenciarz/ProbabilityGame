import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
from scan import *
rows=[]
dt0=dtax(BASE)[0]
for ws in itertools.product(range(4),repeat=6):
    T=sum(ws)
    if T<4 or T>8: continue
    d=[(i+1,w) for i,w in enumerate(ws) if w>0]
    m,var=stats(d); dl=delta(d); adv=dtax(d)[0]-dt0
    tot={c:dl[c]+adv for c in dl}
    rows.append(dict(ws=ws,mean=m,var=var,mp=mprice(d),dt=dtax(d)[0],P2=dtax(d)[1],P3=dtax(d)[2],price=price(d),maxadv=max(tot.values()),minadv=min(tot.values()),argc=max(tot,key=tot.get),tot=tot))
pickle.dump(rows,open(HERE+'/cmp.pkl','wb'))
rules={'A mean<=3.5':lambda r:r['mean']<=3.5+1e-9,
 'B mean+0.0125var<=3.5+0.0125*2.92':lambda r:r['mean']+0.0125*r['var']<=3.5+0.0125*35/12+1e-9,
 'C price w/o Doubles<=4.00':lambda r:r['mp']<=4.0+1e-9,
 'D price+Doubles<=4.83 (proposed)':lambda r:r['price']<=B0+1e-9}
for n,f in rules.items():
    L=[r for r in rows if f(r)]
    worst=sorted(L,key=lambda r:-r['maxadv'])[:3]
    dom=[r for r in L if r['minadv']>=-0.0 and r['maxadv']>0.05]
    print(n,'legal',len(L),'| strictly-better-everywhere',len(dom),'| max class advantage %.2f pips'%worst[0]['maxadv'],'| ≥+1.0 adv:',sum(r['maxadv']>=1.0 for r in L),'| ≥+0.5:',sum(r['maxadv']>=0.5 for r in L))
    for w in worst: print('    ',w['ws'],'mean %.2f price %.2f dt %.2f P3 %.3f maxadv %.2f in %s minadv %.2f'%(w['mean'],w['price'],w['dt'],w['P3'],w['maxadv'],w['argc'],w['minadv']))
