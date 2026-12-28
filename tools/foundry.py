"""Generate the editable Studio set and articulated rig groups using stock parts."""
from math import sin,cos,pi,radians,sqrt,atan2,asin,degrees
from pathlib import Path
from random import Random
import xml.etree.ElementTree as ET
import itertools
rng=Random(31)
doc=ET.Element("roblox",version="4")
serial=itertools.count()
def put(parent,kind,name,val=None):
    el=ET.SubElement(parent,kind,name=name)
    if val is not None: el.text=str(val)
    return el
def obj(parent,kind,name):
    item=ET.SubElement(parent,'Item',{'class':kind,'referent':'RBX'+str(next(serial))})
    put(ET.SubElement(item,'Properties'),'string','Name',name)
    return item
def group(parent,name):return obj(parent,'Model',name)
def vec(prop,name,xyz):
    v=put(prop,'Vector3',name)
    for axis,val in zip('XYZ',xyz): ET.SubElement(v,axis).text=str(round(val,5))
def col(hexcode):return 0xff000000+int(hexcode,16)
def cf(p,xyz,rot):
    x,y,z=map(radians,rot);a,b,c=cos(x),cos(y),cos(z);d,e,f=sin(x),sin(y),sin(z)
    m=(b*c,-b*f,e,a*f+c*d*e,a*c-d*e*f,-b*d,d*f-a*c*e,c*d+a*e*f,a*b)
    out=put(p,'CoordinateFrame','CFrame')
    for k,v in zip(['X','Y','Z']+['R%d%d'%(i,j) for i in range(3) for j in range(3)],(*xyz,*m)): ET.SubElement(out,k).text=str(round(v,7))
metal=1088;plate=1056;rust=1040;concrete=816;glow=288;rubber=272
steel='4B5156';dark='272E34';iron='373D42';light='68747C';black='171C21';yellow='C68C32';amber='FF8C26';white='F7E2BA';silver='7F8B90';red='9D392D'
def part(parent,n,pos,size,color=steel,mat=metal,rot=(0,0,0),shape=1,solid=False):
    el=obj(parent,'Part',n);p=el.find('Properties')
    cf(p,pos,rot);vec(p,'size',size)
    for k,v in [('Anchored',True),('CanCollide',solid),('CanTouch',False),('CanQuery',solid),('CastShadow',min(size)>.13 and mat!=glow)]:put(p,'bool',k,str(v).lower())
    put(p,'Color3uint8','Color3uint8',col(color));put(p,'token','Material',mat);put(p,'token','shape',shape)
    put(p,'token','TopSurface',0);put(p,'token','BottomSurface',0)
    if color in (silver,light) and mat==metal:put(p,'float','Reflectance',.045)
    return el
def tube(parent,n,start,end,d,col,mat=metal):
    x,y,z=[b-a for a,b in zip(start,end)]
    length=sqrt(x*x+y*y+z*z)
    return part(parent,n,tuple((a+b)*.5 for a,b in zip(start,end)),(length+.035,d,d),col,mat,(0,degrees(atan2(-z,x)),degrees(asin(y/length))),2)
def cyl(parent,n,pos,h,d,color,axis='y',mat=metal):
    return part(parent,n,pos,(h,d,d),color,mat,{'x':(0,0,0),'y':(0,0,90),'z':(0,90,0)}[axis],2)
def wash(el,name,face,color,power,radius,angle,casts=False):
    p=obj(el,'SurfaceLight',name).find('Properties')
    rgb=put(p,'Color3','Color')
    for k,h in zip('RGB',(0,2,4)):ET.SubElement(rgb,k).text=str(int(color[h:h+2],16)/255)
    put(p,'float','Brightness',power);put(p,'float','Range',radius)
    put(p,'token','Face',face);put(p,'float','Angle',angle)
    put(p,'bool','Shadows',str(casts).lower())
def lamp(el,color,brightness,radius):
    p=obj(el,'PointLight','Spill').find('Properties')
    rgb=put(p,'Color3','Color')
    for k,h in zip('RGB',(0,2,4)):ET.SubElement(rgb,k).text=str(int(color[h:h+2],16)/255)
    put(p,'float','Brightness',brightness);put(p,'float','Range',radius)
def label(el,txt,front=True):
    g=obj(el,'SurfaceGui','Enamel');p=g.find('Properties')
    put(p,'token','Face',5 if front else 2);put(p,'float','LightInfluence',.45)
    sz=put(p,'Vector2','CanvasSize')
    for a,v in [('X',750),('Y',180)]:ET.SubElement(sz,a).text=str(v)
    p=obj(g,'TextLabel','Stencil').find('Properties');put(p,'string','Text',txt);put(p,'bool','TextScaled','true')
    put(p,'float','BackgroundTransparency',1);put(p,'token','Font',4)
    s=put(p,'UDim2','Size')
    for k,v in [('XS',1),('XO',0),('YS',1),('YO',0)]:ET.SubElement(s,k).text=str(v)
    c=put(p,'Color3','TextColor3')
    for k,v in zip('RGB',[.94,.87,.69]):ET.SubElement(c,k).text=str(v)
world=group(doc,'Foundry')
floor=group(world,'CastingFloor')
part(floor,'Slab',(0,-1.06,0),(218,2,246),'44484B',concrete,solid=True)
for i in range(-6,6):
    for j in range(-7,7):
        part(floor,'Slab',(i*18+9,-.1,j*18+9),(17.92,.2,17.92),rng.choice(('454A4D','494E50','47494B','43494D')),concrete)
for s in (-1,1):
    for x in (18,52):
        part(floor,'Channel',(x*s,.012,0),(2,.035,174),black)
        for offset in (-.69,.69): part(floor,'Rail',(x*s+offset,.045,0),(.24,.07,174),light)
    for i in range(-10,11):
        part(floor,'FoulLine',(s*71,.035,8*i),(.72,.055,6.5),yellow)
    for i in range(-8,9):part(floor,'StopLine',(8*i,.035,s*85),(6.5,.055,.72),yellow)
    for j in range(-4,5):
        part(floor,'Grate',(s*59,.027,17*j),(3,.07,6),iron,plate)
for i in range(48):
    a=2*pi*i/48
    for r,w in [(24,.52),(25.3,.14)]:part(floor,'PitRing',(r*sin(a),.047,r*cos(a)),(r*.123,.06,w),yellow if i%4 else 'DDCBA5',metal,(0,i*7.5,0))
# Recessed bays, I-beams, broken skylight strips and handrails.
hall=group(world,'Mill')
for s in (-1,1):
    for j in range(-5,6):
        z=21*j
        part(hall,'Bay',(105*s,31,z),(1,64,20.95),'41474F',rust)
        for k in range(-2,3):
            part(hall,'Rib',(104*s,31,z+k*4),(.42,59,.48),iron)
        part(hall,'Glass',(103.6*s,45,z),(.25,12,18),'566B7B',glow)
        for y in (39,45,51):part(hall,'Transom',(103*s,y,z),(.37,.42,19),steel)
        for k in (-6,-2,2,6):part(hall,'Mullion',(103*s,45,z+k),(.4,12,.36),dark)
        part(hall,'Girder',(96*s,31,z),(3,63,2.4),dark)
        for k in (-1,1):part(hall,'Flange',(96*s,31,z+k*1.25),(4.6,63,.38),steel)
        part(hall,'Footing',(96*s,4,z),(6,8,6),'6D6961',concrete)
        part(hall,'Brace',(90*s,53,z),(1.5,19,1.5),iron,metal,(0,0,43*s))
        part(hall,'WorkLamp',(84*s,23,z),(1.4,.42,7),white,glow)
        for k in (-7,0,7):part(hall,'Guard',(84*s,21.5,z+k),(.16,3,.16),yellow)
    for y in (8,12):
        cyl(hall,'WaterMain',(90*s,y,0),222,2.8,'764334' if y==8 else steel,'z')
        for j in range(-5,6):cyl(hall,'Clamp',(90*s,y,21*j+5),.6,3.34,light,'z')
    part(hall,'Walkway',(90*s,19.6,0),(13,.8,230),iron,plate)
    for y in (21,23):part(hall,'Guardrail',(84*s,y,0),(.2,.18,230),yellow)
    part(hall,'Lintel',(95*s,57,0),(5,3,231),dark)
    part(hall,'Endwall',(0,30,119*s),(216,64,2),'494B4C',concrete)
    for i in range(-5,6):
        part(hall,'EndRib',(19*i,32,s*116),(1.6,64,2),iron)
        part(hall,'HighWindow',(19*i,48,s*116.8),(16,13,.5),'51677A',glow)
        for y in (44,48,52):part(hall,'Mullion',(19*i,y,116.35*s),(16,.28,.35),iron)
    for i in (-1,1):
        part(hall,'Shutter',(i*53,12,114*s),(31,24,1),dark)
        for j in range(11):part(hall,'Louver',(i*53,1+j*2,113*s),(30,1.68,.6),steel)
        label(part(hall,'Sign',(i*53,28,113*s),(25,6,1),'863E28'),('BAY   04' if i==1 else 'BAY   03'),s>0)
    for x in (-74,74):
        part(hall,'RailBase',(x,1.9,0),(3,3.8,171),iron,plate)
        part(hall,'Lip',(x,3.87,0),(3.1,.12,171),yellow)
    part(hall,'EndBase',(0,1.9,s*88),(151,3.8,3),iron,plate)
    part(hall,'EndLip',(0,3.87,s*88),(151,.12,3.1),yellow)
for i in range(-5,6):
    z=i*21
    for y in (57,62):part(hall,'RoofTie',(0,y,z),(200,1,1),iron)
    for j in range(-8,8):part(hall,'Truss',(12*j+6,59.5,z),(.48,13,.5),steel,metal,(0,0,67*(-1)**j))
    for x in (-76,0,76):part(hall,'Roof',(x,63,z),(44 if x else 32,1,21),dark)
for s in (-1,1):
    furnace=group(world,'Cupola')
    z=105*s
    for y,d,h,c,m in [(2,41,4,dark,metal),(6,34,4,iron,metal),(13,29,11,amber,glow),(22,34,7,'663E2D',rust),(30,30,9,'793F2D',rust),(38,25,7,'603B31',rust),(50,19,19,steel,metal),(61,15,4,dark,metal)]:
        cyl(furnace,'Smelter',(0,y,z),h,d,c,'y',m)
    for y,d in [(7,36),(19,35),(25,34),(34,31),(42,27),(47,20),(54,20)]:cyl(furnace,'Band',(0,y,z),.85,d,iron)
    for i in range(12):
        a=pi*i/6
        part(furnace,'Gate',(16*sin(a),13,z+16*cos(a)),(3,11.7,2),dark,metal,(0,i*30,0))
    lamp(part(furnace,'Tap',(0,9,s*88.9),(13,2,1),'FFBF51',glow),'FF722A',1.55,28)
    for x in (-22,22):
        cyl(furnace,'Duct',(x,20,z),40,5,steel)
        for y in (6,14,22,30,38):cyl(furnace,'Band',(x,y,z),.65,5.7,dark)
        cyl(furnace,'Elbow',(x*.68,39,z),17,5,steel,'x')
    crane=group(world,'OverheadCrane')
    z=s*48
    for dz in (-3,3):
        part(crane,'Bridge',(0,42,z+dz),(191,4.2,1.5),'B06A21')
        for y in (39.8,44.2):part(crane,'Beam',(0,y,z+dz),(191,.45,2.1),dark)
        for i in range(-9,10):part(crane,'Fin',(i*10,42,z+dz),(.46,4.1,1.9),'784929')
    x=s*29
    part(crane,'Trolley',(x,39,z),(12,3,11),iron)
    for delta in (-3,3):cyl(crane,'Hoist',(x+delta,32,z),12,.24,black)
    cyl(crane,'Ladle',(x,25,z),5,9,'734333','y',rust)
    for y in (23,27):cyl(crane,'Collar',(x,y,z),.58,9.6,steel)
    label(part(crane,'CraneID',(0,42,z-s*3.9),(16,3.9,.4),dark),'IRON   PIT',s>0)
covers=group(world,'Cover')
for x in (-40,40):
    for z in (-29,29):
        cover=group(covers,'Die')
        part(cover,'Mold',(x,6.5,z),(14,13,16),'686767',concrete,solid=True)
        for y in (1,10.5,12.5):part(cover,'Strip',(x,y,z),(14.35,1,16.3),dark)
        for s in (-1,1):
            for k in (-1,1):part(cover,'Corner',(x+s*6.65,6.5,z+k*7.7),(1.1,13.15,1.1),'905127')
            for i in range(-2,3):
                part(cover,'Hazard',(x+i*2.35,10.5,z+s*8.2),(.91,1.15,.12),yellow,metal,(0,0,-28))
                part(cover,'Hazard',(x+s*7.2,10.5,z+i*2.6),(.12,1.15,.91),yellow,metal,(28,0,0))
            part(cover,'Marker',(x+s*6,13.4,z),(.7,.6,2.3),amber,glow)
# The active furnaces sit outside the playable rectangle. Keep the lane dimensions exact.
works=group(world,'HotWorks')
for s in (-1,1):
    z=103*s
    for i in (-1,1):
        x=i*13.4
        part(works,'Refractory',(x,12.1,z-15.3*s),(4.2,18,4.9),'493933',rust)
        for y in (5,11,18):part(works,'FireBand',(x,y,z-15.3*s),(4.62,.7,5.4),dark)
        tube(works,'WaterFeed',(i*13,19,z-13*s),(i*22,29,z-6*s),2.92,'654131',rust)
        # Coupling rings on the sloped feed
        for t in (.1,.27,.71,.91):
            def pt(t):return (i*(13+9*t),19+10*t,z-(13-7*t)*s)
            tube(works,'Flange',pt(t),pt(t+.052),3.53,iron)
    part(works,'FurnaceMouth',(0,11.8,s*88.3),(22.8,13,1.2),'FF6715',glow)
    part(works,'Crucible',(0,10.6,s*87.54),(18.91,9.3,.48),'FFAC25',glow)
    face=part(works,'WhiteHot',(0,8.4,s*87.19),(16,4.18,.3),'FFE292',glow)
    # Near face of each furnace points back across the arena (-Z on the south side).
    wash(face,'Pour',5 if s>0 else 2,'FF742B',2.6,46,111)
    part(works,'DripRail',(0,18.35,s*87.18),(26.5,2.11,2.37),'713C24',rust)
    part(works,'Lintel',(0,19.8,s*86.7),(28.4,.88,3.34),steel)
    for j in range(-9,10):
        h=rng.uniform(1.2,4.9)
        part(works,'SlagTooth',(j*1.21,17.62-h*.5,86.97*s),(.85,h,.48),'572E20',rust)
        if j%4==0:part(works,'HotLip',(j*1.21,17.51-h,86.95*s),(.7,.31,.59),'FF6B23',glow)
    for j in range(-6,7):
        h=rng.uniform(1.5,4.7)
        part(works,'Stream',(j*1.13,7.6-h*.5,86.87*s),(rng.uniform(.26,.96),h,.36),'FFB33A',glow)
    for x in (-10,10):lamp(part(works,'Firebox',(x,7.1,86.4*s),(2.4,3.2,.9),amber,glow),'FF7421',1.9,30)
    for y,r in ((23,19),(34.6,16)):
        for i in range(-4,5):
            a=i*pi/14
            x,v=r*sin(a),s*(105-r*cos(a))
            part(works,'FurnaceWalk',(x,y,v),(r*.226,.55,3.5),dark,plate,(0,-s*i*180/14,0))
            x,v=(r+1.61)*sin(a),s*(105-(r+1.61)*cos(a))
            part(works,'Post',(x,y+1.5,v),(.17,3,.17),yellow)
            for h in (1.46,2.96):part(works,'Guardrail',(x,y+h,v),((r+1.61)*.226,.15,.17),yellow,metal,(0,-s*i*180/14,0))
    for x in (-53,53):
        for k in (-1,1):
            part(works,'DoorFrame',(x+16.6*k,12,s*111.5),(2.3,26,4.5),'71432C',rust)
            for h in (3,7,11):part(works,'Track',(x+16.6*k,h,s*109),(2.39,1.27,.38),yellow)
        lamp(part(works,'EntryLight',(x,23.4,s*110),(19,.48,1.26),'FFF1D2',glow),'FFC68B',2.4,31)
        for k in range(-2,3):
            for h in (4,8,12):cyl(works,'Coil',(x+k*5.67,h+1,s*101),8.7,4.2,iron,'z')
    for i in range(-2,3):
        x=s*78.2;v=i*37
        part(works,'ValvePanel',(x,6.9,v),(4.1,13.8,8.3),steel,plate)
        cyl(works,'Valve',(x-s*2.2,7,v),1.3,5,iron,'x')
        cyl(works,'ValveHub',(x-s*2.9,7,v),1.1,2.94,'A1462C','x')
        for j in range(6):
            a=j*pi/3
            cyl(works,'ValveBolt',(x-s*2.93,7+2.1*sin(a),v+2.1*cos(a)),.44,.39,light,'x')
        for k in (-1,1):
            cyl(works,'SteamRiser',(s*80,13.4,v+k*5),26.8,1.84,'855036')
            for h in (6,13,21,26):cyl(works,'Band',(s*80,h,v+k*5),.48,2.28,steel)
        part(works,'LampHousing',(x,14,v),(4.6,.92,8.6),dark)
        lamp(part(works,'TaskLamp',(x-2.42*s,13.76,v),(.29,.52,5.83),white,glow),'FFAD65',1.87,26)
    # Three shadowed key fixtures reach the centre lane, offset fill keeps silhouettes readable.
    for z in (-48,0,48):
        # Aim each housing as one piece. The main light grazes the armour from the left.
        x=-21 if s<0 else 22
        angle=23 if s<0 else -14
        sa,ca=sin(radians(angle)),cos(radians(angle))
        def mount(u,v):return (x+u*ca-v*sa,31.67+u*sa+v*ca,z)
        for j in (-1,1):
            point=mount(3*j,.5)
            tube(works,'DropCable',point,(point[0],56.5,z),.15,black)
        part(works,'Floodlight',mount(0,0),(8,1.16,3.8),dark,metal,(0,0,angle))
        glass=part(works,'Diffuser',mount(0,-.71),(7.31,.36,3.27),'8498A4',glow,(0,0,angle))
        if s<0: wash(glass,'Skylight',4,'C2DAF4',1.92,55,100,True)
        else: wash(glass,'Fill',4,'FFE1BD',.76,49,113)
        for offset in (-2.5,0,2.5):
            part(works,'LampGuard',mount(offset,-.96),(.12,.18,3.53),iron,metal,(0,0,angle))
    for z in (-72,0,72):
        # Catenaries and insulators
        for n in range(12):
            def run(t):return (s*(85-151*t),53-9.7*4*t*(1-t),z)
            tube(works,'Cable',run(n/12),run((n+1)/12),.27,black)
    for z in (-48,48):
        part(works,'TrolleyRail',(s*64,37.9,z),(6,2,9.6),iron)
        cyl(works,'Winch',(s*64,36.2,z),6,3.65,'8B4D25','z')
        for k in (-1,1):cyl(works,'Cable',(s*64,28,z+k*1.14),16,.17,black)
        part(works,'HoistBlock',(s*64,20,z),(3.9,3.25,3.68),yellow)
        tube(works,'Hook',(s*64,19,z),(s*64,16.61,z),.59,dark)
        tube(works,'Hook',(s*64,16.6,z),(s*65.8,16.34,z),.63,dark)
        tube(works,'Hook',(s*65.8,16.34,z),(s*66.46,17.75,z),.62,dark)
    for i in range(-7,8):
        part(works,'Bedding',(s*74,2,i*11.1),(4.45,4.06,1.19),steel)
        part(works,'Reflector',(s*71.7,3.14,i*11.1),(.12,.45,.81),amber,glow)
    for i in range(-6,7):
        part(works,'Bedding',(i*11,2,s*88),(1.2,4.1,4.7),steel)
        part(works,'Reflector',(i*11,3.14,s*85.57),(.84,.52,.13),amber,glow)
    for x in (18*s,52*s):
        for n in range(-11,12):
            part(floor,'Clip',(x,.081,7.45*n),(2.17,.085,.29),steel)
    for z in (-66,66):
        for j in range(-3,4):
            part(floor,'Hatch',(s*37+j*2.35,.039,z),(.86,.061,5.87),'AE8545',metal,(0,-32,0))
        for c in (-1,1):part(floor,'Boundary',(s*37,.042,z+c*2.96),(22,.06,.36),yellow)
    for z in (-31,31):
        for j in range(3):
            for i in (-1,1):part(floor,'Vee',(s*12+1.22*i,.046,z+(j-1)*2.3),(2.89,.058,.49),'AF9368',metal,(0,-i*(1 if z>0 else -1)*29,0))
# Flush side plating and tie-downs on each refractory mold
for block in covers.findall('Item'):
    loc=block.find("Item/Properties/CoordinateFrame")
    x,z=float(loc.findtext('X')),float(loc.findtext('Z'))
    for s in (-1,1):
        for j in (-1,1):
            part(block,'ShieldPanel',(x+j*3.03,5.64,z+s*8.12),(5.78,7.38,.3),'655B4E',rust)
            part(block,'ShieldPanel',(x+s*7.16,5.64,z+j*3.57),(.36,7.38,6.82),iron,plate)
            part(block,'Reinforce',(x+j*5.27,5.67,z+s*8.39),(.49,7.5,.43),steel)
        for i in (-1,0,1):part(block,'Rib',(x+s*7.44,5.64,z+i*6.34),(.35,7.91,.57),light)
        part(block,'Belt',(x,2.08,z+s*8.36),(12.53,.62,.35),yellow)
        label(part(block,'ID',(x,6.23,z+s*8.34),(6.57,2.32,.32),dark),('C' if x<0 else 'D')+('  03' if z<0 else '  04'),s<0)
    for j in (-1,0,1):part(block,'Deck',(x+j*4.11,13.12,z),(3.94,.21,14.62),steel,plate)

def rig(name,s,base,trim):
    model=group(world,name)
    # All group anchors face local -Z. The opponent is assembled facing +Z.
    def limb(key,pivot):
        nonlocal joint,lim
        lim=group(model,key); joint=pivot
        marker=b('Joint',(0,0,0),(.2,.2,.2),dark)
        put(marker.find('Properties'),'float','Transparency',1)
    def b(n,offset,size,color=base,rot=(0,0,0),mat=metal,axis=None,shape=1):
        x,y,z=[a+c for a,c in zip(joint,offset)]
        pos=(s*x,y,s*(z+48))
        if axis:return cyl(lim,n,pos,size[0],size[1],color,axis,mat)
        rx,ry,rz=rot
        return part(lim,n,pos,size,color,mat,(rx*s,ry+(180 if s<0 else 0),rz),shape)
    def c(n,p,h,d,col,axis='x',mat=metal):return b(n,p,(h,d),col,mat=mat,axis=axis)
    def hose(nodes,d=.22,col='181B1F'):
        def worldPoint(q):
            x,y,z=[u+v for u,v in zip(joint,q)]
            return (s*x,y,s*(z+48))
        for i,(start,end) in enumerate(zip(nodes,nodes[1:])):
            a1,b1=worldPoint(start),worldPoint(end)
            tube(lim,'Hose',a1,b1,d,col,rubber)
            if i in (0,len(nodes)-2):
                tube(lim,'Ferrule',a1,tuple(.36*u+.64*v for u,v in zip(a1,b1)),d*1.46,light)
            else:part(lim,'Bend',a1,(d,d,d),col,rubber,shape=0)
    def bevel(pos,sz,rot,paint):
        b('Chamfer',pos,sz,paint,rot,shape=3)
    def stripe(pos,w,height,angle=0):
        x,y,z=pos
        b('CautionBar',pos,(w,height,.086),dark,(0,0,angle))
        for n in (-2,-1,0,1,2):
            b('Chevron',(x+n*w*.175,y,z+.052),(w*.082,height*.91,.051),yellow,(0,0,-26+angle))
    def studs(z,y,width):
        for a in (-1,1):c('Bolt',(width*a,y,z),.15,.22,light,'z')
    lim=joint=None
    limb('Hull',(0,8.7,0))
    c('Waist',(0,-2.03,0),1.5,3.76,black,'y')
    c('Bearing',(0,-1.87,0),.38,4.12,light,'y')
    b('Block',(0,.12,0),(5.85,3.94,3.68),dark)
    b('Apron',(0,-.91,-1.93),(4.6,1.45,.63),base,(14,0,0))
    b('Cab',(0,.8,-2.02),(3.45,1.76,.6),iron,(-12,0,0))
    b('Viewport',(0,.9,-2.4),(2.98,.79,.12),black,(-12,0,0))
    for i in (-1,0,1):b('Optic',(i*.82,.91,-2.5),(.68,.24,.12),trim,mat=glow)
    b('Brow',(0,1.88,-1.46),(4.48,.55,2.5),base,(-9,0,0))
    b('Radiator',(0,0,2.15),(4.08,3.84,1),base)
    b('Grille',(0,.12,2.68),(3.45,2.89,.2),black)
    for i in range(6):b('Slat',(0,-.91+i*.41,2.84),(3.05,.19,.22),steel,(-20,0,0))
    for i in (-1,1):
        b('Rib',(i*2.51,.24,-1.65),(1.24,3.3,1.26),base,(0,-i*18,i*6))
        c('Stack',(i*2.44,.45,1.96),4.36,.82,iron,'y')
        c('Lip',(i*2.44,2.6,1.96),.37,.97,light,'y')
        c('Bore',(i*2.44,2.806,1.96),.08,.62,black,'y')
        b('BrakeLight',(i*2.43,-.52,2.47),(.42,1.08,.14),trim,mat=glow)
        b('RollBar',(i*2,2.07,0),(.3,.42,2.5),silver)
        b('Cheek',(i*1.7,-1.12,-2.29),(.42,.81,.14),yellow,(0,0,-26))
    studs(-2.36,-1.4,1.15);studs(2.71,1.6,1.74)
    # Split service hatch, exhaust louvres, recessed numerals and lifting eyes.
    b('Hatch',(0,.09,2.98),(2.63,2.46,.25),iron,mat=plate)
    b('Door',(0,.16,3.14),(2.38,2.08,.14),base)
    label(b('UnitID',(0,.28,3.23),(1.94,1.04,.06),dark),'07' if s>0 else '12',False)
    stripe((0,-.62,3.23),2.38,.43)
    for i in (-1,1):
        for y in (-.86,.99):c('Lock',(i*1.21,y,3.2),.21,.23,silver,'z')
        b('Spine',(i*1.71,.04,2.85),(.37,3.27,.37),steel)
        b('Mount',(i*1.48,-1.64,2.52),(.67,.59,.87),black)
        c('Thruster',(i*1.48,-1.64,2.96),.69,.87,steel,'z')
        c('Nozzle',(i*1.48,-1.64,3.33),.1,.66,black,'z')
        c('Jet',(i*1.48,-1.64,3.41),.08,.39,amber,'z',glow)
        for y in (.43,1.23,2.04):c('HeatShield',(i*2.44,y,1.96),.17,.94,steel,'y')
        hose([(i*1.64,-1.55,2.23),(i*1.48,-2.17,2.36),(i*.83,-2.52,2.21),(i*.67,-2.68,1.37)],.28)
        b('Mandible',(i*2.74,.02,-2.24),(.48,2.27,.41),steel,(-13,0,8*i))
        b('ChestVent',(i*1.31,-.86,-2.33),(1.48,.73,.27),dark)
        for h in (-.21,0,.21):b('Blade',(i*1.31,-.86+h,-2.5),(1.19,.089,.13),light,(17,0,0))
    b('Keel',(0,-1.03,-2.37),(.79,1.77,.59),base,(20,0,0))
    bevel((0,-1.84,-1.69),(3.7,.86,1.1),(180,180,0),steel)
    if s<0:
        for i in (-1,1):
            b('BreakerChest',(i*2,.68,-2.49),(.87,3.62,.61),red,(-24,0,12*i))
            b('Reflector',(i*2,.72,-2.88),(.9,.44,.12),white,(-24,0,12*i))
    limb('Head',(0,11.5,-.22))
    c('Turret',(0,-.67,0),.78,1.96,dark,'y')
    b('Scanner',(0,0,0),(2.74,1.42,2.36),base)
    b('Rim',(0,.64,-.22),(2.93,.32,2.34),steel,(-5,0,0))
    b('Face',(0,0,-1.22),(2.34,.87,.29),black)
    for j in range(3):
        for k in (-1,1):b('Sensor',((j-1)*.6,k*.16,-1.4),(.46,.16,.12),trim,mat=glow)
    b('HeadRear',(0,0,1.19),(2.35,.92,.24),dark)
    for n in range(4):b('Signal',(-.72+n*.48,.08,1.33),(.3,.21,.1),trim,mat=glow)
    for i in (-1,1):
        c('Temple',(1.39*i,.06,0),.32,1.05,steel)
        c('Ear',(1.59*i,.06,0),.12,.58,black)
        b('Sunshade',(i*1.13,.19,-1.31),(.15,.93,.44),base,(-16,0,0))
    for a in (-1,1):
        tag='L' if a==-1 else 'R'
        limb('Thigh'+tag,(a*1.87,6.24,0))
        c('Axle',(0,-.26,0),2.65,2.18,dark)
        b('Link',(0,-1.46,0),(1.9,2.35,1.99),iron)
        b('Guard',(a*.86,-1.25,.02),(.64,2.48,2.24),base,(0,0,a*6))
        for j in (-1,1):c('Rod',(j*.51,-1.62,-.9),2.1,.41,silver,'y')
        b('HipSkirt',(a*1.09,-.72,.68),(.64,1.77,1.73),base,(0,12*a,a*9))
        c('RearStrut',(0,-1.6,1.16),2.53,.85,silver,'y')
        c('Sleeve',(0,-.9,1.16),1.08,1.12,iron,'y')
        for y in (-1.32,-.51):c('Ring',(0,y,1.16),.16,1.28,light,'y')
        limb('Shin'+tag,(a*2.05,3.6,-1))
        c('Knee',(0,0,0),2.94,1.91,black)
        c('Hub',(a*1.53,0,0),.35,1.41,base)
        c('Cap',(a*1.76,0,0),.2,.82,light)
        b('Strut',(0,-1.26,.12),(2.05,2.49,1.81),dark)
        b('Plate',(0,-1.08,-.98),(2.59,2.71,.81),base,(5,0,0))
        b('Stripe',(0,-.61,-1.44),(2.62,.36,.11),yellow if s>0 else white,(5,0,0))
        for j in (-1,1):c('Spring',(j*.92,-1.49,.86),2.22,.55,light,'y')
        b('Calf',(0,-1.39,1.15),(1.48,1.84,.49),base,(8,0,0))
        for n in range(3):b('Recess',(0,-1.66+n*.32,1.45),(1.09,.14,.17),black,(8,0,0))
        for side in (-1,1):
            b('ShinEdge',(side*1.24,-1.25,-.56),(.24,2.31,1.13),steel,(5,0,0))
            c('Seal',(side*.92,-1.94,.86),.27,.69,black,'y')
        bevel((0,-.04,-1.38),(2.58,.85,.74),(0,0,0),base)
        c('Nut',(a*1.91,0,0),.26,.46,dark)
        limb('Boot'+tag,(a*2.22,1,0))
        b('Sole',(0,-.68,-.32),(3.39,.65,4.87),black,mat=plate)
        b('Cast',(0,-.04,-.25),(3.2,.85,4.42),iron)
        b('Toe',(0,.37,-1.35),(3.22,.68,2.41),base,(-12,0,0))
        for j in (-1,0,1):b('Cleat',(j*.91,-.24,-2.51),(.65,.67,.21),light)
        bevel((0,.62,-1.74),(2.99,.57,1.94),(0,0,0),base)
        c('Ankle',(0,.53,.23),3.41,1.28,steel)
        c('Pin',(a*1.75,.53,.23),.24,.87,light)
        b('Heel',(0,.07,1.66),(3.24,.98,1.03),base)
        for n in range(5):b('Tread',(a*1.69,-.61,-2.09+n*.91),(.21,.51,.55),steel)
        stripe((0,.04,2.21),2.52,.53)
        limb('Arm'+tag,(a*4.12,9.23,0))
        c('Bearing',(0,0,0),3.34,2.96,black)
        c('Hub',(a*1.58,0,0),.5,2.22,iron)
        c('Boss',(a*1.92,0,0),.23,1.46,light)
        b('Shoulder',(0,1.19,0),(3.53,1.28,3.72),base,(0,0,-a*13))
        b('Yoke',(0,.21,-1.43),(3.27,1.63,.81),base,(0,0,-a*13))
        b('Mark',(0,.16,-1.864),(1.9,.35,.12),white,(0,0,-a*13))
        b('RearCap',(0,.41,1.57),(3.31,1.97,.64),base,(0,0,-a*13))
        for j in (-1,1):c('Piston',(j*.73,-1.68,0),2.48,.74,silver,'y')
        c('Elbow',(0,-2.51,0),2.97,2.01,iron)
        studs(1.94,.23,.85)
        # Broad sloped fenders above a visible axle and flexible hydraulic line.
        bevel((a*1.83,.87,.03),(3.66,1.18,1.06),(0,-90*a,0),base)
        bevel((0,1.29,-1.78),(3.35,.85,.83),(0,0,-a*13),base)
        b('ShoulderLip',(a*1.66,.5,0),(.28,.42,3.94),steel,(0,0,-a*13))
        b('CrashBar',(0,1.98,.24),(.28,.28,2.65),dark)
        for z in (-1.02,1.5):b('Handle',(0,1.71,z),(.28,.64,.28),dark)
        c('BearingCover',(a*2.05,0,0),.14,1.15,black)
        c('Spindle',(a*2.13,0,0),.14,.65,light)
        for n in range(5):
            ang=n*2*pi/5
            c('Lug',(a*1.87,.92*sin(ang),.92*cos(ang)),.22,.17,silver)
        hose([(a*1.36,.02,1.63),(a*1.72,-.31,2.37),(a*1.93,-.93,2.66),(a*1.95,-1.98,2.34),(a*1.54,-2.63,1.58),(a*1.1,-2.58,.53)],.33)
        for j in (-1,1):c('Seal',(j*.73,-1.24,0),.36,.96,dark,'y')
        b('JointSkin',(0,-2.44,1.07),(2.52,1.23,.65),base,(9,0,0))
        stripe((0,-2.42,1.46),2.33,.64)
        b('Edge',(0,.83,1.94),(2.85,.2,.13),steel,(0,0,-a*13))
        for j in (-1,1):c('RearBolt',(j*1.25,.36-j*a*.26,1.97),.16,.22,black,'z')
        if s<0:
            b('Mantle',(a*.29,1.96,.08),(3.62,.72,3.88),red,(0,0,-18*a))
            b('WhiteBand',(a*.29,2.35,.08),(.62,.12,3.89),white,(0,0,-18*a))
            b('Bulwark',(a*1.55,.97,-1.73),(1.53,3.22,.77),red,(-16,0,-14*a))
    limb('Gun',(-4.12,6.72,0))
    c('Motor',(0,0,-1.33),3.86,2.89,dark,'z')
    b('Casing',(0,.74,-1.34),(2.97,1.62,3.26),base)
    for x in (-1,1):
        b('Feed',(1.41*x,0,-1.5),(.61,1.81,2.94),iron)
        b('Line',(1.74*x,.15,-1.85),(.12,.65,1.82),yellow)
    c('Drum',(-1.48,.02,-1.31),1.38,3.36,iron)
    c('DrumCap',(-2.21,.02,-1.31),.22,2.67,base)
    c('DrumPin',(-2.38,.02,-1.31),.2,1.29,steel)
    for n in range(6):b('Vent',(0,1.58,-.27-.41*n),(1.87,.16,.21),dark)
    for side in (-1,1):b('Skid',(side*1.31,1.58,-1.26),(.24,.31,3.39),steel)
    hose([(-1.32,.1,.21),(-1.69,-.74,.73),(-1.45,-1.39,.5),(-.38,-1.32,-.27)],.31)
    limb('Rotor',(-4.12,6.72,-3.17))
    for i in range(6):
        t=i*pi/3
        c('Barrel',(.76*sin(t),.76*cos(t),-2),4.22,.48,steel,'z')
        c('Opening',(.76*sin(t),.76*cos(t),-4.12),.12,.31,black,'z')
    for z in (-.1,-1.43,-3.73):c('Clamp',(0,0,z),.36,2.41,iron,'z')
    for n in range(6):
        angle=pi*n/3
        c('Brake',(.76*sin(angle),.76*cos(angle),-3.98),.37,.59,light,'z')
    limb('Drive',(4.12,6.72,0))
    b('Pump',(0,0,-1.2),(2.94,2.89,3.58),base)
    for dz in (-.45,-2.68):b('Brace',(0,0,dz),(3.12,3.06,.38),iron)
    for i in (-1,1):
        c('Rod',(i*.84,.55,-4),3.54,.62,silver,'z')
        c('Guide',(i*.84,-.59,-4),3.54,.78,steel,'z')
    for z in (-.52,-2.67):
        for i in (-1,1):c('Bolt',(i*1.11,1.58,z),.16,.29,light,'y')
    for a in (-1,1):
        b('Ribbed',(a*1.55,.04,-1.56),(.16,1.46,1.69),iron,mat=plate)
        c('Collar',(a*.84,.55,-3.06),.57,.91,steel,'z')
    b('Inset',(0,1.48,-1.57),(1.99,.18,1.56),dark)
    for i in (-1,0,1):b('Pressure',(0,1.59,-1.59+i*.37),(1.39,.08,.17),trim,mat=glow)
    limb('Ram',(4.12,6.72,-5))
    c('Piston',(0,0,1.68),4.88,1.52,light,'z')
    b('Fist',(0,0,0),(3.62,3.33,2.85),base)
    b('Face',(0,0,-1.4),(3.9,3.52,.78),iron,mat=plate)
    for j in (-1,0,1):b('Hammer',(j*1.18,0,-1.87),(.96,3.31,.43),light)
    for j in (-1,1):
        b('Rail',(j*1.82,0,0),(.32,2.24,2.49),steel)
        for k in (-1,0,1):b('Warning',(j*2,.0,k*.77),(.08,1.67,.38),yellow,(-22,0,0))
    for i in (-1,1):
        b('Bumper',(i*1.42,1.67,0),(.46,.32,2.9),dark)
        for z in (-.9,.91):c('Stud',(i*1.41,1.87,z),.15,.28,silver,'y')
        c('Socket',(i*1.17,0,1.55),.5,.83,iron,'z')
    b('WearPlate',(0,1.68,.04),(2.14,.14,1.97),steel,mat=plate)
    if s<0:
        for j in (-1,1):b('Jaw',(j*1.4,0,-2.46),(.6,1.9,1.93),red,(0,j*14,0))
        b('Buckler',(1.9,.26,.28),(.56,5.5,4.88),red,(0,-22,0))
        b('Band',(2.22,.27,.44),(.16,.69,4.86),white,(0,-22,0))
        for a in (-1,1):
            b('Talon',(a*1.64,0,-3.01),(.93,2.01,2.77),steel,(0,-a*14,0))
            bevel((a*1.34,0,-4.55),(1.99,1.41,1.96),(0,0,-90*a),light)
            b('ShieldRim',(1.88,.23+a*2.7,.28),(.86,.38,5.18),steel,(0,-22,0))
# Offline representation of the same D07, also visible before Play and on memory-limited clients.
def brawler():
    import json
    model=group(world,'Foundry07')
    pivots=dict(Hull=(0,8.7,0),Head=(0,11.5,-.22),Gun=(-4.12,6.72,0),Rotor=(-4.12,6.72,-3.17),Drive=(4.12,6.72,0),Ram=(4.12,6.72,-5))
    for tag,a in [('L',-1),('R',1)]:
        pivots.update({'Thigh'+tag:(a*1.87,6.24,0),'Shin'+tag:(a*2.05,3.6,-1),'Boot'+tag:(a*2.22,1,0),'Arm'+tag:(a*4.12,9.23,0)})
    for name,parts in json.loads(Path('build/proxy.json').read_text()).items():
        limb=group(model,name)
        x,y,z=pivots[name];z+=48
        joint=part(limb,'Joint',(x,y,z),(.2,.2,.2))
        put(joint.find('Properties'),'float','Transparency',1)
        for color,(a,b,c),size,m,cylinder,lit in parts:
            label='Sensor' if lit else ('Plate' if color=='B84B16' else 'Structure')
            if lit and name=='Head':c-=.025
            piece=part(limb,label,(x+a,y+b,z+c),size,color,glow if lit else metal,shape=2 if cylinder else 1)
            for field,value in zip(list(piece.find('Properties/CoordinateFrame'))[3:],m):field.text=str(round(value,7))
brawler()
rig('Breaker12',-1,'9A3328','FF4D23')
Path('build').mkdir(exist_ok=True)
ET.ElementTree(doc).write('build/Foundry.rbxmx',encoding='utf-8')
print('Scene parts:',len(doc.findall(".//Item[@class='Part']")))
