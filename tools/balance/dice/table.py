import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
from scan import *
import pickle
rows=pickle.load(open(HERE+'/cmp.pkl','rb'))
# approx dtax = K*sum p^2 (v>=3)
def M2(d):
    T=sum(w for _,w in d); return sum((w/T)**2 for f,w in d if isinstance(f,int) and f>=3)
xs=np.array([M2([(i+1,w) for i,w in enumerate(r['ws']) if w>0]) for r in rows]); ys=np.array([r['dt'] for r in rows])
K=(xs@ys)/(xs@xs); print('dtax≈K*M2, K=%.2f'%K,'rmse %.2f'%np.sqrt(((ys-K*xs)**2).mean()))
for r in rows: pass
# per-class best legal dice
legal=[r for r in rows if r['price']<=B0+1e-9]
for c in classes:
    b=max(legal,key=lambda r:r['tot'][c]); print('best legal for',c,b['ws'],'adv %.2f price %.2f mean %.2f'%(b['tot'][c],b['price'],b['mean']))
def show(name,faces,weights):
    d=die(faces,weights); m,v=stats(d) if any(isinstance(f,int) for f in faces) else (0,0)
    p=price(d); dt=dtax(d)
    dl={c:delta(d)[c]+dt[0]-dtax(BASE)[0] for c in classes} if all(isinstance(f,int) for f in faces) else None
    leg='LEGAL' if p<=B0+1e-9 else 'ILLEGAL'
    s='%-22s faces %-26s w %-26s mean %.2f price %.2f (doubles %.2f) P(pair)%.2f P(trip)%.3f -> %s'%(name,faces,weights,m,p,dt[0],dt[1],dt[2],leg)
    if dl: s+=' | class adv min %.2f max %.2f (%s)'%(min(dl.values()),max(dl.values()),max(dl,key=dl.get))
    print(s)
show('Std Pips d6',[1,2,3,4,5,6],[1]*6)
show('No-1, two 6s',[2,3,4,5,6,6],[1]*6)
show('1 twice as likely',[1,2,3,4,5,6],[2,1,1,1,1,1])
show('1 and 2 doubled',[1,2,3,4,5,6],[2,2,1,1,1,1])
show('Loaded 6',[1,2,3,4,5,6],[1,1,1,1,1,2])
show('Flat 3/4',[3,4],[2,4])
show('Barbell 1/6',[1,6],[1,1])
show('Low-spread 2-5',[2,3,4,5],[1,2,2,1])
show('Swap 4->5, 1->2',[2,2,3,5,5,6],[1]*6)
show('Top-heavy 4,5,6',[1,1,2,4,5,6],[1]*6)
show('Triple 3s',[3,5],[3,1])
# non-pip: copper variants (price vs copper)
cop=STD['copper_d8']; print('prices of current dice:',{n:(round(mprice(d),2),round(price(d),2)) for n,d in STD.items()})
def showc(name,faces,base='copper_d8'):
    d=die(faces); b=STD[base]
    print('%-30s %s price %.2f vs %s %.2f -> %s'%(name,faces,price(d),base,price(b),'LEGAL' if price(d)<=price(b)+1e-9 else 'ILLEGAL'))
showc('Copper crack->blank',[1,2,3,4,'E','E','M','B'])
showc('Copper crack->M',[1,2,3,4,'E','E','M','M'])
showc('Copper 4->E',[1,2,3,'E','E','E','M','C'])
showc('Copper 1->3 (1,2->3,3)',[3,2,3,4,'E','E','M','C'])
showc('Copper E->Star',[1,2,3,4,'S','E','M','C'])
showc('Copper 3,4->5,6',[1,2,5,6,'E','E','M','C'])
showc('Copper 1,2->M, M',[ 'M','M',3,4,'E','E','M','C'])
