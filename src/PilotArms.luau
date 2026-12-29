-- First-person stunt double. Pinned palm targets keep contact with deck and ladder.
local P={}
local C,V,A=CFrame.new,Vector3.new,CFrame.Angles
local sin,cos=math.sin,math.cos
local function segment(p,a,b)
    local length=math.max(.01,(b-a).Magnitude)
    p.Size=V(p.Size.X,p.Size.Y,length)
    p.CFrame=CFrame.lookAt((a+b)*.5,b)
    return p.CFrame,length
end
local function wearable(source,o,part,key,size,tint)
    local skin=source and source:FindFirstChild(key)
    local mesh=skin and skin:FindFirstChild(key)
    if mesh then
        local p=mesh:Clone()
        p.Parent=o;p.CastShadow=false
        return p,mesh.Position-skin.Origin.Position
    end
    return part(o,key,C(),size.X,size.Y,size.Z,tint),V(0,0,0)
end
function P.new(parent,part,cache)
    local model=Instance.new('Model');model.Name='Pilot • C07';model.Parent=parent
    local self={model=model,arms={}}
    for _,s in {-1,1} do
        local function make(key,w,h,d,c)
            local p=part(model,key,C(),w,h,d,c)
            p.CastShadow=false
            return p
        end
        local hand,handOffset=wearable(cache,model,part,'Gauntlet',V(.48,.29,.5),'313841')
        local sleeve,offset=wearable(cache,model,part,'Bracer',V(.53,.49,1),'AD4B21')
        local arm={hand=hand,offset=handOffset,forearm=sleeve,mid=offset,upper=make('Pressure suit',.62,.62,1,'202934'),
            cuff=make('Seal',.51,.46,.19,'171F28'),digits={},thumb=make('Thumb',.158,.147,.34,'262E37')}
        for i=1,4 do
            arm.digits[i]={make('Knuckle',.107,.124,.197,'333F4A'),make('Pad',.104,.112,.166,'171F28')}
        end
        self.arms[s]=arm
    end
    function self:pose(root,row,slope,shake,fov)
        local eye=root*C(row[1],row[2],row[3])
        local aim=eye*A(math.rad(row[4]),math.rad(row[5]),math.rad(row[6]))*(shake or C())
        for s,arm in self.arms do
            local i=s<0 and 7 or 10
            local grip=math.clamp(row[s<0 and 13 or 14],0,1)
            local palm=root*C(row[i],row[i+1],row[i+2])*A(slope,s*-.08,s*grip*.17)
            local wrist=(palm*C(0,0,.18)).Position
            local shoulder=(eye*C(s*.72,-.68,.3)).Position
            local line=wrist-shoulder
            local axis=line.Unit
            local side=root.RightVector*s
            local pole=side*.85+V(0,-1,0)-root.LookVector*.61
            local elbow=(wrist+shoulder)*.5+axis:Cross(pole:Cross(axis)).Unit*math.sqrt(math.max(.035,1.19^2-line.Magnitude^2*.25))
            segment(arm.upper,shoulder,elbow)
            local base,len=segment(arm.forearm,elbow,wrist)
            local m=arm.mid
            arm.forearm.CFrame=base*C(m.X,m.Y,m.Z*len)
            arm.cuff.CFrame=palm*C(0,0,.21)
            arm.hand.CFrame=palm*C(arm.offset)
            arm.thumb.CFrame=palm*C(-s*.27,-.04-.06*grip,-.045)*A(-.35,-s*.47,0)
            for j,f in arm.digits do
                local knuckle=palm*C((j-2.5)*.116*s,0,-.208)*A(-grip*1.12,.05*s*(2.5-j),0)
                f[1].CFrame=knuckle*C(0,0,-.092)
                f[2].CFrame=knuckle*C(0,0,-.182)*A(-.09-grip*1.22,0,0)*C(0,0,-.074)
            end
        end
        local director=require(game:GetService('ReplicatedStorage'):WaitForChild('Direction'))
        director.camera(aim,fov)
    end
    function self:limp(root,phase,moving,pitch,shake)
        -- Short weak right step, heavier left plant, braced right hand.
        local left=math.max(0,sin(phase))
        local drag=math.max(0,-sin(phase))
        local dx=.125*sin(phase)*moving
        local y=4.5-(left*.29+drag*.089)*moving
        local swing=.39*cos(phase)*moving
        local row={dx,y,0,math.deg(pitch)-left*3*moving,0,-dx*28,
            -.95+dx,y-1.24+left*.28,-1.04+swing,.6+dx,y-1.06+.08*drag,-1.29-.2*swing,.35,.82}
        self:pose(root,row,-.11,shake,76)
    end
    return self
end
return P
