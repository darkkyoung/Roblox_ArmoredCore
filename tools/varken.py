"""Varken boarding detachment: keep the same limb origins and weapon reach.
VK1 scout, VK2 raider, VK3 BREAKER. Unique sightlines, shoulders, greaves and hulls."""
def imperial_frame(rank):
    scout=rank==1; boss=rank==3
    span=[0,.8,1,1.12][rank]
    group('Hull',baseOrigins['Hull'])
    cyl(black,(0,-1.53,0),2.37*span,2.45,1,12)
    for y in [-2.03,-1.51,-1.02]:cyl(steel,(0,y,0),2.51*span,.17,1,12)
    box(black,(0,-2.35,0),(3.64,1.03,2.01),.19,taper=1.1)
    stamp(oxide,[(-.85,-1.92),(.85,-1.92),(.48,-2.95),(-.48,-2.95)],-.85,-1.27)
    box(steel,(0,.64,0),(4.5*span,2.84,2.84*span),.37,taper=1.37)
    # Interlocking cuirass over a visible locking spine.
    for a in (-1,1):
        cyl(black,(a*2.42,.67,0),1.76,2.89)
        rod(chrome,(a*.92,-2.24,-.81),(a*1.84,.36,-.91),.235,8)
        rod(black,(a*1.2,-1.39,-.91),(a*1.84,.36,-.91),.432,8)
        pts=[(.05,.84),(.05,1.94),(2.15,2.31),(2.97,1.65),(2.56,.35),(1.27,-.46)]
        stamp(black,[(a*x*span,y) for x,y in pts],-.84,-1.71*span)
        stamp(paint,[(a*x*span*.94,y+.1) for x,y in pts],-1.29*span,-1.87*span)
        stamp(steel,[(a*x*span,y) for x,y in [(.16,1.61),(2.18,2.03),(2.52,1.83),(.36,1.31)]],-1.84*span,-1.97*span)
        for j in range(rank):
            box(ivory,(a*(1.62+j*.25)*span,.88+.095*j,-1.896*span),(.121,.49,.069),0,(0,0,-a*23))
        for y in [.51,1.48]:cyl(chrome,(a*2.24*span,y,-1.89*span),.126,.097,2,6)
        box(black,(a*1.57,.73,1.37),(.95,3.42,1.52),.21,(0,0,-a*13))
        rim(steel,(a*1.27,-.79,1.39),.585,.42,.39,1,12)
        cyl(rubber,(a*1.27,-.97,1.39),.82,.09,1,12)
        hose(rubber,(a*1.83,.13,1.73),(a*2.73,-1.36,2.28),(a*1.59,-1.9,2.08),(a*1.12,-2.54,.43),.12)
        if scout:
            rod(steel,(a*1.34,1,1.36),(a*2.39,3.97,2.09),.13,7)
            stamp(black,[(a*x,y) for x,y in [(1.13,1.29),(1.85,1.93),(2.55,3.63),(1.74,3.26)]],1.87,1.35)
        if boss:
            box(oxide,(a*2.43,1.69,1.38),(1.84,4.91,2.18),.32,(0,0,-a*8))
            box(black,(a*2.57,3.19,.46),(1.44,1.89,1.09),.22)
            louvres(a*2.56,3.12,-.11,1.32,4)
            for z in [1.07,1.85]:
                cyl(steel,(a*2.74,4.37,z),.76,1.09,1,10)
                rim(black,(a*2.74,4.91,z),.469,.281,.36,1,12)
                cyl(rubber,(a*2.74,4.94,z),.551,.067,1,10)
    box(black,(0,.6,1.44),(2.18,2.6,.86),.22)
    louvres(0,.6,1.91,1.96,6,1)
    for i in range(3):
        stamp(steel,[(-1.09,.39-i*.48),(0,-.18-i*.48),(1.09,.39-i*.48),(.914,-.17-i*.48),(0,-.59-i*.48),(-.914,-.17-i*.48)],-1.14*span,-1.73*span)
    stamp(rubber,[(-.75,1.63),(.75,1.63),(.57,.59),(0,-.09),(-.57,.59)],-1.68*span,-2.013*span)
    for a in [-1,1]:
        box(ivory,(a*.236,.951,-2.039*span),(.172,.82,.087),0,(0,0,-a*29))
    if boss:
        for a in [-1,1]:
            stamp(oxide,[(a*x,y) for x,y in [(.5,.44),(1.54,.1),(2.22,-.53),(1.97,-1.52),(1.1,-.68)]],-1.51,-2.019)
            cyl(chrome,(a*1.69,-.534,-2.035),.31,.09,2,6)
    group('Head',baseOrigins['Head'])
    cyl(steel,(0,-.6,0),1.32,.89,1,10)
    box(black,(0,.07,0),(2.12*span,1.87,1.98),.33,taper=1.18)
    for a in (-1,1):
        stamp(steel,[(a*x*span,y) for x,y in [(.24,.12),(1.09,.36),(1.19,-.44),(.46,-.89)]],-.67,-1.18)
        box(oxide,(a*1.07*span,.24,.07),(.33,1.67,1.83),.12,(0,0,a*13))
        cyl(steel,(a*1.23*span,.11,.09),.678,.26)
        cyl(black,(a*1.39*span,.11,.09),.41,.15,0,6)
    box(oxide,(0,.89,-.23),(2.48*span,.63,2.24),.21,taper=.63)
    box(rubber,(0,.342,-1.083),(2.201*span,.514,.43),.104)
    if scout:
        rim(chrome,(0,.33,-1.311),.501,.365,.29,2,16)
        cyl(amber,(0,.33,-1.411),.72,.08,2,16)
    else:
        for a in [-1,1]:
            box(amber,(a*.435,.319,-1.351),(.93,.157,.125),.033,(0,0,a*13))
            if boss:
                box(ivory,(a*.83,.916,-1.311),(.29,.353,.114),.035)
                stamp(oxide,[(a*x,y) for x,y in [(.96,.72),(1.47,1.89),(1.52,1.12),(1.24,-.23)]],-.48,-.87)
        if boss:box(amber,(0,-.036,-1.36),(.163,.626,.148),.034)
    for j in [-1,0,1]:box(rubber,(j*.176,-.409,-1.118),(.109,.452,.35),.027)
    for side,a in [('L',-1),('R',1)]:
        group('Arm'+side,baseOrigins['Arm'+side])
        cyl(steel,(-.58*a,0,0),1.67*span,2.41)
        box(black,(0,-1.18,0),(1.53*span,2.87,1.67*span),.267)
        cyl(steel,(0,-2.51,0),1.45*span,1.98*span)
        rim(black,(a*span,-2.51,0),.677*span,.403*span,.31,0,12)
        cyl(chrome,(a*span*1.126,-2.51,0),.46*span,.15,0,6)
        rod(chrome,(a*.62,-.03,-.754*span),(a*.39,-2.48,-.754*span),.27,8)
        hose(rubber,(0,.17,.77),(a*1.3,-.64,2.07),(a*1.25,-1.67,1.84),(a*.51,-2.5,.35),.109)
        pts=[(-1.37,.41),(-.9,1.77),(.62,2.12),(1.84,1.47),(2.14,-.19),(.986,-1.12),(-.45,-.52)]
        if scout:pts=[(-1,.23),(-.26,1.21),(2.28,1.94),(1.33,-.12),(.25,-.52)]
        if boss and a==1:pts=[(-1.52,.13),(-1.25,2.58),(.97,3.31),(2.76,2.16),(2.39,-1.59),(.172,-1.22)]
        width=1.51*span
        stamp(black,[(x*a*span,y) for x,y in pts],width,-width,.186)
        stamp(paint,[(x*a*span*.94,y*.92+.112) for x,y in pts],width+.14,-width-.154,.149)
        if scout:
            box(steel,(a*.49,.64,-1.396),(1.42,.19,.13),.051,(0,0,a*19))
        else:
            for j in range(2+int(boss)):
                box(steel,(a*.611,.376+.291*j,-width-.162),(1.61,.142,.146),.032,(0,0,a*13))
            if boss and a==1:
                for k in range(3):
                    x=2.04-.452*k
                    cyl(black,(x,1.81,-1.913),.39,.31,2,10)
                    cyl(amber,(x,1.81,-2.091),.256,.067,2,10)
                stamp(steel,[(.12,.41),(2.282,.92),(2.15,-1.432),(.31,-1.03)],-1.94,-2.18)
                for k in range(4):box(oxide,(.56+.408*k,-.376,-2.202),(.235,1.07,.12),.039,(0,0,-12))
            else:
                for j in range(rank):box(ivory,(a*(.012+.33*j),1.41,-width-.163),(.19,.53,.128),.032,(0,0,-22*a))
        group('Shin'+side,baseOrigins['Shin'+side])
        cyl(steel,(0,0,0),1.589*span,2.18*span)
        box(black,(0,-1.59,0),(1.91*span,2.87,1.89*span),.28)
        for j in [-1,1]:
            rod(chrome,(j*.72*span,-.15,.832*span),(j*.72*span,-3.14,1.04*span),.32*span,8)
        stamp(oxide,[(x*span,y) for x,y in [(-1.23,-.21),(0,.832),(1.23,-.21),(.874,-2.61),(0,-3.02),(-.874,-2.61)]],-.62*span,-1.492*span,.137)
        stamp(steel,[(x*span,y) for x,y in [(-.88,-.37),(0,.38),(.88,-.37),(0,-1.03)]],-1.367*span,-1.662*span)
        for j in range(3):box(black,(0,-1.49-j*.306,-1.505*span),(1.26*span,.174,.16),.048)

def varken_finish():
    raw=palette.copy()
    for slot in [paint,oxide,ivory]:
        base=rgb('9D2630' if slot!=ivory else 'DDCC9D')
        for i in range(24):raw[slot*32+i]=np.clip(np.rint(base*(1+.026*(i-13))*(.68 if slot==oxide else 1)),0,255)
    atlas2=image('Varken_Paint',raw[idx]/255)
    custom=mat.copy();custom.name='Varken | oxblood ceramic'
    for node in custom.node_tree.nodes:
        if node.type=='TEX_IMAGE' and node.image==atlas:node.image=atlas2
    return custom

def imperial_library():
    global parts,origins,proxy,mat
    # Clone the exact game's existing lower limbs and tools in the review scene.
    library={ob.name:ob for ob in scene.objects}
    mat=varken_finish()
    original=list(scene.collection.children)
    for rank,x in [(1,19),(2,1),(3,-17)]:
        parts={};origins={};proxy={}
        imperial_frame(rank)
        tag='VK'+str(rank)
        obs,total=emit_parts(tag,lambda n:tag+'_'+n)
        groupName=tag+' / '+['','SCOUT','RAIDER','BREAKER'][rank]
        col=bpy.data.collections.new(groupName);scene.collection.children.link(col)
        for obj in obs:
            scene.collection.objects.unlink(obj)
            col.objects.link(obj)
            obj.name=tag+'_'+obj.name;obj.data.name=obj.name
            obj.location.x+=x
        for key in ['BootL','BootR','ThighL','ThighR','Gun','Rotor','Drive','Ram']:
            scout=rank==1 and key.startswith(('Boot','Thigh'))
            source=library[('L03_' if scout else 'D07_')+key]
            obj=source.copy();obj.data=source.data.copy();obj.data.materials[0]=mat;obj.name=tag+'_'+key
            obj.location.x+=x-(25.5 if scout else 8.5)
            col.objects.link(obj)
        for obj in col.objects:
            obj.location=V((x,0,0))+Matrix.Rotation(.39,3,'Z')@(obj.location-V((x,0,0)))
            obj.rotation_euler.rotate(Matrix.Rotation(.39,3,'Z'))
        print(groupName,'unique triangles',total)
    for col in original:
        for obj in list(col.objects):bpy.data.objects.remove(obj,do_unlink=True)
        bpy.data.collections.remove(col)
    bpy.ops.wm.save_as_mainfile(filepath=str(build/'Varken083.blend'),compress=True)
