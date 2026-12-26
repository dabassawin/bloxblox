"""Executable offline checks of the CTT config, logic, collection and rounds modules.
Run: python tools/test_gameplay.py. These checks do not exercise Roblox networking.
"""
from check_source import check
from offline_luau import GameLogic,arr,first,RNG
from itertools import product
import math,statistics,random
from collections import Counter

def test():
    check()
    g=GameLogic()
    c,l,b,r,T=g.C,g.L,g.B,g.R,g.T
    assert len({T['name'](id,False) for id in range(1,41)})==40
    assert len({T['name'](id,True) for id in range(1,41)})==40
    assert l['format'](1200000)=='1.2M' and l['comma'](66000000)=='66,000,000'
    assert l['years'](60)==1000 and abs(l['years'](150)-337000)<5000
    for i,e in c['Eras'].items():
        assert l['years'](e['gate'])==e['years']
        assert l['era'](e['gate'])==i
        if i>1: assert l['era'](e['gate']-1)==i-1
    power=l['power']
    for level,grade in product(range(49),range(1,5)):
        era,years,luck,val=l['depth'](level,1,2,grade)
        assert era==l['era'](power(level))
        assert years>=c['Eras'][era]['years'] and val<=power(level)
        assert years<=c['NextYears'] and val>=c['Eras'][era]['gate']
        assert math.isclose(l['depth'](level,1,1,grade)[2],luck*8)
    print('PASS - translated species, formatting, 196 timing/level combinations, 5 permanent era gates')
    for invalid in [{}, "1", 0, False, -1, 2.1, math.inf, math.nan, 6, 100]:
        assert not l['unlocked'](48,invalid)
    tested=0
    for level,goal in product(range(49),range(1,6)):
        current=l['era'](power(level))
        assert l['unlocked'](level,goal)==(goal<=current)
        if goal>current:continue
        for grade in range(1,5):
            era,years,luck,val=l['depth'](level,1,4,grade,goal)
            assert era==goal and l['era'](val)==goal and val<=power(level)
            assert years>=c['Eras'][goal]['years']
            if goal<current:assert years<c['Eras'][goal+1]['years']
            tested+=1
    profile=b['new'](g.now)
    profile.update(level=34,drops=21,auto=True)
    for era in range(1,6):
        trip=r['begin'](profile,era,10,era)
        assert not trip['auto']
        fall=r['tap'](profile,trip,10.11,10.14,.22,False)
        assert fall['grade']==4 and fall['era']==era
        result=r['grab'](profile,trip,fall['at']+1.5,fall['at']+1.6,.24,False)
        assert l['species'](result['creature']['species'])[0]==era
        regular=r['begin'](profile,100+era,20)
        assert regular['auto'] and regular['era']==5
        assert r['tap'](profile,regular,21,21,.2,True)['era']==5
    print('PASS -',tested,'eligible destination/grade checks, blocked invalid destinations and normal drop restored')
    for kind in ['clock','claw','slots']:
        p=b['new'](g.now)
        p['cash']=10**15
        prices=[row['price'] for row in c[{'clock':'Clocks','claw':'Claws'}[kind]].values()][1:] if kind!='slots' else list(c['PlinthCost'].values())
        assert b['buy'](p,kind,p[kind]+2)=='inOrder'
        for price in prices:
            start=p['cash'];tier=p[kind]+1;p['cash']=price-.01
            assert b['buy'](p,kind,tier)=='moreCash'
            p['cash']=start
            assert b['buy'](p,kind,tier)=='bought'
            assert p['cash']==start-price
            assert b['buy'](p,kind,tier)=='inOrder'
        assert b['buy'](p,kind,p[kind]+1)=='inOrder'
    print('PASS - 8 clocks, 7 claws, 12 plinths, underfunded / duplicate / out-of-order requests')
    for luck in [1,1.25,1.5,3,7,10,16.42,100,150]:
        odds=l['odds'](luck)
        assert math.isclose(sum(odds.values()),1) and min(odds.values())>0
        assert sum(l['basisPoints'](odds).values())==10000
    assert l['storm'](0)==(True,300)
    assert l['storm'](300)==(False,1500)
    assert l['storm'](1800)==(True,300)
    for weights in (l['mutationOdds'](False), l['mutationOdds'](True),l['sizeOdds']()):
        assert math.isclose(sum(weights.values()),1) and sum(l['basisPoints'](weights).values())==10000
    print('PASS - odds and rounding sum to 100.00%, storm boundaries and mutation distribution')
    p=b['new'](g.now)
    for k in range(1,5):
        session=r['begin'](p,k,10)
        for bad in [math.inf,float('nan'),{},-1,'time',11]:
            assert not r['tap'](p,session,bad,10.7,.2,False)
        details=r['tap'](p,session,10.7,10.86,.29,False)
        assert details['grade']==1 and details['luck']==(10 if k<3 else 1.25)
        assert not set(('species','size','mutation','options','creature')).intersection(details)
        assert not r['tap'](p,session,10.7,10.86,.29,False)
        start=details['at']
        assert not r['grab'](p,session,start-.2,start-.16,.33,False)
        assert not r['grab'](p,session,start+.33,start+1.13,.33,False)
        t=start+(.5 if k==1 else 1.0 if k==2 else 2.5 if k==3 else 7.0)
        outcome=r['grab'](p,session,t,t+.136,.26,k==4)
        assert not r['grab'](p,session,t,t+.138,.26,False)
        assert len(p['creatures'])==k and p['drops']==k
        if k in (1,3):assert outcome['hit'] and outcome['chosen']==k
        else:assert not outcome['hit'] and l['rank'](outcome['creature']['species'])==min(details['ranks'].values())
    for rarity in range(1,7):
        ranks=arr([rarity]*3)
        for i in range(1,4):
            for time in [i-.5,i+2.5]:
                assert l['hit'](time,ranks)==i and l['track'](time,i,rarity)==0
    p['auto']=True;p['drops']=20
    for k in range(50):
        d=r['begin'](p,21+k,10)
        fall=r['tap'](p,d,11,11,.2,True)
        grab=r['grab'](p,d,15,20,.2,True)
        assert l['rank'](grab['creature']['species'])==statistics.median(fall['ranks'].values())
    print('PASS - two center crossings, 136 ms transit, invalid inputs, timeout rescue, duplicate grabs and 50 auto catches')
    p=b['new'](g.now)
    for i in range(1,107):
        catch={'id':i,'species':(i-1)%40+1,'size':1,'mutation':1,'caughtAt':g.now}
        new,amt=b['add'](p,catch,10,False,True)
        assert new==(i<=40)
    assert b['full'](p) and len(p['display'])==6 and l['sets'](p['index'])==5
    assert b['display'](p,1,0)=='full'
    assert b['sell'](p,1)==0
    assert b['display'](p,40,3)=='placed'
    assert p['display'][3]==40
    assert b['sell'](p,3)==60*4 and b['sell'](p,3)==0
    assert not b['full'](p)
    b['best'](p)
    expected=sum(sorted([l['earn'](v) for v in p['creatures'].values()],reverse=True)[:6])*1.5
    assert l['income'](p)==expected and l['sets'](p['index'])==5
    assert b['resume'](p,g.now+90000)==expected*3600*4
    assert b['resume'](p,g.now+90000)==0
    assert b['display'](p,99999,4)=='missing'
    for idx,q in p['quests'].items():
        assert b['claim'](p,idx)==0
        for k in range(50):b['credit'](p,q['mission'])
        assert b['claim'](p,idx)==expected*600
        assert b['claim'](p,idx)==0
    print('PASS - 106 catches, all 40 entries, five permanent sets, sales, swaps, top earners, 8-hour cap, quest claims')
    for sec in [0,360]:
        rng=RNG(100)
        for i in range(1,401):
            era=(i-1)%5+1
            catch=l['roll'](era,7,sec,i,rng)
            assert l['species'](catch['species'])[0]==era
            assert l['oneIn'](catch)>=1
            assert sec==0 or catch['mutation']!=5
    print('PASS - 800 outcome rolls from source across five eras, with and without a storm')
if __name__=='__main__':test()
