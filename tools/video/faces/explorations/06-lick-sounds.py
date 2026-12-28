import sys,math,random,wave,array
D=sys.argv[1]; SR=48000; N=SR*4; TAU=2*math.pi
def lerp(pts,u):
    for (a,x),(b,y) in zip(pts,pts[1:]):
        if u<=b: return x+(y-x)*(u-a)/(b-a)
    return pts[-1][1]
class BP: # state-variable band-pass whose centre can move every sample
    def __init__(s): s.l=s.b=0
    def __call__(s,x,f,q):
        g=math.tan(math.pi*min(f,16000)/SR); k=1/q; a=1/(1+g*(g+k))
        v1=a*(s.b+g*(x-s.l)); v2=s.l+g*v1; s.b=2*v1-s.b; s.l=2*v2-s.l; return k*v1
def add(o,t,a,g=1):
    i0=int(t*SR)
    for i,v in enumerate(a): o[(i0+i)%N]+=v*g
def noise(dur,env,formants,rough=0,q=5,r=random):
    n=int(dur*SR); fs=[BP() for _ in formants]; out=[]; gate=1; nxt=0; tgt=1
    for i in range(n):
        u=i/n
        if rough and i>=nxt: tgt=r.uniform(1-rough,1); nxt=i+int(SR/r.uniform(60,190))   # sticky, uneven contact
        gate+=(tgt-gate)*.02
        x=r.gauss(0,1)
        out.append(sum(f(x,lerp(p,u),q)*g for f,(p,g) in zip(fs,formants))*lerp(env,u)*gate)
    return out
def bubble(f,dec,rise=.25): # one tiny bubble closing: a damped ring that slides up
    n=int(dec*6*SR); ph=0; out=[]
    for i in range(n):
        t=i/SR; ph+=TAU*f*(1+rise*t/dec)/SR; out.append(math.sin(ph)*math.exp(-t/dec)*min(1,t/.0006))
    return out
def bubbles(o,t,dur,count,lo,hi,g,r):
    for _ in range(count):
        f=math.exp(r.uniform(math.log(lo),math.log(hi))); add(o,t+r.random()*dur,bubble(f,r.uniform(.0018,.0055),r.uniform(.1,.4)),g*r.uniform(.2,1)*(lo/f)**.35)
def smack(o,t,g,r,p=1): # lips or tongue letting go: a click, then a hollow mouth pop
    add(o,t,noise(.022,[(0,0),(.05,1),(.3,.35),(1,0)],[([(0,1500*p),(1,2300*p)],1),([(0,3600*p),(1,4200*p)],.6)],q=3,r=r),1.5*g)
    add(o,t+.002,bubble(720*p,.007,.5),.55*g); bubbles(o,t,.05,7,1100*p,4200*p,.35*g,r)
def thump(o,t,f,dec,g,r):
    add(o,t,noise(dec*5,[(0,0),(.04,1),(.3,.3),(1,0)],[([(0,f),(1,f*.7)],1)],q=1.5,r=r),g)
def lick(o,t,r,p=1,g=1,dur=.23):
    thump(o,t,260*p,.02,.5*g,r)
    add(o,t,noise(dur,[(0,0),(.12,.8),(.55,1),(.85,.5),(1,0)],[([(0,480*p),(.6,820*p),(1,1150*p)],1),([(0,1250*p),(.6,1900*p),(1,2700*p)],.8),([(0,3100*p),(1,4600*p)],.35)],rough=.85,q=4.5,r=r),1.0*g)
    bubbles(o,t+.02,dur,30,700*p,3400*p,.38*g,r); smack(o,t+dur,.8*g,r,p)
def flop(o,t,r,p=1,g=1):
    thump(o,t,330*p,.03,1.3*g,r)
    add(o,t,noise(.09,[(0,0),(.04,1),(.25,.4),(1,0)],[([(0,1100*p),(1,500*p)],1),([(0,2400*p),(1,1500*p)],.5)],rough=.5,q=2.5,r=r),.9*g)
    bubbles(o,t+.01,.12,16,450*p,2000*p,.4*g,r)
def slurp(o,t,r,p=1,g=1):
    add(o,t,noise(.13,[(0,0),(.3,.5),(.85,1),(1,0)],[([(0,500*p),(1,1500*p)],1),([(0,1600*p),(1,3800*p)],.8)],rough=.8,q=5,r=r),.9*g); bubbles(o,t,.12,14,900*p,3500*p,.3*g,r); smack(o,t+.13,.55*g,r,p*1.15)
def voice(o,t,dur,f0,shape,env,g,r): # a tiny voice: buzz through moving mouth shapes
    n=int(dur*SR); ph=0; bs=[BP() for _ in shape]; out=[]; lp=0
    for i in range(n):
        u=i/n; ph+=lerp(f0,u)*(1+.012*math.sin(TAU*7*i/SR))/SR
        s=(1-2*(ph%1)); lp+=.35*(s-lp); x=lp+.10*r.gauss(0,1)
        out.append(sum(b(x,lerp(p,u),7)*a for b,(p,a) in zip(bs,shape))*lerp(env,u))
    add(o,t,out,g)
def room(o,r): # a small soft room, so the parts sit together
    taps=[(int(r.uniform(.004,.055)*SR),r.uniform(-1,1)) for _ in range(26)]
    return [v+.16*sum(o[(i-d)%N]*a*math.exp(-d/(.02*SR)) for d,a in taps) for i,v in enumerate(o)]
def save(o,name):
    lp=0; hp=0; out=[]
    for v in o:
        lp+=.62*(v-lp); hp+=.012*(lp-hp); out.append(math.tanh(1.3*(lp-hp)))
    pk=max(map(abs,out)); w=wave.open(f"{D}/{name}.wav","wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes(array.array("h",[int(v/pk*.8*32767) for v in out]).tobytes()); w.close()
L=(.15,.85); LK=.10
# A: a real, wet lick
r=random.Random(5); o=[0.0]*N
lick(o,L[0]+.03,r); lick(o,L[1]+.03,r,1.08); flop(o,1.35,r); 
for t in(1.80,1.95): bubbles(o,t,.05,6,800,2200,.22,r)
slurp(o,2.20,r); thump(o,3.65,420,.012,.35,r); save(room(o,r),"a")
# B: he says it. "mlem", "mlem", "bleh"
r=random.Random(8); o=[0.0]*N
def mlem(t,k):
    sh=[([(0,300),(.22,330),(.35,420),(.6,900),(.8,520),(1,280)],1),([(0,1000),(.22,1100),(.35,1250),(.6,2300),(.8,1500),(1,1000)],.8),([(0,2600),(.6,3400),(1,2600)],.35)]
    voice(o,t,.34,[(0,430*k),(.55,620*k),(1,470*k)],sh,[(0,0),(.08,.45),(.3,.5),(.5,1),(.75,.7),(.92,.3),(1,0)],1.6,r)
    bubbles(o,t+.12,.14,12,900,3300,.22,r); smack(o,t+.34,.45,r,1.1)
mlem(L[0]+.02,1); mlem(L[1]+.02,1.12)
voice(o,1.33,.42,[(0,520),(.2,560),(1,330)],[([(0,300),(.15,750),(1,820)],1),([(0,900),(.15,1900),(1,1500)],.8),([(0,2500),(1,2900)],.3)],[(0,0),(.05,.8),(.25,1),(.7,.5),(1,0)],1.5,r)
flop(o,1.36,r,1.1,.45); slurp(o,2.20,r,1.1,.7); thump(o,3.65,420,.012,.3,r); save(room(o,r),"b")
# C: small and close: soft little smacks, hardly any slurp
r=random.Random(11); o=[0.0]*N
for t,p in((L[0]+.05,1),(L[1]+.05,1.1)):
    add(o,t,noise(.14,[(0,0),(.4,1),(1,0)],[([(0,900*p),(1,1600*p)],1),([(0,2600*p),(1,3600*p)],.5)],rough=.9,q=4,r=r),.3); bubbles(o,t,.13,9,1000*p,3000*p,.2,r)
    smack(o,t,.45,r,p); smack(o,t+.16,1,r,p*1.12)
flop(o,1.35,r,1.15,.55); smack(o,2.27,.7,r,1.25); save(room(o,r),"c")
