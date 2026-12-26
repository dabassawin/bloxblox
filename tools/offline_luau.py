"""Offline test adapter for the subset of Luau used in CTT's pure logic.
Loads the project's syntax tree, not the Roblox engine or the Luau VM.
No script strings are evaluated against the OS.
"""
from check_source import Source,ROOT
from functools import cmp_to_key
import math, random,operator, re

class Exit(Exception):pass
class LoopBreak(Exception):pass
class LoopContinue(Exception):pass

def first(v):
    return (v[0] if v else None) if isinstance(v,tuple) else v
def truth(v):
    return v is not False and v is not None
def arr(values):
    return dict(enumerate(values,1))
def find(t,v):
    return next((k for k,item in t.items() if item==v),None)
def typeof(x):
    return {int:'number',float:'number',bool:'boolean',dict:'table',str:'string',type(None):'nil'}.get(type(x),'userdata')
def remove(t,i):
    removed=t[i]
    for j in range(i,len(t)):t[j]=t[j+1]
    del t[len(t)]
    return removed
def sort(t,compare):
    data=sorted(t.values(),key=cmp_to_key(lambda x,y:-1 if compare(x,y) else 1 if compare(y,x) else 0))
    t.update(arr(data))
def check(v,msg='Lua assertion failed'):
    if not truth(v):raise AssertionError(msg)
def concat(v):
    if v is None: raise ValueError('nil concatenation')
    if type(v)==float and v.is_integer():return str(int(v))
    return str(v)
def gsub(s,pattern,repl):
    rules={'(%..-)0+$':(r'(\..*?)0+$',r'\1'),'%.$':(r'\.$',''),'(%d%d%d)':(r'(\d\d\d)',r'\1,'),'^,':('^,','')}
    return re.subn(*rules[pattern],s)

class RNG:
    def __init__(self,seed=104): self.r=random.Random(seed)
    def NextNumber(self,*args): return self.r.uniform(*args) if args else self.r.random()
    def NextInteger(self,a,b):return self.r.randint(a,b)

class Scope:
    def __init__(self,outer=None,bindings=None):self.outer=outer;self.bindings=bindings or {}
    def resolve(self,key):
        p=self
        while p:
            if key in p.bindings:return p
            p=p.outer
        raise KeyError(key)

OPS={'+':operator.add,'-':operator.sub,'*':operator.mul,'/':operator.truediv,'^':operator.pow,'%':operator.mod,
    '==':operator.eq,'~=':operator.ne,'<':operator.lt,'>':operator.gt,'<=':operator.le,'>=':operator.ge,
    '..':lambda x,y:concat(x)+concat(y)}

def bind(params,vals):
    return {k:(tuple(vals[i:]) if k=='...' else vals[i] if i<len(vals) else None) for i,k in enumerate(params)}
def sequence(exprs,scope):
    out=[]
    for i,n in enumerate(exprs):
        v=evaluate(n,scope)
        if i==len(exprs)-1 and isinstance(v,tuple):out.extend(v)
        else:out.append(first(v))
    return out

def getfield(obj,key):
    if isinstance(obj,dict):return obj.get(key)
    if isinstance(obj,str) and key in ('reverse','gsub','upper','lower'):
        return {'reverse':lambda:obj[::-1],'gsub':lambda p,r:gsub(obj,p,r),'upper':lambda:obj.upper(),'lower':lambda:obj.lower()}[key]
    if not isinstance(key,str) or key.startswith('_'):raise KeyError(key)
    return getattr(obj,key)

def evaluate(n,s):
    op=n[0]
    e=lambda q:first(evaluate(q,s))
    if op=='lit':return n[1]
    if op=='var':return s.resolve(n[1]).bindings[n[1]]
    if op=='paren':return e(n[1])
    if op=='get':return getfield(e(n[1]),e(n[2]))
    if op=='choice':
        for test,val in n[1]:
            if truth(e(test)):return e(val)
        return e(n[2])
    if op=='binary':
        a=e(n[2]);sym=n[1]
        if sym=='or':return a if truth(a) else e(n[3])
        if sym=='and':return e(n[3]) if truth(a) else a
        return OPS[sym](a,e(n[3]))
    if op=='unary':
        a=e(n[2])
        if n[1]=='#':return len(a)
        if n[1]=='not':return not truth(a)
        return -a
    if op=='table':return {e(k):e(v) for k,v in n[1]}
    if op=='fn':
        def fn(*args):
            try:run(n[2],Scope(s,bind(n[1],args)))
            except Exit as ex:return ex.args[0]
        return fn
    if op=='call':return e(n[1])(*sequence(n[2],s))
    if op=='method':return getfield(e(n[1]),n[2])(*sequence(n[3],s))
    raise ValueError(op)
def run(stmts,s):
    for n in stmts:
        t=n[0]
        if t=='return':
            vals=sequence(n[1],s)
            raise Exit(tuple(vals) if len(vals)!=1 else vals[0])
        if t=='local':s.bindings.update(bind(n[1],sequence(n[2],s)))
        elif t=='assign':
            vals=sequence(n[3],s)
            for i,lhs in enumerate(n[1]):
                if lhs[0]=='get':
                    obj=first(evaluate(lhs[1],s));k=first(evaluate(lhs[2],s))
                else:
                    k=lhs[1];obj=s.resolve(k).bindings
                value=vals[i] if i<len(vals) else None
                if n[2]!='=':value=OPS[n[2][:-1]](obj[k],value)
                if isinstance(obj,dict):obj[k]=value
                else:setattr(obj,k,value)
        elif t=='callstmt':evaluate(n[1],s)
        elif t=='if':
            for test,branch in n[1]:
                if truth(first(evaluate(test,s))):
                    run(branch,Scope(s));break
            else:
                if n[2]:run(n[2],Scope(s))
        elif t in ('for','while'):
            if t=='for':
                it=sequence(n[3],s)
                if n[2]=='in':rows=[(k,v) for k,v in it[0].items() if v is not None]
                else:
                    a,b,*by=it;step=by[0] if by else 1
                    rows=((j,) for j in range(a,b+(1 if step>0 else -1),step))
            else:
                def untilFalse():
                    while truth(first(evaluate(n[1],s))):yield []
                rows=untilFalse()
            for row in rows:
                try:run(n[-1],Scope(s,bind(n[1],row) if t=='for' else {}))
                except LoopBreak:break
                except LoopContinue:continue
        elif t=='break':raise LoopBreak()
        elif t=='continue':raise LoopContinue()
        else:raise RuntimeError(t)

class GameLogic:
    def __init__(self):
        self.modules={}
        self.now=1798186100
        self.service={'GetService':lambda key:{'WaitForChild':lambda i:self.modules},'ReplicatedStorage':{'CTT':self.modules}}
        self.modules['WaitForChild']=lambda k:self.modules[k]
        self.env=dict(math={'ceil':math.ceil,'floor':math.floor,'min':min,'max':max,'abs':abs,'clamp':lambda n,lo,hi:max(lo,min(hi,n)),'huge':math.inf,'round':lambda n:math.floor(n+.5),'sin':math.sin,'sign':lambda n:(n>0)-(n<0),'pi':math.pi},
            type=typeof,typeof=typeof,tostring=concat,tonumber=float,table={'sort':sort,'find':find,'insert':lambda tab,val:tab.update({len(tab)+1:val}),'clone':dict,'remove':remove,'clear':dict.clear},
            game=self.service,script={'Parent':self.modules},require=lambda v:v,Random={'new':RNG},os={'time':lambda:self.now},
            string={'format':lambda fmt,*args:fmt%args,'upper':str.upper},select=lambda i,*args:tuple(args[i-1:]))
        self.env['assert']=check
        self.C=self.load('shared/Config')
        self.L=self.load('shared/Logic')
        self.T=self.load('shared/Language')
        self.B=self.load('server/Collection')
        self.R=self.load('server/Rounds')
    def load(self,name):
        source=Source(ROOT/'src'/(name+'.luau'))
        try:run(source.nodes,Scope(bindings=self.env.copy()))
        except Exit as ex:
            obj=ex.args[0]
            self.modules[name.split('/')[-1]]=obj
            return obj
        raise ValueError(name)

if __name__=='__main__':
    g=GameLogic()
    p=g.B['new'](g.now)
    print(p,g.L['depth'](6,1,0,4))
    r=g.R['begin'](p,1,7)
    print(g.R['tap'](p,r,7.7,7.71,.23,False))
    print(g.R['grab'](p,r,12.21,12.24,.25,False))
