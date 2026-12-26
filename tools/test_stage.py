"""Exercise the authored 3D scene and client/server phase transitions against stage_sim."""
from stage_sim import Scene, Node, Vec, Frame, arr
import numpy as np
from itertools import product

def drop(s,x,ops,index,level,mode,era=None):
    D,R=s.modules['Drop'],s.R
    p=x['p']
    p.update(level=level,claw=(index-1)%7+1,auto=mode=='auto',reduced=index%3==0)
    if p['auto']:p['drops']=max(p['drops'],20)
    start=s.clock+2
    s.clock=start
    r=R['begin'](p,index,start,era)
    base=s.camera.CFrame
    D['message'](x,'meter',index,r['start'],r['auto'],r['era'])
    d=x['d']
    assert x['phase']=='meter' and d['overlay'].Visible and not s.gui['TouchControlsEnabled']
    for t in (.1,.37,.7):
        s.clock=start+t
        D['update'](x,s.clock)
    assert d['read'].Text in ('99%','100%')
    ops.clear()
    for _ in range(2):D['press'](x)
    if mode=='auto':
        assert ops==[]
        s.clock=R['deadline'](r)
        payload=R['tap'](p,r,s.clock,s.clock,.25,True)
    else:
        assert len(ops)==1 and ops[0][:2]==('tap',index)
        payload=R['tap'](p,r,ops[0][2],s.clock+.1,.25,False)
        assert payload['grade']==1
    s.clock+=.12
    D['message'](x,'fall',payload)
    assert x['phase']=='fall' and d['world'].Parent is s.space
    assert payload['era']==(era or s.L['era'](s.L['power'](level)))
    for t in [-3.72,-2,-.4,0,.11,.49,.50]:
        s.clock=payload['at']+t
        D['update'](x,s.clock)
        assert np.isfinite(s.camera.CFrame.mat).all()
        if t<0:assert x['phase']=='fall'
    assert x['phase']=='grab' and d['scene'].Parent is d['world'] and not d['tunnel'].Parent
    assert s.camera.CameraType=='Scriptable'
    assert d['ring'] and d['ring'].Color==s.modules['Shape']['color']('58f2ce')
    assert bool(d.get('seal'))==(payload['years']==s.C['NextYears'])
    assert len(d['scenes'])==3 and len(d['labels'])==3
    assert abs(d['labels'][1].Position['X']['Offset']-x['w']/2)<1
    ops.clear()
    if mode=='auto' or mode=='timeout':
        s.clock=R['deadline'](r)
        D['update'](x,s.clock)
        outcome=R['grab'](p,r,s.clock,s.clock,.22,True)
        assert not outcome['hit']
    else:
        s.clock=payload['at']+(1.0 if mode=='miss' else 1.5)
        D['update'](x,s.clock)
        for _ in range(3):D['press'](x)
        assert len(ops)==1 and ops[0][:2]==('grab',index)
        outcome=R['grab'](p,r,ops[0][2],s.clock+.11,.28,False)
        assert outcome['hit']==(mode!='miss')
        if outcome['hit']:assert outcome['chosen']==2
    D['message'](x,'caught',outcome['chosen'],outcome['hit'])
    s.clock+=.2
    D['update'](x,s.clock)
    assert x['phase']=='lift'
    # Cover different sizes and appearances even if the seeded roll didn't draw them.
    outcome['creature'].update(size=(index-1)%4+1,mutation=(index-1)%5+1)
    if mode=='skip':outcome['fresh']=False
    R['reveal'](r,outcome['fresh'],s.clock)
    outcome['ends']=r['at']
    D['message'](x,'reveal',outcome)
    assert x['phase']=='reveal'
    ops.clear()
    for t in (.05,.5,1.01,1.4,1.8,2.22,2.6):
        s.clock=d['revealStart']+t
        if t==1.4:D['resize'](x)
        D['update'](x,s.clock)
        if t==.5:D['press'](x);assert not ops
        if t==1.4 and not p['reduced']:assert d['palette'] and d['lift'].Visible and not d['copy'].Visible
        if t==1.8:assert not d.get('palette') and d['copy'].Visible
    assert not d['top'].Parent and not d['bottom'].Parent
    assert d['copy'].Visible and d['flavor'].Text and d['pet'].Parent is d['world']
    assert s.physical(d['pet'])
    D['press'](x)
    if outcome['fresh']:assert not ops
    else:assert ops==[('skip',index)]
    D['message'](x,'done',index)
    assert x['phase']=='plaza' and d['world'].Parent is None and d['scene'].Parent is None
    assert d['pet'] is None and not d['overlay'].Visible and not d['overlay'].nodes
    assert s.camera.CFrame is base and s.gui['TouchControlsEnabled'] and s.camera.CameraType=='Custom'
    assert len(s.space.nodes)==0
    return outcome

def playtest(s):
    n=0
    for sw,sh,thai in [(1280,720,False),(667,375,True),(390,844,True),(320,568,False)]:
        x,ops=s.player(sw,sh,thai)
        s.modules['Drop']['prepare'](x)
        for i,(level,mode) in enumerate(zip([0,6,14,24,34,48,48],['hit','miss','timeout','skip','auto','hit','hit']),1):
            drop(s,x,ops,i,level,mode,1 if i==7 else None)
            n+=1
        assert len(x['d']['cache'])==1 and len(x['d']['shadowCache'])<=18
    print('PASS -',n,'stage sequences including 5 eras, 7 claws, camera restore, duplicate input, rescue, skip, Auto, motion setting and one-off trip')

def museum(s):
    world=s.modules['Plaza']['build']()
    plaza_count=len(s.physical(world))
    x,_=s.player()
    m=s.modules['Museum']
    m['attach'](x)
    assert len(x['prompts'])==7 and len(x['signs'])>=18 and x['well']
    m['prompts'](x)
    assert all(q['prompt'].Enabled for q in x['prompts'].values())
    x['phase']='meter'
    m['prompts'](x)
    assert not any(q['prompt'].Enabled for q in x['prompts'].values())
    x['phase']='plaza'
    total=0
    for i in range(1,7):
        pieces=arr(dict(id=n+1,species=((i-1)*12+n)%40+1,mutation=n%5+1,size=n%4+1,caughtAt=1) for n in range(12))
        data=dict(name='Player '+str(i),sid=i,uid=i,pieces=pieces,slots=12,clock=i+1,claw=i)
        m['plot'](x,i,data)
        plot=x['plots'][i]
        total+=len(s.physical(plot['model']))
        assert len(plot['animals'])==12
        old=[o['model'] for o in plot['animals'].values()]
        m['plot'](x,i,data.copy())
        assert not any(o.destroyed for o in old)
        pieces[5]=dict(id=25,species=14,mutation=4,size=3,caughtAt=701)
        m['plot'](x,i,data)
        assert [o.destroyed for o in old]==[k==4 for k in range(12)]
        assert all(q.LocalTransparencyModifier==1 for q in world.FindFirstChild('Gallery'+str(i)).BaseClock.GetDescendants().values() if q.IsA('BasePart'))
    s.camera.CFrame=Frame(0,7,48)
    m['update'](x,5)
    assert x['activeStorm']
    m['update'](x,305)
    assert not x['activeStorm']
    x['th']=True
    x['tr']=lambda key:s.T['get'](key,True)
    m['refresh'](x)
    assert all(label.Text==s.T['get'](key,True) for label,key in x['signs'].items())
    for seat in range(1,7):
        m['plot'](x,seat,False)
        assert not x['plots'].get(seat)
        assert all(q.LocalTransparencyModifier==0 for q in world.FindFirstChild('Gallery'+str(seat)).BaseClock.GetDescendants().values() if q.IsA('BasePart'))
    print('PASS - plaza',plaza_count,'parts and six museums with 72 exhibits,',total,'parts, targeted swaps, labels, clock replacements, storm and cleanup')

if __name__=='__main__':
    s=Scene()
    playtest(s)
    museum(s)
