"""Check the actual Profiles module branches with a local UpdateAsync stand-in."""
from offline_luau import GameLogic
from copy import deepcopy
from itertools import count

class Store:
    def __init__(self):
        self.records={}
        self.users={}
        self.broken=False
        self.block=False
        self.calls=0
    def UpdateAsync(self,key,transform):
        self.calls+=1
        if self.broken:raise RuntimeError('No connection')
        args=transform(deepcopy(self.records.get(key)))
        if args is None:return None
        record,ids=args
        if self.block:raise RuntimeError('Transient save failure')
        self.records[key]=deepcopy(record)
        self.users[key]=ids
        return deepcopy(record)
def test(local):
    g=GameLogic();store=Store();tokens=count(1)
    warns=[]
    services={
        'DataStoreService':{'GetDataStore':lambda _:store},
        'RunService':{'IsStudio':lambda:local},
        'HttpService':{'GenerateGUID':lambda flag:'Token'+str(next(tokens))}}
    g.service.update({'GetService':lambda k:services[k],'GameId':88})
    def call(fn):
        try:return True,fn()
        except Exception as ex:return False,ex
    g.env.update({'pcall':call,'task':{'wait':lambda n:None},'warn':lambda *args:warns.append(args)})
    p=g.load('server/Profiles')
    assert p['localOnly']==local
    u=p['open'](24)
    assert u and u['data']['cash']==0, warns
    a={'id':1,'species':1,'size':1,'mutation':1,'caughtAt':g.now}
    g.B['add'](u['data'],a,10,True,True)
    u['data']['cash']=250
    assert p['save'](u) and not p['open'](24)
    # Simulate an interruption before a release, followed by lease expiry.
    g.now+=200
    v=p['open'](24)
    assert v and v['data']['cash']==450 and v['data']['display'][1]==1
    u['data']['cash']=999999
    assert not p['save'](u) and u['lost']
    assert not p['save'](u,True)
    v['data']['cash']=425
    assert p['save'](v,True)
    w=p['open'](24)
    assert w and w['data']['cash']==425 and w['offline']==0
    if local:
        assert not store.records and store.calls==0
    else:
        assert store.users['User_24']=={1:24}
        store.block=True
        assert not p['save'](w) and not w['lost']
        store.block=False
        assert p['save'](w,True)
        saved=deepcopy(store.records['User_24'])
        store.broken=True
        assert not p['open'](24) and saved==store.records['User_24']
        store.broken=False
        # An existing save with an unsupported data version must not be overwritten.
        store.records['User_24']['data']['version']=53
        assert not p['open'](24)
        assert store.records['User_24']['data']['version']==53
    print('PASS:',('memory mode' if local else 'mock DataStore mode'),'- open, save, competing join, expiry, stale write rejection, rejoin, offline credit')
if __name__=='__main__':
    test(True);test(False)
