"""Eight hard-surface tools. All dimensions in the original wrist spaces.
Moving boundaries stay on Gun / Rotor and Drive / Ram. No new visual joints."""
def sleeve(stations,m,ends=None):
    # Each station is (Z, width, height, Y, corner, [X], [incoming finish]).
    rings=[]
    for z,w,h,y,f,*rest in stations:
        rings.append([(u,v,z) for u,v in blank(rest[0] if rest else 0,y,w,h,f,f*.86)])
    skin_loops(m,rings)
    piece=parts[limb][-1]
    piece.faces.ensure_lookup_table()
    for i,station in enumerate(stations[1:]):
        if len(station)>6:
            for j in range(8):piece.faces[8*i+j].material_index=station[6]
    if ends is not None:piece.faces[-1].material_index=ends

def turning(x,y,steps,n=12,cap=True):
    # Turned section, looking down -Z. The bore is a recess with a black stop.
    rings=[]
    for depth,radius,coat in steps:
        rings.append([(x+radius*cos(2*pi*(j+.5)/n),y+radius*sin(2*pi*(j+.5)/n),depth) for j in range(n)])
    skin_loops(steps[0][-1],rings,not cap)
    p=parts[limb][-1]
    p.faces.ensure_lookup_table()
    for i,station in enumerate(steps[1:]):
        for j in range(n):p.faces[n*i+j].material_index=station[-1]
    if cap:p.faces[-1].material_index=steps[-1][-1]

def pin(x,y,z,r=.082):
    # Captive hex bolt with recessed socket, one mesh.
    rings=[]
    for radius,depth in ((r,-.019),(.79*r,.067),(.39*r,.067),(.39*r,.046)):
        rings.append([(x+radius*cos(i*pi/3),y+depth,z+radius*sin(i*pi/3)) for i in range(6)])
    skin_loops(steel,rings)
    p=parts[limb][-1]
    p.faces.ensure_lookup_table()
    p.faces[-1].material_index=rubber

def saddle(x,y,z,w,d,ink,finish=steel,rise=.095,tilt=0):
    # Inset roof panel. +Z faces the pilot. Lettering is printed inside the
    # recess and inherits the garage's identification colour.
    p=blank(x,z,w,d,.137,.167,.982)
    levels=[(1,-.095,black),(1,.02,black),(.964,rise,finish),(.864,rise,finish),(.824,rise-.032,rubber)]
    rings=[[(x+(a-x)*t,y+v-(b-z)*t*tilt,z+(b-z)*t) for a,b in p] for t,v,_ in levels]
    skin_loops(black,rings)
    o=parts[limb][-1]
    o.faces.ensure_lookup_table()
    for k,step in enumerate(levels[1:]):
        for j in range(8):o.faces[k*8+j].material_index=step[2]
    o.faces[-1].material_index=ink

def pipe(x,y,z1,z2,r):
    # Share two collar seams with the piston instead of closing five solids.
    lo,hi=sorted((z1,z2))
    turning(x,y,[(hi+.098,r*1.41,steel),(hi-.074,r*1.41,steel),
        (hi-.115,r,black),(lo+.115,r,chrome),(lo+.074,r*1.41,black),
        (lo-.098,r*1.41,steel)],6 if r<.15 else 8)

def inspection(x,y,z,w,h,a,finish,insert=GRATE):
    # Fold in the lip to protect the stamped metal. Vent slots are baked
    # in the shared trim swatch, so no rods are needed for the grille.
    draw_die(blank(z,y,w,h,.201,.134,.927,.05),x*a,a,[
        (1,1,-.071,black),(1,1,.022,rubber),(.935,.909,.097,finish),
        (.805,.698,.097,finish),(.761,.64,.049,black)],insert,0)

def wrist(mid):
    select('Drive')
    sleeve([(.68,1.86,1.61,-.03,.26),(.38,2.38,2.21,-.01,.28),
        (-2.47,2.42,2.34,-.01,.23),(-2.81,2.18,2,0,.28,0,steel)],black)
    sleeve([(.44,1.94,.71,.92,.24),(.09,2.51,1.19,1.01,.31),
        (-2.21,2.61,1.19,1.01,.32),(-2.71,2.47,.91,.94,.23)],paint)
    saddle(0,1.604,-1.01,1.86,1.21,GRATE,oxide,.083)
    for a in (-1,1):
        inspection(1.21,-.291,-1.187,1.865,1.036,a,steel)
        for z in (-2.224,-.097):
            cyl(chrome,(a*1.226,-.299,z),.179,.102,0,6)
        rod(steel,(a*1.19,1.05,-.1),(a*1.22,1.04,-.62),.266,8)
        # Curved return line with a ferrule at each end. Avoid high arcs
        # across the pilot's view when guarding.
        hose(rubber,(a*1.23,1.041,-.45),(a*1.59,1.64,-.92),
             (a*1.48,1.31,-2.62),(a*.794,.81,-3.11),.097,7,6)
        pin(a*.927,1.595,-2.01)
    throat=-3.23 if mid==3 else -3.51
    turning(0,0,[(-2.39,1.254,steel),(-2.87,1.254,steel),(-2.94,1.13,chrome),
        (throat+.2,1.128,black),(throat+.15,.838,steel),(throat,.77,chrome),(throat,.564,rubber)],14)
    if mid!=3:cyl(chrome,(0,0,-3.84),1.24,1.06,2,12)
    if mid==3:
        # The blade spins inside a stationary pair of forked yokes with
        # a partial shroud, leaving the lower and front sectors clear.
        for a in (-1,1):
            outline=[(.09,-2.92),(.73,-3.23),(.566,-4.726),(.811,-5.36),
                (.421,-6.67),(-.398,-6.67),(-.687,-5.313),(-.436,-3.72)]
            draw_die([(z,y) for y,z in outline],a*.737,a,[(1,1,-.17,steel),(1,1,.071,oxide),(.903,.952,.179,paint)],paint,0)
            draw_die(blank(-5.813,.02,1.626,.503,.301,.35),a*.914,a,
                [(1,1,-.06,black),(1,1,.026,steel),(.949,.696,.031,steel)],rubber,0)
            rod(steel,(a*.643,.68,-3.49),(a*.518,1.85,-4.461),.203,8)
        rings=[]
        for j in range(9):
            t=-1.15+1.35*j/8
            rings.append([(x,r*cos(t),-5.4-r*sin(t)) for x,r in
                         [(-.768,2.201),(-.768,2.289),(-.623,2.425),(.623,2.425),(.768,2.289),(.768,2.201)]])
        skin_loops(paint,rings)
        saddle(0,2.394,-5.252,1.395,.874,18,steel,.071,.06)
        for j in range(3):
            t=.373+.156*j
            box(black,(0,2.424*cos(t),-5.4+2.424*sin(t)),(1.019,.093,.154),.027,(t*180/pi,0,0))
        for a in (-1,1):pin(a*.502,2.273,-4.687,.073)
    else:
        for a in (-1,1):pipe(a*.69,.43,-4.129,-2.465,.174)

def punch():
    sleeve([(1.467,2.18,1.93,0,.22),(1.152,2.842,2.426,0,.22),
        (-.802,2.93,2.41,0,.163),(-1.491,2.813,2.066,-.056,.128)],black)
    sleeve([(1.393,2.086,.667,1.031,.277,.12),(1.085,2.716,.923,1.175,.28,.113),
        (-.651,2.812,.971,1.161,.271,.031),(-1.265,2.712,.644,1.061,.177)],paint)
    saddle(.036,1.646,.17,1.799,1.067,16,steel,.092,.023)
    for a in (-1,1):
        pin(a*1.025+.066,1.621,.624,.108)
        pin(a*.976+.066,1.639,-.386,.094)
        cyl(steel,(a*1.39,.126,.489),1.153,.235,0,10)
        cyl(oxide,(a*1.546,.126,.489),.758,.106,0,8)
        cyl(black,(a*1.615,.126,.489),.429,.087,0,6)
    # Individually tapered finger forgings and a shared knuckle axle.
    cyl(steel,(0,1.103,-1.154),.429,2.886,0,10)
    for j in range(4):
        x=(j-1.5)*.712
        z=.078 if j in (0,3) else 0
        sleeve([(-.97,.656,1.531,.32,.16,x),(-1.359,.646,1.783,.378,.18,x),
            (-1.896+z,.639,1.511,.225,.156,x),(-2.01+z,.566,1.318,.224,.147,x,chrome)],steel,black)
        cyl(black,(x,1.137,-1.123),.534,.504,0,8)
        box(black,(x,-.709,-1.36),(.619,.89,1.08),.112)
        # Sacrificial carbide pads are separated by shock-absorber seams.
        for y in (-.151,.21,.571):box(steel,(x,y,-2.046+z),(.485,.242,.106),.022)
    sleeve([(.324,.546,.856,-.552,.23,-1.061),(-.08,.783,1.217,-.438,.248,-1.334),
        (-.938,.811,1.301,-.354,.227,-1.31),(-1.331,.661,1.077,-.412,.248,-1.108,black)],steel)

def hammer():
    sleeve([(1.422,2.59,2.726,.14,.206),(1.04,3.338,2.962,.111,.197),
            (-1.409,3.465,3.03,.11,.191),(-1.654,3.19,2.716,.076,.212)],paint)
    for a in (-1,1):
        # Split counterweight and two hardened striking shoes.
        y=.04+1.644*a
        box(black,(0,y,-.122),(3.48,.423,2.944),.113)
        box(steel,(0,y+.227*a,-.135),(3.778,.411,3.081),.126)
        for j in (-1,1):
            box(black,(j*1.538,y+.42*a,-.206),(.49,.176,2.472),.065)
        cyl(steel,(a*1.708,.232,-.06),1.489,.41,0,12)
        rim(chrome,(a*1.932,.232,-.06),.654,.452,.11,0,12)
        cyl(black,(a*1.995,.232,-.06),.663,.137,0,6)
    for j in range(7):
        box(black,((j-3)*.481,-2.057,-.161),(.386,.214,2.663),.062)
    saddle(0,2.116,.168,2.223,1.268,17,black,.123)
    saddle(0,2.113,-1.046,2.319,.664,TEETH,steel,.067)
    for a in (-1,1):
        rod(chrome,(a*1.316,2.134,-.817),(a*1.316,2.134,.994),.152,8)
        for z in (-.756,.975):pin(a*1.315,2.182,z,.114)

def cutter():
    # A single scalloped saw plate with asymmetric rake teeth. Holes are
    # formed by bridging the outer rim and hub at alternating segments.
    cyl(black,(0,0,0),1.342,.847,0,16)
    rim(steel,(0,0,0),1.64,1.264,.335,0,24,.052)
    for j in range(12):
        angle=2*pi*j/12
        def p(r,d):return (r*cos(angle+d),r*sin(angle+d))
        def cut(profile,w,m):
            q=[p(r,k) for r,k in profile]
            skin_loops(m,[[(a*w,y,z) for y,z in q] for a in (-1,1)])
        cut([(.561,-.046),(1.31,-.217),(1.367,-.028),(.617,.249)],.181,oxide)
        cut([(1.541,-.193),(1.925,-.095),(2.052,.194),(1.623,.142)],.224,steel)
        cut([(1.82,.034),(2.003,.052),(2.118,.217),(1.864,.199)],.259,chrome)
        for a in (-1,1):cyl(black,(a*.177,*p(1.452,-.093)),.172,.041,0,6)
    for a in (-1,1):
        cyl(oxide,(a*.316,0,0),1.42,.241,0,12)
        # Captured axle slides in the slot with the rotating blade.
        cyl(chrome,(a*.688,0,0),.41,.575,0,8)
        cyl(steel,(a*1.018,0,0),.913,.14,0,12)
        cyl(black,(a*1.116,0,0),.634,.088,0,8)
        cyl(chrome,(a*1.172,0,0),.389,.064,0,6)

def breaker():
    sleeve([(1.732,1.733,1.653,.026,.26),(1.255,2.282,1.835,.028,.24),
        (-1.306,2.306,1.977,.017,.217),(-1.79,2.147,1.817,.061,.184)],black)
    for a in (-1,1):
        x=a*.995
        sleeve([(1.429,.57,1.934,.086,.224,x),(.91,.691,2.354,.09,.27,x),
             (-1.06,.697,2.413,.07,.27,x),(-1.591,.568,1.889,.022,.19,x)],paint)
        pipe(x,.078,-2.326,-1.262,.219)
        pipe(a*.536,1.131,-1.786,1.064,.144)
        inspection(1.347,.046,-.149,1.966,1.321,a,oxide,black)
        pipe(a*1.456,.089,-.706,.4,.139)
        for z in (.699,-1.011):
            cyl(steel,(a*1.366,.846,z),.185,.133,0,6)
        for z in (.767,-.995):pin(x,1.286,z,.095)
    saddle(0,1.28,-.181,1.994,.993,19,oxide,.166)
    sleeve([(-1.788,2.662,1.834,0,.131),(-1.99,2.986,2.164,0,.126),
        (-2.491,2.986,2.164,0,.126),(-2.656,2.926,1.947,0,.122,0,black),
        (-2.84,2.711,1.71,0,.151,0,steel)],steel,black)
    saddle(0,1.063,-2.263,2.227,.729,TEETH,black,.096)

def primary(mid):
    wrist(mid)
    select('Ram')
    if mid!=3:cyl(steel,(0,0,2.98),1.06,5.42,2)
    (punch,hammer,cutter,breaker)[mid-1]()

def receiver(rid):
    select('Gun')
    sleeve([(.723,1.99,1.947,.04,.315),(.411,2.375,2.338,.028,.276),
        (-2.536,2.568,2.447,0,.25),(-2.969,2.489,2.287,0,.23)],black)
    # Flexible link boxes on the inner edge face the pilot.
    sleeve([(.296,1.852,.769,.9,.224),(-.158,2.432,1.062,1.041,.24),
        (-2.515,2.643,1.157,1.011,.264),(-2.948,2.55,.924,1.026,.2)],paint)
    saddle(0,1.57,-1.158,1.748,1.189,GRATE,steel,.107,.013)
    for a in (-1,1):
        box(steel,(1.211*a,.003,-1.178),(.51,1.286,2.536),.159)
        inspection(1.303,1.004,-1.415,1.642,.577,a,oxide)
        pipe(.855*a,1.555,-2.428,-.319,.062)
        if a>0:
            if rid==1:
                for i in range(6):
                    z=-2.13+.351*i
                    cyl(steel,(1.47,.244,z),.281,.919,1,8)
                    cyl(oxide,(1.47,.634,z),.29,.167,1,8)
            else:
                hose(black,(1.28,.224,-.356),(1.956,.62,-.834),(1.753,.843,-2.365),(1.09,.84,-2.784),.125,6)
                for z in (-.647,-1.212,-1.777):cyl(chrome,(1.471,-.183,z),.224,.14,0,6)
        else:
            box(oxide,(a*1.431,-.021,-1.243),(.368,1.489,2.139),.126)
            cyl(black,(a*1.63,.116,-1.18),.932,.099,0,12)
            cyl(chrome,(a*1.695,.116,-1.18),.511,.103,0,6)
    turning(0,0,[(-2.37,1.19,black),(-2.54,1.37,steel),(-2.998,1.37,black),
           (-3.097,1.311,chrome),(-3.163,1.175,steel)],16)
    if rid==1:
        # The serial bridge is on the stationary shell above the spun cluster.
        sleeve([(-2.087,1.568,.551,1.271,.18),(-2.728,1.745,.681,1.398,.19),
            (-3.566,1.806,.404,1.309,.18,.137),(-5.061,1.806,.331,1.262,.24,.137),
            (-5.242,1.361,.199,1.17,.217,.116,steel)],paint)
        saddle(.173,1.488,-4.44,1.568,1.151,20,black,.114,-.054)
        for a in (-1,1):pin(a*.593+.073,1.627,-3.092)
    else:
        for j in (-1,1):pin(j*.56,1.55,-2.526,.1)

def gatling():
    # Ribbed spacer, six fluted tubes and a turned lip per bore. Keep
    # the ring clear of the stationary serial bridge.
    cyl(black,(0,0,-.206),2.135,.482,2,16)
    cyl(steel,(0,0,-.49),2.019,.151,2,16)
    for i in range(6):
        t=2*pi*i/6
        x,y=.648*sin(t),.648*cos(t)
        turning(x,y,[(-.46,.256,steel),(-.817,.254,black),(-.853,.218,chrome),
            (-3.942,.218,steel),(-3.969,.272,black),(-4.185,.272,steel),(-4.25,.23,chrome),
            (-4.25,.164,chrome),(-4.023,.156,rubber)],9)
        cyl(black,(x,y,-2.844),.495,.163,2,9)
    for z in (-2.399,-3.68):
        cyl(black,(0,0,z),1.962,.312,2,16)
        cyl(steel,(0,0,z-.111),2.008,.109,2,16)
        for a in range(6):
            t=(a+.5)*pi/3
            cyl(chrome,(.817*sin(t),.817*cos(t),z-.177),.139,.095,2,6)
    cyl(steel,(0,0,-3.926),.568,.216,2,8)
    cyl(black,(0,0,-4.063),.315,.095,2,6)

def heavy_cannon():
    sleeve([(.248,2.164,2.097,.099,.285),(-.011,2.316,2.289,.099,.25),
            (-1.891,2.227,2.144,.112,.22),(-2.366,1.836,1.926,.095,.276)],paint)
    # Three cartridge windows in the upper breech, plus two recoil slides.
    saddle(.166,1.214,-1.341,1.777,1.104,21,black,.114,-.032)
    for x in (-.394,0,.394):
        box(black,(x,1.242,-.178),(.292,.077,.389),.024)
        box(amber,(x,1.287,-.183),(.161,.025,.273),.008)
    turning(0,0,[(-1.932,.951,black),(-2.281,1.051,steel),(-2.543,.823,black),
        (-3.44,.826,chrome),(-3.505,.94,steel),(-3.663,1.081,black),(-4.425,1.081,steel),
        (-4.59,.938,chrome),(-4.59,.623,black),(-4.496,.497,steel),(-3.757,.484,rubber)],14)
    for a in (-1,1):
        pipe(a*.916,.708,-3.852,-1.825,.141)
        box(oxide,(a*1.047,.022,-1.072),(.391,1.016,1.619),.116)
        cyl(steel,(a*1.239,.058,-.919),.676,.168,0,8)
        cyl(black,(a*1.345,.058,-.919),.339,.078,0,6)
    for i in range(3):
        cyl(black,(0,0,-2.647-.28*i),1.757,.101,2,12)
    saddle(0,1.002,-3.998,1.109,.648,GRATE,black,.091)

def twin():
    # Two individual receivers joined by a narrow centre rail.
    sleeve([(.317,2.591,1.836,.063,.24),(-.217,3.042,2.098,.028,.227),
        (-1.807,3.046,2.097,.023,.216),(-2.34,2.862,1.781,.043,.236)],black)
    for a in (-1,1):
        x=.85*a
        sleeve([(.176,1.259,1.938,.012,.257,x),(-.257,1.643,2.29,.078,.256,x),
            (-2.003,1.687,2.249,.081,.183,x),(-2.516,1.459,1.754,.081,.247,x)],paint)
        turning(x,0,[(-2.056,.743,steel),(-2.666,.817,black),(-3.121,.817,steel),
            (-3.21,.756,black),(-3.467,.796,steel),(-3.55,.732,chrome),(-3.55,.55,steel),
            (-3.413,.519,black),(-2.757,.519,rubber)],14)
        pipe(x+a*.407,1.161,-1.885,-.44,.121)
        cyl(steel,(x,-.969,-1.363),.721,2.837,2,10)
        for i in range(3):
            z=-.347-i*.534
            cyl(oxide,(a*1.646,.226,z),.382,.914,1,8)
            cyl(chrome,(a*1.646,.652,z),.408,.158,1,8)
    box(steel,(0,1.027,-1.137),(1.973,.515,1.239),.107)
    saddle(.165,1.277,-1.201,1.841,1.134,22,oxide,.107)
    pipe(0,.846,-2.743,-1.512,.179)

def salvo():
    sleeve([(.331,2.552,2.501,.0,.195),(-.056,3.077,2.993,.0,.158),
        (-2.366,3.078,2.993,.0,.127),(-2.642,2.904,2.761,.0,.14)],black)
    for a in (-1,1):
        box(paint,(a*1.478,.011,-1.387),(.482,2.617,2.664),.168)
        inspection(1.721,.227,-1.357,1.992,1.364,a,steel)
        for z in (-.531,-2.171):
            cyl(steel,(a*1.726,-.74,z),.357,.147,0,8)
            cyl(black,(a*1.811,-.74,z),.196,.06,0,6)
        for y in (-.747,.747):
            # Four isolated tubes with recessed warhead caps.
            turning(a*.75,y,[(-2.133,.692,steel),(-2.889,.714,steel),(-2.951,.711,chrome),
                (-3.155,.694,black),(-3.23,.626,steel),(-3.23,.528,chrome),
                (-2.991,.507,rubber),(-2.991,.421,black),(-3.135,.319,oxide),(-3.155,.209,amber)],12)
        plate=blank(-1.069,1.367,3.089,.707,.173,.145)
        draw_die(plate,a*.819,a,[(1,1,-.763,steel),(.901,.936,.612,paint),(.782,.77,.719,oxide)],paint,0)
        for j in range(2):
            x=a*(1.084+j*.243)
            box(black,(x,1.712,-1.311),(.211,.112,.749),.047)
            box(amber,(x,1.772,-1.311),(.124,.054,.524),.011)
        pin(a*1.171,1.706,-.538)
    box(steel,(.146,1.467,-1.21),(1.906,.556,1.582),.113)
    saddle(.189,1.748,-1.206,1.765,1.262,23,black,.112)
    saddle(0,1.648,-2.329,1.783,.562,TEETH,steel,.081)

def arsenal(mid,rid):
    # Keep the simple models as the existing BASIC fallback. All precision
    # work below goes into the four original wrist spaces of the detailed rig.
    for n in ('Drive','Ram','Gun','Rotor'):
        for mesh in parts[n]:mesh.free()
        parts[n]=[]
    primary(mid)
    receiver(rid)
    select('Rotor')
    (gatling,heavy_cannon,twin,salvo)[rid-1]()
