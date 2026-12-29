"""Paint masks for Forge. Reuse the single 256px stencil tile with two
reserved optical strips. Coordinates stay inside every island after UV8 rounding."""
ANVIL,LOCK=8,9
FLEET={code:10+i for i,code in enumerate(('L03','D07','H09','S14'))}
# A 104 × 76 image per mark. Reserve two UV steps on every edge for filtering.
badges={k:(32+112*((k-8)%2),6+84*((k-8)//2),104,76) for k in range(8,14)}
def forge_marks():
    sheet=tiles[paint].copy()
    sheet[:,:17]=amber*32+13
    sheet[:,17:26]=amber*32+14
    Y,X=np.mgrid[:76,:104]
    def polygon(points):
        field=np.zeros_like(X,dtype=bool)
        for (ax,ay),(bx,by) in zip(points,points[1:]+points[:1]):
            if ay==by:continue
            field^=((ay>Y)!=(by>Y)) & (X<(bx-ax)*(Y-ay)/(by-ay)+ax)
        return field
    def rect(x0,y0,x1,y1):
        return (X>=x0)&(X<x1)&(Y>=y0)&(Y<y1)
    def digit(c,left):
        def r(x0,y0,x1,y1):return rect(x0+left,y0,x1+left,y1)
        def poly(points):return polygon([(left+i,j) for i,j in points])
        if c=='1':return poly([(3,22),(14,14),(24,14),(24,62),(13,62),(13,27),(3,32)])
        if c=='7':return poly([(0,14),(31,14),(31,24),(17,62),(5,62),(20,24),(0,24)])
        if c=='3':
            return ((r(1,14,23,23)|r(6,33,23,42)|r(1,53,23,62)) |
                    poly([(22,14),(30,21),(30,33),(25,37),(30,42),(30,55),(22,62),(20,62),(20,14)]))
        if c=='4':return poly([(3,14),(13,14),(7,39),(18,39),(18,24),(28,24),(28,39),(33,39),(33,48),(28,48),(28,62),(18,62),(18,48),(-2,48),(-2,39)])
        ring=poly([(7,14),(24,14),(31,21),(31,55),(24,62),(7,62),(0,55),(0,21)])
        if c=='9':return ring&~(r(10,23,21,35)|r(0,43,21,53))
        return ring&~(r(10,23,21,53)|r(14,8,17,65))
    rand=np.random.default_rng(8407)
    for k,(u,v,w,h) in badges.items():
        source=tiles[black if k==LOCK else paint]
        texels=source[30+np.floor(Y*2.52).astype(int),23+np.floor(X*2.01).astype(int)].copy()
        if k==ANVIL:
            # Stepped hardy, tapered horn, cut-in waist and the foot of an anvil.
            mask=polygon([(12,24),(32,24),(32,17),(87,17),(87,34),(72,34),(65,43),
                          (65,49),(79,55),(79,61),(31,61),(31,55),(46,49),
                          (46,41),(37,34),(23,34)]) & ~rect(64,15,70,24)
            # Stamped negative cut at the heel, sized to leave breathing room
            # between the die mark and its four clamping points.
            mask=mask[np.clip(np.rint((Y-38)*1.22+38).astype(int),0,h-1),
                      np.clip(np.rint((X-52)*1.29+52).astype(int),0,w-1)]
        elif k==LOCK:
            mask=polygon([(48,12),(56,12),(86,58),(83,63),(21,63),(18,58)]) & ~(rect(48,27,56,45)|rect(48,49,56,55))
        else:
            a,b=list(FLEET)[k-10][-2:]
            mask=digit(a,17)|digit(b,56)
            mask=mask[np.clip(np.rint((Y-38)*1.11+38).astype(int),0,h-1),
                      np.clip(np.rint((X-52)*1.11+52).astype(int),0,w-1)]
        # Underpaint remains visible in scratches. No geometry above the skin.
        under=(np.roll(mask,2,axis=0)|np.roll(mask,1,axis=1))&~mask
        texels[under]=31
        worn=rand.uniform(size=(h,w))
        texels[mask&(worn>.044)]=amber*32+13 if k==LOCK else 30
        texels[mask&(worn<.012)]=25
        sheet[v:v+h,u:u+w]=texels
    tiles[amber]=sheet
forge_marks()
