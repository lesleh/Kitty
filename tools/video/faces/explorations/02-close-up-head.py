import sys, math
sys.dont_write_bytecode=True
sys.path.insert(0,str(__import__('pathlib').Path(__file__).resolve().parents[3] / 'art'))
from pixels import png_bytes
OUT=sys.argv[1]
W,H=84,74
C=dict(X=(59,31,43),S=(122,59,46),M=(200,98,47),n=(222,130,64),o=(241,158,84),h=(250,186,116),H=(255,212,150),
 C=(255,243,226),c=(240,214,192),d=(214,176,158),P=(247,161,176),p=(217,102,126),m=(107,46,54),
 g=(66,134,72),G=(120,190,92),L=(184,228,126),k=(26,19,38),W=(255,255,255),t=(170,215,255))
def ell(x,y,cx,cy,rx,ry,p=2): return abs((x-cx)/rx)**p+abs((y-cy)/ry)**p<=1
def poly(x,y,pts):
    r=False
    for (ax,ay),(bx,by) in zip(pts,pts[1:]+pts[:1]):
        if (ay>y)!=(by>y) and x<(bx-ax)*(y-ay)/(by-ay)+ax: r=not r
    return r
def seg(x,y,pts):
    b=99
    for (ax,ay),(bx,by) in zip(pts,pts[1:]):
        dx,dy=bx-ax,by-ay;q=dx*dx+dy*dy or 1
        t=max(0,min(1,((x-ax)*dx+(y-ay)*dy)/q)); b=min(b,math.hypot(x-ax-t*dx,y-ay-t*dy))
    return b
def curve(a,b,c,n=10):
    return [((1-t)**2*a[0]+2*t*(1-t)*b[0]+t*t*c[0],(1-t)**2*a[1]+2*t*(1-t)*b[1]+t*t*c[1]) for t in [i/n for i in range(n+1)]]
EARS={ # outer base, tip, inner base (left ear, mirrored)
 'up':((-26,-5),(-23.5,-32),(-6,-18)),
 'fwd':((-25.5,-7),(-20,-33),(-4.5,-18)),
 'side':((-25,1),(-37,-17),(-9,-18)),
 'flat':((-24,4),(-39,-6),(-11,-17)),
 'droop':((-25,2),(-36,-10),(-9,-18))}
def ear(kind,s):
    a,t,b=EARS[kind]
    m1=((a[0]+t[0])/2-1.6,(a[1]+t[1])/2); m2=((b[0]+t[0])/2+1.5,(b[1]+t[1])/2-2)
    p1=curve(a,m1,t); p2=curve(t,m2,b)
    pts=p1[:9]+curve(p1[8],t,p2[2],5)+p2[2:]
    return [(x*s,y) for x,y in pts]
def shrink(pts,k,dx=0,dy=0):
    cx=sum(x for x,_ in pts)/len(pts);cy=sum(y for _,y in pts)/len(pts)
    return [(cx+(x-cx)*k+dx,cy+(y-cy)*k+dy) for x,y in pts]
def draw(ears=('up','up'),tilt=0,dy=0,er=(7.6,7.6),top=(0,0),bottom=0,pupil=(2.2,5.6),look=((0,0),(0,0)),mouth='calm',shut=None,tear=False,glint=1):
    """top: (how far the upper lid is down 0..1, slope: + = angry, - = sad)"""
    im=[[None]*W for _ in range(H)]; part=[[None]*W for _ in range(H)]
    cx,cy=W/2,41+dy; a=math.radians(tilt); ca,sa=math.cos(a),math.sin(a)
    def loc(i,j):
        x,y=i+.5-cx,j+.5-cy-14
        return x*ca+y*sa, -x*sa+y*ca+14
    el=[ear(ears[0],-1) if 0 else ear(ears[0],1),ear(ears[1],-1)]
    def head(x,y): return ell(x,y,0,-.5,26.5,21.5,2.1) or ell(x,y,0,6,28,13.5,2.1)
    for j in range(H):
        for i in range(W):
            X,Y=i+.5-W/2,j+.5
            if ell(X,Y,0,84,21,29): part[j][i]='body'
            x,y=loc(i,j)
            for e in (0,1):
                if poly(x,y,el[e]): part[j][i]='ear%d'%e
            if head(x,y): part[j][i]='head'
    for j in range(H):
        for i in range(W):
            q=part[j][i]
            if not q: continue
            x,y=loc(i,j)
            if q=='body':
                X,Y=i+.5-W/2,j+.5
                c='o'
                if X>10: c='n'
                if X>15: c='M'
                if ell(X,Y,0,76,11.5,19): c='C' if X<5 else 'c'
                if head(x,y-3.2): c='S' if c in 'onM' else 'd'
            elif q=='head':
                c='o'
                if ell(x,y,-7,-9,19,12) : c='h'
                if ell(x,y,-10,-13,10,5): c='H'
                if not ell(x,y,-3,-2.5,28,21.5,2.2): c='n'
                if not ell(x,y,-4.5,-4,30,23,2.2): c='M'
                # tabby M and cheek stripes
                for pts,w in (([(0,-20),(0,-10.5)],1.3),([(-6.5,-20),(-5.2,-12)],1.2),([(6.5,-20),(5.2,-12)],1.2),
                              ([(-28,3),(-22.5,4.5)],1.0),([(-27,9),(-21.5,9)],1.0),([(28,3),(22.5,4.5)],1.0),([(27,9),(21.5,9)],1.0)):
                    d=seg(x,y,pts); far=(math.hypot(x-pts[1][0],y-pts[1][1])/math.hypot(pts[0][0]-pts[1][0],pts[0][1]-pts[1][1]))
                    if d<w*min(1,.45+far): c='M'
                if ell(x,y,-5.3,12.3,8.2,6.3) or ell(x,y,5.3,12.3,8.2,6.3) or ell(x,y,0,17,7,4) or poly(x,y,[(-3.5,8),(0,-3),(3.5,8)]):
                    c='C'
                    if y>16.5 or x>11: c='c'
            else:
                e=int(q[3]); c='o' if e==0 else 'n'
                if poly(x,y,shrink(el[e],.62,0,1.5)): c='P'
                if poly(x,y,shrink(el[e],.62,0,1.5)) and not poly(x,y,shrink(el[e],.62,(1.6 if e==0 else 1.6),3.2)): c='p'
            im[j][i]=c
    # outline
    for j in range(H):
        for i in range(W):
            q=part[j][i]
            if not q: continue
            for a_,b_ in ((1,0),(-1,0),(0,1),(0,-1)):
                u,v=i+a_,j+b_
                if v>=H: continue
                r=part[v][u] if 0<=u<W and v>=0 else None
                if r is None: im[j][i]='X';break
                if q=='head' and r=='body': im[j][i]='S'
    # eyes
    def lids(ex,s,x,y):
        u=(x-ex)*s  # + = outwards
        rx,ry=er
        t=-ry+2*ry*top[0]-u*top[1]*(1 if 1 else 0) if (top[0] or top[1]) else -99
        b=ry-2*ry*bottom+0.05*u*u if bottom else 99
        return t,b
    for j in range(H):
        for i in range(W):
            if part[j][i] != 'head': continue
            x,y=loc(i,j)
            for k_,s in ((0,-1),(1,1)):
                ex,ey=s*12.2,1.2; rx,ry=er
                if shut:
                    pts={'happy':curve((ex-7,ey+3),(ex,ey-7),(ex+7,ey+3)),
                         'sleepy':curve((ex-7,ey),(ex,ey+7),(ex+7,ey)),
                         'squeeze':[(ex+s*6.5,ey-4.5),(ex-s*5.5,ey+1),(ex+s*6.5,ey+5)]}[shut]
                    if seg(x,y,pts)<1.05: im[j][i]='X'
                    continue
                def vis(x,y):
                    if not ell(x,y,ex,ey,rx,ry,2.15): return False
                    t,b=lids(ex,s,x,y); return t<=y-ey<=b
                if vis(x,y):
                    v=(y-ey)/ry
                    c='g' if v<-.45 else 'G' if v<.4 else 'L'
                    lx,ly=look[k_]; px,py=ex+lx,ey+ly
                    if ell(x,y,px,py,*pupil): c='k'
                    t,b=lids(ex,s,x,y)
                    gy=max(ey-3.4,ey+t+2.2); lid=top[0]>.3; gr=1.15 if lid else 1.9; gx=px+pupil[0]*.55 if lid else ex-2.6+lx*.4
                    if glint and ell(x,y,gx,gy,gr,gr): c='W'
                    if glint and not lid and ell(x,y,ex+2.9+lx*.4,ey+3.6,1.1,1.1): c='W'
                    if tear and y-ey>ry-2.6: c='t'
                    im[j][i]=c
                else:
                    near=any(vis(x+a_,y+b_) for a_,b_ in ((1,0),(-1,0),(0,1),(0,-1)))
                    thick=vis(x,y+2) or vis(x-s*1,y+1.4)
                    if near or thick: im[j][i]='X' if (thick or not vis(x,y-1)) else 'S'
                    elif ell(x,y,ex,ey,rx+.6,ry+.6): # closed part of lid
                        im[j][i]='n' if y<ey else 'h'
    # nose, mouth
    def line(pts,c,w=.62):
        for j in range(H):
            for i in range(W):
                if part[j][i] in('head','body'):
                    x,y=loc(i,j)
                    if seg(x,y,pts)<w: im[j][i]=c
    def fill(f,c):
        for j in range(H):
            for i in range(W):
                if part[j][i] in('head','body') and f(*loc(i,j)): im[j][i]=c
    ny=8
    L=[(0,ny+4),(-1.5,ny+5.5),(-4.5,ny+5.5),(-6,ny+4)]; R=[(-x,y) for x,y in L]
    if mouth in('calm','blep','smirk','chirp','wobble'):
        if mouth=='blep':
            fill(lambda x,y: ell(x,y,1.2,ny+8,2.7,4.2) and y>ny+5.5,'P'); fill(lambda x,y: ell(x,y,1.2,ny+8,.6,2.4) and y>ny+6,'p')
        if mouth=='chirp':
            fill(lambda x,y: ell(x,y,0,ny+7.2,3.6,3.4),'m'); fill(lambda x,y: ell(x,y,0,ny+9,2.2,1.5),'P')
        if mouth=='smirk': L=[(0,ny+4),(-1.5,ny+5),(-4,ny+5)]; R=[(0,ny+4),(1.5,ny+5.5),(5.5,ny+5.5),(9.5,ny+1.5)]
        if mouth=='wobble': L=[(0,ny+4),(-2,ny+4),(-5,ny+7)]; R=[(-x,y) for x,y in L]
        line([(0,ny+1),(0,ny+4)],'m'); line(L,'m'); line(R,'m')
    if mouth in('yowl','gasp'):
        w,h=(8.2,8.0) if mouth=='yowl' else (4.2,5.4)
        cyy=ny+4+h*.72
        fill(lambda x,y: ell(x,y,0,cyy,w+1.1,h+1.1) and y>ny+2.5,'X')
        fill(lambda x,y: ell(x,y,0,cyy,w,h) and y>ny+3.6,'m')
        fill(lambda x,y: ell(x,y,0,cyy+h*.55,w*.68,h*.45) and ell(x,y,0,cyy,w,h),'P')
        fill(lambda x,y: ell(x,y,0,cyy+h*.75,w*.4,h*.25) and ell(x,y,0,cyy,w,h),'p')
        if mouth=='yowl':
            for s in(-1,1): fill(lambda x,y: poly(x,y,[(s*2.6,ny+3.5),(s*5.8,ny+3.5),(s*4.4,ny+8)]),'W')
        fill(lambda x,y: ell(x,y,-3.8,ny+3,4.6,2.6) or ell(x,y,3.8,ny+3,4.6,2.6),'C')
    fill(lambda x,y: poly(x,y,[(-3.4,ny-2),(3.4,ny-2),(2.4,ny+.6),(0,ny+2.4),(-2.4,ny+.6)]),'P')
    fill(lambda x,y: poly(x,y,[(-2.4,ny+.6),(2.4,ny+.6),(0,ny+2.4)]),'p')
    # whisker dots
    for s in(-1,1):
        for wx,wy in((8,11),(10,13.6),(7,14.4)): fill(lambda x,y:abs(x-s*wx)<.55 and abs(y-wy)<.55,'d')
    return im
F=[('calm',{}),
('brain cell',dict(ears=('up','side'),tilt=9,pupil=(3.4,3.8),look=((-2.6,-1.2),(2.4,1.4)),er=(8,8),mouth='blep',glint=1)),
('want',dict(ears=('fwd','fwd'),tilt=-7,er=(8.6,8.8),pupil=(6.7,7.0),mouth='chirp')),
('up to something',dict(ears=('fwd','fwd'),dy=3,top=(.4,.12),bottom=.06,pupil=(3.8,5.4),look=((2.2,0),(2.2,0)),mouth='smirk')),
('startled',dict(ears=('flat','flat'),dy=-1,er=(8.8,9.2),pupil=(1.4,4.6),mouth='gasp')),
('offended',dict(ears=('side','side'),tilt=-4,top=(.46,.3),pupil=(2.2,5.6),look=((-3.2,0),(-3.2,0)),mouth='wobble')),
('yowl',dict(ears=('side','side'),tilt=5,dy=-1,shut='squeeze',mouth='yowl')),
('heartbroken',dict(ears=('droop','droop'),dy=4,er=(8.4,8.2),top=(.16,-.42),pupil=(6,6.2),mouth='wobble',tear=True))]
def out(name,ims,scale,cols):
    rows=-(-len(ims)//cols); bg=(116,146,158)
    big=[[bg]*(cols*(W+2)) for _ in range(rows*(H+2))]
    for n,im in enumerate(ims):
        for j in range(H):
            for i in range(W):
                if im[j][i]: big[(n//cols)*(H+2)+j+2][(n%cols)*(W+2)+i+1]=C[im[j][i]]
    open(f'{OUT}/{name}.png','wb').write(png_bytes([[p+(255,) for p in r for _ in range(scale)] for r in big for _ in range(scale)]))
ims=[draw(**k) for _,k in F]
out('sheet',ims,5,4); out('small',ims,2,8)
