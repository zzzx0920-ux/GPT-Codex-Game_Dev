"""Original art-directed section keys and painted foam fields for Tidal Breaker."""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter
ROOT = Path(__file__).parent

# Keys for the crest, lip and trough; each row shares exactly the same U coordinates.
# Pose 0 is a quiet swell; 1 arches; 2 hooks; 3 folds down; 4 sheets forward.
POSES = [
[(-1.35,.022),(-1.08,.045),(-.86,.105),(-.62,.20),(-.34,.29),(-.02,.34),(.28,.30),(.50,.24),(.63,.17),(.76,.095),(.97,.026)],
[(-1.35,.022),(-1.08,.055),(-.87,.23),(-.65,.50),(-.41,.81),(-.12,1.03),(.20,1.08),(.52,1.02),(.75,.86),(.77,.66),(.59,.55)],
[(-1.35,.022),(-1.04,.092),(-.88,.31),(-.69,.59),(-.53,.93),(-.32,1.15),(.02,1.42),(.47,1.47),(.83,1.27),(.89,.94),(.42,.62)],
[(-1.35,.022),(-1.08,.085),(-.86,.23),(-.64,.44),(-.42,.70),(-.16,.84),(.24,1.11),(.66,1.16),(1.0,.96),(1.20,.58),(1.12,.14)],
[(-1.35,.022),(-1.07,.056),(-.86,.105),(-.64,.19),(-.39,.24),(-.09,.24),(.26,.22),(.63,.15),(.94,.095),(1.23,.06),(1.43,.024)],
]
t=np.linspace(0,1,256)
out=np.zeros((8,256,4),np.uint8)
for k,row in enumerate(POSES):
 x,y=CubicSpline(np.linspace(0,1,len(row)),row,axis=0,bc_type="natural")(t).T
 qx=np.uint16(np.rint(np.clip((x+1.6)/3.2,0,1)*65535))
 qy=np.uint16(np.rint(np.clip(np.maximum(.019,y)/1.7,0,1)*65535))
 out[k,:,:]=np.stack([qx>>8,qx&255,qy>>8,qy&255],axis=1)
out[5:]=out[4]
Image.fromarray(out,"RGBA").save(ROOT/"wave_profile_mask.png")

H,W=256,512
v,u=np.meshgrid((np.arange(H)+.5)/H,(np.arange(W)+.5)/W,indexing="ij")
def sm(a,b,x):
 t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def sat(x): return np.clip(x,0,1)
# Authored low frequency crest cap. Torn white fingers vary in length across the lip.
finger=(.36*np.sin(v*27.6+1.2)+.24*np.sin(v*57.2+.5)+.16*np.sin(v*112.+1.8)
       +.12*np.sin(v*213.+.3)+.08*np.sin(v*311.+2.2))
head=.828+.115*finger+.024*np.sin(v*13+2.2)
cap=sm(head-.025,head+.021,u)
islands=np.zeros_like(u)
for j,(a,b,rx,ry) in enumerate([(0.70,.19,.048,.018),(.65,.31,.05,.026),(.75,.42,.07,.018),(.70,.57,.067,.023),(.73,.72,.06,.030),(.68,.83,.05,.015),(.78,.91,.044,.023)]):
 vv=v-b-.14*(u-a)
 blob=1-((u-a)/rx)**2-(vv/ry)**2
 islands=np.maximum(islands,sm(-.19,.30,blob)*(.56+.08*(j%4)))
strokes=np.zeros_like(u)
for j,(v0,ampl,rate) in enumerate([(.17,.025,5.7),(.32,.037,7.7),(.49,.017,11),(.67,.043,6.7),(.79,.026,7.3),(.90,.022,8.7)]):
 lane=v0+ampl*np.sin(u*rate+j*1.01) + .07*(1-u)**2
 width=.006+.007*u
 stroke=np.exp(-((v-lane)/width)**2) * sm(.11+j*.034,.30+j*.045,u)*(1-sm(.72,.94,u))
 strokes=np.maximum(strokes,stroke)
rng=np.random.default_rng(742)
breakup=gaussian_filter(rng.random((H,W)),(2.5,4.9))
breakup=(breakup-breakup.min())/(np.ptp(breakup)+1e-6)
dark=sm(.41,.91,np.sin(v*12+u*3+1.1*np.sin(u*9))*.43+.49)*(1-sm(.67,.97,u))
packed=np.dstack([np.maximum(cap,islands),strokes,dark,breakup])
Image.fromarray(np.uint8(sat(packed)*255+.5),"RGBA").save(ROOT/"wave_foam_mask.png")
