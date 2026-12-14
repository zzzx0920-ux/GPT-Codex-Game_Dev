"""Bake original flow vectors, short lacquer-like streaks and torn foam cells."""
from pathlib import Path
from math import sin, cos, pi, exp
from PIL import Image, ImageDraw, ImageFilter

W,H = 128,64
uv = lambda x,y: (x/(W-1),y/(H-1))
def white(x):
    return round(255 * min(1,max(0,x)))

# Deliberately unequal cells: broad openings near the crest, quiet deck mid-body.
# A few open-ended thin arcs around the light patches look less like a stock noise.
lace = Image.new("L",(W*3,H*3))
brush = ImageDraw.Draw(lace)
def stroke(cx,cy,rx,ry,start,end,weight):
    for ox in [-1,0,1]:
        for oy in [-1,0,1]:
            out=[]
            for i in range(32):
                a=start+(end-start)*i/31
                jitter=1+.14*cos(a*3+cx*9)+.09*sin(a*5+cy*11)
                out.append(((cx+ox+rx*cos(a)*jitter+ry*.30*sin(a))*W*3,
                            (cy+oy+ry*sin(a)*jitter)*H*3))
            brush.line(out,fill=weight,width=5,joint="curve")

for a in [(.10,.13,.14,.098,.30,5.40,220),(.33,.33,.21,.13,1.1,5.9,255),
          (.71,.15,.18,.11,-.1,4.1,220),(.84,.42,.16,.11,1.0,6.1,250),
          (.52,.61,.20,.19,.9,5.8,255),(.18,.69,.16,.11,-.4,4.2,231),
          (.84,.84,.22,.13,1.4,6.55,225),(.35,.93,.13,.07,.3,4.6,200)]:
    stroke(*a)
lace=lace.resize((W,H),Image.Resampling.LANCZOS).filter(ImageFilter.GaussianBlur(.30))
tex=Image.new("RGBA",(W,H))
channels=[]
for y in range(H):
    for x in range(W):
        u,v=uv(x,y)
        # Flow goes towards the crest, with a fan that pushes water to both shoulders.
        axial=.36+.49*u+.095*sin(v*2*pi+u*2.2)
        cross=(v-.50)*(.47+.36*u)+.091*sin(2*pi*v+u*4.4)
        marks=0.
        for i,(a,b,w,c) in enumerate([(.25,.18,.20,.017),(.47,.28,.26,.025),(.57,.45,.26,.020),(.35,.59,.20,.022),(.45,.74,.29,.021),(.65,.88,.19,.019)]):
            crescent=b + (u-a)**2*(.77 if i%2 else -.63) + .051*sin(u*9+i)
            s=exp(-((u-a)/w)**4 - ((v-crescent)/c)**2)
            marks=max(marks,s*(.63+.064*i))
        channels.append((white(.5+axial*.46),white(.5+cross*.5),lace.getpixel((x,y)),white(marks)))
tex.putdata(channels)
tex.save(Path(__file__).with_name("wave_current_mask.png"),optimize=True)
