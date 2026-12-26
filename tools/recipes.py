"""Read the drawing commands in this project's local Species.luau.
Small converter for the subset used by craft(), not a general Luau compiler.
"""
from pathlib import Path
import ast
import re
import math

ROOT = Path(__file__).resolve().parents[1]
SHARED = ROOT / 'src' / 'shared'


class Pose:
    def __init__(self, *items):
        self.commands = list(items)
    def __mul__(self, other):
        return Pose(*(self.commands + other.commands))


def f(x=0, y=0, z=0):
    return Pose(('f', (x, y, z)))


def a(x=0, y=0, z=0):
    return Pose(('a', (x, y, z)))


def v(x, y, z):
    return (x, y, z)


class Shape:
    @staticmethod
    def add(m, kind, color, size, pose, neon):
        assert re.fullmatch(r'[a-fA-F0-9]{6}', color), color
        assert all(math.isfinite(s) and s > 0 for s in size)
        m.append((kind, color, size, pose.commands, bool(neon)))
    @staticmethod
    def box(m, c, size, pose, light=False):
        Shape.add(m, 'block', c, size, pose, light)
    @staticmethod
    def ball(m, c, size, pose, light=False):
        Shape.add(m, 'sphere', c, size, pose, light)
    @staticmethod
    def face(m, c, diameter, depth, pose, light=False):
        Shape.add(m, 'cylinder', c, (diameter, diameter, depth), pose, light)
    @staticmethod
    def disc(m, c, diameter, height, pose, light=False):
        Shape.face(m, c, diameter, height, pose * a(math.pi/2, 0, 0), light)
    @staticmethod
    def rod(m, c, diameter, p1, p2, light=False):
        length = math.dist(p1, p2)
        mid = [(x + y)*.5 for x,y in zip(p1,p2)]
        direction = [(y - x)/length for x,y in zip(p1,p2)]
        Shape.face(m, c, diameter, length, f(*mid)*Pose(('dir', direction)), light)


def convert(text):
    # Keep only constants and the pure shape construction function.
    start = text.index('local black,')
    text = text[start:text.index('function Species.build')].strip()
    text = re.sub(r'local era,pos=L.species\(id\)\s+local m=G.model.*','local m=[]',text)
    text = text.replace('local both={-1,1}', 'local both=(-1,1)')
    text = re.sub(r'\(\{([^}]+)\}\)\[j\]',r'(\1)[j-1]',text)
    lines = []
    indent = 0
    for ln in text.splitlines():
        ln = ln.split('--')[0].strip()
        if not ln:
            continue
        ln = re.sub(r'\bif ([\w%]+(?:==|<)\d+) then ([^, ()]+) else ([^, ()]+)',r'(\2 if \1 else \3)',ln)
        ln = ln.replace('if light then neon else nil','(neon if light else None)')
        ln = re.sub(r'\bnil\b','None',ln)
        ln = re.sub(r'\btrue\b','True',ln)
        ln = ln.replace('math.abs','abs')
        while ln:
            if ln.startswith('local function '):
                name, args = re.match(r'local function (\w+)\(([^)]*)\)',ln).groups()
                args = [s.split(':')[0]+('=None' if s.endswith('?') else '') for s in args.split(',')]
                ln = 'def '+name+'('+','.join(args)+'):'
            if ln.startswith('local '):
                ln = ln[6:]
            if ln.startswith(('elseif ', 'else','end')):
                indent -= 1
            if ln.startswith('end'):
                ln = ln[3:].strip()
                continue
            if ln.startswith(('if ','elseif ')):
                test, ln = ln.split(' then ',1) if ' then ' in ln else (ln[:-5],'')
                lines.append('    '*indent+test.replace('elseif ','elif ')+':')
                indent += 1
                continue
            if ln == 'else':
                ln = 'else:'
            if ln.startswith('for '):
                head, _, ln = ln.partition(' do')
                if head=='for _,s in both':
                    cmd='for s in both:'
                else:
                    var, vals=head[4:].split('=')
                    low, high, *more=vals.split(',')
                    cmd='for '+var+' in range('+low+','+high+'+1,'+(more or ['1'])[0]+'):'
                lines.append('    '*indent+cmd)
                ln=ln.strip()
                indent+=1
                continue
            stmt, has_end, rest = ln.partition(' end')
            lines.append('    '*indent+stmt)
            if stmt.endswith(':'):
                indent += 1
            ln = ('end'+rest).strip() if has_end else ''
    assert indent==0
    return '\n'.join(lines)


def catalog():
    config=(SHARED/'Config.luau').read_text('utf8')
    keys = config.split('C.Species = {')[1].split('C.SpeciesTH')[0]
    names=re.findall(r'"([^"]+)"',keys)
    assert len(names)==40 and len(set(names))==40
    src=(SHARED/'Species.luau').read_text('utf8')
    code=convert(src)
    tree=ast.parse(code)
    for node in ast.walk(tree):
        if isinstance(node,ast.Attribute):
            assert isinstance(node.value,ast.Name) and node.value.id in ('math','G') and not node.attr.startswith('_')
        assert not isinstance(node,(ast.Import,ast.ImportFrom,ast.Global,ast.Nonlocal,ast.With,ast.ClassDef))
    env={'G':Shape,'math':math,'pi':math.pi,'f':f,'v':v,'a':a,'neon':True,'__builtins__':{'range':range,'abs':abs}}
    exec(compile(tree,'CTT shapes','exec'),env)
    models=[(name,env['craft'](i+1)) for i,name in enumerate(names)]
    assert all(parts for name,parts in models)
    return models


if __name__=='__main__':
    models=catalog()
    print([(name,len(m)) for name,m in models])
    print('Shapes:',sum(len(m) for _,m in models))
    print('Swatches:',len({c for name,m in models for k,c,*_ in m}))
