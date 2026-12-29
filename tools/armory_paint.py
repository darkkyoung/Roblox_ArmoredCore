"""Small industrial ID plates, enamel caps and vented grating on the shared
1024x512 sheet. Artwork is rasterized once, never built of Parts or 3D text.
The left 40 pixels of swatch 4 retain the old ivory reflectors."""
ID_START,TEETH,GRATE=16,24,25
plates={k:(42+106*((k-16)%2),4+50*((k-16)//2),104,48) for k in range(16,26)}

def armory_paint():
    # A narrow industrial stencil with square terminals and open bridges.
    letters={
        'M':['10001','11011','11111','10101','10001','10001','10001'],
        'R':['11110','10001','10001','11110','10100','10010','10001'],
        '0':['01110','11011','10001','10001','10001','11011','01110'],
        '1':['00100','01100','10100','00100','00100','00100','11111'],
        '2':['11110','00001','00001','01110','10000','10000','11111'],
        '3':['11110','00001','00001','01110','00001','00001','11110'],
        '4':['10010','10010','10010','10010','11111','00010','00010']}
    Y,X=np.mgrid[:48,:104]
    random=np.random.default_rng(85018)
    for k,(u,v,w,h) in plates.items():
        grain=random.normal(0,1.55,(h,w))
        rough=random.uniform(size=(h,w))
        p=(32*black+np.clip(11+grain+2*np.sin(Y*.5),2,21)).astype('uint8')
        def rect(l,t,r,b):
            return (X>=l)&(X<r)&(Y>=t)&(Y<b)
        def wet(mask,ink):
            # Debossed edge, bare steel chips and dry ink.
            p[np.roll(mask,1,axis=0)&~mask]=32*steel+29
            p[mask&(rough>.048)]=ink
            p[mask&(rough<.017)]=32*steel+24
        if k<24:
            code=('M' if k<20 else 'R')+'0'+str(1+(k-16)%4)
            mask=np.zeros_like(X,dtype=bool)
            for j,ch in enumerate(code):
                for iy,row in enumerate(letters[ch]):
                    for ix,bit in enumerate(row):
                        if bit=='1':
                            x=13+22*j+ix*3.6;y=10+iy*4
                            mask|=rect(x,y,x+3.61,y+4)
            wet(mask,30)
            wet(rect(79,10,82,38),32*steel+18)
            # Rows of amber notches indicate the model index even without text.
            for i in range(4):
                y=33-i*7
                wet(rect(85,y,94,y+4),32*amber+13 if i<=(k-16)%4 else 32*steel+4)
        elif k==TEETH:
            field=rect(8,9,96,39)
            mask=field&(((X+Y//2)%25)<12)
            wet(mask,32*amber+13)
            wet(field&((Y==10)|(Y==37)),32*steel+23)
        else:
            p[:]=32*steel+np.clip(11+grain,0,22).astype('uint8')
            field=rect(8,8,96,40)
            slit=((X+Y//2)%13)
            p[field&(slit<8)]=32*black+29
            p[field&(slit==8)]=32*chrome+17
            p[field&(slit==12)]=32*steel+4
        p[rect(6,6,98,7)]=32*steel+18
        p[rect(6,41,98,42)]=32*steel+4
        tiles[ivory][v:v+h,u:u+w]=p
armory_paint()
