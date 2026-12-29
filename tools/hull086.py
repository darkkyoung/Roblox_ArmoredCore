"""Cargo 07. A damage library in deck-space studs. +Z faces the pressurized
side of the ship. All pieces in one group travel as a single rigid mesh."""
def casing(m,p,size,angle=0):
    box(m,p,size,0,(0,0,angle))

def fascia(x,y,z,w,h,ink,coat=black):
    draw_die(blank(x,y,w,h,.19,.15),z,1,
        [(1,1,-.085,coat),(.952,.901,.047,coat)],ink,2)

def mark(x,y,z,w,h,ink):
    # Repeated markings only need one quad. All face the pressurised side.
    solid(ink,[(x+w*a,y+h*b,z) for a,b in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]],[[0,1,2,3]])
    p=parts[limb][-1]
    p.normal_update()
    if next(iter(p.faces)).normal.z<0: bmesh.ops.reverse_faces(p,faces=list(p.faces))

def seal():
    group('Seal',(0,0,0))
    # Cold launch tube. A rubber seal and two closing leaves with emergency
    # release, four lugs, stand-off rails and narrow inspection slots.
    casing(rubber,(0,0,-.298),(15,16,.925))
    for side in (-1,1):
        p=side*3.51
        stamp(steel,blank(p,0,6.88,15.625,.159,.184),.088,.456,.126)
        stamp(black,blank(p,.231,5.62,11.21,.242,.257),.438,.54)
        stamp(steel,blank(p,.54,5.026,9.615,.26,.29),.528,.612)
        casing(black,(side*6.54,0,.57),(.91,15.22,.48))
        for y in [-4.85,4.85]:
            casing(oxide,(side*6.54,y,.762),(1.91,1.37,.623))
            cyl(chrome,(side*6.53,y,1.1),.561,.161,2,6)
        casing(rubber,(p,3.664,.673),(3.87,1.166,.20))
        casing(chrome,(p,3.372,.783),(3.535,.131,.088))
        mark(p,-6.519,.485,4.668,.837,GRATE)
    stamp(black,blank(0,.173,9.22,2.142,.24,.18),.599,.958)
    mark(0,.174,.975,8.41,1.171,TEETH)
    for x in [-.664,.664]:casing(chrome,(x,-2.482,.691),(.207,2.39,.243))
    cyl(black,(0,-2.74,.774),1.71,.56,2,10)
    cyl(oxide,(0,-2.74,1.095),1.242,.248,2,8)
    casing(steel,(0,-2.74,1.266),(.94,.274,.163),17)

def frame(cut=False):
    group('Breach' if cut else 'Bulkhead',(0,0,0))
    # The straight wall repeats around the hull. Reserve small fittings
    # for the lower edge at pilot eye level, away from the lamp bloom.
    for j in (-1,1):
        casing(black,(0,16+13.94*j,.03),(40,4.24,1.48))
        x=j*18.54
        stamp(black,blank(x,16,2.78,31.9,.3,.29),-.64,1.55,.17)
        casing(steel,(x,12.7,1.574),(1.54,21.35,.24))
        casing(oxide,(x,5.2,1.71),(1.88,1.12,.24))
        casing(steel,(x-j*.708,23.79,1.041),(1.1,8,.98),-j*22)
        mark(x,6.41,1.765,1.13,1.02,TEETH)
    casing(steel,(0,2,.92),(34.61,1.64,.47))
    casing(black,(0,3.35,.36),(34.71,1.634,1.22))
    casing(steel,(0,26,.153),(34.83,4.44,1.426))
    casing(black,(0,23.672,.133),(34.471,1.044,1.584))
    if not cut:
        casing(black,(0,13.57,.01),(34.79,19.482,1.438))
        for j in (-1,1):
            stamp(steel,blank(j*8.444,13.584,16.706,18.794,.079,.108),.603,.929,.117)
            mark(j*10.74,20.85,.959,7.719,1.223,GRATE)
        return
    # There is no front plate inside the broken lip. A second pressure
    # skin catches the view several studs behind the severed conduits.
    casing(rubber,(0,13.56,-4.836),(34.636,19.568,.73))
    for j in (-1,1):
        casing(black,(j*16.994,13.6,-2.04),(1.204,19.797,5.48))
        casing(black,(0,13.56+j*9.45,-2.07),(34.517,.812,5.455))
    for i in range(-3,4):
        x=i*4.41
        casing(black,(x,13.42,-3.876),(.728,18.916,.855),-2.28)
        casing(steel,(x,13.42,-3.346),(.215,18.916,.246),-2.28)
    # An irregular ring of hot, sheared flanges, with soot gradients made
    # of material bands. The petals curl independently between split edges.
    outer=[(17.4,0),(17.4,3.7),(17.4,7),(17.4,9.63),(10.78,9.63),(5.2,9.63),(0,9.63)]
    outer+= [(-x,y) for x,y in outer[-2::-1]]
    outer+= [(x,-y) for x,y in outer[-2:0:-1]]
    profile=[1.01,.82,1.25,.82,.8,.67,1.06,.83,1.12,.82,.72,1.06,
             1.03,1.21,.72,1.02,1.14,.68,.9,1.15,.852,.903,1.238,.81]
    directions=[]
    for i,(x,y) in enumerate(outer):
        d=math.sqrt((x/10.97)**2+(y/6.18)**2)
        directions.append((x,y,x*profile[i]/d,y*profile[i]/d))
    for i,(x,y,u,v) in enumerate(directions):
        nx,ny,nu,nv=directions[(i+1)%len(directions)]
        # Continuous, airtight outer annulus with a blistered edge.
        def point(x,y,u,v,k,z):
            return ((1-k)*x+k*u,13.58+(1-k)*y+k*v,z)
        def radial(a,b,za,zb,m):
            q=[point(x,y,u,v,a,za),point(nx,ny,nu,nv,a,za),
               point(nx,ny,nu,nv,b,zb),point(x,y,u,v,b,zb)]
            solid(m,q+[(r,s,z-.28) for r,s,z in q],
                 [[0,1,2,3],[4,7,6,5],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]])
        radial(0,.55,.938,1.026,steel if i%7 else black)
        radial(.55,.828,1.026,1.109,black)
        radial(.828,1,1.109,1.027,rubber)
        if i in (4,13,21):continue
        h=.527+1.165*math.sin(i*1.681)**2
        leaf=[point(x,y,u,v,.952,1.064),point(nx,ny,nu,nv,.963,1.067),
              (nu*.83,13.58+nv*.84,1.26+h*.46),
              ((u+nu)*(.269+.092*(i%3)),13.58+(v+nv)*.35,1.1+h),
              (u*.854,13.58+v*.867,1.23+h*.29)]
        skin_loops((oxide,black,steel,black)[i%4],[[(xx,yy,zz-.138) for xx,yy,zz in leaf],leaf])
        p=parts[limb][-1];p.faces.ensure_lookup_table()
        for k in [2,3]:p.faces[k].material_index=chrome if i%3 else amber
    for j in [-1,1]:
        # Partially torn bus bars, cold pipe, exposed copper and isolators.
        hose(oxide,(-14,13.2+j*2,-2.3),(-5,15.1+j*3,-1.41),(3,10+j*3,-1.37),(14,14+j*4,-2.68),.356,7,7)
        rod(black,(13*j,15.16,-.743),(6*j,13.21,-.554),1.311,9)
        for k in (9,6.18):rod(chrome,(k*j,13.21+(k-6)*.279,-.554),((k+.31)*j,13.297+(k-6)*.279,-.554),1.54,9)
        end=(3.1*j,10.86+j*1.18,.757)
        hose(steel,(7.1*j,13.53,-.554),(4.9*j,13.44,-.64),(4.34*j,13.78,.642),end,.535,6,8)
        rod(black,end,(end[0]-.081*j,end[1]-.23,.768),.77,8)
        for k in (0,1):
            hose(black if not k else oxide,(j*(7.36+k),19,.01),(j*1.47,19.1,-.542),
                (j*(5.77+k),15.75,1.51),(j*(2.42+2*k),14.16-3.41*k,.664),.128,8,5)
        for k in range(3):
            hose(steel if k==1 else black,(j*(4.26+k*.29),17.81,.34),
                (j*5.1,15.77,2.05),(j*(6.42-k),10.86,1.88),(j*(5.211-k),6.77+k,1.384),.087,6,5)
    hose(rubber,(-10.213,12.46,1.242),(-2.153,3.54,2.11),(8.213,5.37,1.11),(10.2,14.1,.914),.198,10,7)

def overhead():
    group('Loom',(0,0,0))
    # Ceiling cable tray, anchored at both ends, bent and snapped in the middle.
    for j in (-1,1):
        z=1.141*j
        for a in (-1,1):
            rod(steel,(a*10,0,z),(a*2,-2.12+a*.611,z),.505,6)
            rod(black,(a*2,-2.12+a*.611,z),(a*.94,-3.19+a*.83,z),.477,6)
        hose(rubber,(-8.94,-.26,z),(-4,-2,z),(-1,-8.611,z),(2.95,-2.46,z),.238,9)
    for i in (-9,-6,-3,3,6,9):
        casing(oxide,(i,-.24*(10-abs(i))+.061*i,0),(.54,.467,2.92),15*(1 if i>0 else -1))
    for i in range(5):
        a=i-2;x=a*.734
        end=(x*1.17+.78*math.sin(a),-7.6-1.29*math.cos(2.04*a),a*.53)
        hose([black,oxide,steel,rubber,black][i],(-6,-1.13,a*.43),(-2,-2.42,a*.43),(x-1,-3.49,a*.63),end,.15 if i%2 else .116,7,5)
        rod(chrome,end,(end[0]+.033,end[1]-.37,end[2]),.245,6)
    casing(steel,(3,-3.362,0),(4.91,1.168,2.92),41)
    casing(black,(3.41,-3.827,0),(4.363,.382,2.819),41)
    for j in (-1,0,1):
        casing(amber,(3.72,-4.134,j*.745),(3.619,.224,.29),41)

def shell_hits():
    group('Strafe',(0,0,0))
    # Oblique string of penetrating hits. Streaks widen toward the entry lip.
    for i,(x,y,r) in enumerate([(-6.2,-1.54,.522),(-3.75,-.77,.719),(.42,.167,1.13),(4.52,.974,.68),(6.75,1.662,.342)]):
        rr=[r*(1+.248*sin(29*j+1.268*i)) for j in range(9)]
        rings=[[(x+1.18*rr[j]*t*cos(j*2*pi/9),y+rr[j]*t*sin(j*2*pi/9),z) for j in range(9)]
               for t,z in [(1.866,-.023),(1.83,.022),(.92,.061),(.774,.286),(.537,.149),(.46,.064)]]
        skin_loops(black,rings)
        p=parts[limb][-1];p.faces.ensure_lookup_table()
        for j in range(9):
            p.faces[18+j].material_index=steel if j%4 else oxide
            p.faces[27+j].material_index=chrome if j%3 else amber
        p.faces[-1].material_index=rubber

def deck_gash():
    group('Peel',(0,0,0))
    # Blistered deck with curled-up riveted lips and a shallow exposed channel.
    for j in (-1,1):
        length=6.41+1.69*j
        for i in range(4):
            x=length*(i/4-.5)
            y=.096+.21*math.sin(i*1.324+j)**2
            width=length*.26
            z=j*(.472+.121*sin(i))
            q=[(x,.036,z+j*(1.48-.19*i)),(x+width,.036,z+j*1.04),
               (x+width,y,z*.61),(x+.445*width,y*1.96,z*.178),(x,y,z*.86)]
            skin_loops((black,steel,oxide,steel)[i],[[(u,h-.073,v) for u,h,v in q],q])
            cyl(chrome,(x+.42,y*.67,z+j*.696),.143,.111,1,6)
        rod(oxide,(-4,.094,.174*j),(4,.118,.151*j),.127,6)
    for i in range(8):
        x=sin(i*2.4)*(2+i*.472)
        box(steel if i%2 else black,(x,.094,cos(i*1.58)*(1.064+.32*i)),(.54+i*.072,.138,.463),0,(8,i*78,7),.635)

def dam():
    group('Dam',(0,0,0))
    # A sheared cargo lift, still connected by two lengths of hydraulic hose.
    for j in [-1,1]:
        angle=-j*13
        casing(black,(9*j,3.67,-.12),(17.96,6.113,2.18),angle)
        stamp(steel,[(j*x,y) for x,y in [(.35,.56),(17.74,.3),(17.66,5.63),(16.94,6.22),
            (2.28,8.23),(1.222,6.473),(2.29,4.294),(.624,3.917)]],.73,1.295)
        fascia(9*j,3,1.324,9.461,1.52,GRATE)
        casing(oxide,(10*j,6.317,.746),(16.223,.906,1.405),angle)
        for k in [2.866,15.3]:
            casing(black,(k*j,3.46,1.322),(1.099,5.4,.588))
            for h in (1.8,4.489):cyl(chrome,(j*k,h,1.701),.409,.282,2,6)
        hose(black,(12.3*j,5.197,1.279),(7.54*j,.28,2.78),(4*j,2.22,1.898),(.774*j,5.721,1.574),.193,10,6)
    hose(oxide,(-9,5.26,1.47),(-5,1.395,2.075),(1.12,.458,1.887),(6.8,4.16,1.703),.163,10,6)

def wreck(fallen):
    # Both hulks read as Forge machinery. They are static salvage, not copies
    # of a living fighter with its animation rig, gun barrels and sensors.
    group('Husk' if fallen else 'Carcass',(0,0,0))
    def pose(start,translation,angles):
        matrix=Matrix.Translation(translation)@Euler(tuple(map(radians,angles)),'XYZ').to_matrix().to_4x4()
        for p in parts[limb][start:]:p.transform(matrix)
    box(black,(0,0,0),(5.933,3.888,3.719),.505)
    stamp(oxide,blank(0,.419,6.28,3.642,.252,.163,.764),1.79,2.24,.191)
    fascia(0,.373,2.273,2.967,1.955,ANVIL,black)
    box(steel,(0,2.166,0),(3.922,.776,3.198),.175)
    for j in (-1,1):
        cyl(steel,(j*3.237,.366,0),2.288,1.21,0,10)
        cyl(black,(j*3.907,.366,0),1.665,.493,0,10)
        cyl(chrome,(j*4.24,.366,0),.853,.266,0,8)
        for i in range(4):casing(black,(j*1.985,.431*i-.419,2.26),(.637,.244,.194))
        box(steel,(j*1.78,-1.515,.317),(.544,1.544,2.891),.114)
    k=len(parts[limb])
    box(black,(0,.151,.096),(2.31,1.61,1.98),.227)
    box(oxide,(0,.612,.238),(2.464,.926,2.089),.168)
    casing(rubber,(0,.028,1.112),(2.06,.473,.298))
    casing(amber,(.507,.062,1.283),(.709,.152,.08))
    pose(k,(-.411,2.666,.613),(26,-11,-17))
    # One side of the harness is torn free and hangs from the shoulder socket.
    for i in range(3):
        hose((rubber,oxide,steel)[i],(3.392,.041,i*.362),(5.193,-1.128,i*.659),
             (3.05,-2.661,2.907),(4.17-.44*i,-3.51+i*.37,2.524),.117,7,5)
    k=len(parts[limb])
    stamp(oxide,blank(0,.341,3.165,2.324,.214,.14,.86),-1.814,1.553,.271)
    fascia(0,.479,1.594,2.414,1.391,FLEET['D07'],steel)
    cyl(black,(0,-1.176,0),1.851,2.711,0,9)
    rod(steel,(-.712,-1.28,.117),(-.734,-3.291,.037),.417,7)
    box(black,(0,-3.14,.473),(2.343,2.348,2.925),.312)
    box(oxide,(0,-2.813,1.194),(2.412,1.61,2.214),.271)
    pose(k,(-4.517,.443,0),(26 if fallen else -24,-7,-11))
    rim(steel,(0,0,-2.054),1.659,1.27,.678,2,14)
    for i in range(6):
        k=len(parts[limb])
        casing(black,(.636,.068,-2.193),(1.26,.37,.229),22)
        pose(k,(0,0,0),(0,0,i*60))
    if fallen:
        pose(0,(0,2.674,-.46),(-78,13,14))
    else:
        pose(0,(0,5.221,-1.622),(14,-14,7))
    for j in [-1,1]:
        k=len(parts[limb])
        box(black,(0,.641,0),(2.016,2.715,2.109),.272)
        cyl(steel,(0,.215,1.015),1.423,2.51,0,9)
        box(oxide,(0,.093,2.32),(2.44,1.921,2.781),.26)
        fascia(0,.173,3.748,1.731,1.028,GRATE)
        box(rubber,(0,-.31,4.302),(2.766,1.287,1.564),.172)
        pose(k,(2.042*j,1.263,1.36 if fallen else -.531),(1,34*j if fallen else 13*j,3*j))
    # Separate forearm and hand amongst the wreckage.
    k=len(parts[limb])
    box(black,(0,0,0),(2.536,2.26,3.123),.31)
    box(oxide,(0,.482,.217),(2.755,1.742,2.61),.261)
    for i in range(4):casing(steel,((i-1.5)*.56,-.113,1.628),(.466,1.334,.82))
    pose(k,(4.794,1.187,-3.11 if fallen else 1.715),(5,-43,4))

def gantry():
    group('CraneFall',(0,0,0))
    # A telescoping ladder truss. Open web and staggered tear at the foot,
    # cable drum at the head. All points share the original rolled pivot.
    for j in (-1,1):
        x=1.916*j
        casing(oxide,(x,1,0),(.54,43.5,3.216))
        casing(black,(x*1.15,2.71,0),(.17,40.58,2.193))
        for side in (-1,1):
            casing(steel,(x,1.41,side*1.626),(.711,42.675,.22))
        casing(steel,(x*1.16,-19.36,.27),(.234,5.41,2.962),j*16)
        for i in range(6):
            a,b=-16+i*6, -10+i*6
            q=1 if i%2 else -1
            casing(black,(0,a,1.07*j),(3.64,.454,.413))
            casing(oxide,(0,(a+b)/2,1.061*j),(.476,7.016,.447),q*31)
    for y,h in [(-16.61,3.93),(-5.11,2.22),(12.3,4.08),(21.93,4.64)]:
        casing(black,(0,y,0),(4.65,h,3.61))
        for j in (-1,1):
            stamp(oxide,blank(0,y,5,h,.135,.13),1.73*j,2.039*j)
            for k in (-1,1):
                cyl(chrome,(k*1.895,y,2.035*j),.422,.27,2,6)
        fascia(0,y,2.086,2.758,1.12,TEETH)
    for j in (-1,1):
        cyl(black,(3.19*j,21.99,0),4.338,1.86)
        cyl(steel,(3.884*j,21.99,0),4.55,.44)
        cyl(oxide,(4.161*j,21.99,0),2.95,.27)
        cyl(steel,(4.37*j,21.99,0),1.17,.52,0,8)
        # The hoist track has slipped off its pulleys.
        hose(black,(.13,21.19,j),(-8.3,14.65,j*2),(-.38,-8.631,j*2),(-1.74,-15.99,j),.16,10,6)
        hose(steel,(1.21,12.29,1.18*j),(3.47,9.131,1.52*j),
            (5.12,8.44,j*1.78+1.49),(8.38,6.29,2+j*.83),.198,9,6)
    # Dropped block and chains to the rail still bolted to the deckhead.
    for j in (-1,1):
        rod(steel,(j*1.44,22.872,.14),(-4.071+j*1.44,27.218,-.31),.436,7)
    box(black,(-4.08,27.18,-.31),(5.88,2.81,5.1),.148,(0,0,53.86))

def deflector():
    group('Shear',(0,0,0))
    # Half a heat shield, torn out of one side of the damaged pressure ring.
    outline=[(-6.75,5.77),(5.96,5.77),(6.72,5.055),(5.21,2.96),(6.22,2.62),
             (3.32,.63),(4.12,.23),(2.58,-1.12),(-.64,-.64),(-1.42,-3.49),
             (-2.94,-2.24),(-3.661,-4.45),(-6.75,-5.51)]
    stamp(black,outline,-.338,.211,.084)
    stamp(steel,[(x*.965,y*.931+.219) for x,y in outline],.18,.325,.046)
    casing(oxide,(-.172,4.539,.384),(12.71,1.405,.341))
    fascia(-.233,4.54,.593,6.795,1.061,TEETH)
    for i in (-1,1):
        casing(black,(i*4.79,5.12,.453),(1.006,2.338,.454))
        cyl(chrome,(i*4.79,4.66,.701),.478,.183,2,6)
    fascia(-2.211,2.177,.361,6.799,1.6,GRATE)
    hose(rubber,(-5.729,-3.63,.39),(-6.511,-9.247,.168),(-1.48,-9.34,-.113),(-1.123,-2.269,-.43),.133,8,6)

def damage_kit():
    seal()
    gantry()
    deflector()
    frame()
    frame(True)
    shell_hits()
    overhead()
    deck_gash()
    dam()
    wreck(False)
    wreck(True)

def save_wreckage():
    for key,(x,y,z) in {
        'Bulkhead':(-21,10,0),'Breach':(21,10,0),'Dam':(21,-5,0),
        'Seal':(-50,9,8),'CraneFall':(50,10,22),'Shear':(20,-16,8),'Husk':(-31,-4,0),'Carcass':(-13,-4,0),
        'Peel':(2,-13,0),'Loom':(-15,-4,23),'Strafe':(21,-12,5)
    }.items():
        obj=scene.objects[key]
        obj.scale=(4,4,4)
        obj.location=(x,y,z)
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=str(build/'Damage086.blend'),compress=True)
