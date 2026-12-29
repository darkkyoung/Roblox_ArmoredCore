"""Formed plate work on the Forge family. All geometry is local to the
original rigid joint. Inset faces carry the factory paint in their UVs."""
def blank(x,y,w,h,top=.16,bottom=.14,waist=1,lean=0):
    a=w*.5;b=h*.5
    dx=top*min(w,h);dy=bottom*min(w,h)
    return [(x-a+dx+lean,y+b),(x+a-dx+lean,y+b),
        (x+a+lean,y+b-dx),(x+a*waist,y-b+dy),(x+a*waist-dy,y-b),
        (x-a*waist+dy,y-b),(x-a*waist,y-b+dy),(x-a+lean,y+b-dx)]

def draw_die(outline,z,sign,passes,face,axis=2):
    """Loft a closed casting. Each ring changes depth, width and finish.
    A reverse step folds the lip back into the part and seats the face."""
    cx,cy=np.mean(np.array(outline),axis=0)
    n=len(outline)
    loops=[]
    for sx,sy,d,m in passes:
        coords=[((x-cx)*sx+cx,(y-cy)*sy+cy,z+sign*d) for x,y in outline]
        loops.append(coords if axis==2 else [(d,y,x) for x,y,d in coords])
    skin_loops(passes[0][-1],loops)
    part=parts[limb][-1]
    part.faces.ensure_lookup_table()
    for idx,ring in enumerate(passes[1:]):
        for j in range(n):part.faces[idx*n+j].material_index=ring[-1]
    end=part.faces[-1]
    assert len(end.verts)==n
    end.material_index=face

def panel(outline,z,sign=1,finish=paint,mark=None,depth=1,axis=2):
    # Black joint seal, chamfer, painted top return and recessed centre.
    draw_die(outline,z,sign,[(1,1,-.074,black),(1,1,.035*depth,rubber),
        (.947,.944,.077*depth,steel),(.917,.898,.153*depth,finish),
        (.824,.802,.153*depth,finish),(.772,.736,.103*depth,oxide if finish==paint else black)],
        finish if mark is None else mark,axis)

def captive(x,y,z,sign,diam=.137):
    cyl(rubber,(x,y,z),diam*1.51,.063,2,8)
    cyl(chrome,(x,y,z+sign*.035),diam,.073,2,6)
    cyl(black,(x,y,z+sign*.075),diam*.52,.011,2,6)

def socket(x,y,z,sign,r):
    # Folded circular receiver with an octagonal boss and a deep hex socket.
    def disk(m,radius,d,length,n):
        cyl(m,(x,y,z+sign*d),r*2*radius,length,2,n)
    disk(rubber,1,.041,.17,16)
    rim(steel,(x,y,z+sign*.142),r,r*.74,.152,2,16,.04)
    disk(black,.716,.127,.093,12)
    disk(chrome,.507,.169,.122,8)
    disk(rubber,.267,.233,.022,6)
    for i in range(4):
        t=pi*(i*.5+.25)
        cyl(black,(x+cos(t)*r*.86,y+sin(t)*r*.86,z+.22*sign),r*.138,.023,2,6)

def shoulder(code,side):
    # The stamped corners follow the slope of the existing shoulder forging.
    # Avoid copying the same face onto all four sides of a frame.
    select('Arm'+('R' if side==1 else 'L'))
    x,y,w,h,d={
        'L03':(-.045,.51,1.77,1.15,1.044),
        'D07':(-.106,.786,2.37,1.583,1.659),
        'H09':(.584,.983,3.439,2.414,2.125),
        'S14':(-.123,.75,2.16,1.568,1.48),
    }[code]
    heavy=code=='H09'
    light=code=='L03'
    x*=side
    for sign in (-1,1):
        number=side==-sign
        # Forward and aft covers sit directly against the bevel of the main skin.
        p=blank(x,y,w,h,.23 if heavy else .19,.112,1.06,-.116*w*side)
        # Keep the support frame's forward radiator exposed.
        if code=='S14' and sign==-1 and not number:continue
        if heavy and sign==1 and not number:
            # Leave one face open for the heat exchanger.
            for j in [-1,1]:captive(x+1.376*j,y,2.144,1,.188)
            continue
        if number:
            panel(p,sign*d,sign,paint,FLEET[code],1.14)
        else:
            # A mechanical attachment point, sunk in a faceted pad.
            panel(p,sign*d,sign,paint)
            socket(x-.042*w*side,y,sign*(d+.142),sign,h*.313)
        if not light:
            for j in (-1,1):captive(x+j*.37*w-side*.029*w,y-h*.23,sign*(d+.131),sign,.125 if not heavy else .182)
        if heavy:
            # A split skirt extends below the guard, with a central service catch.
            q=blank(x,-.207,3.31,.56,.19,.28,.91)
            draw_die(q,sign*2.09,sign,[(1,1,-.24,black),(1,1,.079,black),(.92,.78,.18,steel)],black)
            panel(blank(x,-.184,.86,.537),sign*2.271,sign,steel,LOCK,.66)
    # Slotted keeper under the cowl and a curved elbow guard on the rear.
    if light:
        # Narrow forged links protect the back of SWIFT's exposed elbow.
        p=blank(.042*side,-1.95,1.086,2.094,.23,.24,.881)
        draw_die(p,.536,1,[(1,1,-.219,black),(1,1,.157,steel),
            (.942,.903,.543,steel),(.804,.793,.661,black),(.728,.714,.595,oxide)],oxide)
        socket(.042*side,-2.234,1.173,1,.337)
        captive(.042*side,-1.525,1.157,1,.13)
    else:
        if not heavy:
            q=blank(.013*side,-.136,1.48,.335,.195,.246,.972)
            for sign in (-1,1):
                draw_die(q,sign*(d-.048),sign,[(1,1,-.195,black),(1,1,.059,steel),(.836,.741,.085,black)],rubber)
                cyl(steel,(.04*side,-.136,sign*(d+.064)),.137,.864,0,10)
                for j in (-1,1):cyl(chrome,(.04*side+j*.383,-.136,sign*(d+.064)),.193,.118,0,8)
        zrim=1.004 if heavy else .86 if code=='S14' else .931
        q=blank(.127*side,-1.735,1.276,1.728,.191,.271,.828)
        draw_die(q,zrim,1,[(1,1,-.379,steel),(1,1,.052,black),(.815,.927,.211,steel),
                          (.732,.807,.224,steel),(.64,.719,.151,black)],oxide)
        for ypin in (-2.131,-1.333):captive(.132*side,ypin,zrim+.163,1,.153)
    # Outer impact cheek, mitred around the top of the deltoid.
    reach={'L03':1.138,'D07':1.561,'H09':2.88,'S14':1.412}[code]
    size={'L03':1.41,'D07':2.15,'H09':3.07,'S14':1.93}[code]
    yy=.39 if heavy else .135
    profile=blank(0,yy,size,1.94 if heavy else 1.12 if not light else .853,.25,.24,.8)
    draw_die(profile,side*reach,side,[(1,1,-.46,black),(1,1,.048,oxide),(.907,.87,.201,paint),(.72,.683,.209,paint),(.64,.6,.136,black)],steel,0)
    for j in (-1,1):
        cyl(black,(side*(reach+.149),yy,size*.205*j),size*.156,.042,0,10)
        cyl(chrome,(side*(reach+.196),yy,size*.205*j),size*.101,.075,0,6)

def breastplate(code):
    select('Hull')
    if code=='S14':
        # Keep the front grille of the support frame intact. Bolt the stamp to
        # the crossover at the base of the radiator rather than blocking it.
        p=blank(0,-.915,2.08,1.184,.14,.24,.793)
        panel(p,-2.528,-1,paint,ANVIL)
        for a in (-1,1):
            x=a*1.89
            # Break the long boxy stack into protective vertical shells and toe rings.
            for sign in (1,-1):
                panel(blank(x,4.387,1.54,.648,.19,.16,.88),3.483 if sign>0 else 1.329,sign,steel,LOCK if sign==1 else None,.784)
            for yy in (1.459,3.657):
                cyl(steel,(a*2.884,yy,2.35),.548,.148,0,8)
                cyl(black,(a*2.962,yy,2.35),.325,.073,0,6)
    else:
        if code=='L03':
            p=[(-1.157,1.813),(1.157,1.813),(1.593,1.394),(1.083,.458),(.55,.071),
               (-.55,.071),(-1.083,.458),(-1.593,1.394)]
            z=-1.875
        elif code=='H09':
            p=[(-1.61,2.03),(1.61,2.03),(2.26,1.508),(1.758,.587),(.87,.227),
               (-.87,.227),(-1.758,.587),(-2.26,1.508)]
            z=-3.065
        else:
            p=[(-1.244,1.819),(1.244,1.819),(1.619,1.501),(1.448,.363),
               (.892,-.012),(-.892,-.012),(-1.448,.363),(-1.619,1.501)]
            z=-2.206
        # Cast surround with a sunken, enamelled insignia across the centre.
        draw_die(p,z,-1,[(1,1,-.207,black),(1,1,.035,rubber),(.94,.935,.112,steel),
            (.912,.884,.223,paint),(.757,.811,.252,paint),(.73,.769,.207,oxide),
            (.683,.719,.21,paint)],ANVIL)
        for a in (-1,1):
            if code=='D07':
                captive(a*1.244,1.312,z-.232,-1)
                socket(a*2.168,1.004,-1.993,-1,.307)
            elif code=='H09':
                socket(a*1.69,1.305,z-.216,-1,.245)
                for j in (-1,1):
                    rod(black,(a*2.23,.477+j*.108,-2.503),(a*2.96,.773+j*.108,-1.721),.19,8)
            else:captive(a*1.11,1.23,z-.209,-1,.116)
    # Rear pressure hatch above the fan. Central lock with amber status lens.
    if code!='L03':
        z=2.664 if code=='H09' else 2.365
        w=1.68 if code=='S14' else 2.632 if code=='H09' else 2.22
        p=blank(0,1.28,w,1.261,.214,.3,.853)
        panel(p,z,1,paint)
        p=blank(0,1.283,w*.615,.638,.29,.19,.922)
        draw_die(p,z+.124,1,[(1,1,-.07,black),(1,1,.047,steel),(.893,.75,.116,black),(.847,.63,.085,rubber)],rubber)
        cyl(steel,(0,1.28,z+.258),.241,w*.41,0,10)
        cyl(amber,(0,1.28,z+.258),.259,w*.183,0,10)
        for a in (-1,1):
            cyl(black,(a*w*.205,1.28,z+.258),.291,.126,0,8)
            if code!='S14':captive(a*w*.36,1.491,z+.129,1,.105)
    else:
        for a in (-1,1):
            socket(a*1.621,1.32,1.781,1,.279)

def helmet(code):
    select('Head')
    # The guard returns underneath the eye slit. Leave both optics clear.
    for a in (-1,1):
        p=[(a*x,y) for x,y in [(.47,-.151),(.963,-.045),(.888,-.502),(.558,-.64),(.358,-.49)]]
        stamp(steel,p,-.87,-1.197,.067)
        cyl(rubber,(a*.697,-.305,-1.2),.13,.043,2,6)
        rod(black,(a*.904,.362,.947),(a*.626,.352,1.138),.166,8)
    p=blank(0,-.327,.838,.498,.13,.25,.82)
    panel(p,-1.099,-1,black,depth=.8)
    for j in range(3):
        cyl(steel,((j-1)*.184,-.337,-1.217),.114,.103,2,8)
        cyl(rubber,((j-1)*.184,-.337,-1.276),.066,.022,2,6)
    # A single rear access flap reads differently from the twin forward optics.
    q=blank(0,.037,1.69,.688,.145,.197,.887)
    draw_die(q,.995,1,[(1,1,-.121,black),(1,1,.014,black),(.861,.803,.135,steel),(.782,.718,.068,black)],black)
    for i in (-1,1):
        cyl(steel,(i*.404,.039,1.093),.248,.067,2,8)
        cyl(black,(i*.404,.039,1.147),.163,.05,2,6)
    if code!='H09':
        crown=[(-1.108,.512),(-.7,.87),(.7,.87),(1.108,.512),(.952,.428),(-.952,.428)]
        stamp(paint,crown,-.931,-1.268,.091)

def leg_plate(code,side):
    select('Shin'+('L' if side<0 else 'R'))
    # Wrap the knee and leave a space for the moving shin below it.
    w,z={'D07':(1.83,1.482),'H09':(2.714,2.336),'L03':(1.18,.933),'S14':(1.496,1.203)}[code]
    knee=blank(0,-.013,w*.826,1.103,.234,.292,.83)
    face=-w*.66 if code!='H09' else -1.627
    if code=='L03':face=-.619
    panel(knee,face,-1,steel,depth=1.132)
    if code!='S14':
        y=-1.897
        p=blank(0,y,w,1.945 if code=='H09' else 1.645,.173,.281,.863)
        panel(p,-z,-1,paint)
        # Two opposed latches on a dark backing instead of protruding stripes.
        for j in (-1,1):
            x=.267*w*j
            p=blank(x,y,.213*w,.866,.31,.282,.904)
            draw_die(p,-z-.108,-1,[(1,1,-.103,black),(1,1,.046,rubber),(.759,.859,.134,steel)],steel)
            cyl(black,(x,y-.189,-z-.26),.127,.083,2,6)
        if code=='H09':
            panel(blank(0,y,.876,.63),-z-.137,-1,black,LOCK,.86)
        else:
            cyl(steel,(0,y+.173,-z-.13),.144,w*.253,0,8)
    else:
        for j in (-1,1):captive(j*.541,-2.548,-1.188,-1,.146)

def tool_armor(code,mid):
    breastplate(code)
    helmet(code)
    for side in [-1,1]:
        shoulder(code,side)
        leg_plate(code,side)
    select('Ram')
    if mid==2:
        panel(blank(0,0,3.062,1.826,.242,.254,.913),-1.654,-1,oxide)
        for j in (-1,1):socket(j*.901,0,-1.794,-1,.341)
        panel(blank(0,0,1.002,.835),-1.796,-1,steel,LOCK)
    elif mid==4:
        # Striker is one broad, tempered face enclosed by two hardened jaws.
        draw_die(blank(0,0,3.081,1.943,.233,.216),-2.828,-1,
            [(1,1,-.269,black),(1,1,.051,black),(.914,.873,.173,steel),(.843,.787,.128,rubber)],black)
        for j in (-1,1):
            p=blank(j*.683,0,1.133,1.452,.191,.265,.89)
            draw_die(p,-2.961,-1,[(1,1,-.156,oxide),(1,1,.073,steel),(.821,.833,.194,chrome)],steel)
            for y in (-.329,.329):captive(j*.683,y,-3.16,-1,.135)
