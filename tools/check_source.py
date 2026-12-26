"""Offline structural checks for the Luau subset in CTT. Not a Roblox typechecker."""
from pathlib import Path
import re
ROOT=Path(__file__).resolve().parents[1]
token=re.compile(r'''(?:--[^\n]*|\s+)|("[^"\\]*(?:\\.[^"\\]*)*"|'[^'\\]*(?:\\.[^'\\]*)*'|[a-zA-Z_]\w*|(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?|::|->|\.\.\.|\.\.=|\.\.|[<>=~+*/%-]=|.)''')
reserved=set('and break do else elseif end false for function if in local nil not or repeat return then true until while continue'.split())
builtins=set(('assert error ipairs next pairs pcall print require select setmetatable tonumber tostring type typeof unpack warn xpcall '+
             'bit32 coroutine debug math os string table task time utf8 game script workspace '+
             'CFrame Color3 ColorSequence ColorSequenceKeypoint Enum Font Instance NumberRange NumberSequence NumberSequenceKeypoint Random Rect TweenInfo UDim UDim2 Vector2 Vector3').split())
precs={'or':1,'and':2,'<':3,'<=':3,'>':3,'>=':3,'~=':3,'==':3,'..':4,'+':5,'-':5,'*':6,'/':6,'%':6,'^':8}
class Source:
    def __init__(self,path):
        self.path=path
        self.src=path.read_text('utf8')
        assert not re.search(r'\d\.\.',self.src),f'{path}: add space after numeric literal'
        self.tokens=[(m.group(1),m.start()) for m in token.finditer(self.src) if m.group(1)]+[('<eof>',len(self.src))]*5
        self.i=0;self.scopes=[set(builtins)];self.nodes=[]
        self.unknown=[]
        self.nodes=self.block()
        self.eat('<eof>')
    def at(self,d=0):
        return self.tokens[self.i+d][0]
    def location(self):
        line=self.src.count('\n',0,self.tokens[self.i][1])+1
        return str(self.path.name)+':'+str(line)+' '+self.src.splitlines()[min(line-1,len(self.src.splitlines())-1)].strip()
    def eat(self,expected=None):
        t=self.at()
        assert not expected or t==expected,(self.location(),expected,t)
        self.i+=1;return t
    def take(self,s):
        if self.at()!=s:return False
        self.i+=1;return True
    def word(self):
        assert self.at() not in reserved and re.fullmatch(r'[A-Za-z_]\w*',self.at()), (self.location(),self.at())
        return self.eat()
    def name(self):
        x=self.word()
        if not any(x in scope for scope in self.scopes):
            self.unknown.append((x,self.location()))
        return x
    def typ(self):
        if self.take('{'):
            while self.at()!='}':
                if self.take('['):
                    self.typ();self.eat(']');self.eat(':')
                elif self.at(1)==':':
                    self.word();self.eat(':')
                self.typ()
                if not self.take(','):break
            self.eat('}')
        elif self.take('('):
            while self.at()!=')':
                self.typ()
                if not self.take(','): break
            self.eat(')')
            if self.take('->'):self.typ()
        else:
            self.word()
            if self.take('.'):self.word()
        self.take('?')
        if self.take('|'):self.typ()
    def var(self):
        name='...' if self.take('...') else self.word()
        if self.take(':'):self.typ()
        return name
    def comma(self,parser):
        out=[parser()]
        while self.take(','):out.append(parser())
        return out
    def fn(self):
        self.eat('(')
        params=[] if self.take(')') else self.comma(self.var)
        if params:self.eat(')')
        if self.take(':'):self.typ()
        stmt=self.block(params);self.eat('end')
        return ('fn',params,stmt)
    def arguments(self):
        self.eat('(')
        if self.take(')'):return []
        args=self.comma(self.expr)
        self.eat(')');return args
    def branch(self,isexpr=False):
        seq=[]
        while True:
            cond=self.expr();self.eat('then')
            seq.append((cond,self.expr() if isexpr else self.block()))
            if not self.take('elseif'):break
        default=None
        if self.take('else'):
            default=self.expr() if isexpr else self.block()
        elif isexpr:raise AssertionError(self.location())
        if not isexpr:self.eat('end')
        return ('choice' if isexpr else 'if',seq,default)
    def expr(self,minlevel=1):
        t=self.at()
        if self.take('if'):value=self.branch(True)
        elif t in ('not','#','-'):value=('unary',self.eat(),self.expr(7))
        elif self.take('function'):value=self.fn()
        elif self.take('{'):
            fields=[];n=0
            while self.at()!='}':
                if self.take('['):
                    k=self.expr();self.eat(']');self.eat('=')
                elif self.at(1)=='=':
                    k=('lit',self.word());self.eat('=')
                else:
                    n+=1;k=('lit',n)
                fields.append((k,self.expr()))
                if not self.take(','):break
            self.eat('}');value=('table',fields)
        elif self.take('('):
            value=('paren',self.expr());self.eat(')')
        elif t in ('true','false','nil'):
            value=('lit',{'true':True,'false':False,'nil':None}[self.eat()])
        elif t[0] in ('"',"'"):
            value=('lit',self.eat()[1:-1])
        elif t=='...':value=('var',self.eat())
        elif t[0].isdigit() or (t[0]=='.' and len(t)>1 and t[1].isdigit()):
            n=self.eat();value=('lit',int(n) if n.isdigit() else float(n))
        else:value=('var',self.name())
        while True:
            if self.take('.'):value=('get',value,('lit',self.word()))
            elif self.take('['):value=('get',value,self.expr());self.eat(']')
            elif self.take(':'):
                method=self.word();value=('method',value,method,self.arguments())
            elif self.at()=='(': value=('call',value,self.arguments())
            elif self.take('::'): self.typ()
            else:break
        while self.at() in precs and precs[self.at()]>=minlevel:
            op=self.eat(); value=('binary',op,value,self.expr(precs[op]+(0 if op in ('^','..') else 1)))
        return value
    def block(self,params=()):
        self.scopes.append(set(params))
        out=[]
        while self.at() not in ('else','elseif','end','<eof>','until'):
            t=self.at()
            if self.take('return'):
                out.append(('return',[] if self.at() in ('else','elseif','end','<eof>') else self.comma(self.expr)))
                break
            if self.take('break') or self.take('continue'):
                out.append((t,));break
            if self.take('local'):
                if self.take('function'):
                    name=self.word();self.scopes[-1].add(name)
                    out.append(('local',[name],[self.fn()]))
                else:
                    names=self.comma(self.var)
                    vals=self.comma(self.expr) if self.take('=') else []
                    out.append(('local',names,vals))
                    self.scopes[-1].update(names)
            elif self.take('function'):
                target=('var',self.name())
                while self.take('.'):target=('get',target,('lit',self.word()))
                out.append(('assign',[target],'=',[self.fn()]))
            elif self.take('if'):out.append(self.branch())
            elif self.take('while'):
                cond=self.expr();self.eat('do');out.append(('while',cond,self.block()));self.eat('end')
            elif self.take('for'):
                keys=self.comma(self.var);op=self.eat();assert op in ('in','=')
                exprs=self.comma(self.expr);self.eat('do')
                out.append(('for',keys,op,exprs,self.block(keys)));self.eat('end')
            elif t=='export' or (t=='type' and self.at(1)!='('):
                self.take('export');self.eat('type');self.word();self.eat('=');self.typ()
            else:
                lhs=self.comma(self.expr)
                if self.at() in ('=','+=','-=','*=','/=','..=','%='):
                    op=self.eat()
                    assert all(i[0] in ('var','get') for i in lhs),(self.location(),lhs)
                    out.append(('assign',lhs,op,self.comma(self.expr)))
                else:
                    assert len(lhs)==1 and lhs[0][0] in ('call','method'),(self.location(),lhs)
                    out.append(('callstmt',lhs[0]))
        self.scopes.pop()
        return out

def check():
    paths=sorted((ROOT/'src').glob('*/*.luau'))
    sources=[Source(p) for p in paths]
    unknown=[pair for s in sources for pair in s.unknown]
    assert not unknown,unknown[:20]
    lang=(ROOT/'src/shared/Language.luau').read_text('utf8')
    keys=set(re.findall(r'(\w+)=\{"',lang))
    used=set(k for s in sources for k in re.findall(r'(?:\.tr|\"notice\",)\(?"(\w+)"',s.src))
    assert not used-keys,used-keys
    print('Parsed',len(paths),'scripts.',sum(len(s.tokens)-5 for s in sources),'tokens. No unresolved globals.',len(keys),'translation keys.')
if __name__=='__main__':check()
