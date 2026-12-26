"""Drive the two Luau entry scripts together with local service stand-ins.
No actual Studio players, audio, networking, persistence or frame-rate tests.
"""
from check_source import Source,ROOT
from offline_luau import Scope, run, arr
from stage_sim import Scene,Node,Vec,Frame
from copy import deepcopy
from types import SimpleNamespace
from itertools import count

class Signal:
    def __init__(self):self.listeners=[]
    def Connect(self,fn):
        self.listeners.append(fn)
        return SimpleNamespace(Disconnect=lambda:self.listeners.remove(fn))
    def fire(self,*args):
        for fn in list(self.listeners):fn(*args)

class Shared(dict):
    def __init__(self,modules):
        super().__init__(modules)
        self.nodes=[]
        self['WaitForChild']=lambda name:self[name] if name in self else next(n for n in self.nodes if n.Name==name)

def noop(*args):pass
def pcall(fn):
    try:return True,fn()
    except Exception as exc:return False,str(exc)
def fail(*args):raise AssertionError(args)

class TestPlace(Scene):
    def __init__(self,tour=False):
        super().__init__()
        self.modules=Shared(self.modules)
        self.service['ReplicatedStorage']['CTT']=self.modules
        self.env['script']['Parent']=self.modules
        self.modules['Plaza']['build']()
        self.load('client/Hud')
        self.load('client/Menus')
        self.camera.ViewportSize=Vec(1280,720)
        self.actors=[]
        self.used=[]
        self.ready=False
        self.local=self.playerNode(1)
        self.players=Node('Players')
        self.players.GetPlayers=lambda:arr(self.actors)
        self.players.PlayerAdded=Signal()
        self.players.PlayerRemoving=Signal()
        self.players.LocalPlayer=self.local
        self.connect(self.local)
        self.service['BindToClose']=lambda fn:setattr(self,'shutdown',fn)
        self.tick=Signal()
        self.service['GameId']=0
        guid=count(1)
        def render(name,order,fn):self.frame=fn
        providers=dict(RunService=dict(Heartbeat=self.tick,IsStudio=lambda:True,BindToRenderStep=render),
                      Players=self.players,ReplicatedStorage=self.service['ReplicatedStorage'],
                      GuiService=self.gui,SoundService=Node('SoundService'),DataStoreService={},
                      HttpService=dict(GenerateGUID=lambda *_:'mock-'+str(next(guid))))
        self.service['GetService']=lambda key:providers[key]
        self.env['string']['sub']=lambda s,i,j:s[i-1:j]
        self.env['Enum'].update(PlayerPresence=dict(Connected=1),InputActionType=dict(Bool='Bool'),
            RenderPriority=dict(Camera=dict(Value=200)),ScreenInsets=dict(DeviceSafeInsets='Safe'),
            ZIndexBehavior=dict(Sibling='Sibling'),KeyCode={k:dict(Name=k) for k in ['E','M','ButtonR2','ButtonB','Backspace','F','ButtonX']})
        self.env.update(task=dict(spawn=lambda f,*args:f(*args),delay=noop,wait=fail),pcall=pcall,warn=fail,
                        next=lambda d:next((k for k,v in d.items() if v is not None),None))
        self.env['os']['clock']=lambda:self.clock
        self.env['Instance']['new']=self.instance
        if tour:
            new=self.B['new']
            def tourProfile(when):
                profile=new(when)
                run(Source(ROOT/'tools/TourProfile.luau').nodes,Scope(Scope(bindings=self.env.copy()),dict(C=self.C,p=profile,now=when)))
                return profile
            self.B['new']=tourProfile
        self.load('server/Profiles')
        self.load('client/Soundscape')
        self.srv=self.execute('server/Main.server')
        self.ready=True
        self.client=self.execute('client/Main.client')
        self.x=self.client['x']
        self.serverUser=self.srv['users'][self.local]

    def execute(self,name):
        ctx=Scope(Scope(bindings=self.env.copy()))
        run(Source(ROOT/'src'/(name+'.luau')).nodes,ctx)
        return ctx.bindings

    def playerNode(self,i):
        p=Node('Player');p.UserId=i;p.DisplayName=f"Player {i}";p.LocaleId='en-us';p.Presence=1
        p.CharacterAdded=Signal()
        p.GetNetworkPing=lambda:.05
        p.Kick=lambda message:setattr(p,'kickMessage',message)
        gui=Node('PlayerGui');gui.Name='PlayerGui';gui.Parent=p
        char=Node('Model');p.Character=char
        root=Node('Part');root.Name='HumanoidRootPart';root.Parent=char;root.Anchored=False
        def move(cf):root.CFrame=cf;root.Position=cf.Position
        char.PivotTo=move
        return p
    def connect(self,p):
        p.Parent=self.players
        self.actors.append(p)
        self.players.PlayerAdded.fire(p)
    def remove(self,p):
        self.players.PlayerRemoving.fire(p)
        p.Parent=None
        self.actors.remove(p)
    def instance(self,kind):
        n=Node(kind)
        n.GetPropertyChangedSignal=lambda _:Signal()
        if kind=='InputAction':n.Pressed=Signal()
        if kind=='ScreenGui':n.AbsoluteSize=self.camera.ViewportSize
        if kind=='AudioPlayer':n.Play=noop;n.Stop=noop
        if kind=='RemoteEvent':
            n.OnClientEvent=Signal();n.OnServerEvent=Signal()
            def client(player,*args):
                if player is self.local and self.ready:n.OnClientEvent.fire(*deepcopy(args))
            def server(*args):
                self.used.append(args)
                n.OnServerEvent.fire(self.local,*deepcopy(args))
            n.FireAllClients=lambda *args:client(self.local,*args)
            n.FireClient=client;n.FireServer=server
            self.remote=n
        return n
    def step(self,dt):
        self.clock+=dt
        self.tick.fire(dt)
        self.frame()
    def press(self,name='Claw'):
        self.local.PlayerGui.MuseumControls.FindFirstChild(name).Pressed.fire()
    def click(self,key):
        options=[q for q in self.x['root'].descendants() if q.Name==key and q.kind=='TextButton']
        assert len(options)==1,(key,len(options))
        options[0].callback()
    def drop(self,era,already=False):
        x=self.x
        if not already:self.press()
        assert x['phase']=='meter' and self.local.Character.HumanoidRootPart.Anchored
        self.step(.7)
        self.press()
        assert x['phase']=='fall' and x['d']['fall']['era']==era
        self.step(4.0)
        assert x['phase']=='grab'
        self.step(.5)
        self.press()
        assert x['phase']=='reveal' and x['d']['result']['hit']
        self.step(2.41)
        assert x['d']['copy'].Visible
        self.step(3.61)
        assert x['phase']=='plaza' and not self.local.Character.HumanoidRootPart.Anchored
        assert x['p']['drops']==self.serverUser['profile']['drops']

def test():
    t=TestPlace();x=t.x
    assert x['p']['drops']==0 and x['phase']=='plaza' and x['info']['localOnly']
    t.drop(1)
    assert x['income']>0 and len(x['plots'][1]['animals'])==1
    print('PASS - simulated handshake, three inputs, one display and recovery to plaza')
    t.click('Travel')
    for _ in range(32):
        t.step(1.)
        if x['p']['cash']>=60:break
    assert x['winding'] and x['p']['cash']>=60
    t.click('Guide')
    assert x['p']['clock']==2
    for _ in range(95):
        t.step(1.)
        if x['gearUntil']>t.clock:
            t.click('GoldenGear')
            assert x['boost']>t.clock
        if x['p']['level']>=6:break
    assert x['p']['level']==6 and t.clock<1120
    t.drop(2)
    assert len(x['p']['display'])==2 and x['p']['bonusPaid']
    t.press('Museum')
    t.click('Creature1')
    t.click('Store')
    assert len(x['p']['display'])==1
    t.click('Tab_storage')
    t.click('Creature1')
    t.click('Display')
    assert len(x['p']['display'])==2
    t.click('Best')
    t.click('Close')
    print('PASS - wind travel, golden gears, clock purchase, Castle, bonus, store, display and Best Show')
    t.click('index')
    t.click('Previous')
    t.click('DropHere')
    t.drop(1,True)
    assert x['p']['creatures'][3]['species']<=8
    t.click('Settings')
    t.click('Switchlanguage')
    assert x['th'] and x['tr']('museum')=='พิพิธภัณฑ์'
    t.click('Switchreduced')
    t.click('Switchsound')
    assert x['p']['reduced'] and not x['p']['audio']
    t.click('Close')
    t.step(1.0)
    t.drop(2)
    print('PASS - Index return trip, TH settings, reduced motion, muted cues and next default Castle drop')
    others=[t.playerNode(i) for i in range(2,8)]
    for q in others:t.connect(q)
    assert all(not q.kickMessage for q in others[:5]) and others[-1].kickMessage
    assert len(x['plots'])==6
    guest=others[0]
    t.remote.OnServerEvent.fire(guest,'ready')
    t.remote.OnServerEvent.fire(guest,'drop',5)
    assert not t.srv['users'][guest]['round']
    t.remote.OnServerEvent.fire(guest,'drop')
    assert t.srv['users'][guest]['round']
    t.step(.7)
    t.remote.OnServerEvent.fire(guest,'tap',1,t.clock)
    t.step(4.5)
    t.remote.OnServerEvent.fire(guest,'grab',1,t.clock)
    assert x['plots'][2]['animals'][1]
    t.remove(guest)
    assert not x['plots'].get(2)
    again=t.playerNode(2)
    t.connect(again)
    assert t.srv['users'][again]['profile']['drops']==1
    assert x['plots'][2]['animals'][1]
    t.shutdown()
    assert not any(t.srv['users'].values()) and not t.srv['pendingClose']
    print('PASS - six seats, full server, invalid destination rejected, visitor exhibit, leave, rejoin and shutdown')

def tour_test():
    t=TestPlace(tour=True);x=t.x;p=x['p']
    assert p['level']==48 and p['drops']==40 and len(p['creatures'])==40 and len(p['display'])==12
    assert t.L['sets'](p['index'])==5 and p['slots']==12
    assert x['plots'][1]['animals'][12] and x['income']>0
    t.drop(5)
    assert x['p']['bestYears']==4500000000
    t.press('Museum')
    t.click('Tab_storage')
    t.click('Creature41')
    t.click('Sell')
    t.click('SellNow')
    assert len(x['p']['creatures'])==40
    t.click('Close')
    t.click('index')
    for _ in range(3):t.click('Previous')
    t.click('DropHere')
    t.drop(2,True)
    assert x['p']['drops']==42
    profile=t.serverUser['profile']
    q=profile['quests'][1]
    for _ in range(60):t.B['credit'](profile,q['mission'])
    t.step(2.)
    t.click('quests')
    amount=t.L['income'](profile)*600
    before=profile['cash']
    t.click('Quest1')
    assert profile['cash']==before+amount and not x['claimButtons'][1]['button'].Interactable
    t.remote.FireServer('claim',1)
    assert profile['cash']==before+amount
    t.click('Close')
    print('PASS - quest grant, disabled claimed button and duplicate request')
    testProfile=t.B['new'](t.now)
    assert testProfile['level']==48
    t.service['GetService']('RunService')['IsStudio']=lambda:False
    production=t.B['new'](t.now)
    assert production['level']==0 and not production['creatures'] and production['drops']==0
    t.shutdown()
    print('PASS - all-eras profile, 12 displays, depth cap, storage and sale, earlier era, fixture disabled outside Studio')
if __name__=='__main__':test();tour_test()
