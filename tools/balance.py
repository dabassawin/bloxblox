"""Reproducible free-play tuning checks. No live data or purchases.
This is a model of play, not a measured player retention or frame-rate test.
"""
from offline_luau import GameLogic
import math,random,statistics,itertools,sys
from collections import Counter
from bisect import bisect_left
from functools import lru_cache

G=GameLogic()
C,L=G.C,G.L
eras=C['Eras'];clocks=C['Clocks'];claws=C['Claws'];tiers=C['Rarity']
slots=C['PlinthCost']
price={k:([0]+[r['price'] for r in tab.values()]) for k,tab in [('clock',clocks),('claw',claws)]}
XP=[L['xp'](i) for i in range(49)]
powers=[L['power'](i) for i in range(49)]
age=[L['era'](n) for n in powers]
cum=lambda tab:list(itertools.accumulate(tab[i] for i in sorted(tab)))
size=cum(L['sizeOdds']())
mutate={storm:cum(L['mutationOdds'](storm)) for storm in [False,True]}

@lru_cache(None)
def distribution(level,claw,starter,grade):
    i,y,luck,power=L['depth'](level,claw,0 if starter else 3,grade)
    return cum(L['odds'](luck))

def check_odds(n=1000000):
    rng=random.Random(570)
    rows=L['odds'](1)
    probs=cum(rows)
    counts=Counter(bisect_left(probs,rng.random())+1 for _ in range(n))
    for i,p in rows.items():
        assert abs(counts[i]-n*p)<5*math.sqrt(p*(1-p)*n)
    print('1M distribution check, luck 1. Observed percentages (model, not Roblox RNG)')
    print(' '.join(f"{tiers[i]['name']} {counts[i]/n:.3%}" for i in range(1,7)))

def simulate(seed,side_rewards=False):
    rng=random.Random(745061+seed)
    t,cash,level,xp,clock,claw,cap=0,0,0,0,1,1,C['StartPlinths']
    drops,wind_ticks=0,0
    income=0
    owned=[];unlocks=[0];items=set();sets=0
    got_perfect=False;bonus_paid=False
    offset=rng.randrange(0,1800)
    while t<14400:
        # An engaged visitor returns to the clock after each grab. Does not idle
        # between activities. No offline earnings, no automation, no friend gifts.
        grade=rng.choices([1,2,3,4],[.19,.27,.34,.20])[0]
        if grade==1:got_perfect=True
        fall=rng.uniform(1.0,3.6)+C['Fall']
        cash+=income*fall;t+=fall
        dist=distribution(level,claw,drops<2,grade)
        targets=[bisect_left(dist,rng.random())+1 for _ in range(3)]
        best=max(targets)
        hit=rng.random() < [0,1,.95,.85,.7,.55,.4][best]
        tier=best if hit else min(targets)
        current=age[level]
        pos=rng.randint(1,2)+2*(tier-1) if tier<=2 else tier+2
        sized=bisect_left(size,rng.random())+1
        is_storm=(t+offset)%C['StormPeriod']<C['StormLength']
        mutation=bisect_left(mutate[is_storm],rng.random())+1
        take=C['Eras'][current]['base']*tiers[tier]['income']*C['Sizes'][sized]['income']*C['Mutations'][mutation]['income']
        wait=rng.uniform(.5,5.9)
        cash+=income*wait;t+=wait
        if len(owned)>=cap+C['Storage']:
            if len(owned)<=cap:raise RuntimeError('inventory simulation')
            # Sell a batch only when full to limit menu visits.
            cash+=sum(owned[-25:])*60
            owned=owned[:-25];cash+=income*18;t+=18
        owned.append(take);owned.sort(reverse=True)
        drops+=1
        key=(current,pos)
        fresh=key not in items
        if fresh:
            items.add(key)
            if all((current,j) in items for j in range(1,9)):sets+=1
        income=sum(owned[:cap])*(1+sets*.1)
        if side_rewards and got_perfect and drops>=2 and level>=6 and not bonus_paid:
            cash+=income*600;bonus_paid=True
        wait=(6 if fresh else rng.uniform(2.0,6.0))+rng.uniform(2,7)
        cash+=income*wait;t+=wait
        # Prioritize clock, then claw, then an additional plinth; assume frequent
        # use of Best Show. The first winding session targets Castle.
        remaining=95 if drops==1 else rng.randint(17,32)
        boost=0
        for _ in range(remaining):
            cash+=income;t+=1
            spent=False
            if clock<len(clocks) and cash>=price['clock'][clock+1]:
                clock+=1;cash-=price['clock'][clock];spent=True
            if claw<len(claws) and cash>=price['claw'][claw+1]:
                claw+=1;cash-=price['claw'][claw];spent=True
            if cap-5<=len(slots) and cash>=slots[cap-5] and len(owned)>=cap:
                cash-=slots[cap-5];cap+=1;spent=True
                income=sum(owned[:cap])*(1+sets*.1)
            if spent:
                cash+=income*2;t+=2
            wind_ticks+=1
            if wind_ticks%C['GearInterval']==0 and rng.random()<.65:boost=C['GearDuration']
            xp+=clocks[clock]['xp']*(2 if boost>0 else 1)
            boost-=1
            if xp>=XP[level]:
                xp-=XP[level];level+=1
            if age[level]>len(unlocks):
                unlocks.append(t)
                if len(unlocks)==len(eras):return unlocks
                break
    raise RuntimeError('4h without Dino unlock')
if __name__=='__main__':
    check_odds()
    count=int(sys.argv[1]) if len(sys.argv)>1 else 200
    for bonus in [False,True]:
        times=[simulate(i,bonus) for i in range(count)]
        print(count,'simulated runs, first PERFECT bonus',bonus)
        for idx in range(1,len(eras)):
            samples=[row[idx] for row in times]
            q=statistics.quantiles(samples,n=10)
            print('%s: median %.2f min (10th-90th %.2f-%.2f)'%(eras[idx+1]['name'],statistics.median(samples)/60,q[0]/60,q[8]/60))
