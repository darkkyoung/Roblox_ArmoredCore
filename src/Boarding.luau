-- Shared deck animation. A local visual double leaves the lobby character at its spawn.
local B={}
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
-- Pose the local R6/R15 double from its rest transforms without changing the player.
local binds=setmetatable({},{__mode='k'})
function B.pose(pilot,root,swing,ladder)
    local rest=binds[pilot]
    if not rest then
        rest={}
        local origin=pilot:GetPivot()
        for _,part in pilot:GetDescendants() do
            if not part:IsA('BasePart') then continue end
            local name=part.Name
            local sign=name:find('Left') and -1 or name:find('Right') and 1 or 0
            local arm=name:find('Arm') or name:find('Hand')
            local leg=name:find('Leg') or name:find('Foot')
            local bind=origin:ToObjectSpace(part.CFrame)
            local joint=sign~=0 and (arm or leg) and C(bind.Position.X,arm and 1 or -.85,0)
            table.insert(rest,{part,bind,joint,sign,arm})
        end
        binds[pilot]=rest
    end
    for _,b in rest do
        local localFrame=b[2]
        if b[3] then
            local angle=b[5] and (ladder*1.5-swing*b[4]*.53) or (ladder*.3+swing*b[4]*.54)
            localFrame=b[3]*A(angle,0,0)*b[3]:ToObjectSpace(b[2])
        end
        b[1].CFrame=root*localFrame
    end
end
function B.pilot(player,parent)
    local char=player.Character
    if char and char:FindFirstChild('HumanoidRootPart') then
        local save=char.Archivable;char.Archivable=true
        local m=char:Clone();char.Archivable=save
        for _,v in m:GetDescendants() do
            if v:IsA('BasePart') then
                v.Anchored=true;v.CanCollide=false;v.CanQuery=false;v.CanTouch=false;v.LocalTransparencyModifier=0
            elseif v:IsA('LuaSourceContainer') or v:IsA('Animator') then v:Destroy()
            elseif v:IsA('Humanoid') then v.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None end
        end
        m.Name='Pilot';m.Parent=parent;return m
    end
end
function B.new(root,player,part,play,avatar)
    local m=Instance.new('Model');m.Name='Boarding';m.Parent=workspace
    local pilot=avatar or B.pilot(player,m)
    if pilot then pilot.Parent=m end
    local hatch=part(m,'Canopy',root,4.6,4,.45,'B84B16')
    local seat=part(m,'Seat',root*C(0,8,-2.68),4.1,3.76,.23,'141B21')
    for _,j in {-1,1} do
        part(m,'Hydraulic',root*C(j*2.05,3.6,-4.7)*A(.33,0,0),.18,8,.2,'E8AA33')
    end
    for i=1,9 do part(m,'Step',root*C(0,i*.76,-6+i*.26),4,.13,.6,'A7B0B7') end
    local last=-1
    return {model=m,step=function(t)
        local function phase(start,duration) return math.clamp((t-start)/duration,0,1) end
        local f=phase(0,.57)
        if pilot then
            B.pose(pilot,root*C(0,3+6.1*f,-10+6.7*f)*A(0,math.pi,math.sin(f*28)*.045),math.sin(f*28),math.min(1,f*5))
            if f>=1 then pilot:Destroy();pilot=nil end
        end
        hatch.CFrame=root*C(0,10,-3)*A(-1.51*(1-phase(.51,.19)),0,0)*C(0,-2,0)
        for _,a in {{0,'servo'},{.54,'air'},{.7,'shell'},{.84,'step'}} do
            if last<a[1] and t>=a[1] then play(a[2],.46,.82) end
        end
        last=t
        local cam=workspace.CurrentCamera
        cam.CameraType=Enum.CameraType.Scriptable
        local pos=root:PointToWorldSpace(V(-12+24*t,4+8*t,-21+4*math.sin(t*3)))
        local look=root:PointToWorldSpace(V(0,7,0))
        cam.CFrame=CFrame.lookAt(pos,look);cam.Focus=C(look);cam.FieldOfView=50
    end}
end
return B
