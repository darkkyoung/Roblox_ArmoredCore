"""Shared arena description. X/Y/Z are Roblox studs. Rows run north to south."""
from pathlib import Path
import math,json
out=Path('art/v09')
out.mkdir(exist_ok=True,parents=True)
Path('build').mkdir(exist_ok=True)
def lua(d):
    if isinstance(d,dict):return '{'+','.join(k+'='+lua(v) for k,v in d.items())+'}'
    if isinstance(d,(list,tuple)):return '{'+','.join(map(lua,d))+'}'
    return json.dumps(d,ensure_ascii=False)
def clamp(v,a,b):return min(b,max(a,v))
def ground(m,x,z):
    n=m['cols'];f=clamp((z+m['depth'])/m['step'],0,len(m['rows'])-1.000001)
    j=int(f);t=f-j
    a,b=m['rows'][j:j+2]
    def line(i):return a[i]*(1-t)+b[i]*t
    w=a[1]-a[0];v=b[1]-b[0]
    u=clamp((x-line(0))*n/(line(1)-line(0)),0,n-.000001)
    i=int(u);i0=i+2
    dx=(u-i)*(w*(1-t)+v*t)
    p,q,r,s=a[i0],a[i0+1],b[i0],b[i0+1]
    if dx<=w*(1-t):return p+t*(r-p)+dx/w*(q-p)
    return s+(1-t)*(q-s)+(t-dx/v+w*(1-t)/v)*(r-s)
def arena(id,name,title,step,left,right,spawn):
    cols=20
    rows=[]
    for j,(l,r) in enumerate(zip(left,right)):
        row=[-l,r]
        for i in range(cols+1):
            u=i/cols
            y=[0,clamp((.4-u)*44,0,10),clamp((abs(u-.5+.074*math.sin(j*.66))-.14)*55,0,14),
               clamp((u-.57)*41,0,12)][id-1]
            row.append(round(y,2))
        rows.append(row)
    m=dict(id=id,name=name,title=title,cols=cols,step=step,depth=step*(len(rows)-1)/2,rows=rows,spawn=spawn,boxes=[],scrap=[],props=[])
    def prop(key,x,y,z,w,h,d,angle=0):
        m['props'].append([key,*[round(v,3) for v in (x,y,z,w,h,d,angle)]])
    def cover(key,x,z,w,d,h,hp=0):
        ys=[ground(m,x+sx*w/2,z+sz*d/2) for sx in (-1,0,1) for sz in (-1,0,1)]
        lo=round(min(ys)-.32,2);hi=round(max(ys)+h,2)
        m['boxes'].append(dict(key=key,x=x,z=z,w=w/2,d=d/2,lo=lo,hi=hi,hp=hp))
    def pair(key,x,z,w,d,h,hp=0):
        for s in [-1,1]:cover(key,s*x,s*z,w,d,h,hp)
    def scrap(x,z):
        for s in [1,-1]:m["scrap"].append([s*x,s*z])
    # Edge modules sit outside the floor, with short return lips at both ends.
    for j in range(len(rows)-1):
        z=j*step-m['depth']
        for s in [0,1]:
            x,X=rows[j][s],rows[j+1][s]
            y,Y=rows[j][2+cols*s],rows[j+1][2+cols*s]
            sign=s*2-1
            if id<3:
                prop('Seam',(x+X)/2+sign*.72,min(y,Y)-2.2,z+step/2,1.6,5+abs(y-Y),math.hypot(X-x,step)+1.3,math.atan2(X-x,step))
            if id==1:
                prop('FoundryWall',(x+X)/2+sign*5,16,z+step/2,math.hypot(X-x,step)+4,36,7,math.atan2(step,x-X)+math.pi*s)
            elif id>=3 and (id==3 or j%3!=1):
                height=(13+(j*11+s*7)%18) if id==3 else (5+(j*7+s*5)%13)
                prop('Outcrop' if id==3 else 'Ice', (x+X)/2+sign*(10+abs(x-X)/2),min(y,Y)+height/2-4,z+step/2,24,height,step*1.75,.16*math.sin(j))
    for end in [0,1]:
        row=rows[-1 if end else 0];sgn=end*2-1
        for i in range(0,cols,2):
            x=row[0]+(row[1]-row[0])*(i+1)/cols
            w=(row[1]-row[0])*2/cols
            y,Y=row[i+2],row[i+4]
            prop('Seam',x,min(y,Y)-3,sgn*(m['depth']+.65),1.8,5+abs(y-Y),w+.5,math.pi/2)
        if id==1:
            for x in [-36,0,36]:prop('FoundryWall',x,16,sgn*80,40,37,7,math.pi*end)
            prop('Furnace',0,13,sgn*76,32,29,8,math.pi*end)
        if id==2:
            prop('Gantry',0,25,sgn*107,120,54,15,math.pi*end)
            prop('Hull',0,-2,sgn*136,180,38,36,math.pi*end)
        if id>=3:
            for j in range(9):
                prop('Outcrop' if id==3 else 'Ice',(j-4)*35,-7,sgn*(m['depth']+40+13*math.sin(j)),59,48+30*math.sin(j*2.1+1.4),54,j*.32)
    if id==1:
        pair('Mold',0,31,19,12,14)
        pair('Pump',34,6,16,20,17)
        scrap(15,42);scrap(-16,30)
        prop('Truss',0,34,15,135,8,12)
        prop('Truss',0,34,-31,132,8,12)
        prop('Ring',0,.04,0,51,.045,51)
    if id==2:
        pair('Stack',0,53,29,15,24)
        pair('StackB',51,25,18,33,23)
        pair('Box',14,12,26,13,13,108)
        pair('Box',33,-42,15,24,13,108)
        cover('StackB',-53,62,22,27,23)
        cover('Stack',53,-71,29,14,25)
        scrap(16,70);scrap(-18,26)
        prop('Hull',-123,6,0,227,54,53,math.pi/2)
        prop('Gantry',-98,36,5,155,61,15,math.pi/2)
        prop('Hull',103,-16,0,212,25,41,math.pi/2)
        for i in range(6):
            h=16+(i%3)*4
            prop('Stack',101,-4+h/2,-80+i*31,26,h,26)
    if id==3:
        pair('Crusher',4,49,26,21,21)
        pair('Outcrop',37,-19,25,23,16)
        pair('Outcrop',62,43,21,26,14)
        pair('Silo',12,-7,12,16,16)
        scrap(17,65);scrap(-17,30)
        prop('Drill',-105,41,-9,40,83,39)
        prop('Drill',110,28,44,32,62,31)
        # The bridge terminates inside both drill towers.
        prop('Truss',2.5,51,17.5,math.hypot(215,53),9,14,-math.atan2(53,215))
        for s in [-1,1]:
            for j in range(7):prop('Outcrop',s*(129+12*math.cos(j)),-3,34*(j-3),74,75+34*math.cos(j*2.25),63,j)
    if id==4:
        pair('Bunker',3,60,35,20,14)
        pair('Ice',-28,18,20,21,13)
        cover('Bunker',56,6,26,33,15)
        cover('Ice',-68,-35,19,29,11)
        cover('Ice',52,-53,17,26,12)
        cover('Ice',-53,64,22,14,10)
        scrap(18,77);scrap(-18,41)
        prop('Radar',112,33,0,48,60,48)
        prop('Radar',-120,15,63,30,40,30)
        for s in [-1,1]:
            for j in range(9):prop('Ice',s*(161+17*math.cos(j)),-15,(j-4)*39,100,97+56*math.sin(j*3+s),85,j)
    return m
def layouts():
    return [
        arena(1,'IRON PIT','제철소',12,[39,54,54,61,61,58,58,62,62,54,54,48,39],[39,48,54,54,62,62,58,58,61,61,54,54,39],48),
        arena(2,'CARGO 07','화물 부두',12,[48,66,66,66,77,77,80,80,80,84,84,84,84,84,84,70,49],[55,76,85,85,85,77,76,76,76,76,80,80,76,59,59,59,48],79),
        arena(3,'DUSTWORKS','노천 채굴장',13,[52,70,75,89,91,82,83,96,95,85,78,86,96,92,76,69,53],[52,69,76,92,96,86,78,85,95,96,83,82,91,89,75,70,52],82),
        arena(4,'FROST BASTION','설산 기지',13,[56,79,86,98,98,90,96,101,102,99,95,87,82,88,82,75,58],[62,84,96,91,85,88,96,96,96,95,86,94,96,87,76,70,60],86)]
if __name__=='__main__':
    maps=layouts()
    Path('build/ArenaData.luau').write_text('return '+lua(maps)+'\n')
    for m in maps:print(m['name'],len(m['props']),[round(ground(m,0,s*m['spawn']),3) for s in (-1,1)])
