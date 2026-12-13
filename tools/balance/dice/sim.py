import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
REPO=_os.path.abspath(_os.path.join(HERE,"..","..",".."))

import json, random, math, statistics as st
from multiprocessing import Pool
D=json.load(open(HERE+'/data.json'))
CARDS=D['cards']; CLASSES=D['classes']
DT=0.25; FIGHT=120.0; TRAY=6; LIFE=8.0
def build_decks():
    out={}
    for c,x in CLASSES.items():
        deck=[]
        for cid in x['deck']:
            cd=CARDS[cid]
            dmg=sum(a for k,a in cd['effects'] if k==0) or 1.5
            socks=[('P' if s['kind']==0 else 'O', s['required'], s['min_pips']) for s in cd['sockets']]
            deck.append(dict(cd=cd['cd'],base=dmg,socks=socks))
        out[c]=dict(deck=deck,hand=x['hand'])
    return out
DECKS=build_decks()
def new_face(rng,sc):
    # sc = die quality scale = mean-face-price / 4.0 (std pips d6 = 1.0); values scale linearly with price
    if rng.random()<0.6:
        return [rng.randint(1,6)*sc,1.0*sc,rng.random()<0.25]   # vP, vO, tappable
    return [0.5*sc,2.0*sc,rng.random()<0.25]
def run(cfg, seed):
    """cfg: bags=[(n,great)], R={n:seconds}, pen, q, hand_scale, cls"""
    rng=random.Random(seed)
    cls=list(DECKS)[seed%10]; deck=DECKS[cls]['deck']; H=DECKS[cls]['hand']
    bags=cfg['bags']; B=len(bags); mult=1+cfg['pen']*(B-1)
    q=cfg['q']; R=cfg['R']
    def draw():
        if rng.random()<q: return dict(sink=rng.choice([2,3]),cd=8.0,base=3.0,socks=[],wait=0.0)
        c=dict(rng.choice(deck)); c['sink']=0; c['wait']=0.0
        if rng.random()>cfg.get('use',1.0): c['socks']=[]
        return c
    slots=[[0.0,draw()] for _ in range(H)]   # [cooldown_remaining, card]
    bs=[dict(n=n,great=g,faces=[],ready=0.0,rolled=None,first=None) for n,g in bags]  # faces:[face,expiry]
    t=0.0; dmg=0.0; tele=rng.uniform(4,5); react_slot=react_any=tele_n=0
    spent_dice=0; locks=[]; partial=[]; sinkplays=0; duds=0
    maxn=max(n for n,g in bags)
    def tray_count(): return sum(len(b['faces']) for b in bs)
    while t<FIGHT:
        # expiry and bag state
        for b in bs:
            if b['faces']:
                b['faces']=[f for f in b['faces'] if f[1]>t]
                if not b['faces']:
                    locks.append(t-b['rolled']); partial.append(t-b['first'] if b['first'] is not None else 0.0)
                    b['ready']=t+R[b['n']]; b['rolled']=None
        # rolls (largest bags first)
        for b in sorted(bs,key=lambda b:-b['n']):
            if not b['faces'] and b['ready']<=t and TRAY-tray_count()>=b['n']:
                b['faces']=[[new_face(rng,b['great']),t+LIFE] for _ in range(b['n'])]
                b['rolled']=t; b['first']=None
        # plays: sinks first
        order=sorted(range(H),key=lambda i:-slots[i][1]['sink'])
        for i in order:
            cdr,card=slots[i]
            if cdr>0: continue
            if card['sink']:
                k=card['sink']; cand=[b for b in bs if len(b['faces'])>=k]
                if not cand:
                    card['wait']+=DT
                    if maxn<k or card['wait']>=6.0:
                        slots[i]=[0.5*8.0*mult,draw()]; duds+=1
                    continue
                b=min(cand,key=lambda b:len(b['faces']))
                tot=0.0
                for _ in range(k):
                    f=b['faces'].pop(0)[0]; tot+=(f[0]+f[1])/2
                if b['first'] is None: b['first']=t
                spent_dice+=k; sinkplays+=1
                dmg+=card['base']+cfg.get('sk',1.5)*tot
                slots[i]=[card['cd']*mult,draw()]
                if not b['faces']:
                    locks.append(t-b['rolled']); partial.append(t-b['first']); b['ready']=t+R[b['n']]; b['rolled']=None
                continue
            # normal card
            need=sum(1 for s in card['socks'] if s[1])
            avail=tray_count()
            if need>avail: continue
            gain=0.0
            for typ,req,minp in card['socks']:
                cand=[b for b in bs if b['faces']]
                if not cand: break
                if minp:
                    cand=[b for b in cand if max(f[0][0] for f in b['faces'])>=minp]
                    if not cand: continue
                b=min(cand,key=lambda b:len(b['faces']))
                j=max(range(len(b['faces'])),key=lambda j:b['faces'][j][0][0 if typ=='P' else 1])
                f=b['faces'].pop(j)[0]; gain+=f[0] if typ=='P' else f[1]; spent_dice+=1
                if b['first'] is None: b['first']=t
                if not b['faces']:
                    locks.append(t-b['rolled']); partial.append(t-b['first']); b['ready']=t+R[b['n']]; b['rolled']=None
            dmg+=card['base']+gain
            slots[i]=[card['cd']*mult,draw()]
        # telegraph
        if t>=tele:
            tele_n+=1
            rs=any(s[0]<=1.5 for s in slots)
            ra=rs or any(f[0][2] for b in bs for f in b['faces'])
            react_slot+=rs; react_any+=ra; tele+=rng.uniform(4,5)
        for s in slots: s[0]=max(0.0,s[0]-DT)
        t+=DT
    return dict(dps=dmg/FIGHT,rs=react_slot/max(1,tele_n),ra=react_any/max(1,tele_n),dice_rate=spent_dice/FIGHT,locks=locks,partial=partial,sink=sinkplays,duds=duds)
def _w(a): return run(*a)
def evaluate(cfg,N=240,pool=None,seed0=0):
    args=[(cfg,seed0+i) for i in range(N)]
    rs=pool.map(_w,args,chunksize=8) if pool else [_w(a) for a in args]
    L=[x for r in rs for x in r['locks']]; P=[x for r in rs for x in r['partial']]
    def pct(v,p): 
        v=sorted(v); return v[int(p*(len(v)-1))] if v else float('nan')
    return dict(dps=st.mean(r['dps'] for r in rs),rs=st.mean(r['rs'] for r in rs),ra=st.mean(r['ra'] for r in rs),dice_rate=st.mean(r['dice_rate'] for r in rs),
      lock_med=pct(L,.5),lock_p90=pct(L,.9),part_med=pct(P,.5),part_p90=pct(P,.9),sink=st.mean(r['sink'] for r in rs),duds=st.mean(r['duds'] for r in rs),
      dps_se=st.pstdev(r['dps'] for r in rs)/math.sqrt(N))
R0={1:4.0,2:4.0,3:4.0}
if __name__=='__main__':
    import time; t0=time.time()
    with Pool() as p:
        for bags in ([(1,0)],[(3,0)],[(1,0)]*3,[(2,0)]*3):
            cfg=dict(bags=bags,R=R0,pen=0.05,q=0.0)
            print(bags[:1],len(bags),{k:round(v,2) for k,v in evaluate(cfg,120,p).items()})
    print(time.time()-t0)
