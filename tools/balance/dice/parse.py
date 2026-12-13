import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
REPO=_os.path.abspath(_os.path.join(HERE,"..","..",".."))

import re,glob,os,json
B=REPO+"/"
def parse(path):
    t=open(path).read()
    subs={}
    for m in re.finditer(r'\[sub_resource type="Resource" id="([^"]+)"\]\n(.*?)(?=\n\[|\Z)',t,re.S):
        subs[m.group(1)]=m.group(2)
    ext={m.group(1):m.group(2) for m in re.finditer(r'\[ext_resource [^\]]*path="([^"]+)" id="([^"]+)"\]',t) for m in [type('M',(),{'group':lambda s,i,a=m.group(2),b=m.group(1):[None,a,b][i]})()]}
    res=re.search(r'\[resource\]\n(.*)',t,re.S).group(1)
    return t,subs,ext,res
def fields(block):
    d={}
    for l in block.split("\n"):
        m=re.match(r'(\w+) = (.*)',l)
        if m:d[m.group(1)]=m.group(2)
    return d
cards={}
for p in sorted(glob.glob(B+"data/cards/*.tres")+glob.glob(B+"data/moves/*.tres")):
    t,subs,ext,res=parse(p)
    f=fields(res)
    sk=[]
    m=re.search(r'sockets = Array\[[^\]]*\]\(\[(.*?)\]\)',res)
    if m:
        for sid in re.findall(r'SubResource\("([^"]+)"\)',m.group(1)):
            sf=fields(subs[sid])
            sk.append(dict(kind=int(sf.get('kind',0)),element=sf.get('element','').strip('&"'),required=sf.get('required')=='true',min_pips=int(sf.get('min_pips',0)),add=sf.get('add_pips_to_damage')=='true'))
    eff=[]
    m=re.search(r'effects = Array\[[^\]]*\]\(\[(.*?)\]\)',res)
    if m:
        for sid in re.findall(r'SubResource\("([^"]+)"\)',m.group(1)):
            sf=fields(subs[sid]); eff.append((int(sf.get('kind',0)),float(sf.get('amount',1))))
    cards[os.path.basename(p)[:-5]]=dict(id=f.get('id'),cd=float(f.get('cooldown_seconds',3.0)),group=int(f.get('group',0)),sockets=sk,effects=eff,desc=f.get('description','').strip('"'),path=p.split('data/')[1])
classes={}
for p in sorted(glob.glob(B+"data/classes/*.tres")):
    t,subs,ext,res=parse(p)
    ids={m.group(1):m.group(2) for m in re.finditer(r'path="res://([^"]+)" id="([^"]+)"',t)}
    f=fields(res)
    deck=re.findall(r'ExtResource\("([^"]+)"\)',re.search(r'\(\[(.*)\]\)',f.get('deck','')).group(1))
    ks=re.findall(r'ExtResource\("([^"]+)"\)',(re.search(r'\(\[(.*)\]\)',f.get('keepsakes','')) or re.match('(.*)','')).group(1))
    inv={v:k for k,v in ids.items()}
    classes[os.path.basename(p)[:-5]]=dict(deck=[os.path.basename(inv[x])[:-5] for x in deck],keep=[os.path.basename(inv[x])[:-5] for x in ks],hand=int(f.get('hand_size',0)),group=os.path.basename(inv[re.search(r'ExtResource\("([^"]+)"\)',f['class_dice']).group(1)])[:-5],move=os.path.basename(inv[re.search(r'ExtResource\("([^"]+)"\)',f['move']).group(1)])[:-5] if 'move' in f else None)
json.dump(dict(cards=cards,classes=classes),open(HERE+"/data.json","w"),indent=1)
print(len(cards),len(classes))
