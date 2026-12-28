"""Blender build extension. Coordinates and the enamel atlas are shared with brawler.py."""
def warning(x,y,z,w=1.8):
    box(black,(x,y,z),(w,.43,.074),.024)
    for j in range(-1,2):box(amber,(x+j*w*.28,y,z-.043),(w*.142,.41,.032),0,(0,0,-29))
def louvres(x,y,z,w,rows,sign=-1):
    box(rubber,(x,y,z),(w,.28*rows+.22,.17),.053)
    for i in range(rows):box(steel,(x,y+.28*(i-(rows-1)*.5),z+sign*.11),(w-.17,.112,.15),.022,(-12*sign,0,0))
def copy_limb(name,scale=(1,1,1),omit=()):
    group(name,baseOrigins[name])
    for i,(p,m) in enumerate(zip(baseProxy[name],baseParts[name])):
        if i in omit:continue
        mesh=m.copy()
        mesh.transform(Matrix.Diagonal((*scale,1)))
        parts[name].append(mesh)
        color,c,d,r,cy,lit=p
        # Conservative approximation for the low-memory box and cylinder shell.
        dims=[d[j]*math.sqrt(sum((scale[k]*r[3*k+j])**2 for k in range(3))) for j in range(3)]
        proxy[name].append([color,[v*s for v,s in zip(c,scale)],dims,r,cy,lit])
def chassis(code):
    light=code=='L03';heavy=code=='H09'
    if code=='D07':
        for n in body:copy_limb(n)
        return
    copy_limb('Head')
    if light:
        group('Hull',baseOrigins['Hull'])
        box(black,(0,.86,0),(3.45,2.45,2.54),.37,taper=1.33)
        cyl(steel,(0,-1,0),1.8,2.65,1)
        for y in (-.7,-1.3,-1.9):cyl(black,(0,y,0),2.08,.26,1)
        box(black,(0,-2.34,0),(3.77,1.1,1.91),.25)
        box(paint,(0,-2.38,-.95),(1.23,1.2,.63),.18,taper=1.6)
        box(paint,(0,.87,-1.32),(3.28,2.05,1.1),.28,taper=1.43)
        warning(0,.38,-1.89,2.19)
        slash(.64,1.19,-1.89,.2,.67)
        for a in [-1,1]:
            cyl(steel,(a*2.51,.52,0),1.63,2.46)
            rod(chrome,(a*1.24,-2.41,-.67),(a*1.91,.3,-.72),.32)
            box(paint,(a*1.59,1,1.22),(.72,2.42,.96),.14,(0,0,-a*13))
            cyl(black,(a*1.44,-.47,1.25),.73,.78,1)
        box(paint,(0,1,1.32),(2.21,2.06,.68),.27)
        louvres(0,.96,1.7,1.72,5,1)
    elif heavy:
        copy_limb('Hull',(1.17,1,1.13))
        box(oxide,(0,.7,-2.16),(4.72,2.49,1.27),.32,taper=1.31)
        box(paint,(0,1.15,-2.53),(4.95,1.81,1.01),.25,taper=1.25)
        slash(1.23,1.12,-3.05,.36,1.1)
        box(paint,(0,-.71,-2.01),(3.08,2.22,1.3),.22,taper=1.27)
        louvres(0,-.77,-2.68,2.36,4)
        for a in [-1,1]:
            box(steel,(a*2.61,.51,2),(1.2,3.84,1.41),.18)
            cyl(black,(a*2.61,2.44,2),1.01,.64,1)
            cyl(rubber,(a*2.61,2.78,2),.75,.05,1)
            box(paint,(a*2.54,.53,2.61),(1.37,2.37,.57),.14)
    else:
        copy_limb('Hull',(.92,1,1))
        box(paint,(0,.56,-2.01),(2.59,3.25,.8),.23,taper=1.14)
        louvres(0,.56,-2.47,1.98,8)
        for a in (-1,1):
            x=a*1.89
            box(black,(x,2.02,2.34),(1.92,5.49,1.91),.27)
            box(steel,(x,2.04,2.45),(1.81,5.24,2.04),.17)
            box(paint,(x,4.49,2.4),(1.89,.56,2.04),.15)
            louvres(x,3.25,1.37,1.55,7)
            louvres(x,2.32,3.46,1.48,13,1)
            rod(black,(a*2.72,3.41,2.35),(a*3.19,2.59,1.16),.38)
            rod(steel,(a*3.19,2.59,1.16),(a*2.76,.24,1.23),.38)
    for s,a in [('L',-1),('R',1)]:
        if light:
            group('Arm'+s,baseOrigins['Arm'+s])
            cyl(steel,(-a*.42,0,0),1.66,2.07)
            box(black,(0,-1.19,0),(.96,2.58,1.02),.16)
            rod(chrome,(a*.43,-.21,-.47),(a*.49,-2.64,-.47),.27)
            cyl(steel,(0,-2.49,0),1.29,1.56)
            box(paint,(0,.51,0),(2.02,1.48,2.08),.26,(0,0,-a*15),.69)
            box(oxide,(a*.82,.02,0),(.5,.91,1.89),.12,(0,0,a*18))
        else:
            copy_limb('Arm'+s,(1.03 if heavy else .9,1,1.05 if heavy else .89))
            if heavy:
                box(black,(a*.64,.42,0),(3.86,2.94,4.05),.38,taper=.79)
                box(paint,(a*.72,.88,0),(4.09,3.18,4.21),.42,taper=.79,shift=-.51*a)
                box(oxide,(a*2.48,.32,0),(.62,1.92,3.52),.18,(0,0,a*17))
                warning(a*.84,-.03,-2.13,2.84)
                for z in (-1.39,1.39):cyl(steel,(a*2.81,.19,z),.43,.17,0,8)
                louvres(a*.89,.66,2.12,2.27,4,1)
            else:louvres(0,.62,-1.5,1.73,4)
        w=.62 if light else 1.29 if heavy else .79
        copy_limb('Thigh'+s,(w,1,w),[1,3] if light else [])
        if heavy:box(paint,(a*.47,-1.24,-1),(2.43,2.34,1.28),.29,taper=1.22)
        copy_limb('Shin'+s,(w,1,w),[3,8,10,12,13,14,15] if light else [])
        if heavy:
            box(paint,(0,-1.83,-1.81),(3.15,2.28,1.04),.27,taper=.89)
            warning(0,-1.61,-2.35,2.22)
        elif light:warning(0,-1.66,-.97,1.16)
        else:louvres(0,-1.81,-1.21,1.38,4)
        copy_limb('Boot'+s,(.74 if light else 1.29 if heavy else .93,1,.82 if light else 1.13 if heavy else 1.06))
def weapons(m,r):
    if m==1:
        for n in ['Drive','Ram']:copy_limb(n)
    else:
        copy_limb('Drive')
        if m==3:cyl(steel,(0,0,-4.78),1.06,3.35,2)
        group('Ram',baseOrigins['Ram'])
        if m!=3:cyl(steel,(0,0,2.98),1.06,5.42,2)
        if m==2:
            box(black,(0,0,0),(2.92,3.49,2.84),.35)
            box(paint,(0,.22,-.34),(3.63,3.11,2.56),.32,taper=.88)
            for y in (-1.57,1.68):
                box(steel,(0,y,-.43),(3.88,.68,2.88),.17)
                box(black,(0,y*1.19,-.43),(3.69,.27,2.7),.06)
            warning(0,.01,-1.65,2.77)
            for x in (-1.73,1.73):cyl(steel,(x,.14,-.43),1.38,.43)
        elif m==3:
            cyl(steel,(0,0,0),3.42,.47,0,20)
            cyl(black,(0,0,0),2.19,.59,0,16)
            cyl(oxide,(0,0,0),1.74,.72)
            cyl(chrome,(0,0,0),.93,.89,0,8)
            for j in range(12):
                t=2*pi*j/12
                box(chrome,(0,1.77*cos(t),1.77*sin(t)),(.44,.69,.68),.045,(j*30+12,0,0),.75)
        else:
            box(black,(0,0,.21),(1.92,1.87,3.53),.16)
            for x in (-.99,.99):
                box(paint,(x,0,.07),(.53,2.34,3.17),.14)
                cyl(chrome,(x,0,-1.61),.41,1.48,2)
            box(steel,(0,0,-2.23),(3.21,2.12,.89),.18)
            box(black,(0,0,-2.63),(3.07,1.91,.38),.1)
            warning(0,0,-2.84,2.61)
    if r==1:
        for n in ['Gun','Rotor']:copy_limb(n)
    else:
        copy_limb('Gun')
        group('Rotor',baseOrigins['Rotor'])
        if r==2:
            box(black,(0,0,-1.89),(1.79,1.77,4.8),.2)
            box(paint,(0,.25,-1.48),(2.15,1.94,3.58),.19,taper=.88)
            box(steel,(0,0,-4.08),(2.02,2.01,.93),.13)
            box(rubber,(0,0,-4.55),(1.39,1.39,.08),.05)
            for i in range(4):box(steel,(0,1.23,-2.65+i*.54),(1.53,.12,.23),.03)
        elif r==3:
            box(paint,(0,0,-1.36),(3.6,2.31,3.21),.29,taper=.88)
            for x in (-.82,.82):
                box(steel,(x,0,-2.83),(1.61,1.74,1.26),.14)
                box(rubber,(x,0,-3.49),(1.19,1.25,.12),.05)
            louvres(0,.04,.24,2.2,4,1)
        else:
            box(black,(0,0,-1.17),(2.98,2.84,3.26),.24)
            box(paint,(0,0,-1.37),(3.37,3.21,2.85),.29,taper=.95)
            for x in (-.72,.72):
                for y in (-.71,.71):
                    box(steel,(x,y,-2.82),(1.33,1.31,.59),.13)
                    box(rubber,(x,y,-3.12),(1.09,1.09,.12),.04)
                    box(amber,(x,y,-3.19),(.57,.57,.06),.02)
            for j in range(3):box(steel,(0,1.62,-2+j*.56),(2.23,.14,.23),.024)
