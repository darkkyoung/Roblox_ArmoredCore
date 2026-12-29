"""v0.8.3 tooling. All features are welded into the existing rigid submeshes.
Design space X right, Y up, -Z forward. See brawler.py for the axis conversion."""
def select(key):
    global limb
    limb=key

def solid(m,points,faces):
    mesh=bmesh.new()
    verts=[mesh.verts.new(co) for co in points]
    for loop in faces: mesh.faces.new([verts[k] for k in loop])
    bmesh.ops.recalc_face_normals(mesh,faces=list(mesh.faces))
    for f in mesh.faces:f.material_index=m
    parts[limb].append(mesh)

def skin_loops(m,loops,closed=False):
    n=len(loops[0]); count=len(loops)
    faces=[]
    for k in range(count if closed else count-1):
        a=k*n;b=((k+1)%count)*n
        for i in range(n):
            j=(i+1)%n
            faces.append([a+i,a+j,b+j,b+i])
    if not closed:faces.extend([list(range(n)),list(range((count-1)*n,count*n))])
    solid(m,sum(loops,[]),faces)

def rim(m,c,r,ri,depth,axis=2,n=20,bevel=.025):
    # Hollow turned section, with a chamfer on both edges of the outer lip.
    rings=[]
    dia=depth/2
    bevel=min(bevel,(r-ri)*.4,depth*.42)
    for radius,d in [(ri,-dia),(r-bevel,-dia),(r,-dia+bevel),(r,dia-bevel),(r-bevel,dia),(ri,dia)]:
        loop=[]
        for j in range(n):
            p=V(c);p[axis]+=d
            p[(axis+1)%3]+=radius*cos(2*pi*j/n)
            p[(axis+2)%3]+=radius*sin(2*pi*j/n)
            loop.append(p)
        rings.append(loop)
    skin_loops(m,rings,True)

def stamp(m,outline,z1,z2,edge=.055):
    # Blank with a return on the upper face, e.g. a pressed cheek plate.
    mx,my=np.mean(np.array(outline),axis=0)
    loops=[[(x,y,z1) for x,y in outline],[(x,y,z2+(edge if z2<z1 else -edge)) for x,y in outline],
        [(x*.935+mx*.065,y*.935+my*.065,z2) for x,y in outline]]
    skin_loops(m,loops)

def hose(m,a,b,c,d,r=.068,steps=8,n=6):
    a,b,c,d=map(V,(a,b,c,d))
    normal=None;loops=[]
    for j in range(steps+1):
        t=j/steps;u=1-t
        p=a*u**3+b*(3*u*u*t)+c*(3*u*t*t)+d*t**3
        axis=((b-a)*u*u+(c-b)*2*u*t+(d-c)*t*t).normalized()
        if normal is None:normal=V((0,0,1)) if abs(axis.z)<.92 else V((1,0,0))
        right=axis.cross(normal).normalized()
        normal=right.cross(axis).normalized()
        loops.append([p+r*(cos(i*2*pi/n)*normal+sin(i*2*pi/n)*right) for i in range(n)])
    skin_loops(m,loops)

def impeller(y,z,r):
    # 11 curved, pitched blades. A static spider and a concentric safety ring
    # sit proud of the impeller, in the existing hull transform.
    cyl(rubber,(0,y,z),r*1.95,.11,2,32)
    rim(black,(0,y,z+.11),r*1.12,r*.905,.34,2,32,.06)
    rim(chrome,(0,y,z+.257),r*1.04,r*.945,.072,2,32)
    for j in range(11):
        blades=[]
        for k in range(5):
            t=k/4
            rad=r*(.215+.68*t)
            a=2*pi*j/11-.56*t+.19*t*t
            loop=[]
            for side,d in [(-1,0),(1,.072),(1,.115),(-1,.043)]:
                angle=a+side*(.29-.105*t)
                loop.append((rad*sin(angle),y+rad*cos(angle),z+.072+d-.011*t))
            blades.append(loop)
        skin_loops(chrome,blades)
    cyl(black,(0,y,z+.16),.62*r,.31,2,16)
    rim(steel,(0,y,z+.32),.319*r,.247*r,.087,2,16)
    cyl(oxide,(0,y,z+.345),.47*r,.105,2,12)
    cyl(chrome,(0,y,z+.408),.208*r,.06,2,6)
    rim(black,(0,y,z+.291),.715*r,.678*r,.052,2,24,.01)
    for j in range(6):
        a=pi/6+pi*j/3
        def point(v,b=0):return (sin(a+b)*v*r,y+cos(a+b)*v*r,z+.31)
        rod(black,point(.29),point(.98,.26),.073,5)
        cyl(steel,point(1.066,.26),.102,.088,2,6)

def forge(code):
    light=code=='L03';heavy=code=='H09';kiln=code=='S14'
    select('Hull')
    if light:
        impeller(-.49,1.47,.59)
        for a in (-1,1):
            rim(steel,(a*1.44,-.86,1.25),.41,.29,.24,1,14)
            hose(rubber,(a*.93,1.47,1.47),(a*1.56,1.47,2.03),(a*1.8,-1,1.87),(a*.71,-1.63,.49))
            rod(chrome,(a*.85,-1.88,.45),(a*1.38,.25,1.21),.21,8)
    else:
        z=2.51 if heavy else 2.25
        xk=1.17 if heavy else .92 if kiln else 1
        impeller(-.56,z,.84 if kiln else .985)
        for a in (-1,1):
            x=1.78*a*xk
            # The duct mouth and nested blades sit clear of the carrier skin.
            if not kiln:
                box(rubber,(x,.97,z+.14),(.95,1.75,.12),.04)
                for i in range(6):
                    box(steel,(x,.3+.267*i,z+.248),(.855,.111,.215),0,(24,0,0))
                for j in (-1,1):cyl(chrome,(x+j*.43,1.99,z+.115),.122,.106,2,6)
            rim(steel,(x,-1.34,1.64*(1.13 if heavy else 1)),.618,.459,.52,1,18)
            rim(black,(x,-1.6,1.64*(1.13 if heavy else 1)),.589,.394,.125,1,16)
            hose(rubber,(x,-.66,z-.27),(x+a*.55,-1.44,z+.73),(a*.88,-2.18,z+.43),(a*.71,-2.29,1.02),.11)
            hose(steel,(a*.84,-2.47,1.16),(a*.95,-2.29,z+.24),(x+a*.68,-1.64,z+.38),(x+a*.34,-.37,z-.19),.056)
            rod(chrome,(a*.76,-2.39,1.12),(a*.77,-2.35,1.55),.34,8)
            rod(steel,(a*1.11,.54,z),(a*1.11,1.77,z+.14),.12,8)
            if heavy:
                rim(chrome,(a*2.61,2.8,2),.515,.4,.12,1,14)
            if kiln:
                box(oxide,(a*1.88,4.31,3.45),(1.5,.31,.17),.04)
                for i in range(3):box(ivory,(a*1.95+i*.28-.28,4.31,3.56),(.12,.26,.05),0,(0,0,22))
        rim(steel,(0,-1.91,0),1.66,1.45,.22,1,20)
    if code=='D07':
        for a in [-1,1]:
            for h in [-.21,1.72]:
                cyl(black,(a*1.22,h,-2.19),.186,.117,2,8)
                cyl(chrome,(a*1.22,h,-2.26),.102,.076,2,6)
            stamp(steel,[(a*x,y) for x,y in [(1.66,.09),(2.28,-.13),(2.71,.43),(2.49,1.98),(1.99,2.19),(1.84,1.6)]],-1.52,-1.96)
            for h in [.46,.78,1.1,1.42]:box(black,(a*2.2,h,-1.973),(.44,.135,.055),0,(0,0,-a*12))
            box(steel,(a*.71,2.209,.11),(1.23,.23,2.58),.063)
            for z in (-.8,-.36,.08,.52,.96):box(rubber,(a*.85,2.331,z),(.631,.052,.16),.015)
            for y in [.776,1.59]:cyl(steel,(a*.991,y,2.396),.117,.095,2,6)
        box(black,(-.78,.85,-2.224),(.541,.52,.113),.053)
        for j in (-1,0,1):box(chrome,(-.78,.845+j*.123,-2.283),(.364,.06,.047),0)
    select('Head')
    for a in (-1,1):
        cyl(chrome,(a*1.19,.12,.04),.398,.1,0,8)
        cyl(rubber,(a*1.24,.12,.04),.218,.08,0,6)
        rod(steel,(a*.82,.45,-1.14),(a*.86,.51,-.04),.126,6)
    if light:
        box(steel,(.85,.83,.52),(.31,.41,.31),.065)
        rod(black,(.86,.83,.52),(.96,1.74,.76),.079,6)
    elif heavy:
        box(steel,(0,.94,0),(2.37,.48,2.4),.16,taper=.82)
        box(paint,(0,.78,-1.12),(2.45,.29,.63),.1)
    elif kiln:
        rim(black,(-.43,.2,-1.209),.33,.18,.28,2,14)
        cyl(amber,(-.43,.2,-1.353),.26,.035,2,10)
    else:
        box(black,(0,.68,.969),(1.46,.35,.2),.06)
        for i in (-1,0,1): box(steel,(i*.327,.7,1.071),(.189,.26,.064),0)
    for side,a in [('L',-1),('R',1)]:
        select('Arm'+side)
        w=.62 if light else 1.29 if heavy else .79 if kiln else 1
        xx=(.82 if light else 1.14 if heavy else .96 if kiln else 1.05)*a
        rim(chrome,(xx,-2.51,0),.45 if light else .6,.34 if light else .475,.17,0,12)
        cyl(steel,(xx+a*.097,-2.51,0),.42 if light else .61,.14,0,6)
        z=1.08 if light else 2.17 if heavy else 1.51 if kiln else 1.68
        hose(rubber,(a*.47,-.27,z*.87),(a*1.31,-1.07,z+.6),(a*1,-2.1,1.47),(a*.56,-2.13,.23),.106)
        rod(steel,(a*.46,-.33,z*.94),(a*.75,-.66,z*1.045),.306,8)
        x=a*(.68 if heavy else -.09)
        top=1.21 if light else 2.49 if heavy else 1.75
        box(steel,(x,top,.16),(1.28*w,.14,1.28*w),.055)
        for i in [-1,0,1]:box(rubber,(x,top+.071,.16+.27*i*w),(.89*w,.05,.134*w),0)
        for j in (-1,1):
            x=a*(.71 if heavy else 0)
            left=x+j*(1.46 if heavy else .86 if kiln else .68 if light else 1.05)
            rod(black,(left,.38,z-.13),(left,.91 if not heavy else 1.8,z-.45),.15,6)
            cyl(chrome,(left,.37,z-.012),.167,.11,2,6)
        if not light:
            pts=[(-1.13,.27),(.71,.27),(1.01,.7),(.81,1.46),(-.73,1.46),(-1.07,1.1)]
            stamp(oxide,[(a*(x*w+(.55 if heavy else 0)),y*(1.3 if heavy else 1)) for x,y in pts],-z+.06,-z-.16)
            for j in range(3):
                box(ivory,(a*(.05+j*.29+(.53 if heavy else 0)),.77,-z-.175),(.139,.58,.04),0,(0,0,-24*a))
        if code=='D07':
            for j in [-1,1]:
                x=.921*j
                rod(steel,(x,.169,1.637),(x*.842,.959,1.683),.061,5)
                box(black,(x*.857,1.029,1.64),(.181,.216,.109),.031)
                cyl(chrome,(x*.857,1.029,1.7),.091,.066,2,6)
            stamp(steel,[(a*x,y) for x,y in [(-.64,-.35),(.92,-.35),(1.14,-.13),(.92,.01),(-.64,.01)]],1.59,1.709)
        select('Thigh'+side)
        for j in (-1,1):
            rod(chrome,(j*.43*w,-.52,1.08*w),(j*.43*w,-2.4,.84*w),.25*w,8)
            rod(black,(j*.43*w,-.31,1.11*w),(j*.43*w,-1.15,1.005*w),.428*w,8)
        select('Shin'+side)
        rim(steel,(1.28*w*a,0,0),.504*w,.333*w,.195*w,0,12)
        cyl(chrome,(1.36*w*a,0,0),.45*w,.12*w,0,6)
        for j in (-1,1):
            rod(steel,(j*.67*w,-1.63,1.04*w),(j*.68*w,-2.89,1.11*w),.335*w,8)
            cyl(black,(j*.67*w,-1.68,1.06*w),.405*w,.21,1,8)
        select('Boot'+side)
        dep=.82 if light else 1.13 if heavy else 1.06 if kiln else 1
        wid=.74 if light else 1.29 if heavy else .93 if kiln else 1
        box(black,(0,.09,1.65*dep),(wid*1.96,.42,.19),.056)
        for j in [-1,1]:
            box(ivory,(j*.69*wid,.09,1.759*dep),(.31,.154,.069),0)
            for i in range(4):box(steel,(1.32*j*wid,-.654,(i*.77-1.48)*dep),(.175,.365,.39),.052)

def weapon_finish(mid,rid):
    select('Drive')
    for a in (-1,1):
        hose(rubber,(a*.91,1.12,-.16),(a*1.6,2.01,-.71),(a*1.46,1.51,-2.62),(a*.77,.66,-3.24),.113)
        rod(steel,(a*.93,1.3,-.15),(a*1.095,1.5,-.54),.326,8)
        cyl(chrome,(a*.64,1.631,-1.34),.14,.11,1,6)
    rim(steel,(0,0,-3.35),1.02,.78,.25,2,16)
    box(black,(0,1.626,-1.225),(.86,.102,1.18),.039)
    for j in range(4):box(chrome,(0,1.679,-1.589+j*.24),(.6,.054,.1),0)
    select('Ram')
    if mid==1:
        for i in range(4):
            x=(i-1.5)*.707
            box(black,(x,.16,-2.025),(.465,1.2,.15),.055)
            for y in [-.19,.16,.51]:box(chrome,(x,y,-2.115),(.416,.154,.065),0)
        rim(black,(0,0,1.61),.83,.54,.26,2,12)
    elif mid==2:
        for a in (-1,1):
            rim(chrome,(a*1.941,.14,-.43),.652,.484,.17,0,14)
            cyl(black,(a*2.04,.14,-.43),.71,.095,0,6)
            for k in range(-2,3):box(steel,(k*.69,a*2.058,-.43),(.465,.214,2.41),.059)
    elif mid==3:
        for a in (-1,1):
            rim(steel,(a*.323,0,0),1.29,1.15,.12,0,20)
            for i in range(8):
                t=i*pi/4
                cyl(chrome,(a*.398,.76*sin(t),.76*cos(t)),.16,.085,0,6)
                cyl(black,(a*.248,1.495*sin(t),1.495*cos(t)),.24,.055,0,8)
    else:
        for a in (-1,1):
            cyl(black,(a*.99,0,-1.61),.583,.29,2,10)
            for j in (-1,0,1):box(chrome,(a*(.387+.331*j+.376),.04,-2.721),(.16,1.42,.113),.036)
            rod(steel,(a*.86,.88,1.69),(a*1.03,.94,-1.57),.2,8)
    select('Gun')
    for a in (-1,1):
        # Belt links and two distinct feed boxes visible from the cockpit.
        box(black,(a*1.26,.2,-1.08),(.46,1.12,2.29),.13)
        for i in range(6):
            cyl(steel,(a*1.49,.21,-1.88+.316*i),.224,.78,1,8)
            cyl(oxide,(a*1.49,.52,-1.88+.316*i),.235,.23,1,8)
        rod(chrome,(a*.762,1.53,-.23),(a*.758,1.53,-2.73),.099,6)
    select('Rotor')
    if rid==1:
        for j in range(6):
            x,y=.624*sin(j*pi/3),.624*cos(j*pi/3)
            rim(steel,(x,y,-4.232),.256,.17,.124,2,10,.015)
            cyl(oxide,(x,y,-3.191),.486,.277,2,8)
        rim(chrome,(0,0,-.4),1.042,.89,.21,2,16)
        for j in range(10):
            a=j*2*pi/10
            cyl(steel,(.968*sin(a),.968*cos(a),-2.54),.173,.3,2,6)
    elif rid==2:
        rim(chrome,(0,0,-4.611),.834,.585,.26,2,12)
        rim(steel,(0,0,-4.638),.506,.396,.146,2,12)
        for a in [-1,1]:
            for j in range(6):box(steel,(a*1.041,.16,-3.033+j*.46),(.24,1.24,.14),.037,(15,0,0))
    elif rid==3:
        for a in [-1,1]:
            rim(black,(a*.82,0,-3.576),.74,.552,.32,2,12)
            rim(chrome,(a*.82,0,-3.71),.637,.529,.124,2,12)
            cyl(steel,(a*1.39,-.99,-1.49),.49,2.78,2)
            for j in range(3):box(steel,(a*1.3,1.1,-2+j*.61),(.524,.22,.34),.074)
    else:
        for x in (-.72,.72):
            for y in (-.71,.71):
                rim(steel,(x,y,-3.154),.621,.501,.212,2,12)
                cyl(oxide,(x,y,-3.22),.83,.146,2,12)
                cyl(chrome,(x,y,-3.304),.55,.071,2,10)
        for a in [-1,1]:box(black,(a*1.562,.31,-1.24),(.324,1.78,2.49),.116)
