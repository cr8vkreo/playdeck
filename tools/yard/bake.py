"""Paints the ground of the backyard arena, games/ringside/tex/yard.jpg.

usage: python -I bake.py SAMPLES_DIR OUT.jpg

SAMPLES_DIR holds the hand-painted ground textures by Yoge that come with
Terrain Texture Browser. They may be used in any game and may not be passed on
as textures, so they are not in this repository: only the finished picture is.
"""
import sys
import numpy as np
from PIL import Image, ImageFilter
SIZE=1280      # pixels for SPAN metres
SPAN=19.0
src,out=sys.argv[1:3]
rng=np.random.default_rng(14)

def load(name,metres):
    """Colour lit from one side, repeated over the yard."""
    n=int(SIZE*metres/SPAN)
    # Colour and height apart: resizing them as one would black out the lows.
    r,g,l,h=Image.open(f"{src}/{name}_albedo_height.png").split()
    c=np.stack([np.asarray(p.resize((n,n),Image.LANCZOS),float)/255 for p in (r,g,l,h)],-1)
    b=np.asarray(Image.open(f"{src}/{name}_normal_rough.png").convert("RGB").resize((n,n),Image.LANCZOS),float)/255*2-1
    lit=np.clip(1+1.1*(b[...,0]*0.7+b[...,1]*0.5),0.45,1.7)
    k=SIZE//n+2
    return np.tile(c[...,:3]*lit[...,None],(k,k,1))[:SIZE,:SIZE],np.tile(c[...,3],(k,k))[:SIZE,:SIZE]

def noise(cells):
    im=Image.fromarray((rng.random((cells,cells))*255).astype("uint8")).resize((SIZE,SIZE),Image.BICUBIC)
    return np.asarray(im,float)/255-0.5

y,x=np.mgrid[0:SIZE,0:SIZE]
x=(x+0.5)/SIZE*SPAN-SPAN/2
y=(y+0.5)/SIZE*SPAN-SPAN/2
grass,gh=load("Grass1",3.1)
patchy,ph=load("Grass3",4.3)
dirt,dh=load("Dirt2",3.7)
stone,sh=load("Rocks6",2.3)
rough=noise(9)*1.0+noise(23)*0.7+noise(70)*0.35
def over(low,high,a): return low*(1-a[...,None])+high*a[...,None]
def edge(v,h): return np.clip((v+(h-0.5)*0.9)/0.22,0,1)
# Lawn, thinner in places, and earth where people have been standing.
ground=over(grass,patchy,edge(rough*1.5-0.25,ph))
square=np.maximum(abs(x),abs(y))
ground=over(ground,dirt*1.12,edge((5.9-square)*0.8+rough*1.6,dh))
# A path of flat stones out to every side.
grey=stone.mean(-1,keepdims=True)*np.array([0.80,0.76,0.68])
path=np.minimum(abs(x),abs(y))
flat=np.clip((stone[...,2]-stone[...,0]+0.05)/0.12,0,1)
ground=over(ground,grey,edge(0.62-path+rough*0.35,sh)*flat*(square>3.0))
# The evening: a little warmer, darker towards the fence.
ground=ground*np.array([1.05,1.0,0.86])*np.clip(1.25-square/SPAN*0.9,0.5,1.2)[...,None]
im=Image.fromarray((np.clip(ground,0,1)*255).astype("uint8")).filter(ImageFilter.UnsharpMask(1.2,60,2))
im.save(out,quality=86)
