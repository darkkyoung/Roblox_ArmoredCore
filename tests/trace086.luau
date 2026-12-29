-- Capture the map actually constructed by CargoDeck.build in an isolated
-- model tree. All mesh dimensions and centres come from the two places.
local V=Vector3.new
local Content={fromObject=function(o)return o end}
local ini=0
services.AssetService={CreateEditableImage=function(api,args)
    assert(args.Size.X==128)
    ini+=1
    return {WritePixelsBuffer=function(_,at,size,b)
        assert(buffer.len(b)==65536 and buffer.readu8(b,3)==0)
        assert(buffer.readu8(b,(64*128+64)*4+3)>128)
        local bytes={}
        for i=0,65535 do bytes[i+1]=string.format('%02x',buffer.readu8(b,i)) end
        print('MASK','086',table.concat(bytes))
    end}
end}
local function build(Deck,label,mode,cp)
    local template=Instance.new('Model')
    template.Name='Wreck'
    local function place(key,parent,at)
        local m=assert(meshes[key],key)
        local p=Deck.part(parent,key,at*cf(m[1]),m[2].X,m[2].Y,m[2].Z,'FFFFFF')
        p.Mesh=key
        return p,m[1]
    end
    -- Static wreck count for v0.8.5: 14 original joints, 14 rigid
    -- pieces and four sensor lamps, all copied from the D07 template.
    for k,t in joints do
        local joint=Deck.part(template,'Joint',cf(t),.1,.1,.1,'111111')
        joint.Transparency=1
        place(k,template,cf(t))
    end
    for _,p in sensors do Deck.part(template,'Sensor',cf(p),.2,.15,.1,'FFD899',true)end
    local loader={}
    function loader.detail(key,parent,at)
        if mode=='basic' or key==mode then return end
        return place(key,parent,at)
    end
    function loader.fittings(root)
        if mode=='basic' then return end
        for _,socket in root.Sockets:GetChildren() do
            place(socket.Name,socket,socket.Origin.CFrame)
            for _,p in socket:GetChildren() do if p.Name=='Proxy' then p:Destroy() end end
        end
    end
    local sim=D.start(M,cp)
    local o=Deck.build(D,sim,loader,template)
    assert(#o.cover==6 and #o.arms==2 and #o.pads==2 and #o.bays==3)
    for _,k in {'entry','shop','exit','debris'} do
        local r=o.hatches[k]
        assert(r.lift==(sim[k].open and 1 or 0))
        for _,p in r.m:GetChildren() do
            if p.CFrame then assert(math.abs(p.Position.Z-sim[k].z)<4) end
        end
    end
    if Deck.damage then
        assert(#o.vents==3 and #o.smoke==5)
        local peak,sparks,banks=0,0,0
        local fx={sparks=function(_,count)sparks+=count end}
        -- Sample both sideways legs as well as the path to the fourth pod.
        local last=V(0,9,D.z(0))
        local path,total={},0
        for _,pos in D.route do
            local nextPos=V(pos[1],9,D.z(pos[2]))
            local length=(nextPos-last).Magnitude
            table.insert(path,{origin=last,step=(nextPos-last)/length,from=total})
            total+=length
            last=nextPos
        end
        for k=0,200 do
            local distance=k*total/200
            local leg=path[1]
            for _,item in path do if item.from<=distance then leg=item end end
            local eye=leg.origin+leg.step*(distance-leg.from)
            sparks=0
            Deck.damage(o,eye,k*.35,fx)
            local active=0
            for _,bank in o.power do
                if bank.lamp.Enabled then active+=1 end
                local span=(bank.pos-eye).Magnitude
                if span<bank.on then assert(bank.lamp.Enabled) end
                if span>=bank.off then assert(not bank.lamp.Enabled) end
            end
            banks=math.max(banks,active)
            local n=0
            for _,f in o.smoke do
                if f.Enabled then
                    n+=f.Rate
                    assert((f.Parent.Position-eye).Magnitude<99)
                end
            end
            peak=math.max(peak,n)
            assert(sparks<=6 and n<=33)
        end
        assert(peak>0 and banks<#o.power*.65)
        local turns=0
        for _,p in o.root.Structure:GetChildren() do
            if p.Color=='F2B455' and p.Size.X==.73 then
                local idx=math.abs(p.Position.Z-D.z(D.route[2][2]))<3 and 2 or 5
                local sign=math.sign(D.route[idx+1][1]-D.route[idx][1])
                local arm=D.z(D.route[idx][2])-p.Position.Z
                assert(arm*p.CFrame.LookVector.X*sign<0)
                turns+=1
            end
        end
        assert(turns==12)
        if not mode then print('A',label,#o.power,banks,peak) end
        Deck.damage(o,V(0,8,D.z(40)),8,nil,true)
        for _,f in o.smoke do assert(not f.Enabled) end
        Deck.damage(o,V(0,8,D.z(35)),0)
    end
    local function xyz(p)return string.format('%.6f %.6f %.6f',p.X,p.Y,p.Z)end
    local function visit(p)
        if p.ClassName=='Part' then
            local q=p.CFrame
            if p.Name~='Joint' and p.Parent.Name~='Wreck' then
                assert(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery,p.Name)
            end
            if not mode then
                print('P',label,p.Name,p.Mesh or '.',p.Shape or 'Box',p.Color,p.Material,p.Transparency,
                    xyz(p.Size),xyz(q.Position),xyz(q.RightVector),xyz(q.UpVector),xyz(-q.LookVector),p.Parent.Name)
            end
        elseif not mode and p.ClassName=='PointLight' then
            print('L',label,p.Color,p.Range,p.Brightness,xyz(p.Parent.Position),p.Enabled~=false)
        elseif not mode and p.ClassName=='TextLabel' then
            local s=p.Parent.Parent
            print('T',label,p.Text,p.TextColor3,xyz(s.Size),xyz(s.Position),xyz(s.CFrame.RightVector),xyz(s.CFrame.UpVector),xyz(-s.CFrame.LookVector))
        end
        for _,ch in p:GetChildren() do visit(ch)end
    end
    visit(o.root)
    if not mode then print('E',label,#o.smoke,#o.leaks) end
    o.root:Destroy()
end
build(previous,'085',nil,1)
build(current,'086',nil,1)
for i,mode in {'basic','Breach','Carcass','Bulkhead'} do build(current,'086',mode,i) end
assert(ini==1)
-- Simulate a device that cannot create any new image allocation.
services.AssetService.CreateEditableImage=function()return nil end
build(noImage,'086','no-image',1)
assert(ini==1)
