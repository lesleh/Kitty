import sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(__import__('pathlib').Path(__file__).resolve().parents[3] / 'art'))
from cat import sitting as s
from cat.palette import COLOURS
from pixels import grid, stamp, to_rgba, png_bytes, blank
OUT=sys.argv[1]
def G(t): return grid(t)
def flip(g): return [r[::-1] for r in g]
def face(pose, parts):
    c,g,ears=s.body(pose.get('tail','rest'),pose)
    g=s.finish(c,g,ears,pose,None)
    dx,dy=pose.get('lean',0),pose.get('drop',0)
    for sp,x,y in parts: stamp(g,sp,x+dx,y+dy)
    return g
N=s.eye()
# pupils pointing apart, small, lots of iris
DERP=G("""
.XXX.
XWggX
XGGGX
XkGGX
XGGGX
.XXX.
""")
BLEP=G("""
..PP..
.CppC.
CmCCmC
.cmmmc
..CPPC
...pp.
""")
SMUG=G("""
.....
XXXXX
XXXXX
XGkkX
.XXX.
.....
""")
SMIRK=G("""
...PP...
..CppC.m
.CCmCCmC
.CCmmmCC
""")
PANIC=G("""
.XXXXX.
XWWWWWX
XWWWWWX
XWWkWWX
XWWkWWX
XWWWWWX
XWWWWWX
.XXXXX.
""")
SCREAM=G("""
..PP..
.mmmm.
mmmmmm
mmPPmm
mmPPmm
.mmmm.
""")
JOY=G("""
.XXXXX.
XkkkkkX
XkWWkkX
XkWWkkX
XkkkkkX
XkkkWkX
XGkkkGX
.XXXXX.
""")
GRIN=G("""
...PP...
m.CppC.m
CmmmmmmC
.CmPPmC.
..CmmC..
""")
SQUINT=G("""
.....
XX...
XXXXX
XGkkX
.XXX.
.....
""")
FLAT=G("""
..PP..
.CppC.
CCCCCC
CmmmmC
""")
ANGRY=G("""
XX....
XXXX..
XXXXXX
XGGkXX
XGGkX.
.XXX..
""")
POUT=G("""
..PP..
.CppC.
CCmmCC
CmCCmC
""")
SAD=G("""
.....X
...XXX
.XXkkX
XXkWkX
XkkkkX
XkWkkX
.~~~~.
""")
WOBBLE=G("""
...PP...
..CppC..
CCmCCmCC
CmCmmCmC
""")
TEAR=G("""
~
~
""")

DERPL=G("""
.XXXXX.
XGGGGGX
XGkkGGX
XGkkGGX
XGGGGGX
XGGGGGX
.XXXXX.
""")
DERPR=G("""
.XXXXX.
XGGGGGX
XGGGGGX
XGGGkkX
XGGGkkX
XGGGGGX
.XXXXX.
""")
BLEP=G("""
...PP...
..CppC..
CmCCCCmC
CCmmmmCC
...PPp..
...Ppp..
""")
SMUG=G("""
.nnnn.
nooonn
XXXXXX
XGGkkX
.XGkX.
..XX..
""")
SMIRK=G("""
...PP....
..CppC..m
.CCCCCCmC
.CmmmmmCC
""")
JOY=G("""
.XXXXX.
XGkkkGX
XkWWkkX
XkWWkkX
XkkkkkX
XGkkWGX
.XXXXX.
""")
GRIN=G("""
...PP...
m.CppC.m
CmmmmmmC
.mPPPPm.
..mmmm..
""")
SQUINT=G("""
.nnnn.
nooonn
XXXXXX
XGGkkX
.XXXX.
......
""")
F=[
("normal",{},[(N,9,10),(N,18,10)]),
("brain-cell",{"ear_flick":True},[(DERPL,8,9),(DERPR,17,9),(BLEP,12,15)]),
("smug",{},[(SMUG,8,10),(SMUG,18,10),(SMIRK,12,15)]),
("panic",{"ears_back":True},[(PANIC,7,8),(PANIC,18,8),(SCREAM,13,15)]),
("want",{},[(JOY,8,9),(JOY,17,9),(GRIN,12,15)]),
("suspicious",{"lean":-1},[(SQUINT,8,10),(s.eye(-1,0),18,9),(FLAT,13,15)]),
("offended",{"ears_back":True},[(ANGRY,8,10),(flip(ANGRY),18,10),(POUT,13,15)]),
("heartbroken",{"ears_back":True,"drop":1},[(SAD,8,9),(flip(SAD),18,9),(WOBBLE,12,15),(TEAR,9,16),(TEAR,22,16)]),
]
pal=dict(COLOURS)|{"~":(170,215,255,255)}
import os
BG=(136,153,170,255)
def big(gs,scale,cols):
    rows=(len(gs)+cols-1)//cols; W=36*cols; H=34*rows
    im=[[BG]*W for _ in range(H)]
    for i,g in enumerate(gs):
        r=to_rgba(g,pal); ox=36*(i%cols)+2; oy=34*(i//cols)+1
        for y in range(32):
            for x in range(32):
                if r[y][x][3]==255: im[oy+y][ox+x]=r[y][x]
    return [[p for p in row for _ in range(scale)] for row in im for _ in range(scale)]
gs=[]
for n,p,q in F:
    g=face(p,q); gs.append(g)
    open(f"{OUT}/benjie-{n}.png","wb").write(png_bytes(to_rgba(g,pal)))
open(OUT+"/sheet.png","wb").write(png_bytes(big(gs,12,4)))
open(OUT+"/small.png","wb").write(png_bytes(big(gs,3,8)))
