"""Generate the editable Studio set and articulated rig groups using stock parts."""
from math import sin,cos,pi,radians,sqrt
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
steel='4B5156';dark='272E34';iron='373D42';light='81898B';black='171C21';yellow='D49A36';amber='FF8C26';white='F7E2BA';silver='AAB4B5';red='9D392D'
def part(parent,n,pos,size,color=steel,mat=metal,rot=(0,0,0),shape=1,solid=False):
    el=obj(parent,'Part',n);p=el.find('Properties')
    cf(p,pos,rot);vec(p,'size',size)
    for k,v in [('Anchored',True),('CanCollide',solid),('CanTouch',False),('CanQuery',solid),('CastShadow',min(size)>.13 and mat!=glow)]:put(p,'bool',k,str(v).lower())
    put(p,'Color3uint8','Color3uint8',col(color));put(p,'token','Material',mat);put(p,'token','shape',shape)
    put(p,'token','TopSurface',0);put(p,'token','BottomSurface',0)
    return el
def cyl(parent,n,pos,h,d,color,axis='y',mat=metal):
    return part(parent,n,pos,(h,d,d),color,mat,{'x':(0,0,0),'y':(0,0,90),'z':(0,90,0)}[axis],2)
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
        part(floor,'Slab',(i*18+9,-.1,j*18+9),(17.92,.2,17.92),rng.choice(('5B5F60','575B5D','555A5C','575A5A')),concrete)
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
        part(hall,'Glass',(103.6*s,45,z),(.25,12,18),'98A9B6',rubber)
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
        part(hall,'HighWindow',(19*i,48,s*116.8),(16,13,.5),'A5B6C2',rubber)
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
    lamp(part(furnace,'Tap',(0,9,s*88.9),(13,2,1),'FFBF51',glow),'FF7726',4,42)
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
def rig(name,s,base,trim):
    model=group(world,name)
    # All group anchors face local -Z. The opponent is assembled facing +Z.
    def limb(key,pivot):
        nonlocal joint,lim
        lim=group(model,key); joint=pivot
        marker=b('Joint',(0,0,0),(.2,.2,.2),dark)
        put(marker.find('Properties'),'float','Transparency',1)
    def b(n,offset,size,color=base,rot=(0,0,0),mat=metal,axis=None):
        x,y,z=[a+c for a,c in zip(joint,offset)]
        pos=(s*x,y,s*(z+48))
        if axis:return cyl(lim,n,pos,size[0],size[1],color,axis,mat)
        rx,ry,rz=rot
        return part(lim,n,pos,size,color,mat,(rx*s,ry+(180 if s<0 else 0),rz*s))
    def c(n,p,h,d,col,axis='x',mat=metal):return b(n,p,(h,d),col,mat=mat,axis=axis)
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
    limb('Head',(0,11.5,-.22))
    c('Turret',(0,-.67,0),.78,1.96,dark,'y')
    b('Scanner',(0,0,0),(2.74,1.42,2.36),base)
    b('Rim',(0,.64,-.22),(2.93,.32,2.34),steel,(-5,0,0))
    b('Face',(0,0,-1.22),(2.34,.87,.29),black)
    for j in range(3):
        for k in (-1,1):b('Sensor',((j-1)*.6,k*.16,-1.4),(.46,.16,.12),trim,mat=glow)
    for a in (-1,1):
        tag='L' if a==-1 else 'R'
        limb('Thigh'+tag,(a*1.87,6.24,0))
        c('Axle',(0,-.26,0),2.65,2.18,dark)
        b('Link',(0,-1.46,0),(1.9,2.35,1.99),iron)
        b('Guard',(a*.86,-1.25,.02),(.64,2.48,2.24),base,(0,0,a*6))
        for j in (-1,1):c('Rod',(j*.51,-1.62,-.9),2.1,.41,silver,'y')
        limb('Shin'+tag,(a*2.05,3.6,-1))
        c('Knee',(0,0,0),2.94,1.91,black)
        c('Hub',(a*1.53,0,0),.35,1.41,base)
        c('Cap',(a*1.76,0,0),.2,.82,light)
        b('Strut',(0,-1.26,.12),(2.05,2.49,1.81),dark)
        b('Plate',(0,-1.08,-.98),(2.59,2.71,.81),base,(5,0,0))
        b('Stripe',(0,-.61,-1.44),(2.62,.36,.11),yellow if s>0 else white,(5,0,0))
        for j in (-1,1):c('Spring',(j*.92,-1.49,.86),2.22,.55,light,'y')
        limb('Boot'+tag,(a*2.22,1,0))
        b('Sole',(0,-.68,-.32),(3.39,.65,4.87),black,mat=plate)
        b('Cast',(0,-.04,-.25),(3.2,.85,4.42),iron)
        b('Toe',(0,.37,-1.35),(3.22,.68,2.41),base,(-12,0,0))
        for j in (-1,0,1):b('Cleat',(j*.91,-.24,-2.51),(.65,.67,.21),light)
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
    limb('Gun',(-4.12,6.72,0))
    c('Motor',(0,0,-1.33),3.86,2.89,dark,'z')
    b('Casing',(0,.74,-1.34),(2.97,1.62,3.26),base)
    for x in (-1,1):
        b('Feed',(1.41*x,0,-1.5),(.61,1.81,2.94),iron)
        b('Line',(1.74*x,.15,-1.85),(.12,.65,1.82),yellow)
    limb('Rotor',(-4.12,6.72,-3.17))
    for i in range(6):
        t=i*pi/3
        c('Barrel',(.76*sin(t),.76*cos(t),-2),4.22,.48,steel,'z')
        c('Opening',(.76*sin(t),.76*cos(t),-4.12),.12,.31,black,'z')
    for z in (-.1,-1.43,-3.73):c('Clamp',(0,0,z),.36,2.41,iron,'z')
    limb('Drive',(4.12,6.72,0))
    b('Pump',(0,0,-1.2),(2.94,2.89,3.58),base)
    for dz in (-.45,-2.68):b('Brace',(0,0,dz),(3.12,3.06,.38),iron)
    for i in (-1,1):
        c('Rod',(i*.84,.55,-4),3.54,.62,silver,'z')
        c('Guide',(i*.84,-.59,-4),3.54,.78,steel,'z')
    limb('Ram',(4.12,6.72,-5))
    c('Piston',(0,0,1.68),4.88,1.52,light,'z')
    b('Fist',(0,0,0),(3.62,3.33,2.85),base)
    b('Face',(0,0,-1.4),(3.9,3.52,.78),iron,mat=plate)
    for j in (-1,0,1):b('Hammer',(j*1.18,0,-1.87),(.96,3.31,.43),light)
    for j in (-1,1):
        b('Rail',(j*1.82,0,0),(.32,2.24,2.49),steel)
        for k in (-1,0,1):b('Warning',(j*2,.0,k*.77),(.08,1.67,.38),yellow,(-22,0,0))
    if s<0:
        for j in (-1,1):b('Jaw',(j*1.4,0,-2.46),(.6,1.9,1.93),red,(0,j*14,0))
        b('Buckler',(1.9,.26,.28),(.56,5.5,4.88),red,(0,-22,0))
        b('Band',(2.22,.27,.44),(.16,.69,4.86),white,(0,-22,0))
rig('Foundry07',1,'CE6124','FFF195')
rig('Breaker12',-1,'9A3328','FF4D23')
Path('build').mkdir(exist_ok=True)
ET.ElementTree(doc).write('build/Foundry.rbxmx',encoding='utf-8')
print('Scene parts:',len(doc.findall(".//Item[@class='Part']")))
