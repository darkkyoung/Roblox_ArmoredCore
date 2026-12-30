"""Deterministic 4x4 PBR atlas. The game reads identical pixels via a compact indexed material and normal map."""
from arena_data import out,lua
from PIL import Image
import numpy as np,base64
from pathlib import Path
rng=np.random.default_rng(889)
# steel, black oxide, safety paint, oxide, hazard, enamel, light metal, orange
# sandstone, dirt, ice, snow, concrete, brushed deck, vents, luminous orange
tiles=[(72,90,101,148,202),(33,42,49,171,142),(245,167,35,118,48),(164,55,35,151,65),
(255,197,49,152,36),(38,101,115,112,86),(153,170,171,86,229),(224,97,23,120,43),
(159,86,49,230,6),(197,130,79,204,9),(107,140,163,114,3),(215,230,236,212,3),
(114,124,123,205,28),(61,73,84,131,169),(58,72,80,137,192),(255,171,53,70,10)]
n=128;sz=n*4
y,x=np.mgrid[:n,:n]
idx=np.zeros((sz,sz),dtype=np.uint8)
normal=np.zeros((sz,sz,3),dtype=np.uint8)
lut=[]
def noise(k):
    return np.array(Image.fromarray(rng.normal(size=(k,k)).astype('f')).resize((n,n),Image.Resampling.BICUBIC))
for i,(r,g,b,rough,metal) in enumerate(tiles):
    rock=i in (8,9,10,11,12)
    scalar=noise(6)*1.5+noise(23)*.95+noise(70)*.68+noise(128)*.58
    h=scalar*(1.1 if rock else .45)
    value=8+scalar*(1.35 if rock else .7)
    if not rock:
        dist=np.minimum.reduce([x,y,n-1-x,n-1-y])
        seam=dist<4
        value[seam]-=5;h[seam]-=4
        value[dist==4]+=5
        rivet=(np.minimum(x,n-1-x)-10)**2+(np.minimum(y,n-1-y)-10)**2
        value[rivet<15]=2;value[rivet<7]=12;h[rivet<8]+=5
        if i==4:value[(x+y//2)%52>25]=0
        if i==14:value[y%16<8]=1;h[y%16<8]-=6
        if i==13:
            value[(x%64==0)|(y%64==0)]-=3
            value[(x%64==1)|(y%64==1)]+=2
        if i==15:value=10+scalar+np.sin(y*.14)*3
        for _ in range(51):
            a,c=rng.integers(3,n-2,size=2);value[a,c:c+rng.integers(1,8)]+=rng.uniform(-4,4)
    if i in (8,10):
        crack=abs(noise(4)+noise(19)*.17)<.048;h[crack]-=4;value[crack]-=3
    if i==9:
        tread=((x//6+y//4)%4==0)&(x%64<22)
        h[tread]-=1.4;value[tread]-=1
    if i==11:value-=1;h*=.5
    for k in range(16):
        c=np.array([r,g,b])*(.33+k*.084)
        if i==4 and k==0:c=[30,30,33]
        if not rock and k>=14 and i!=15:c=[183,183,174]
        lut.append(np.clip([*c,rough+32-k*4,metal],0,255))
    sl=np.s_[i//4*n:(i//4+1)*n,i%4*n:(i%4+1)*n]
    idx[sl]=i*16+np.clip(value,0,15).astype('B')
    v,u=np.gradient(h)
    ns=np.stack([-u,v,np.full_like(v,6.5)],axis=-1)
    normal[sl]=(ns/np.linalg.norm(ns,axis=2)[:,:,None]+1)*127.5
lut=np.array(lut,dtype='B')
pixels=lut[idx]
for name,im in [('Color',pixels[:,:,:3]),('Roughness',pixels[:,:,3]),('Metalness',pixels[:,:,4]),('Normal',normal)]:
    Image.fromarray(im).save(out/(name+'.png'))
b64=lambda data:base64.b64encode(data.tobytes()).decode()
def split(b,name):
    keys=[]
    data=b64(b)
    for i in range(0,len(data),160000):
        key='PBR'+name+str(i//160000)
        keys.append(key)
        Path('build/'+key+'.luau').write_text('return '+lua(data[i:i+160000])+'\n')
    return keys
Path('build/ArenaAtlas.luau').write_text('return '+lua([sz,b64(lut),split(idx,'Index'),split(normal[:,:,:2],'Relief')])+'\n')
