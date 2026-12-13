import os as _os
HERE=_os.path.dirname(_os.path.abspath(__file__))
import os
OUT=os.environ.get('DICE_CHART_DIR', HERE)
import pickle, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
c=pickle.load(open(HERE+'/exp_c.pkl','rb')); cap,ea=pickle.load(open(HERE+'/exp_a.pkl','rb')); ed=pickle.load(open(HERE+'/exp_d.pkl','rb')); sk=pickle.load(open(HERE+'/sk.pkl','rb'))
ks=range(1,9); pens=[0.03,0.05,0.08,0.10]; col=dict(zip(pens,['#4c9','#38c','#e91','#c33']))
fig,ax=plt.subplots(2,2,figsize=(12,8))
for r,(nm,tt) in enumerate([('special1','1-die special bags (budget 6 each)'),('plain3','3-dice plain bags (budget 6 each)')]):
    pk=max(c[('b',nm,pn,k)]['dps'] for pn in pens for k in ks)
    for pn in pens:
        ax[r][0].plot(ks,[c[('b',nm,pn,k)]['dps']/pk for k in ks],'o-',color=col[pn],label='%d%% per extra bag'%round(pn*100))
        ax[r][1].plot(ks,[c[('b',nm,pn,k)]['rs'] for k in ks],'o-',color=col[pn],label='%d%%'%round(pn*100))
    ax[r][0].set_title(tt+': DPS (rel. to best)'); ax[r][1].set_title(tt+': P(card slot ready within 1.5 s of telegraph)')
    for a in ax[r]: a.set_xlabel('bags carried'); a.grid(alpha=.3)
    ax[r][0].legend(); ax[r][0].set_ylim(0.4,1.05)
plt.suptitle('Hoarding sweep (sink share 1 in 8, hand of real class decks, 120 s fights, 400 runs/point)'); plt.tight_layout(); plt.savefig(OUT+'/bag_hoarding.png',dpi=120); plt.close()
fig,ax=plt.subplots(1,3,figsize=(17,5))
us=list(cap)
for r3 in [1.0,0.8,0.6]:
    ax[0].plot([cap[u] for u in us],[ea[(2,r3,u)][1]['dps']/ea[(2,r3,u)][0]['dps'] for u in us],'o-',label='2 bags, reload(3)=%.0f%% of 1-die'%(r3*100))
    ax[0].plot([cap[u] for u in us],[ea[(1,r3,u)][1]['dps']/ea[(1,r3,u)][0]['dps'] for u in us],'s--',alpha=.5,label='1 bag, reload(3)=%.0f%%'%(r3*100))
ax[0].axhline(1,color='k',lw=1); ax[0].set_xlabel('dice the hero can spend per second (capacity)'); ax[0].set_ylabel('DPS: 3-dice plain bag / 1-die special'); ax[0].set_title('(a) crossover vs spend rate (no sinks)'); ax[0].legend(fontsize=7); ax[0].grid(alpha=.3)
qs=[0,1/12,1/8,1/6]
for r3 in [0.7,1.0,1.3]:
    ax[1].plot([q*100 for q in qs],[ed[(q,r3)][1]['dps']/ed[(q,r3)][0]['dps'] for q in qs],'o-',label='reload(3)=%.0f%%'%(r3*100))
ax[1].plot([q*100 for q in qs[1:]],[sk[(q,0.5)][1]['dps']/sk[(q,0.5)][0]['dps'] for q in qs[1:]],'k^--',label='sink pays 0.5x (reload 85%)')
ax[1].axhline(1,color='k',lw=1); ax[1].set_xlabel('sink cards, % of deck'); ax[1].set_title('(c) sinks tilt the balance to 3-dice bags'); ax[1].set_ylabel('DPS ratio plain3/special1 (2 bags each)'); ax[1].legend(fontsize=8); ax[1].grid(alpha=.3)
qq=[0,1/12,1/10,1/8,1/6,1/4]
ax[2].plot([q*100 for q in qq],[c[('c','2xplain3',q)]['part_med'] for q in qq],'o-',label='median partly-spent time')
ax[2].plot([q*100 for q in qq],[c[('c','2xplain3',q)]['part_p90'] for q in qq],'o-',label='p90 partly-spent time')
ax[2].plot([q*100 for q in qq],[c[('c','2xplain3',q)]['lock_med'] for q in qq],'s--',label='median roll-to-empty')
ax[2].axhline(4,color='r',ls=':',label='1 Bell (4 s)'); ax[2].set_xlabel('sink cards, % of deck'); ax[2].set_ylabel('seconds'); ax[2].set_title('3-dice bag lock time (2 bags of 3)'); ax[2].legend(fontsize=8); ax[2].grid(alpha=.3)
plt.tight_layout(); plt.savefig(OUT+'/bag_reload_sinks.png',dpi=120)
