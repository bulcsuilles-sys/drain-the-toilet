import math
PL=[ # name, power, cd, coinmult, cost
("Basic",1,0.38,1.0,0),("Wooden",2.5,0.37,1.1,1500),("Professional",6,0.36,1.25,12000),
("Golden",15,0.34,1.5,90000),("Diamond",40,0.32,1.75,600000),("Legendary",100,0.30,2.0,3500000)]
UP={ # name: (base cost, growth, max, effect per level)
"Power":(150,1.45,25,0.15),"Speed":(400,1.9,10,0.03),"Coins":(200,1.45,25,0.10)}
STAGE_COIN=[1,2,4,9,20,45]
TARGET=[8,25,50,85,120,150] # minutes
ACT=0.8 # fraction of time actually plunging
FIND=1.35 # finds, milestones, quests on top of plunge coins
def run(W=None, verbose=False):
    coins=0; pl=0; lv={k:0 for k in UP}; t=0.0; work_done=[]; times=[]
    for s in range(6):
        stage_t=0; w=0
        goal = W[s] if W else None
        dt=1.0
        while True:
            name,P,cd,cm,_=PL[pl]
            power=P*(1+UP["Power"][3]*lv["Power"])
            rate=ACT/(cd*(1-UP["Speed"][3]*lv["Speed"]))
            cpp=STAGE_COIN[s]*cm*(1+UP["Coins"][3]*lv["Coins"])*FIND
            w+=power*rate*dt; coins+=cpp*rate*dt; stage_t+=dt; t+=dt
            # shopping: greedy best ratio
            while True:
                opts=[]
                if pl+1<len(PL) and coins>=PL[pl+1][4]:
                    opts.append(("pl",PL[pl+1][4]))
                for k,(b,g,m,e) in UP.items():
                    if lv[k]<m:
                        c=b*g**lv[k]
                        if coins>=c: opts.append((k,c))
                if not opts: break
                # prefer plunger if affordable, else cheapest
                opts.sort(key=lambda o:(o[0]!="pl",o[1]))
                k,c=opts[0]; coins-=c
                if k=="pl": pl+=1
                else: lv[k]+=1
            if goal is None and stage_t>=TARGET[s]*60: break
            if goal is not None and w>=goal: break
        work_done.append(w); times.append(stage_t/60)
        coins+= [250,600,1500,4000,10000,0][s]  # stage bonuses (approx)
        if verbose: print(f"stage {s+1}: {stage_t/60:6.1f} min  work {w:12,.0f}  plunger {PL[pl][0]:13} lv {lv}  coins {coins:,.0f}")
    if verbose: print("total h", t/3600)
    return work_done
W=run()
W=[round(x,-2) for x in W]
print(W)
run(W,True)
import sys
for act in (1.0,0.6):
    ACT=act; print("ACT",act); run(W,True)
