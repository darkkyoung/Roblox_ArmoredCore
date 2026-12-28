from pathlib import Path
"""Build the walkable Foundry Dock, using the scene primitives from foundry.py."""
import json
exec(Path('tools/foundry.py').read_text().split("world=group(doc,'Foundry')")[0])
dock=group(doc,'FoundryDock')
floor=group(dock,'Apron');wall=group(dock,'Structure');trim=group(dock,'Markings')
gear=group(dock,'Fittings');fixtures=group(dock,'Sockets')
proxies=json.loads(Path('build/dock-proxy.json').read_text())
orange='B75423';cream='E7DBC1';coal='222930';lemon='F6B546';turq='78DFE9'
def invisible(p):
    put(p.find('Properties'),'float','Transparency',1)
    p.find('Properties/bool[@name="CastShadow"]').text='false'
    return p
def barrier(x,z,w,d,h):
    invisible(part(wall,'Collision',(x,h/2,z),(w,h,d),solid=True))
def prop(n,x,y,z,yaw=0):
    # A fast, coarse edit-mode stand-in remains when mesh allocation fails.
    it=group(fixtures,n)
    invisible(part(it,'Origin',(x,y,z),(.1,.1,.1),rot=(0,yaw,0)))
    for color,(a,b,c),size,rot,cy,lit in proxies[n]:
        t=radians(yaw);u=cos(t);v=sin(t)
        pos=(x+u*a+v*c,y+b,z-v*a+u*c)
        el=part(it,'Proxy',pos,size,color,glow if lit else metal,shape=2 if cy else 1)
        r=[u*rot[i]+v*rot[i+6] for i in range(3)]+rot[3:6]+[u*rot[i+6]-v*rot[i] for i in range(3)]
        for field,value in zip(list(el.find('Properties/CoordinateFrame'))[3:],r):field.text=str(round(value,7))
def sign(x,y,z,w,h,title,yaw=0):
    tab=part(trim,'Stenciled',(x,y,z),(w,h,.23),coal,metal,(0,yaw,0))
    label(tab,title,False)
    part(trim,'Lip',(x,y-h/2,z),(w,.15,.27),orange,metal,(0,yaw,0))
def lampbar(x,y,z,d,wide=False):
    part(wall,'Housing',(x,y+.25,z),(d+.65,.58,1.69),black)
    a=part(wall,'Diffuser',(x,y,z),(d,.13,1.22),'FFD9AA' if not wide else 'CCEAFF',glow)
    wash(a,'HighBay',4,'FFD7A6' if not wide else 'D7E8FF',1.48 if wide else 1.86,39 if wide else 28,116,wide)
def rail(x,z,l):
    for h in (1.1,2.61):cyl(wall,'Rail',(x,h,z),l,.17,lemon,'z')
    for d in (-1,1):
        cyl(wall,'Post',(x,1.35,z+d*l/2),2.69,.21,lemon)
        part(wall,'Foot',(x,.27,z+d*l/2),(.5,.46,.54),iron)
part(floor,'Base',(0,-1.16,0),(84,2.25,112),'52545A',concrete,solid=True)
for i in range(7):
    for j in range(8):part(floor,'Slab',(-36+12*i,-.17,-49+14*j),(11.92,.34,13.92),rng.choice(['555960','54575A','5B5D60','5C6062']),concrete)
spawn=invisible(part(floor,'Arrival',(-5,.03,39),(5,.12,4),solid=True))
spawn.set('class','SpawnLocation')
for ty,n,v in [('bool','Neutral','true'),('int','Duration',0),('bool','Enabled','true')]:put(spawn.find('Properties'),ty,n,v)
for x in (-14,4):
    part(trim,'Line',(x,.035,1),(.28,.05,103),yellow)
    part(trim,'Channel',(x+1,.019,0),(.76,.038,109),black)
    for i in range(-6,7):part(trim,'Drain',(x+1,.06,i*8),(.61,.055,7.84),iron,plate)
for z in range(-42,45,14):
    for a in (-1,1):
        for i in range(2):part(trim,'Chevron',(-5+a*.82,.047,z+i*1.33),(1.99,.054,.49),yellow,metal,(0,-a*31,0))
for s in (-1,1):
    part(wall,'Panel',(s*42,17,0),(1,36,113),'49494A',concrete,solid=True)
    part(wall,'Bulkhead',(0,17,s*56),(85,36,1),'42464A',concrete,solid=True)
    for h in (5,18,26):part(wall,'Stripe',(s*41.39,h,0),(.2,1.12,111),orange)
    for z in range(-48,49,16):
        x=s*40
        part(wall,'Girder',(x,16,z),(1.5,34,1.47),iron,solid=True)
        part(wall,'Footing',(x,2.67,z),(2.67,5.3,2.75),'696863',concrete,solid=True)
        part(wall,'Flange',(s*39,19,z),(.38,28,2.11),dark)
        part(wall,'Brace',(s*35.8,29.44,z),(1.11,10,1.23),dark,metal,(0,0,43*s))
        part(wall,'Window',(s*41.26,28,z),(.17,5,15.94),'718899',glow)
        for d in (-4,4):part(wall,'Mullion',(s*41,28,z+d),(.33,5,.21),iron)
    for h,diameter,tint in [(19,1.11,orange),(20.5,.87,black),(21.7,.63,light)]:
        cyl(wall,'Main',(s*38.17,h,0),111,diameter,tint,'z')
        for i in range(-4,5):cyl(wall,'Coupling',(s*38.17,h,12*i),.39,diameter+.24,steel,'z')
    part(wall,'CraneTrack',(s*33.68,25,0),(1.71,1.69,111),iron)
    for i in (-2,-1,0,1,2):
        part(wall,'Roof',(s*22.5,34,i*22),(39.6,.68,22.23),iron)
        part(wall,'RoofGlass',(s*1.37,34.3,i*22),(2.69,.36,22),'788B9F',glow)
for z in range(-48,49,16):
    part(wall,'Girder',(0,32,z),(82,1.2,1.4),dark)
    for x in (-28,24):prop('Truss',x,30.1,z)
for z in (-36,-9,18,42):lampbar(-5,23,z,10,True)
for z in (-22,28):
    for y in (25.9,28.38):part(gear,'Bridge',(0,y,z),(70,.44,3.78),yellow)
    part(gear,'Gantry',(0,27,z),(69,2.35,2.79),'AA691D')
    for a in (-1,1):
        for i in range(5):part(trim,'Hazard',(a*(24+i*1.52),27,z+1.41),(.71,2.56,.1),black,metal,(0,0,-28))
    prop('Hoist',-4 if z<0 else 12,24,z)
# Fixed showroom and the pilot's separate paint turntable.
for i,(model,z) in enumerate(zip(['L03   SWIFT','D07   FOUNDRY','H09   ANVIL','S14   KILN'],[33,11,-11,-33])):
    cyl(floor,'Stand',(-29,-.12,z),.34,18.6,dark)
    barrier(-30,z,20,19,13)
    sign(-38.1,16,z,13.2,3.24,model,90)
    lampbar(-24,18,z,7)
    for a in (-1,1):
        rail(-20.2,z+a*6.29,5.46)
        part(trim,'Boundary',(-28.86,.048,z+a*9.8),(20,.05,.28),yellow)
        for j in range(3):part(trim,'Warning',(-19,.067,z+a*(4.62+j*1.58)),(2.16,.1,.62),yellow,metal,(0,36,0))
    prop('ToolChest',-19,0,z+8.1,90)
    barrier(-19,z+8.1,2.57,4.31,3)
for rad,h,matcol in [(24,-.18,black),(22.8,-.13,steel),(20.5,-.095,iron)]:
    cyl(floor,'Lift',(24,h,6),.44 if rad==24 else .34 if rad>22 else .31,rad,matcol)
barrier(24,6,19,20,15)
for i in range(48):
    t=2*pi*i/48;x,z=24+11.1*sin(t),6+11.1*cos(t)
    part(trim,'Radial',(x,.08,z),(1.21,.067,.51),yellow if i%2 else black,metal,(0,i*7.5+17,0))
    if i%6==0:part(trim,'EdgeLight',(24+11.78*sin(t),.095,6+11.78*cos(t)),(1.82,.1,.24),amber,glow,(0,i*7.5,0))
sign(38,16.6,6,18,3.7,'//  GARAGE',-90)
for z in (-9,21):
    prop('PowerUnit',33,0,z,-90);barrier(33,z,3,4.2,4)
    prop('ToolChest',25,0,z,-90);barrier(25,z,2.5,4.2,3)
    rail(17,z,5.4)
lampbar(18,19,3,9);lampbar(30,21,12,8,True)
for z in (-2,14):
    a=part(wall,'Worklight',(34,9,z),(.43,7,.71),'BCE2F4',glow)
    lamp(a,'ADCFFF',1.21,16)
# Blast door and training terminal
for x in (-5,):
    part(wall,'Portal',(x,10,-54.72),(26,21,1.6),black,solid=True)
    for a in (-1,1):
        part(wall,'Hatch',(x+a*5.52,9.22,-53.66),(10.83,18,.66),steel,plate)
        part(wall,'Lock',(x+a*5.52,9.5,-53.15),(9,14,.39),iron)
        part(wall,'Seal',(x+a*12,9.2,-53),(1.19,18.42,1.41),orange)
        for i in range(5):part(wall,'Warning',(x+a*(1.52+i*1.74),2,-52.91),(.74,2.76,.13),yellow,metal,(0,0,-30))
        part(wall,'Beacon',(x+a*12,10,-52.21),(.65,4,.12),amber,glow)
    sign(x,20,-52,23,4.2,'IRON PIT')
    lampbar(x,17.67,-51.71,12)
part(wall,'Catwalk',(0,23,-51),(82,1,8),dark,plate)
for y in (24.6,26.2):cyl(wall,'Railing',(0,y,-46.91),82,.16,yellow,'x')
for i in range(-6,7):cyl(wall,'Post',(i*6,24.55,-46.91),3.57,.16,yellow)
for x,z,txt in [(10,19,'GARAGE'),(10,-46,'IRON PIT'),(23,-34,'TRAINING')]:
    prop('Console',x,0,z);barrier(x,z,4.1,3.05,5.8)
    el=part(gear,'Display',(x,4.44,z+.16),(3.35,1.96,.09),'194959',glow,(-10,0,0))
    label(el,txt,False)
    lamp(el,'78DCE7',.68,7)
sign(23,10,-39,15,3.24,'TRAINING')
part(wall,'Board',(23,5,-39.61),(16,11,.89),dark,plate,solid=True)
for i in range(3):
    cyl(wall,'Target',(23,5,-39+i*.14),.24,7-i*2.18,orange if i!=1 else steel,'z')
lampbar(23,16,-32,7)
sign(39,9,37,15,3.28,'CREW   /   01',-90)
for z in (32,42):
    part(gear,'Bench',(30,1.49,z),(12,.57,2.91),orange,solid=True)
    for x in (25,35):part(gear,'Leg',(x,.69,z),(1,1.49,2.33),iron)
for x in range(-33,38,6):
    if x in (-9,-3,3):continue
    part(gear,'Locker',(x,4.49,53),(5.78,9,4),dark,plate,solid=True)
    for j in range(4):part(gear,'Slot',(x,6.36+j*.48,50.89),(3.98,.21,.29),steel)
lampbar(25,17,36,7)
for z in dock.findall('.//CoordinateFrame/Z'):z.text=str(round(float(z.text)+400,6))
ET.ElementTree(doc).write('build/FoundryDock.rbxmx',encoding='utf-8')
print('Dock',len(dock.findall('.//Item[@class="Part"]')),'parts')
