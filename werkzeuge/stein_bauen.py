#!/usr/bin/env python3
"""Rechnet den Stein für die großen Wörter der Downloadseite: gealterter Marmor mit Patina, Adern, feinen Rissen und Abplatzern.
Das Licht kommt von links oben, wie bei der Schrift. Ergebnis: werkzeuge/stein.webp"""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
B,H=2560,1440
z=np.random.default_rng(5)
def r(hoch,breit):
    k=max(1,int(min(hoch,breit)/3)); h,b=H//k+2,B//k+2
    n=gaussian_filter(z.normal(size=(h,b)),(hoch/k,breit/k))
    if k>1: n=np.asarray(Image.fromarray(n.astype(np.float32)).resize((b*k,h*k),Image.BICUBIC))
    n=n[:H,:B]; return (n-n.mean())/n.std()
def s(a,b,x):
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def misch(a,b,t): return a*(1-t[...,None])+np.array(b,float)*t[...,None]
def fraktal(weit,n=5): return sum(r(weit/2**i,weit/2**i)*0.5**i for i in range(n))
def licht(h,k): 
    dy,dx=np.gradient(h); return 1+np.clip((dx*.55+dy*.83)*k,-.45,.3)
y,x=np.mgrid[0:H,0:B].astype(float)
def linie(feld,breite):  # Nulllinie eines Feldes als Linie gleichmäßiger Breite
    gy,gx=np.gradient(feld); return np.exp(-(np.abs(feld)/(np.hypot(gx,gy)+1e-5)/breite)**1.3)
def marmor():
    c=np.ones((H,B,3))*np.array([227,221,211.])
    c=misch(c,[206,191,168],s(-.2,2.2,fraktal(260))*.75)       # honigfarbene Patina
    c=misch(c,[186,184,182],s(.1,2.3,fraktal(330))*.75)        # graue Wolken
    c=misch(c,[233,227,216],s(.6,2.2,fraktal(200))*.6)
    for bieg,br,f,ton,st in [(400,2.6,1.,[112,110,112],.6),(250,1.5,1.,[122,117,114],.5),(330,1.7,1.,[158,122,84],.5),(190,1.0,1.,[130,124,120],.42),(120,.8,1.,[140,134,128],.3)]:
        w=(x*.8+y*.55)/(bieg*1.9)+fraktal(bieg*1.3,7)*.15
        d=np.sin(w*np.pi); m=s(-.5,1.2,r(bieg*.5,bieg*.5))
        c=misch(c,ton,np.clip(linie(d,br)*st*m+linie(d,br*16)*st*.42*m,0,1))
    c=misch(c,[150,128,98],s(.4,2.8,fraktal(70,6)+r(300,300)*.6)*.34) # Flecken
    c*=1+r(1.1,1.1)[...,None]*.007+fraktal(90)[...,None]*.008
    h=fraktal(60,3)*.35
    riss=linie(np.sin(((x*.5-y)/520+fraktal(260,8)*.15)*np.pi),1.0)*s(.2,.8,r(190,190))
    ab=fraktal(20,4)+r(260,260)*.5
    loch=s(3.15,3.25,ab); rau=fraktal(9,4)
    h-=loch*(4.5+rau*1.0)+riss*2.2
    c=misch(c,[196,182,160],loch*.75); c*=(1-.5*riss)[...,None]
    return c*licht(gaussian_filter(h,.7),.42)[...,None]
ziel = os.path.join(os.path.dirname(__file__), "..", "oberflaeche", "stein.webp")
Image.fromarray(np.clip(marmor(), 0, 255).astype(np.uint8)).save(ziel, quality=88, method=6)
