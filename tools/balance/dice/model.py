import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
REPO=_os.path.abspath(_os.path.join(HERE,"..","..",".."))

import json, itertools, math
from fractions import Fraction as F
from collections import Counter, defaultdict
D=json.load(open(HERE+'/data.json'))
cards=D['cards']; classes=D['classes']
KIND=['P','E','M','W','ANY','STAR','CRACK']
# payoff in damage-equivalents (assumption, see report)
PAY=dict(Pplus=1.0, Pge=3.0, Pneed=4.0, E=2.0, Eneed=4.0, M=2.0, W=2.0, ANY=4.0, STAR=4.0)
def demand(cls):
    """socket demand: dict (type,param)->weight(plays/s * payoff). plays/s ~ copies/cooldown."""
    x=classes[cls]; dem=defaultdict(float)
    cnt=Counter(x['deck'])
    for cid in set(x['deck'])|set(x['keep'])|({x['move']} if x['move'] else set()):
        n=cnt.get(cid,0) or 1
        c=cards[cid]; w=n/c['cd']
        for s in c['sockets']:
            k=KIND[s['kind']]
            if k=='P':
                if s['required']: dem[('Pneed',0)]+=w*PAY['Pneed']
                elif s['min_pips']: dem[('Pge',s['min_pips'])]+=w*PAY['Pge']
                else: dem[('Pplus',0)]+=w*PAY['Pplus']
            elif k=='E': dem[('E',s['element'])]+=w*(PAY['Eneed'] if s['required'] else PAY['E'])
            elif k=='M': dem[('M',0)]+=w*PAY['M']
            elif k=='W': dem[('W',0)]+=w*PAY['W']
            elif k=='ANY': dem[('ANY',0)]+=w*PAY['ANY']
            elif k=='STAR': dem[('STAR',0)]+=w*PAY['STAR']
    return dem
# a die: list of (face, weight). faces: int pips, 'E','M','W','S','B','C'
def die(faces,weights=None):
    weights=weights or [1]*len(faces)
    return list(zip(faces,weights))
STD_D6=die([1,2,3,4,5,6])
STD={'cog_d4':die([1,2,'M','W']),'brass_d6':die([1,2,3,'E','W','B']),'copper_d8':die([1,2,3,4,'E','E','M','C']),
 'witchbone_d10':die([2,3,4,5,6,'E','E','S','C','C']),'moon_d12':die([1,2,3,4,5,6,'E','E','E','E','S','C']),'bent_coin_d2':die(['S','C']),'std_d6':STD_D6}
def pips(f): return f if isinstance(f,int) else (4 if f=='S' else None)
def u1(d, typ, par=0):
    """single-die per-roll utility for a socket type (expectation or probability)"""
    T=sum(w for _,w in d); r=0.0
    for f,w in d:
        p=w/T
        if typ=='Pplus': r+= p*(pips(f) or 0) - (p*1.5 if f=='C' else 0)*0  # crack priced separately
        elif typ=='Pge': r+= p*(1 if (pips(f) or 0)>=par else 0)
        elif typ=='Pneed': r+= p*(1 if pips(f) else 0)
        elif typ=='E': r+= p*(1 if f in('E','S') else 0)
        elif typ=='M': r+= p*(1 if f in('M','S') else 0)
        elif typ=='W': r+= p*(1 if f in('W','S') else 0)
        elif typ=='ANY': r+= p*(1 if f not in('B','C') else 0)
        elif typ=='STAR': r+= p*(1 if f=='S' else 0)
        elif typ=='CRACK': r+= p*(1 if f=='C' else 0)
    return r
def exact_cardprobs(d):
    out={}
    for name,(t,par) in {'P+ (avg pips)':('Pplus',0),'P>=3':('Pge',3),'P>=4':('Pge',4),'P needs':('Pneed',0),'E any':('E',0),'M':('M',0),'W':('W',0),'ANY needs':('ANY',0),'STAR needs':('STAR',0),'Crack':('CRACK',0)}.items():
        out[name]=u1(d,t,par)
    return out
CRACK_COST=1.5
def V1(d, dem):
    v=0.0
    for (t,par),w in dem.items():
        v+= w*u1(d,t if t!='Pge' else 'Pge', par if t=='Pge' else 0) if t in('Pplus','Pge','Pneed','M','W','ANY','STAR') else w*u1(d,'E')
    return v - 0*CRACK_COST
def stats(d):
    T=sum(w for _,w in d)
    vals=[(pips(f),w/T) for f,w in d if pips(f)]
    m=sum(f*p for f,p in vals); var=sum(p*(f-m)**2 for f,p in vals)
    return m,var
