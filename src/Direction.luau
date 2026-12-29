-- Blender-authored controls. Sample at render rate, independently of the combat clock.
local D={}
local clips
function D.sample(name,t)
    if not clips then clips=require(game:GetService('ReplicatedStorage'):WaitForChild('Motion')) end
    local clip=clips[name]
    local f=math.clamp(t*clips.fps+1,1,#clip)
    local i=math.floor(f)
    local a,b=clip[i],clip[math.min(i+1,#clip)]
    local pose=table.create(15)
    for k=1,15 do pose[k]=a[k]+(b[k]-a[k])*(f-i) end
    return pose
end
function D.ease(t)
    t=math.clamp(t,0,1)
    return t*t*(3-2*t)
end
function D.shock(t,strength)
    if t<0 or t>1.25 then return CFrame.new() end
    local a=math.exp(-5*t)*strength
    return CFrame.new(0,.15*a*math.sin(t*37),0)*CFrame.Angles(.044*a*math.sin(t*40),.024*a*math.sin(t*27),.065*a*math.sin(t*19))
end
function D.camera(cf,fov)
    local camera=workspace.CurrentCamera
    camera.CameraType=Enum.CameraType.Scriptable
    camera.CFrame=cf
    camera.Focus=cf*CFrame.new(0,0,-14)
    camera.FieldOfView=fov
end
return D
