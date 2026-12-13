import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
REPO=_os.path.abspath(_os.path.join(HERE,"..","..",".."))

from model import *
import itertools
ATT={}  # filled from groups
import re,os
B=REPO+"/data/"
def load_group(gid):
    t=open(B+"dice_groups/%s.tres"%gid).read()
    ext={m.group(2):os.path.basename(m.group(1))[:-5] for m in re.finditer(r'path="res://data/dice/([^"]+)" id="([^"]+)"',t)}
    dl=re.search(r'dice = Array\[[^\]]*\]\(\[(.*?)\]\)',t).group(1)
    dice=[ext[i] for i in re.findall(r'ExtResource\("([^"]+)"\)',dl)]
    att=re.search(r'attunements = Array\[[^\]]*\]\(\[(.*?)\]\)',t).group(1)
    att=re.findall(r'&"([^"]*)"',att)
    cd=float(re.search(r'cooldown_seconds = ([\d.]+)',t).group(1))
    return dice,att,cd
GROUPS={}
for c,x in classes.items():
    dice,att,cd=load_group(x['group']); GROUPS[c]=([STD[d] for d in dice],att,cd,dice)
def summary_add(summ, face, w, att):
    # summ: (top pips tuple(sorted desc, len<=2), els frozenset, hasE_any, M,W,ANY,STAR, ncrack)
    top,els,eany,M,W,ANYf,S,nc=summ
    if isinstance(face,int):
        top=tuple(sorted(top+(face,),reverse=True)[:2]); ANYf=True
    elif face=='S':
        top=tuple(sorted(top+(4,),reverse=True)[:2]); S=True; M=True; W=True; ANYf=True
        eany=True; els=els|{'*'}
    elif face=='E':
        if att!='': els=els|{att}; eany=True; ANYf=True
        else: pass
    elif face=='M': M=True; ANYf=True
    elif face=='W': W=True; ANYf=True
    elif face=='C': nc+=1
    elif face=='B': pass
    return (top,els,eany,M,W,ANYf,S,nc)
def group_dist(dice_list, atts):
    dist={((),frozenset(),False,False,False,False,False,0):1.0}
    for d,a in zip(dice_list,atts):
        T=sum(w for _,w in d); nd=defaultdict(float)
        for s,p in dist.items():
            for f,w in d: nd[summary_add(s,f,w,a)]+=p*w/T
        dist=nd
    return dist
def value(dist, dem):
    v=0.0
    for s,p in dist.items():
        top,els,eany,M,W,ANYf,S,nc=s
        x=0.0
        for (t,par),w in dem.items():
            if t=='Pplus': x+=w*sum(top)
            elif t=='Pge': x+=w*(1 if top and top[0]>=par else 0)
            elif t=='Pneed': x+=w*(1 if top else 0)
            elif t=='E': x+=w*(1 if ('*' in els or (eany if par=='' else par in els)) else 0)
            elif t=='M': x+=w*(1 if M else 0)
            elif t=='W': x+=w*(1 if W else 0)
            elif t=='ANY': x+=w*(1 if ANYf else 0)
            elif t=='STAR': x+=w*(1 if S else 0)
        x-= nc*0.0
        v+=p*x
    return v
DEM={c:demand(c) for c in classes}
def ctx_value(cls, tuned, slot=0, nrest=None):
    dice,att,cd,names=GROUPS[cls]
    dl=list(dice); dl[slot]=tuned
    return value(group_dist(dl,att),DEM[cls])
