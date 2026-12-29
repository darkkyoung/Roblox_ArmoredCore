# Machine fittings in local coordinates, matching the enamel atlas.
def ship_fittings():
    group('Clamp',(0,0,0))
    box(steel,(0,0,0),(2.65,2.45,3.3),.25)
    box(paint,(0,.95,0),(3,.9,3.65),.16)
    for s in (-1,1):
        box(black,(s*1.22,0,-.25),(.55,1.95,3.45),.12)
        cyl(chrome,(s*1.36,0,-1.15),1.24,.8,0)
        box(steel,(s*1.45,0,-2.34),(.65,1.28,2.54),.09,(0,-s*15,0))
        box(black,(s*1.34,0,-4),(.66,1,1.85),.08,(0,s*33,0))
        box(chrome,(s*.86,0,-4.65),(.61,.85,.42),.045)
    group('EscapePod',(18,0,0))
    box(black,(0,.38,0),(23,.76,20),.3)
    box(steel,(0,10,-8),(21,20,4),.9)
    box(paint,(0,20,0),(20,3.4,18),1.2,taper=.85)
    for s in (-1,1):
        box(black,(s*9.6,10,0),(3.4,19,19),.64)
        box(paint,(s*10.15,10,1),(3.1,16,18),.65)
        box(steel,(s*8.5,9,9.5),(1.65,18,1.36),.3)
        box(paint,(s*8,18,9.6),(4,6,2),.43,(0,0,s*39))
        for y in (2,5,11,15):
            box(black,(s*10.55,y,10),(2.65,1.7,1.2),.16)
            box(chrome,(s*10.55,y,10.56),(2.1,.3,.22),.04)
        cyl(steel,(s*11,5,-3),3,9,1)
        cyl(black,(s*11,.7,-3),3.5,1.2,1)
        for i in range(6):box(steel,(s*7.8,3+i*2.2,-1),(1.15,.67,13),.1)
    group('Freight',(32,0,0))
    box(steel,(0,0,0),(13.8,10,15.7),.38)
    for s in (-1,1):
        for t in (-1,1):
            box(oxide,(s*6.65,0,t*7.55),(.95,10.6,.95),.1)
            box(black,(0,t*4.65,s*7.8),(13.35,1,.55),.07)
            box(black,(s*6.83,t*4.65,0),(.65,1,15.55),.07)
        for i in range(8):
            box(black,(-5.14+i*1.46,0,s*7.83),(.48,8.26,.45),.045)
            box(black,(s*6.84,0,-6+i*1.7),(.48,8.26,.45),.045)
        for i in range(7):box(amber,(-5+i*1.68,3.55,s*8.09),(.94,1.14,.2),.03,(0,0,24))
    # Flight suit, fingertips are separately articulated in PilotArms.
    group('Gauntlet',(0,0,3))
    box(rubber,(0,0,0),(.51,.258,.5),.084,taper=.94)
    box(black,(0,.096,-.055),(.47,.124,.373),.052)
    box(oxide,(0,.158,-.045),(.436,.064,.31),.034,taper=.82)
    box(steel,(0,.193,-.07),(.333,.035,.185),.014)
    for j in (-1,1):
        box(ivory,(j*.052,.211,-.063),(.04,.012,.14),.003,(0,25,0))
        box(black,(j*.224,.052,.117),(.06,.105,.135),.015)
    for i in range(4):
        box(steel,(-.172+i*.114,.112,-.209),(.095,.13,.15),.023,(9,0,0))
    group('Bracer',(1,0,3))
    # Unit length along -Z, origin halfway from the elbow to the wrist.
    cyl(rubber,(0,0,0),.58,.995,2)
    for i in range(4):cyl(black,(0,0,.26+i*.058),.635,.038,2)
    box(steel,(0,.16,-.04),(.484,.257,.61),.065,(-4,0,0),.8)
    box(paint,(0,.293,-.056),(.386,.095,.48),.036,(-4,0,0),.85)
    box(black,(0,.346,-.108),(.294,.038,.21),.015)
    for j in (-1,1):
        box(amber,(j*.063,.37,-.098),(.087,.021,.122),.006)
    cyl(oxide,(0,0,-.372),.62,.131,2)
    cyl(chrome,(0,0,-.43),.63,.028,2)
    # Forge bulk carrier. Cargo modules hang between a spine and twin rails.
    group('Freighter',(0,0,9))
    box(steel,(0,.15,0),(12.7,1.01,2.26),.25,taper=.91)
    box(black,(-.51,-.35,0),(12.16,.7,1.93),.12)
    box(steel,(-5.54,.19,0),(2.84,1.94,3.08),.31,taper=.73,shift=.27)
    box(ivory,(-6.58,.12,0),(.83,.95,2.66),.16)
    box(black,(-6.84,.28,0),(.48,.31,2.36),.09)
    box(chrome,(-4.85,1.14,0),(2.21,.47,1.91),.1,taper=.74)
    box(steel,(3.78,1.05,0),(1.6,1.5,1.02),.19,taper=.59)
    box(black,(3.63,1.87,0),(1.99,.43,1.67),.08,taper=1.12)
    box(chrome,(3.56,2.14,0),(2.25,.22,1.84),.062)
    for i in range(3):
        cyl(steel,(3.2+i*.44,2.45,0),.068,.75+i*.25,1,7)
    for j in (-1,1):
        box(black,(.51,.29,j*1.11),(10.88,.44,.36),.058)
        box(oxide,(-5.51,.32,j*1.54),(1.34,1.16,.23),.092)
        box(ivory,(-5.66,.24,j*1.68),(.19,.94,.06),.014,(0,0,-13))
        for i in range(7):
            x=-3.71+i*1.24
            box(steel,(x,-.07,j*1.12),(1.16,1.44,.94),.13)
            box(paint if i in (0,3,6) else chrome,(x,-.09,j*1.54),(1,.99,.23),.084)
            box(black,(x,-.24,j*1.663),(.76,.37,.04),.013)
            box(steel,(x,-.77,j*.83),(.99,.5,1.28),.11)
            box(black,(x,-1.017,j*.83),(.82,.054,.88),.017)
            rod(black,(x-.48,.66,j*1.2),(x+.45,.85,j*.42),.12,6)
        box(oxide,(5.23,.1,j*1.81),(2.4,.68,1.32),.12,(0,15*j,0))
        for h in (-.46,.65):
            cyl(steel,(5.77,h,j*1.16),1.13,2.54)
            cyl(black,(6.42,h,j*1.16),1.26,.48)
            cyl(chrome,(6.89,h,j*1.16),1.05,.68)
            cyl(rubber,(7.21,h,j*1.16),.96,.28)
    for i in range(5):
        box(black,(-3.36+i*1.24,.76,0),(1.12,.24,1.4),.062)
        for j in range(3):box(steel,(-3.68+i*1.24+.3*j,.89,0),(.18,.1,1.16),.03)
