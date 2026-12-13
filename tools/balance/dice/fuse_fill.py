"""Fuse open-socket fill rates (docs/design/fuse.md section 5). Symbol dice as in docs/rules/dice.md.
Face tokens: '1'-'3' a face with that much Force (incl. the Hook, Fork and Key faces), 'M' Motion,
'W' Ward, 'S' Star, 'B' Blank, 'C' Crack, 'R' rare only. Dice carry no elements.
'P' needs any Force, 'P4' a face with 2+ Force (a Star counts 1, so never).
Measures, per class: P(face kind in Tray at play) and P(by socket close) for an
open socket with Fuse N (closes 1.0 s before it resolves), with and without a
Lantern Ghost gifting 1 Satchel face per roll. Other card plays consume faces."""
import random, sys
BELL=5.0; LIFE=8.0
D={'cog':['1','1','M','W'],'brass':['1','1','2','M','W','B'],'copper':['1','1','1','2','2','M','W','C'],
   'witch':['1','2','2','3','3','M','W','S','C','C'],'moon':['1','1','1','2','2','3','M','M','W','W','S','C'],'coin':['S','C'],
   'grapnel':['1','1','1','M','W','1'],'fork':['1','1','2','2','M','W','1','C'],'clock':['1','1','1','M','W','R'],'poppet':['1','1','1','W','W','R']}
CL={ # dice, cooldown, tray, crack mode: 'discard' backlash, 'keep' stays, 'boiler'
 'Kitchen Witch':([('moon','')]*3,5,8,'discard'),
 'Lamplighter':([('brass',''),('brass',''),('fork','')],5,6,'discard'),
 'Lockkeeper':([('copper',''),('copper',''),('grapnel','')],5,6,'discard'),
 'Notary':([('moon',''),('moon',''),('brass','')],5,6,'discard'),
 'Bellringer':([('brass','')]*3+[('clock','')],6,6,'discard'),
 'Stoker':([('witch',''),('witch',''),('cog','')],5,6,'boiler'),
 'Affineur':([('copper',''),('copper',''),('poppet','')],5,6,'discard'),
 'Scrap Shepherd':([('cog','')]*3+[('copper','')],6,6,'discard'),
 'Underwriter':([('coin',''),('coin',''),('moon','')],5,6,'keep'),
 'Half-Drowned':([('witch',''),('witch',''),('coin','')],5,6,'keep'),
}
SAT=[('cog',''),('cog','')]
def roll(dice):
    out=[]
    for t,e in dice:
        f=random.choice(D[t]); out.append(('E:'+e) if f=='X' else f)
    return out
def match(f,need):
    if f in ('B','R'): return False
    if need=='Any': return f!='C'
    if need=='Crack': return f=='C'
    if f=='S': return need not in ('Crack','P4')
    if need=='P': return f.isdigit()
    if need=='P4': return f.isdigit() and int(f)>=2
    if need=='E': return f.startswith('E:')
    if need.startswith('E:'): return f==need
    return f==need
def timeline(cls,T,ghost,consume):
    dice,cd,cap,cm=CL[cls]
    ev=[] # (time, faces, source)
    t=random.uniform(0,cd)
    while t<T:
        fs=roll(dice); extra=0
        keep=[]
        for f in fs:
            if f=='C' and cm=='discard': extra+=1.0
            elif f=='C' and cm=='boiler': pass
            else: keep.append(f)
        ev.append((t,keep,'own')); t+=cd+extra
    t=random.uniform(0,4)
    while t<T: ev.append((t,roll(SAT),'own')); t+=4
    if ghost:
        t=random.uniform(0,8)
        while t<T: ev.append((t,roll(SAT),'ghost')); t+=8
    ev.sort(key=lambda e:e[0])
    return ev,cap
def run(cls,need,N,ghost=False,consume=0.35,samples=4000):
    T=samples*12.0
    ev,cap=timeline(cls,T,ghost,consume)
    # simulate tray with consumption at 0.1 s steps, record snapshots
    tray=[]; i=0; dt=0.1; t=0.0; snaps={}
    times=sorted(random.uniform(20,T-20) for _ in range(samples)); j=0
    at=0; by=0
    # precompute arrivals list for window checks
    while j<len(times):
        while i<len(ev) and ev[i][0]<=t:
            tt,fs,src=ev[i]; i+=1
            if src=='ghost': continue
            for f in fs: tray.append((tt,f))
            tray=[x for x in tray if x[0]>t-LIFE][-cap:]
        tray=[x for x in tray if x[0]>t-LIFE]
        if tray and random.random()<consume*dt: tray.pop(random.randrange(len(tray)))
        while j<len(times) and times[j]<=t:
            t0=times[j]; j+=1
            if any(match(f,need) for _,f in tray): at+=1; by+=1; continue
            close=t0+N-1.0; ok=False
            for tt,fs,src in ev[i:]:
                if tt>close: break
                if any(match(f,need) for f in fs): ok=True; break
            by+=ok
        t+=dt
    return at/samples, by/samples


if __name__ == '__main__':
    random.seed(42)
    rows=[('Kitchen Witch','Packed Lunch','W',4),('Kitchen Witch','Boil-Over','W',3),('Lamplighter','Long Wick','P4',3),
    ('Lamplighter','Gas Main (charge)','P',5),('Lockkeeper','Floodgate Hook','P4',3),('Lockkeeper','Sluice Timer','P4',4),
    ('Notary','Postdated Clause','P4',4),('Notary','Power of Attorney','W',3),('Bellringer','Wake-Up Chime','W',2.5),
    ('Bellringer','Cracked Bell','W',3),('Stoker','Hot Coal','P4',3),('Affineur','Rind Wrap','W',3),('Affineur','Washed-Rind Parcel','P4',4),
    ('Scrap Shepherd','Lamb in a Crate','P4',3),('Scrap Shepherd','Overwound','P4',3),('Underwriter','Futures Contract','Crack',5),
    ('Half-Drowned','Hold Your Breath (charge)','P4',4)]
    for cls,card,need,N in rows:
        a,b=run(cls,need,N,consume=0.35,samples=3000); a2,b2=run(cls,need,N,consume=0.8,samples=3000)
        print(f"| {card} | {need} | {N} | {a:.0%} / {a2:.0%} | {b:.0%} / {b2:.0%} |")
