"""Rechnet das Steingesicht für die Schieberegler: oberflaeche/mosaik/gesicht.webp

Ein Gesicht mit Haar und Bart aus Wellen als Höhenbild, beleuchtet von links oben.
Aufruf im Ordner des Spiels: python3 werkzeuge/steingesicht_bauen.py (braucht numpy, scipy, Pillow, rund 20 Sekunden)
"""
import math, os, tempfile
import numpy as np
from PIL import Image, ImageDraw
from scipy.interpolate import splprep, splev
from scipy.ndimage import gaussian_filter as gf, distance_transform_edt as edt, map_coordinates
from scipy.spatial import cKDTree

N=760; y,x=np.mgrid[0:N,0:N]; x=(x-N/2+.5)/(N/2); y=(y-N/2+.5)/(N/2); r=np.hypot(x,y); pi=math.pi
def kurve(P,zu=False,n=400,s=0):
    P=np.array(P+([P[0]] if zu else []),float); return np.stack(splev(np.linspace(0,1,n),splprep(P.T,s=s,per=zu,k=min(3,len(P)-1))[0]),1)
def maske(P,glatt=True):
    im=Image.new('L',(N*2,N*2),0); q=kurve(P,True) if glatt else np.array(P); ImageDraw.Draw(im).polygon([tuple((v+1)*N) for v in q],fill=255); return np.asarray(im.resize((N,N),3))/255.
def wulst(m,w,h):  # aufgeblähte Form
    d=edt(m>.5)/(N/2); return h*gf(np.sqrt(np.clip(1-(1-np.clip(d/w,0,1))**2,0,1)),5)*(m>.5)
def strich(P,w0,w1,glatt=True,n=160):  # Röhrenprofil 0..1 entlang einer Linie
    q=kurve(P,n=n) if len(P)>2 else np.linspace(P[0],P[1],n); b=np.zeros((N,N))
    for (a,c),t in zip(q,np.linspace(0,1,n)):
        w=w0+(w1-w0)*t; i0,i1=int(max(0,(c-w+1)*N/2)),int(min(N,(c+w+1)*N/2+1)); j0,j1=int(max(0,(a-w+1)*N/2)),int(min(N,(a+w+1)*N/2+1))
        if i1>i0 and j1>j0: b[i0:i1,j0:j1]=np.maximum(b[i0:i1,j0:j1],np.sqrt(np.clip(1-((x[i0:i1,j0:j1]-a)**2+(y[i0:i1,j0:j1]-c)**2)/w**2,0,1)))
    return b
def G(cx,cy,a,b,h,w=0):
    c,s=math.cos(w),math.sin(w); X=(x-cx)*c+(y-cy)*s; Y=-(x-cx)*s+(y-cy)*c; return h*np.exp(-(X/a)**2-(Y/b)**2)
def ell(cx,cy,a,b,h,w=0):
    c,s=math.cos(w),math.sin(w); X=(x-cx)*c+(y-cy)*s; Y=-(x-cx)*s+(y-cy)*c; return h*np.sqrt(np.clip(1-(X/a)**2-(Y/b)**2,0,1))
def drauf(H,b,h,boden=0,rille=.05):  # Form b (0..1) auf H setzen, mit Rille rundherum
    m=b>0; ring=gf(m.astype(float),5)*(~m); return np.where(m,np.maximum(H*0+boden,0)+b*h,H-rille*ring)
def licht(H,R,pf,dun=(38,22,15),mit=(168,104,62),hell=(252,212,158),gl=46,pat=(84,110,94)):
    rng=np.random.default_rng(2); n1=gf(rng.normal(size=H.shape),12); n1/=n1.std(); n2=gf(rng.normal(size=H.shape),2); n2/=n2.std(); H=H+n2*.0007+n1*.0015
    gy,gx=np.gradient(H); k=N*.34; L=np.sqrt((gx*k)**2+(gy*k)**2+1); v=np.array([-.5,-.62,.62]); v/=np.linalg.norm(v)
    d=np.clip((-gx*k*v[0]-gy*k*v[1]+v[2])/L,0,1); h=v+[0,0,1]; h/=np.linalg.norm(h); sp=np.clip((-gx*k*h[0]-gy*k*h[1]+h[2])/L,0,1)**24
    ao=np.clip(.58+(H-gf(H,N/38))*4,0,1); t=np.clip(d*(.42+.72*ao)*1.08+n1*.015,0,1)[...,None]; D,M_,E_=[np.array(c,float) for c in(dun,mit,hell)]
    c=np.where(t<.52,D+(M_-D)*t/.52,M_+(E_-M_)*(t-.52)/.48); p=(np.clip(.5-ao,0,.5)*1.1)[...,None]; c=c*(1-p)+np.array(pat)*p*(.4+t*.8)+sp[...,None]*gl
    Image.fromarray(np.dstack([np.clip(c,0,255),np.clip((R-r)*N/4+.5,0,1)*255]).astype('uint8'),'RGBA').save(pf)

U=lambda p:((p[0]-600)/545,(p[1]-597)/545)
H=np.zeros((N,N))+.02
XY=np.stack([x.ravel(),y.ravel()],1)
def locke(P,w0,w1,w2,h,rillen=2,boden=.0,rinne=.06):
    """Strähne: flach gewölbt, mit feinen Längsrillen, zur Spitze schmal"""
    global H
    q=kurve([U(p) for p in P],n=260); T=np.gradient(q,axis=0); T/=np.linalg.norm(T,axis=1)[:,None]; wmax=max(w0,w1,w2)/545
    d,i=cKDTree(q).query(XY,distance_upper_bound=wmax*1.6); ok=np.isfinite(d); i=np.where(ok,i,0); t=i/259.
    w=np.where(t<.45,w0+(w1-w0)*np.sin(t/.45*pi/2),w1+(w2-w1)*np.clip((t-.45)/.55,0,1)**1.4)/545
    v=XY-q[i]; o=(v[:,0]*T[i,1]-v[:,1]*T[i,0])/w; o=np.where(ok,o,9); ende=((i==0)|(i==259))&(d>w*.75); o=np.where(ende&(np.abs(o)<1),np.sign(o+1e-9)*np.clip(d/w,0,9),o)
    a=np.clip(1-np.abs(o)**2.4,0,1)**.55; c_=[-.36,.36] if rillen==2 else ([0] if rillen==1 else []); g=sum((np.exp(-((o-c)/.10)**2)*.17 for c in c_),np.zeros_like(o))*np.clip(t*5,0,1)*np.clip((1-t)*4,0,1)
    b=(a*(1-g)).reshape(N,N); m=b>.0; ring=gf(m.astype(float),4)*(~m); H=np.where(m,boden+b*h,H-rinne*ring)
L_=lambda *a,**k:locke(*a,**k)
# --- Flügel
for P in ([(300,300),(230,330),(150,400)],[(310,335),(245,370),(165,430)],[(315,370),(260,405),(190,455)],[(290,262),(215,290),(140,365)]): L_(P,20,24,8,.16,1)
for P in ([(905,262),(980,300),(1070,385)],[(905,300),(975,345),(1050,430)],[(905,340),(960,385),(1015,455)],[(930,225),(1010,265),(1095,360)]): L_(P,20,24,8,.16,1)
# --- äußeres Haar
for P,w in (([(590,290),(600,200),(575,125),(520,88)],26),([(560,240),(530,165),(470,112),(440,120)],24),([(630,260),(640,175),(625,110),(570,78)],26),([(700,250),(735,175),(715,115),(660,80)],26),([(770,250),(800,180),(790,125),(740,98)],24),([(470,240),(420,180),(370,160),(330,190)],24),([(840,250),(880,200),(880,160),(830,130)],22),
  ([(330,300),(300,235),(250,225),(225,262)],20),([(900,260),(925,215),(900,185),(860,175)],18)): L_(P,w*.9,w,7,.17)
# --- Seiten
for P,w in (([(400,590),(300,555),(200,572),(95,625)],38),([(410,625),(300,600),(200,645),(100,720)],38),([(1110,700),(1095,790),(1050,870),(1000,940)],26),([(90,700),(110,790),(150,870),(205,945)],26),([(820,590),(920,555),(1020,572),(1115,640)],38),([(820,630),(930,605),(1040,650),(1120,745)],38),
  ([(330,560),(290,470),(215,440),(120,490)],40),([(890,560),(935,470),(1010,445),(1110,500)],40)): L_(P,w*.8,w,9,.21)
for P,w in (([(415,660),(300,655),(225,720),(205,905)],36),([(805,665),(930,660),(1010,730),(1040,900)],36),([(420,690),(310,705),(262,785),(262,900)],32),([(805,690),(915,705),(970,790),(968,920)],34)): L_(P,w*.8,w,8,.25)
# --- lange Bögen unten
for P,w in (([(240,890),(330,975),(450,1035),(590,1110),(700,1122)],34),([(965,950),(880,1030),(760,1085),(650,1105)],34),([(290,860),(370,955),(480,1010),(570,1060)],32),([(930,900),(850,990),(740,1035),(600,1060)],32)): L_(P,w*.8,w,9,.24)
# --- Haar, Hauptsträhnen
for P,w in (([(425,500),(365,435),(338,355),(318,275),(262,215)],34),([(460,425),(395,370),(375,290),(350,225),(285,178)],34),([(505,385),(440,315),(425,240),(398,175),(335,150)],34),([(550,362),(490,285),(482,205),(455,140),(400,122)],33),([(590,352),(545,275),(548,195),(520,130),(470,95)],32),
  ([(625,352),(662,275),(660,195),(695,130),(755,100)],33),([(680,365),(722,285),(735,210),(775,155),(840,140)],34),([(735,385),(790,315),(800,240),(838,185),(895,172)],34),([(775,425),(845,365),(858,285),(885,230),(940,215)],34),([(798,500),(870,435),(885,360),(905,300),(960,270)],34)): L_(P,w,w,9,.31,2)
# --- Ohren
for s,X in((-1,372),(1,848)):
    a,b=U((X,530)); H=drauf(H,ell(a,b,.085,.10,1,s*.35),.13,.22); H-=G(a,b,.035,.055,.11,s*.35)
# --- Gesicht
F=maske([U(p) for p in [(462,420),(530,375),(610,362),(690,375),(758,420),(800,500),(803,590),(786,670),(735,745),(610,775),(485,745),(436,670),(418,590),(420,500)]])
g=wulst(F,.30,.30)+.14; H=np.where(F>.5,g,H-.09*gf(F,6)*(F<.5)); m=F>.5; A=np.zeros_like(H)
cx=U((610,0))[0]; X=x-cx; yb=U((0,520))[1]
for s in(-1,1):
    A+=G(cx+s*.17,U((0,482))[1],.15,.048,.125,s*-.0+s*.0-s*.17)     # schwere, kantige Braue
    A-=G(cx+s*.045,U((0,505))[1],.030,.05,.06)            # steile Falte neben der Nasenwurzel
    A-=G(cx+s*.155,U((0,560))[1],.115,.055,.15)            # tiefe Augenhöhle
    A+=G(cx+s*.22,U((0,655))[1],.085,.075,.06)            # Wange
    A-=G(cx+s*.115,U((0,655))[1],.022,.065,.07,s*-.5)     # Nasenfalte
    A+=G(cx+s*.055,U((0,650))[1],.034,.030,.075)
A-=np.exp(-(X/.017)**2)*np.exp(-((y-U((0,425))[1])/.10)**4)*.15   # Stirnfalte
A+=G(cx,U((0,505))[1],.05,.03,.03)
ny=np.clip((y-U((0,492))[1])/(U((0,655))[1]-U((0,492))[1]),0,1); A+=np.clip(1-np.abs(X)/(.030+.060*ny),0,1)**.8*(.04+.17*ny)*((y>U((0,488))[1])&(y<U((0,668))[1]))
H=np.where(m,H+gf(A,2.2),H)
for s in(-1,1):
    ex,ey=cx+s*.160,U((0,562))[1]; H=H+ell(ex,ey,.088,.047,.10)
    for P,w,k in(([(-.10,.012),(-.045,-.044),(.045,-.044),(.10,.012)],.016,.075),([(-.085,.022),(-.03,.052),(.04,.050),(.088,.018)],.012,.05)): H=H+strich([(ex+a,ey+b) for a,b in P],w,w)*k
    R_=np.hypot(x-ex,(y-ey)); H-=np.exp(-((R_-.036)/.008)**2)*.022; H-=np.exp(-(R_/.015)**2)*.10     # Iris und Bohrung
H-=G(cx,U((0,745))[1],.07,.016,.0)
# --- Bart
for P,w in (([(455,715),(375,735),(335,810),(365,900),(455,985)],36),([(765,715),(850,735),(890,815),(860,910),(770,985)],36),([(480,750),(420,800),(430,870),(495,930),(560,1010)],32),([(745,750),(800,800),(795,870),(730,930),(660,1010)],32)): L_(P,w*.8,w,9,.33,2)
for P,w in (([(500,790),(455,850),(478,915),(430,970),(400,1030)],30),([(720,790),(765,850),(742,915),(790,970),(820,1030)],30),([(530,960),(510,1020),(560,1060),(540,1115)],26),([(690,960),(710,1020),(655,1060),(680,1115)],26),([(610,960),(590,1020),(625,1070),(605,1125)],26)): L_(P,w*.85,w,8,.35,2)
for P,w in (([(560,800),(500,850),(535,910),(480,970),(470,1040)],32),([(660,800),(715,855),(685,915),(745,970),(750,1035)],32),([(590,810),(560,880),(610,940),(560,1000),(575,1085)],32),([(632,810),(665,880),(625,945),(670,1005),(650,1080)],30)): L_(P,w*.85,w,8,.39,2)
L_([(570,768),(595,782),(625,782),(650,768)],12,17,10,.38,0)   # Unterlippe
for P in ([(604,703),(550,712),(512,765),(478,815),(420,822)],[(616,703),(670,712),(708,765),(742,815),(800,822)]): L_(P,24,31,8,.47,2,rinne=.08)
H=gf(H,1.7)
fy=.02; rr=np.hypot(x,y-fy); f=.76+.24*np.clip(rr,0,1)**1.3; H=map_coordinates(H,[((y-fy)*f+fy+1)*N/2-.5,(x*f+1)*N/2-.5],order=1,mode='nearest')   # Gesicht größer, Rand bleibt
rng=np.random.default_rng(5); n_=gf(rng.normal(size=H.shape),3.2); n_/=n_.std(); q_=gf(rng.normal(size=H.shape),9); q_/=q_.std()
H-=np.clip(q_-1.9,0,1)*.02; H+=q_*.0035+n_*.0012     # bestoßener Stein
# Rand: das Haar läuft bis an die Kante, rund abfallend
th=np.arctan2(y,x); zz=np.random.default_rng(21)
R=.975+.010*np.sin(3*th+1)+.007*np.sin(7*th+2)
for k in range(17):   # gerade Abschläge rundherum, verschieden tief
    a=k*2*pi/17+zz.uniform(-.14,.14); tief=zz.choice([.915,.93,.945,.955,.965]); R=np.minimum(R,tief/np.clip(np.cos(th-a),.3,1))
for a,t_,b in((.62,.075,.085),(2.35,.06,.07),(-2.2,.065,.08),(-.55,.05,.06),(3.05,.045,.05),(1.5,.04,.06)):   # herausgebrochene Ecken
    da=np.angle(np.exp(1j*(th-a))); R=R-t_*np.clip(1-np.abs(da)/b,0,1)**.8
fr=gf(zz.normal(size=H.shape),2.6); fr/=fr.std(); gr=gf(zz.normal(size=H.shape),11); gr/=gr.std()
R=R+fr*.0035+gr*.004
e=np.clip(R-r,0,1); bw=np.clip(.050+.022*gr,.018,.10); t_=np.clip(e/bw,0,1)
bruch=-.02+.13*t_+(fr*.008+gr*.010)*(1-t_)          # rauhe Bruchfläche zum Rand hin
H=np.where(t_<1,np.minimum(H+.10,bruch+.06*t_),H+.10); H=gf(H,.9)

zwischen = os.path.join(tempfile.mkdtemp(), 'gesicht.png')
licht(H, R, zwischen, dun=(88, 58, 48), mit=(206, 164, 138), hell=(252, 232, 208), gl=4, pat=(96, 62, 56))
Image.open(zwischen).resize((232, 232), Image.LANCZOS).save('oberflaeche/mosaik/gesicht.webp', quality=92, method=6)
