"""Detail the shared PBR sheet before packing. Retain the 256-entry colour LUT
so the existing 4/3/1 image tiers and dynamic paint shader can all use it."""
for m,values in enumerate(tiles):
    if m==amber:continue
    inner=np.maximum(edge-8,0)
    base=values.astype('int32')-32*m
    rolled=noise(12,137)
    pits=noise(51,71)
    falloff=np.exp(-inner/13)
    oil=noise(4,6)+.75*noise(16,3)
    grain=noise(64,79)+.22*pits
    shaded=np.clip(base+np.rint(1.21*noise(13,15)+.8*grain-4*falloff+np.minimum(oil,0)*1.45),0,23)
    if m in (steel,chrome):
        shaded=np.clip(shaded+np.rint(rolled*1.7),0,23)
    values[base<24]=(shaded+32*m).astype('uint8')[base<24]
    if m in (steel,black):
        # Rolled flanges, dark punched seam and grease along the folded edge.
        seam=abs(inner-9)
        values[(seam<2)&(grain<1.58)]=32*m+29
        values[(inner==11)&(pits>-.82)]=32*m+26
        values[(inner<28)&(oil<-1.41)]=32*m+28
    if m in (paint,oxide,ivory):
        # Paint chips are largest at the corners where the primer shows through.
        corner=np.minimum(x,255-x)+np.minimum(y,255-y)
        wear=noise(14,17)+.66*pits+.47*noise(110,99)
        peeled=(inner<2+3*wear+np.maximum(0,(47-corner)*.24))&(wear>.22)
        values[peeled]=32*m+24
        values[peeled&(wear>.89)]=32*m+25
        values[peeled&(wear>1.46)]=32*m+26
        values[(inner<17)&(oil<-1.47)]=32*m+27
    if m==oxide:
        # Paired weld and heat affected zone on the red-oxide underframe.
        bead=np.abs(y-206-1.3*np.sin(x*.61)-.52*grain)
        values[(bead<8)&(inner>13)]=32*m+24
        values[(bead<3.4)&(inner>13)]=32*m+25
        values[(bead<2.3)&(inner>13)&(np.cos(x*.79)>.2)]=32*m+26
    if m==chrome:
        for i in (30,31):
            palette[32*m+i]=rgb('756859' if i==30 else '57536A')
            channels[32*m+i]=(129,214,125)
        heat=y+noise(20,3)*5
        values[(heat>200)&(heat<215)]=32*m+30
        values[(heat>=215)&(heat<229)]=32*m+31
    if m==rubber:
        values[(y%12==0)&(inner>8)]=32*m+3
        values[(y%12==1)&(inner>8)]=32*m+18
    for i in range(24):
        rough,metallic,height=channels[32*m+i]
        channels[32*m+i]=(int(np.clip(rough+(13-i)*1.12,45,245)),metallic,123+round(i*.58))
    for i,h in enumerate([115,112,118,121,123,111]):
        rough,metallic,_=channels[32*m+24+i]
        channels[32*m+24+i]=(rough,metallic,h)
# Slots in the stencil swatch are also used for the Varken warning lenses.
palette[32*amber+14]=rgb('F02319')
channels[32*amber+14]=(71,18,130)
