"""Chapter 00. These are visual modules only, with no extra collision surfaces."""
def marine():
    # The torso follows the eye pivot on the old trooper. Keep the legs separate.
    group('Marine',(0,0,0))
    box(black,(0,2.89,.13),(1.81,2.18,1.24),.251,taper=1.25)
    box(steel,(0,3.15,.86),(1.426,1.712,.78),.172)
    box(oxide,(0,3.38,-.32),(2.17,1.27,1.13),.223,taper=1.17)
    stamp(black,[(-.89,3.778),(.89,3.778),(.55,2.882),(0,2.586),(-.55,2.882)],-.85,-1.033)
    for y in (2.2,2.516):box(steel,(0,y,-.6),(1.64,.223,.437),.041)
    for a in (-1,1):
        box(ivory,(a*.19,3.429,-1.052),(.126,.45,.069),.014,(0,0,-a*28))
        box(black,(a*.887,2.274,-.563),(.501,.596,.629),.056)
        box(oxide,(a*1.17,3.56,-.09),(.86,1.024,1.372),.209,(0,0,a*21))
        rod(black,(a*1.26,3.643,-.073),(a*1.24,2.801,-.797),.579)
        end=V((.747,3.05,-1.571) if a==1 else (.231,3.083,-2.211))
        rod(steel,(a*1.24,2.801,-.797),end,.508,8)
        box(rubber,end,(.523,.485,.558),.115)
    cyl(steel,(0,4.08,0),1.45,.36,1)
    box(black,(0,4.793,-.097),(1.736,1.411,1.59),.312,taper=1.14)
    box(oxide,(0,5.092,-.086),(1.898,.992,1.823),.241,taper=.766)
    box(rubber,(0,4.891,-.945),(1.685,.452,.29),.066)
    for a in (-1,1):
        box(amber,(a*.336,4.891,-1.092),(.719,.166,.107),.037,(0,0,a*13))
        cyl(steel,(a*.86,4.779,-.033),.733,.274,0,8)
        box(steel,(a*.41,4.49,-.866),(.353,.551,.35),.071,(0,0,-a*23))
    box(rubber,(0,4.493,-.848),(.577,.532,.609),.112)
    for i in [-1,0,1]:box(steel,(i*.121,4.476,-1.16),(.048,.319,.071),0)
    box(black,(.531,3.532,-1.678),(.746,.676,2.361),.103)
    box(steel,(.531,3.818,-1.676),(.633,.159,2.169),.049)
    box(oxide,(.526,3.107,-1.876),(.512,.856,.461),.059,(12,0,0))
    cyl(steel,(.531,3.556,-2.986),.451,1.13,2)
    rim(black,(.531,3.556,-3.515),.321,.164,.612,2,10)
    group('Greave',(0,0,3))
    box(black,(0,.371,0),(.888,1.299,1.068),.154)
    box(steel,(0,-.407,-.01),(.836,1.023,.941),.138)
    box(oxide,(0,-.011,-.418),(.891,.827,.624),.161,taper=1.125)
    for a in [-1,1]:cyl(black,(a*.436,-.016,0),.561,.172,0,8)
    box(rubber,(0,-.761,-.228),(1.051,.571,1.643),.119)
    box(steel,(0,-.692,-.787),(.92,.437,.634),.09,(9,0,0))

def outfitting():
    # Off-axis weld boom. All hydraulics are on the existing moving root.
    group('ServoArm',(0,0,7))
    pts=[(-4.63,1.17),(-3.13,1.52),(3.49,-1.46),(4.76,-2.71),(4.39,-3.51),(2.63,-3.12),(-4.69,-.063)]
    stamp(black,pts,1.22,-1.22,.196)
    for a in (-1,1):
        stamp(paint,pts,1.14*a,1.436*a,.09)
        for x,y in [(-3.88,.62),(3.726,-2.521)]:
            cyl(steel,(x,y,1.39*a),1.807,.516,2)
            rim(black,(x,y,1.692*a),.891,.589,.214,2,14)
            cyl(chrome,(x,y,1.819*a),.683,.206,2,6)
        rod(black,(-3.418,.61,1.616*a),(.52,-.888,1.616*a),.476,8)
        rod(chrome,(.39,-.848,1.616*a),(3.387,-2.376,1.616*a),.261,8)
        hose(rubber,(-3.633,1.21,.476*a),(-1.43,2.83,1.174*a),(2.652,-.046,1.328*a),(4.033,-2.361,.877*a),.133,10)
        box(steel,(5.063,-3.086,.77*a),(2.893,1.139,.591),.137,(0,0,-21))
        rod(chrome,(5.867,-3.223,.771*a),(7.145,-4.301,.461*a),.39,8)
    cyl(black,(7.03,-4.136,0),1.148,1.44,0,10)
    rim(steel,(7.866,-4.136,0),.686,.407,.65,0,12)
    group('ServoBase',(0,0,11))
    cyl(black,(0,.818,0),5.35,1.632,1,12)
    rim(steel,(0,1.713,0),2.579,1.865,.531,1,16)
    box(paint,(1.03,5.471,0),(3.06,8.615,2.889),.332,(0,0,-16),.701)
    for j in (-1,1):
        rod(black,(-1.113,1.668,1.217*j),(.57,5.653,1.217*j),.682)
        rod(chrome,(.56,5.629,1.217*j),(2.28,9.029,1.217*j),.433)
        hose(rubber,(-1.69,1.496,j*.61),(-3.32,5.392,j*.61),(.316,8.153,j*.61),(1.224,9.088,j*.61),.196)
    cyl(steel,(2.214,9.136,0),2.97,3.81,2)
    group('Kit',(0,0,16))
    box(black,(0,0,0),(6.83,4.063,4.83),.292)
    box(steel,(0,1.849,0),(7.049,.748,5.06),.159)
    box(black,(0,2.133,0),(4.86,.374,3.417),.127)
    for a in (-1,1):
        for j in (-1,1):
            box(steel,(a*3.124,-.184,j*2.021),(.843,4.083,1.014),.086)
            box(rubber,(a*3.087,1.577*j,0),(1.017,.792,5.12),.116)
            box(steel,(a*1.186,1.182,j*2.386),(.568,.785,.39),.067)
            cyl(chrome,(a*1.186,1.21,j*2.609),.234,.123,2,6)
        louvres(a*2.548,.19,-2.372,.728,5)
        louvres(a*2.548,.19,2.372,.728,5,1)
        box(steel,(a*3.483,0,0),(.196,1.87,2.586),.071)
        for i in range(-2,3):box(black,(a*3.562,.34*i,0),(.124,.155,2.03),.04)
    group('Manifold',(0,0,22))
    # Recessed utility service chase. Local +Z points into the corridor.
    box(black,(0,0,0),(13.521,5.872,.46),.194)
    for j in (-1,1):
        x=j*6.439
        box(steel,(x,0,.23),(.579,6.156,.63),.075)
        box(steel,(0,2.537*j,.208),(12.772,.454,.68),.086)
        for i in range(3):
            y=-1.41+i*1.34
            cyl(oxide if i==1 else steel,(j*3.374,y,.661),.759-i*.088,5.781)
            for k in (1.84,5.343):cyl(chrome,(j*k,y,.661),.861-i*.089,.251,0,8)
    box(steel,(0,0,.558),(2.037,4.85,1.11),.179)
    louvres(0,.271,1.153,1.675,8,1)
    for j in (-1,1):box(amber,(j*.451,-1.416,1.145),(.486,.217,.128),.037)
    group('Fracture',(0,0,26))
    # Torn pressure shell, with ragged flanges, peeled leaves and a cut harness.
    cut=[(-6,-.2),(-4.5,1.76),(-2.69,1.38),(-1.22,3.04),(.25,2.22),(3.73,2.58),(3.53,1.46),(5.71,.72),(4.16,-.46),(4.61,-2.08),(1.98,-1.21),(.8,-2.97),(-1.49,-2.43),(-3.21,-2.76),(-3.32,-1.46)]
    stamp(rubber,cut,0,.271)
    for i,(x,y) in enumerate(cut):
        j,k=cut[(i+1)%len(cut)]
        depth=.74+.52*sin(191*i)**2
        stamp(black if i%3 else steel,[(x*.93,y*.93),(j*.92,k*.92),(j*1.23,k*1.32),(.57*(x+j),.67*(y+k)),(x*1.16,y*1.16)],.185,depth)
    for j in [-1,1]:
        rod(steel,(-3.651,j*.691,.47),(3.32,j*.829,.47),.323,8)
        rod(black,(j*2.192,2.01,.916),(j*1.67,-1.329,1.398),.276,6)
        hose(oxide,(.31*j,.98,.622),(-1.65*j,1.02,2.178),(-3.611*j,-1.361,1.468),(-2.712*j,-3.219,1.248),.109,10)
        hose(rubber,(1.818*j,1.122,.743),(1.28*j,1.05,1.26),(.547*j,-2.333,2),(1.282*j,-4.123,1.243),.151,10)
        rod(chrome,(1.282*j,-4.123,1.243),(1.316*j,-4.423,1.292),.143,6)
    group('Shrapnel',(0,0,30))
    for i in range(7):
        a=i*2.34;x=sin(a)*(i*.591);z=cos(a)*(i*.392)
        box(steel if i%2 else black,(x,.211,z),(.619+i*.195,.192,.991+.186*i),.045,(8+i,a*22,3*i),.663)
    hose(black,(-.6,.26,-1.2),(-2.1,2.12,-.4),(-3.4,.64,.2),(-3.2,.241,1.43),.14)
    box(oxide,(.11,.482,.072),(1.218,.63,2.461),.089,(27,24,-19))
    for i in range(4):cyl(chrome,(1.287,.347+i*.184,-.571),.15,2.08,0,8)

def capsule():
    select('EscapePod')
    for a in (-1,1):
        box(black,(a*5.86,10.437,-5.561),(3.3,7.229,1.383),.283)
        # Instrument stacks on either side of the lock indicator.
        box(steel,(a*5.69,10.844,-4.758),(2.821,4.785,.653),.122)
        box(rubber,(a*5.69,10.844,-4.372),(2.441,4.258,.331),.126)
        for k in range(4):
            box(chrome,(a*5.67,9.581+k*.714,-4.163),(1.78,.461,.112),.031)
            for j in (-1,0,1):box(amber if j!=0 else black,(a*5.67+j*.513,9.581+k*.714,-4.06),(.378,.209,.106),0)
        for z in (-3,1.8,6.56):
            rod(chrome,(a*6.756,2.81,z),(a*6.756,15.21,z),.564,8)
            for y in (4.33,14.867):
                cyl(steel,(a*6.756,y,z),1.23,1.88,1,10)
                box(oxide,(a*6.586,y,z),(1.91,1.364,1.382),.172)
        for y in (3.9,15.81):
            rod(steel,(a*7.19,y,-4.6),(a*4.86,y,-5.74),.923,8)
        hose(rubber,(a*5.481,13.197,-5.13),(a*4.031,17.224,-3.859),(a*5.629,17.247,4.912),(a*6.79,15.06,6.248),.212)
        rim(chrome,(a*11,.28,-3),1.88,1.43,.87,1,16)
        rim(black,(a*11,.022,-3),1.421,.835,.411,1,12)
    group('Pallet',(0,0,36))
    box(black,(0,0,0),(13.556,9.671,15.467),.496)
    for a in (-1,1):
        box(steel,(0,a*4.624,0),(13.94,.958,15.843),.173)
        for k in range(4):
            box(steel if k%2 else oxide,(a*6.545,0,-6.53+4.346*k),(.858,9.883,.572),.107)
            box(steel,(a*3.274,-3.47+2.298*k,7.758),(6.052,1.969,.416),.16)
        box(black,(a*.623,0,7.996),(.843,9.676,.228),.056)
        cyl(chrome,(a*.623,0,8.111),.257,9.221,1,8)
        for y in (-3.282,0,3.282):
            box(oxide,(a*.623,y,8.141),(.643,.483,.406),.082)
        for x in (-5.644,5.644):box(oxide,(x,0,a*7.648),(.966,10.451,.821),.121)
    box(steel,(0,0,-7.706),(12.591,8.84,.217),.097)
    for i in range(1,5):box(black,(-6.857+i*2.771,0,-7.822),(.555,9.738,.32),.071)

marine()
outfitting()
capsule()

def deck_library():
    """Stage an editable parts library after exporting game-space geometry."""
    # Restore the same scale and attachment offsets used by CargoDeck.
    gear=scene.objects
    places={
        'Marine':(-6,2,0,.38),'Greave':(-6,2,0,.38),
        'ServoBase':(6,-1,0,.36),'ServoArm':(6,-1,0,.36),
        'Kit':(1,3,2.25,-.32),'Shrapnel':(-12,1,0,1.2),
        'Manifold':(4,-7,7.8,pi),'Fracture':(-10.5,-7,8.6,pi-.11),
        'EscapePod':(-29,0,0,pi-.24),'Pallet':(15,-13,5.35,pi),
        'Clamp':(-8,-18,1.34,0),'Freight':(34,0,5.35,0),
        'Freighter':(-21,-19,2.78,0),'Gauntlet':(1,-18,1,0),'Bracer':(2,-18,1,0)}
    suit=varken_finish()
    for name,(x,y,z,turn) in places.items():
        root=Matrix.Translation((x,y,z))@Matrix.Rotation(turn,4,'Z')
        obj=gear[name]
        if name in ('Greave','Marine'):obj.data.materials[0]=suit
        if name=='Greave':
            twin=obj.copy()
            scene.collection.objects.link(twin)
            twin.name='Greave_R'
            twin.matrix_world=root@Matrix.Translation((.64,0,1))
            root=root@Matrix.Translation((-.64,0,1))
        if name=='ServoArm':root=root@Matrix.Translation((3.36,0,11.89))
        if name in ('EscapePod','Pallet','Freight'):root=root@Matrix.Scale(2,4)
        obj.matrix_world=root
    bpy.context.view_layer.update()
