"""Fuse open-socket fill rates (docs/design/fuse.md section 5). Symbol dice as in docs/rules/dice.md.
Face tokens: '1'-'3' a face with that much Force (the Hook, Fork and Key faces count by their Force,
the Poppet face as Ward), 'M' Motion, 'W' Ward, 'S' Spring, 'B' Blank. Dice carry no elements and
no face is negative. 'P' needs any Force, 'P4' a face with 2+ Force, 'Any' any face.
A Blank never enters the Tray: it rerolls once the rest of its roll is spent. Here that reroll is
approximated as landing (other faces of the roll / spend rate) + 0.5 s after the roll, at most 8.5 s.
Measures, per class: P(face kind in Tray at play) and P(by socket close) for an
open socket with Fuse N (closes 1.0 s before it resolves). Other card plays consume faces."""
import random, sys
BELL=5.0; LIFE=8.0
D={ # every die is a d6
   'cog':['1','1','M','W','S','B'],'brass':['1','2','M','W','S','B'],'copper':['1','1','2','M','W','S'],
   'witch':['2','3','M','W','B','B'],'moon':['1','2','M','M','W','W'],'coin':['1','1','1','B','B','B'],
   'grapnel':['1','1','M','W','S','1'],'fork':['1','2','M','W','1','B'],'clock':['1','1','M','W','S','S'],'poppet':['1','1','W','S','W','B']}
CL={ # dice, cooldown, tray
 'Kitchen Witch':(['moon']*3,5,8),
 'Lamplighter':(['brass','brass','fork'],5,6),
 'Lockkeeper':(['copper','copper','grapnel'],5,6),
 'Notary':(['moon','moon','brass'],5,6),
 'Bellringer':(['brass']*3+['clock'],6,6),
 'Stoker':(['witch','witch','cog'],5,6),
 'Affineur':(['copper','copper','poppet'],5,6),
 'Scrap Shepherd':(['cog']*3+['copper'],6,6),
 'Underwriter':(['coin','coin','moon'],5,6),
 'Half-Drowned':(['witch','witch','coin'],5,6),
}
SAT=['cog','cog']
def roll(dice):
    return [random.choice(D[t]) for t in dice]
def match(f,need):
    if need=='Any': return True
    if need=='P': return f.isdigit()
    if need=='P4': return f.isdigit() and int(f)>=2
    return f==need
def timeline(cls,T,consume):
    dice,cd,cap=CL[cls]
    ev=[]
    def add(t,group,src):
        fs=roll(group); tt=t
        while True:
            live=[f for f in fs if f!='B']
            ev.append((tt,live,src))
            nb=len(fs)-len(live)
            if not nb: break
            tt=tt+min(LIFE,len(live)/max(consume,0.1))+0.5
            idx=[i for i,f in enumerate(fs) if f=='B']
            fs=[random.choice(D[group[i]]) for i in idx]; group=[group[i] for i in idx]
        return tt
    t=random.uniform(0,cd)
    while t<T: add(t,dice,'own'); t+=cd
    t=random.uniform(0,4)
    while t<T:
        last=add(t,SAT,'own'); t=max(t+3.72,last+3.72)
    ev.sort(key=lambda e:e[0])
    return ev,cap
def run(cls,need,N,consume=0.35,samples=4000):
    T=samples*12.0
    ev,cap=timeline(cls,T,consume)
    # simulate tray with consumption at 0.1 s steps, record snapshots
    tray=[]; i=0; dt=0.1; t=0.0; snaps={}
    times=sorted(random.uniform(20,T-20) for _ in range(samples)); j=0
    at=0; by=0
    # precompute arrivals list for window checks
    while j<len(times):
        while i<len(ev) and ev[i][0]<=t:
            tt,fs,src=ev[i]; i+=1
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
    ('Scrap Shepherd','Lamb in a Crate','M',3),('Scrap Shepherd','Overwound','M',3),('Underwriter','Futures Contract','S',5),
    ('Half-Drowned','Hold Your Breath (charge)','P4',4)]
    for cls,card,need,N in rows:
        a,b=run(cls,need,N,consume=0.35,samples=3000); a2,b2=run(cls,need,N,consume=0.8,samples=3000)
        print(f"| {card} | {need} | {N} | {a:.0%} / {a2:.0%} | {b:.0%} / {b2:.0%} |")
