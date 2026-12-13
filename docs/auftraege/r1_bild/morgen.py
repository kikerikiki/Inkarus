"""Welt 5: das Bild „Neuer Morgen“. 41 feste Stuecke, je Raum eins. Unten Level 1, oben die Sonne."""
import cairocffi as cairo,math,random,json,numpy as np
from PIL import Image,ImageFilter
from scipy import ndimage as ndi
W,H=1290,4400
INK=np.array((22,20,28),np.float32)
rng0=np.random.default_rng(7)
def noise(h,w,sig,seed):
    a=np.random.default_rng(seed).random((h,w)).astype(np.float32);a=ndi.gaussian_filter(a,sig);a-=a.min();return a/max(a.max(),1e-6)
GR=noise(H,W,1.0,1);BL=noise(H//4,W//4,6,2);BL=np.asarray(Image.fromarray((BL*255).astype(np.uint8)).resize((W,H),Image.BICUBIC)).astype(np.float32)/255
def mask(draw,blur=0):
    s=cairo.ImageSurface(cairo.FORMAT_A8,W,H);c=cairo.Context(s);c.set_line_cap(cairo.LINE_CAP_ROUND);c.set_line_join(cairo.LINE_JOIN_ROUND);c.set_source_rgba(0,0,0,1);draw(c);s.flush()
    stride=s.get_stride();a=np.frombuffer(s.get_data(),np.uint8).reshape(H,stride)[:,:W].astype(np.float32)/255
    if blur: a=ndi.gaussian_filter(a,blur)
    return a
class Piece:
    def __init__(s): s.rgb=np.zeros((H,W,3),np.float32);s.a=np.zeros((H,W),np.float32)
    def lay(s,col,al):
        al=np.clip(al,0,1);col=np.asarray(col,np.float32)
        na=al+s.a*(1-al);m=na>1e-5
        s.rgb[m]=(col*al[m,None]+s.rgb[m]*(s.a[m,None]*(1-al[m,None])))/na[m,None];s.a=na
    def wash(s,m,col,a,gran=0.35,rim=0.5):
        e=np.clip(m-ndi.gaussian_filter(m,6),0,1)*rim*2          # Pigmentrand
        v=(m*(1-gran+gran*(0.6*GR+0.4*BL))+e)*a;s.lay(col,v)
    def ink(s,m,a=0.95,col=INK): s.lay(col,np.clip(m,0,1)*a*(0.85+0.15*GR))
def stroke(c,pts,w0,w1,n=6,seed=0,dry=0.2):
    """Pinselstrich aus Borsten, Breite w0 -> w1"""
    r=random.Random(seed);N=len(pts)
    for k in range(n):
        off=(k-(n-1)/2)/n
        c.set_line_width(max(0.6,(w0+w1)/2/n*1.9*r.uniform(0.7,1.15)))
        for i in range(N-1):
            t=i/(N-1);w=w0+(w1-w0)*t
            if r.random()<dry*t: continue
            (x0,y0),(x1,y1)=pts[i],pts[i+1];dx,dy=x1-x0,y1-y0;L=math.hypot(dx,dy) or 1;nx,ny=-dy/L,dx/L
            c.set_line_width(max(0.6,w/n*1.9));c.move_to(x0+nx*off*w,y0+ny*off*w);c.line_to(x1+nx*off*w,y1+ny*off*w);c.stroke()
def bez(P,n=60):
    P=np.array(P,float);t=np.linspace(0,1,n)[:,None];k=len(P)-1;o=np.zeros((n,2))
    for i in range(k+1): o+=math.comb(k,i)*(1-t)**(k-i)*t**i*P[i]
    return [tuple(p) for p in o]
def poly(c,pts):
    c.new_path();c.move_to(*pts[0]);[c.line_to(*p) for p in pts[1:]];c.close_path();c.fill()
# ---------------- Landschaftslinien
def hill_y(x):  # Kammlinie des grossen Huegels
    return 1470+ (abs(x-760)/760)**1.6*820 + 25*math.sin(x/90)
def cr(P,n=400):
    P=[P[0]]+P+[P[-1]];o=[]
    for i in range(1,len(P)-2):
        a,b,c_,d=[np.array(q,float) for q in P[i-1:i+3]]
        for t in np.linspace(0,1,n//(len(P)-3),endpoint=False):
            o.append(tuple(0.5*(2*b+(-a+c_)*t+(2*a-5*b+4*c_-d)*t*t+(-a+3*b-3*c_+d)*t**3)))
    o.append(tuple(P[-2]));
    idx=np.linspace(0,len(o)-1,400).astype(int);return [o[i] for i in idx]
PATH=cr([(560,3760),(860,3560),(470,3260),(760,2980),(1000,2740),(600,2420),(560,2160),(840,1900),(700,1700),(745,1520)])
def path_seg(a,b): return PATH[int(a*399):int(b*399)+1]
P={}
def piece(pid):
    def deco(f): P[pid]=f;return f
    return deco
SKYW=np.array((200,214,236),np.float32);GOLD=np.array((244,196,120),np.float32);MINT=np.array((120,186,160),np.float32);WATER=np.array((92,120,160),np.float32)
# ---- Level 1: Wasser
@piece('w05_01_01')
def _(p):
    m=mask(lambda c:(c.rectangle(0,3880,W,H-3880),c.fill()),0)*np.clip((np.arange(H)[:,None]-3880)/80,0,1)
    p.wash(m,WATER,0.38,0.4,0.2)
@piece('w05_01_02')
def _(p):
    def d(c):
        r=random.Random(3)
        for k in range(26):
            y=3920+k*18+r.uniform(-5,5);x=r.uniform(-50,W-200);L=r.uniform(120,420)
            stroke(c,[(x+i*L/8,y+math.sin(i)*1.5) for i in range(9)],r.uniform(3,7),r.uniform(1,3),4,k,0.4)
    p.ink(mask(d,0.6),0.55)
@piece('w05_01_03')
def _(p):   # erstes Licht auf dem Wasser
    def d(c):
        r=random.Random(5)
        for k in range(14):
            y=3960+k*26;w=r.uniform(60,160)*(1+k*0.08);c.rectangle(860-w/2+r.uniform(-20,20),y,w,5);c.fill()
    p.lay(np.array((255,236,196)),mask(d,2)*0.85)
# ---- Level 2: Ufer
@piece('w05_02_01')
def _(p):
    def d(c): stroke(c,[(x,3870+12*math.sin(x/120)+(8 if 700<x<1000 else 0)) for x in range(-20,W+40,20)],10,6,6,1,0.15)
    p.ink(mask(d,0.8),0.9)
    m=mask(lambda c:poly(c,[(0,3880)]+[(x,3870+12*math.sin(x/120)) for x in range(0,W+1,30)]+[(W,3960),(0,3960)]),8)
    p.wash(m,INK,0.25,0.5,0.3)
@piece('w05_02_02')
def _(p):   # Schilf links
    def d(c):
        r=random.Random(8)
        for k in range(14):
            x=40+k*16+r.uniform(-6,6);h=r.uniform(160,330);lean=r.uniform(-30,40)
            stroke(c,bez([(x,3885),(x+lean*0.3,3885-h*0.5),(x+lean,3885-h)],20),4,1,3,k,0.1)
            if k%3==0: c.save();c.translate(x+lean,3885-h);c.rotate(math.radians(lean*0.6));c.scale(1,3.4);c.arc(0,0,5,0,6.28);c.restore();c.fill()
    p.ink(mask(d,0.5),0.85)
@piece('w05_02_03')
def _(p):   # Steine am Ufer, der grosse unter dem Frosch
    def d(c):
        for (x,y,rx,ry) in ((930,3860,85,34),(1090,3880,46,20),(640,3885,40,16),(1180,3870,30,14)):
            c.save();c.translate(x,y);c.scale(rx,ry);c.arc(0,0,1,math.pi,2*math.pi);c.restore();c.close_path();c.fill()
    m=mask(d,1.2);p.wash(m,INK,0.55,0.5,0.6)
# ---- Level 3: der gemalte Frosch auf dem Stein
@piece('w05_03_01')
def _(p):
    fx,fy=930,3826
    def d(c):
        c.save();c.translate(fx,fy-30);c.scale(70,42);c.arc(0,0,1,0,6.283);c.restore();c.fill()
        c.save();c.translate(fx+52,fy-62);c.scale(40,30);c.arc(0,0,1,0,6.283);c.restore();c.fill()
    p.wash(mask(d,2),MINT,0.85,0.35,0.9)
    def e(c):
        stroke(c,bez([(fx-60,fy-10),(fx-120,fy-40),(fx-70,fy+6),(fx-130,fy+8)],20),12,5,4,2,0.1)
        stroke(c,[(fx+40,fy-10),(fx+55,fy+8),(fx+80,fy+10)],8,5,3,3,0)
    p.ink(mask(e,0.8),0.8,np.array((40,70,58)))
@piece('w05_03_02')
def _(p):
    fx,fy=930,3826
    def d(c):
        for ex in (fx+40,fx+70):
            c.arc(ex,fy-88,13,0,6.283);c.fill()
    p.wash(mask(d,1),MINT,0.95,0.2,0.9)
    def e(c):
        for ex in (fx+43,fx+73): c.arc(ex,fy-90,5,0,6.283);c.fill()
        stroke(c,bez([(fx+66,fy-52),(fx+80,fy-50),(fx+92,fy-56)],10),3,2,2,4,0)
    p.ink(mask(e,0.5),0.95)
    def l(c):   # Seerosenblaetter
        for (x,y,r_) in ((700,3950,34),(1120,3990,28),(560,4060,22)):
            c.save();c.translate(x,y);c.scale(r_,r_*0.32);c.arc(0,0,1,0.3,6.0);c.line_to(0,0);c.restore();c.close_path();c.fill()
    p.wash(mask(l,1.5),MINT,0.6,0.4,0.6)
@piece('w05_03_03')
def _(p):
    def d(c):
        c.set_line_width(2.4)
        for k,r_ in enumerate((110,160,215)):
            c.save();c.translate(930,3905);c.scale(r_,r_*0.12);c.arc(0,0,1,0.15*math.pi,0.85*math.pi);c.restore();c.stroke()
            c.save();c.translate(930,3905);c.scale(r_,r_*0.12);c.arc(0,0,1,1.15*math.pi,1.85*math.pi);c.restore();c.stroke()
    p.ink(mask(d,0.6),0.45)
# ---- Level 4: Wiese am Fuss
@piece('w05_04_01')
def _(p):
    m=mask(lambda c:poly(c,[(0,3880)]+[(x,3420-180*math.sin(x/W*math.pi*0.9)+40*math.sin(x/170)) for x in range(0,W+1,20)]+[(W,3880)]),18)
    p.wash(m,np.array((90,110,96)),0.28,0.45,0.4)
@piece('w05_04_02')
def _(p):
    def d(c):
        r=random.Random(11)
        for k in range(120):
            x=r.uniform(330,W-20);y=r.uniform(3480,3860)
            if y<3420-180*math.sin(x/W*math.pi*0.9)+30: continue
            h=r.uniform(14,34);stroke(c,[(x,y),(x+r.uniform(-6,6),y-h)],2.2,0.6,2,k,0)
    p.ink(mask(d,0.4),0.7)
@piece('w05_04_03')
def _(p):   # kleine Bluetenpunkte, sparsam
    def d(c):
        r=random.Random(13)
        for k in range(26):
            x=r.uniform(380,W-40);y=r.uniform(3560,3850);c.arc(x,y,r.uniform(3,6),0,6.28);c.fill()
    p.lay(np.array((236,232,240)),mask(d,0.6)*0.95)
    p.ink(mask(lambda c:[ (c.arc(x,y,1.6,0,6.28),c.fill()) for x,y in [(random.Random(13+i).uniform(380,W-40),0) for i in range(0)]],0),0.5)
# ---- Level 5/6: Bambus waechst
def bamboo(c,x,y0,y1,w,seed):
    r=random.Random(seed);y=y0
    while y>y1:
        seg=r.uniform(90,130);top=max(y1,y-seg)
        stroke(c,[(x+(y0-yy)*0.015,yy) for yy in np.linspace(y-4,top+6,8)],w,w*0.9,5,int(y)+seed,0.25);y=top
def leaves(c,x,y,n,seed,side=1):
    r=random.Random(seed)
    for k in range(n):
        ang=side*r.uniform(0.25,1.1)+r.uniform(-0.2,0.2);L=r.uniform(60,105);sx,sy=x,y+k*r.uniform(14,26)
        pts=[(sx+math.cos(ang)*L*t*side*0+math.cos(ang)*L*t,sy+math.sin(ang)*L*t*0.55+(t**2)*18) for t in np.linspace(0,1,14)]
        stroke(c,pts,1.5,1.5,1,k,0)
        for t in np.linspace(0,1,14):
            pass
        c.new_path();c.move_to(sx,sy)
        for i,t in enumerate(np.linspace(0,1,14)): c.line_to(sx+math.cos(ang)*L*t,sy+math.sin(ang)*L*t*0.55+(t**2)*18-11*math.sin(t*math.pi))
        for t in np.linspace(1,0,14): c.line_to(sx+math.cos(ang)*L*t,sy+math.sin(ang)*L*t*0.55+(t**2)*18+5*math.sin(t*math.pi))
        c.close_path();c.fill()
@piece('w05_05_01')
def _(p): p.ink(mask(lambda c:(bamboo(c,140,3880,2900,16,1),bamboo(c,200,3880,3150,13,2)),0.6),0.9)
@piece('w05_05_02')
def _(p): p.ink(mask(lambda c:bamboo(c,90,3880,3300,12,3),0.6),0.75)
@piece('w05_05_03')
def _(p): p.ink(mask(lambda c:(leaves(c,140+15,3000,4,5,1),leaves(c,200+11,3250,3,6,1),leaves(c,90+8,3380,3,7,-1)),0.5),0.8)
@piece('w05_06_01')
def _(p): p.ink(mask(lambda c:(bamboo(c,260,3880,2350,17,4),bamboo(c,320,3880,2700,12,5)),0.6),0.92)
@piece('w05_06_02')
def _(p): p.ink(mask(lambda c:(leaves(c,260+24,2420,5,8,1),leaves(c,320+18,2760,4,9,1),leaves(c,140+16,2950,3,10,-1)),0.5),0.85)
@piece('w05_06_03')
def _(p):   # neuer Trieb, hell und jung
    def d(c): bamboo(c,380,3880,3560,9,6);leaves(c,384,3580,2,11,1)
    p.ink(mask(d,0.5),0.55,np.array((70,96,80)))
# ---- Level 7/8/9: der Weg und der Huegel
@piece('w05_07_01')
def _(p): p.ink(mask(lambda c:stroke(c,path_seg(0,0.30),34,26,7,1,0.25),1.0),0.85)
@piece('w05_07_02')
def _(p):
    def d(c):
        for k,t in enumerate(np.linspace(0.02,0.28,7)):
            x,y=PATH[int(t*399)];c.save();c.translate(x+(-30 if k%2 else 30),y+8);c.scale(16,7);c.arc(0,0,1,0,6.28);c.restore();c.fill()
    p.wash(mask(d,1),INK,0.6,0.4,0.6)
@piece('w05_07_03')
def _(p):
    def d(c):
        r=random.Random(21)
        for k in range(60): x=1080+r.uniform(-60,60);y=3330+r.uniform(-34,30)*(1-abs(x-1080)/90);c.arc(x,y,r.uniform(6,14),0,6.28);c.fill()
    p.wash(mask(d,1.6),np.array((40,58,48)),0.8,0.5,0.9)
    p.ink(mask(lambda c:stroke(c,[(1080,3420),(1078,3360)],7,4,3,2,0),0.5),0.9)
def hill_mask(y0,y1):
    m=mask(lambda c:poly(c,[(x,hill_y(x)) for x in range(0,W+1,10)]+[(W,H),(0,H)]),0)
    yy=np.arange(H,dtype=np.float32)[:,None];return m*np.clip((yy-y0)/120,0,1)*np.clip((y1-yy)/220,0,1)
@piece('w05_08_01')
def _(p):
    p.wash(ndi.gaussian_filter(hill_mask(2300,3200),10),np.array((96,104,110)),0.30,0.5,0.25)
    def d(c):
        r=random.Random(41)
        for k in range(9):
            y=2380+k*90+r.uniform(-20,20);x=r.uniform(380,900);L=r.uniform(160,340)
            stroke(c,[(x+i*L/10,y+math.sin(i/2)*8+i*3) for i in range(11)],5,1.5,4,k,0.5)
    p.ink(mask(d,0.8),0.32)
@piece('w05_08_02')
def _(p): p.ink(mask(lambda c:stroke(c,path_seg(0.30,0.62),26,18,7,2,0.25),1.0),0.85)
def pine(c,x,y,h,seed):
    r=random.Random(seed);stroke(c,bez([(x,y),(x+r.uniform(-8,8),y-h*0.5),(x+r.uniform(-14,14),y-h)],20),11,4,5,seed,0.1)
    for k in range(6):
        t=0.3+k*0.12;cy=y-h*t;L=h*(0.46-k*0.055)
        for sd in (-1,1):
            cx=x+sd*L*0.45
            for j in range(9):
                c.arc(cx+r.uniform(-L*0.35,L*0.35),cy+r.uniform(-L*0.08,L*0.06),r.uniform(L*0.07,L*0.16),0,6.28);c.fill()
@piece('w05_08_03')
def _(p): p.wash(mask(lambda c:pine(c,1010,2640,230,3),2.2),INK,0.8,0.4,0.9)
@piece('w05_09_01')
def _(p):
    p.wash(ndi.gaussian_filter(hill_mask(1450,2400),12),np.array((110,116,124)),0.30,0.5,0.25)
    p.ink(mask(lambda c:stroke(c,[(x,hill_y(x)) for x in range(-10,W+20,15)],6,3,4,9,0.35),0.8),0.7)
@piece('w05_09_02')
def _(p): p.ink(mask(lambda c:stroke(c,path_seg(0.62,1.0),18,8,6,3,0.3),0.9),0.85)
@piece('w05_09_03')
def _(p): p.wash(mask(lambda c:pine(c,1120,2090,170,4),2.0),INK,0.62,0.4,0.9)
# ---- Level 10: Berge in der Ferne, Nebel
def ridge(seed,base,amp,sig):
    r=np.random.default_rng(seed).random(W//10+3);r=ndi.gaussian_filter1d(r,sig);r=(r-r.min())/(r.max()-r.min())
    return lambda x: base-amp*r[int(x/10)]
@piece('w05_10_01')
def _(p):
    f=ridge(3,1600,380,2.2);m=mask(lambda c:poly(c,[(x,f(x)) for x in range(0,W+1,10)]+[(W,1900),(0,1900)]),6)
    yy=np.arange(H,dtype=np.float32)[:,None];m*=np.clip((1900-yy)/300,0,1);p.wash(m,np.array((150,160,178)),0.35,0.4,0.5)
@piece('w05_10_02')
def _(p):
    f=ridge(5,1700,260,1.6);m=mask(lambda c:poly(c,[(x,f(x)) for x in range(0,W+1,10)]+[(W,1950),(0,1950)]),5)
    yy=np.arange(H,dtype=np.float32)[:,None];m*=np.clip((1950-yy)/280,0,1);p.wash(m,np.array((120,128,148)),0.38,0.45,0.6)
@piece('w05_10_03')
def _(p):
    yy=np.arange(H,dtype=np.float32)[:,None]*np.ones((1,W))
    m=np.clip(1-np.abs(yy-1880-40*np.sin(np.arange(W)/200)[None,:])/90,0,1)*(0.6+0.4*BL)
    p.lay(np.array((250,248,244)),m*0.7)
# ---- Level 11: Inky auf dem Gipfel, mit Pinsel
IX,IY=745,1505
@piece('w05_11_01')
def _(p):
    def d(c):
        c.new_path();c.move_to(IX-34,IY);c.curve_to(IX-36,IY-40,IX-26,IY-82,IX-4,IY-104);c.curve_to(IX+20,IY-86,IX+32,IY-44,IX+34,IY)
        for k in range(6): c.line_to(IX+34-k*13.6,IY+(6 if k%2==0 else -2))
        c.close_path();c.fill()
    p.ink(mask(d,0.8),0.96)
    m=mask(lambda c:(c.arc(IX+6,IY-70,8,0,6.28),c.fill()),0.6);p.lay(np.array((236,236,244)),m)   # Auge
@piece('w05_11_02')
def _(p):   # Pinsel in der Hand und sein erster eigener Strich, hinauf zur Sonne
    def d(c):
        stroke(c,[(IX+24,IY-40),(IX+56,IY-80)],5,4,2,1,0)
        stroke(c,bez([(IX+60,IY-86),(IX+150,IY-150),(IX+260,IY-170),(IX+330,IY-230)],60),22,4,7,2,0.4)
    p.ink(mask(d,0.8),0.92)
@piece('w05_11_03')
def _(p):   # die Traene, ein kleiner warmer Punkt
    yy,xx=np.mgrid[0:H,0:W].astype(np.float32);d=np.hypot(xx-(IX+8),yy-(IY-56))
    p.lay(np.array((255,226,170)),np.clip(1-d/26,0,1)**2*0.9);p.lay(np.array((90,120,200)),np.clip((4.2-d)*0.8,0,1))
# ---- Abschluss 1-4: Kraniche am Himmel
def crane(c,x,y,s,flip):
    f=-1 if flip else 1
    c.save();c.translate(x,y);c.scale(s*f,s)
    c.new_path();c.move_to(-60,6);c.curve_to(-20,-4,20,-4,64,-10);c.line_to(70,-6);c.curve_to(30,4,-10,10,-60,10);c.close_path();c.fill()   # Koerper, Hals
    c.new_path();c.move_to(-6,0);c.curve_to(-30,-60,-80,-80,-120,-70);c.curve_to(-70,-46,-40,-20,-6,6);c.close_path();c.fill()   # Fluegel
    c.new_path();c.move_to(10,0);c.curve_to(30,-50,70,-70,110,-74);c.curve_to(70,-44,44,-16,14,6);c.close_path();c.fill()
    c.restore()
for k,(x,y,s,fl) in enumerate(((330,760,0.85,False),(520,620,0.62,False),(1040,520,0.7,True),(240,1060,0.5,False))):
    def _mk(x=x,y=y,s=s,fl=fl):
        def f(p):
            p.ink(mask(lambda c:crane(c,x,y,s,fl),0.8),0.85)
            p.ink(mask(lambda c:(c.save(),c.translate(x+(-1 if fl else 1)*62*s,y-9*s),c.arc(0,0,5*s,0,6.28),c.restore(),c.fill()),0.4),1.0,np.array((180,40,40)))
        return f
    P[f'w05_12_0{k+1}']=_mk()
# ---- Abschluss 5: die Sonne und das Morgenlicht
@piece('w05_12_05')
def _(p):
    yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
    sky=np.clip(1-yy/1650,0,1)**0.6;p.lay(SKYW,sky*0.35)
    hor=np.clip(1-np.abs(yy-1350)/520,0,1)**1.5;p.lay(GOLD,hor*0.42)
    d=np.hypot(xx-880,yy-1200);p.lay(np.array((255,214,150)),np.clip(1-d/620,0,1)**2*0.6)
    disc=np.clip((150-d)/3,0,1)*(yy<np.array([hill_y(x) for x in range(W)])[None,:]-4)
    rim=np.clip(1-np.abs(d-140)/14,0,1)*disc;p.lay(np.array((246,184,112)),disc*0.78);p.lay(np.array((226,140,80)),rim*0.35);p.lay(np.array((255,240,214)),np.clip((90-d)/60,0,1)*disc*0.55)
# ---- Bonus: die Wolke, aus der es nicht mehr regnet
@piece('w05_13_01')
def _(p):
    def d(c):
        for (x,y,r) in ((180,330,90),(270,290,110),(380,320,95),(460,350,70),(110,370,60),(300,380,120)): c.arc(x,y,r,0,6.28);c.fill()
    m=mask(d,10);yy=np.arange(H,dtype=np.float32)[:,None];m*=np.clip((470-yy)/90,0,1);p.wash(m,np.array((96,104,128)),0.42,0.5,0.8)
@piece('w05_13_02')
def _(p):
    def d(c):
        r=random.Random(31)
        for k in range(22):
            x=r.uniform(90,480);y=r.uniform(440,520);L=r.uniform(40,160);c.set_line_width(2)
            c.move_to(x,y);c.line_to(x-L*0.18,y+L);c.stroke()
    m=mask(d,0.6);yy=np.arange(H,dtype=np.float32)[:,None];m*=np.clip(1-(yy-460)/260,0,1);p.ink(m,0.5,np.array((80,90,120)))
@piece('w05_13_03')
def _(p):
    def d(c):
        c.set_line_width(14)
        for (x,y,r) in ((270,290,110),(380,320,95)): c.arc(x,y,r,math.pi*1.15,math.pi*1.85);c.stroke()
    p.lay(GOLD,mask(d,10)*0.45)
# ---------------- rechnen
paper=np.zeros((H,W,3),np.float32);paper[:]=(246,242,232);paper*= (0.97+0.03*GR)[...,None]
final=paper.copy();boxes={}
order=sorted(P)
for pid in order:
    p=Piece();P[pid](p)
    ys,xs=np.where(p.a>0.01)
    x0,y0,x1,y1=max(0,xs.min()-2),max(0,ys.min()-2),min(W,xs.max()+3),min(H,ys.max()+3)
    a=p.a[y0:y1,x0:x1];rgb=p.rgb[y0:y1,x0:x1]
    Image.fromarray(np.dstack([rgb,a*255]).clip(0,255).astype(np.uint8),'RGBA').save(f'out/bild/stuecke/{pid}.png')
    boxes[pid]=[int(x0),int(y0),int(x1-x0),int(y1-y0)]
    final[y0:y1,x0:x1]=final[y0:y1,x0:x1]*(1-a[...,None])+rgb*a[...,None]
Image.fromarray(final.clip(0,255).astype(np.uint8)).save('out/bild/neuer_morgen_fertig.png')
# Vorzeichnung: Bleistiftlinien des fertigen Bildes, sehr blass, liegt von Anfang an da
g=np.asarray(Image.fromarray(final.clip(0,255).astype(np.uint8)).convert('L')).astype(np.float32)
ed=np.hypot(ndi.sobel(ndi.gaussian_filter(g,1.2),0),ndi.sobel(ndi.gaussian_filter(g,1.2),1));ed=np.clip((ed-18)/60,0,1)
v=np.zeros((H,W,4),np.uint8);v[...,:3]=(110,108,118);v[...,3]=(ed*0.32*255*(0.6+0.4*GR)).astype(np.uint8)
Image.fromarray(v,'RGBA').save('out/bild/vorzeichnung.png')
# Lichter fuer eingesammelte Traenen: je Level ein fester Punkt
LICHT={'w05_01':(860,4010),'w05_02':(300,3790),'w05_03':(1000,3700),'w05_04':(620,3620),'w05_05':(230,3140),'w05_06':(300,2560),'w05_07':(610,3330),'w05_08':(820,2770),'w05_09':(700,2050),'w05_10':(420,1760),'w05_11':(760,1420),'w05_12':(600,900),'w05_13':(300,560)}
json.dump(dict(blatt=[W,H],stuecke=boxes,reihenfolge=order,licht_je_level=LICHT,hinweis='Stueck = PNG mit Alpha, liegt bei x,y im Blatt. Jedes Stueck erscheint, sobald sein Raum zum ersten Mal geschafft ist, und bleibt. Reihenfolge der Ebenen = reihenfolge.'),open('out/bild/neuer_morgen.json','w'),indent=1)
Image.fromarray(final.clip(0,255).astype(np.uint8)).resize((W//3,H//3),Image.LANCZOS).save('prev_morgen.jpg',quality=90)
print('ok',len(boxes))
