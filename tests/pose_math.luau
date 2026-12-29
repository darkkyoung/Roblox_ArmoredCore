-- Orientation-aware CFrame subset for the chapter smoke test. The CPU test
-- doesn't emulate lighting, camera near-clip or the engine's interpolation.
local function transform(p,x,y,z)
    local function check(a) assert(a.X==a.X and a.Y==a.Y and a.Z==a.Z,'non-finite pose') end
    check(p);check(x);check(y);check(z)
    return setmetatable({Position=p,RightVector=x,UpVector=y,LookVector=-z},mt)
end
local function rotation(a,b)
    return a.RightVector*b.X+a.UpVector*b.Y-a.LookVector*b.Z
end
local function dot(a,b)return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
local function inverse(a,b)
    return v(dot(a.RightVector,b),dot(a.UpVector,b),-dot(a.LookVector,b))
end
local function lookAt(p,f,u)
    local z=(p-f).Unit
    local x=(u or v(0,1,0)):Cross(z)
    if x.Magnitude<1e-7 then x=v(1,0,0):Cross(z) end
    return transform(p,x.Unit,z:Cross(x.Unit),z)
end
cf=function(x,y,z)
    local p=type(x)=='table' and x or v(x or 0,y or 0,z or 0)
    return transform(p,v(1,0,0),v(0,1,0),v(0,0,1))
end
CFrame.new=cf
CFrame.lookAt=lookAt
CFrame.Angles=function(x,y,z)
    local a,b,c,d,e,f=math.sin(x),math.cos(x),math.sin(y),math.cos(y),math.sin(z),math.cos(z)
    return transform(v(0,0,0),v(d*f,b*e+a*c*f,a*e-b*c*f),v(-d*e,b*f-a*c*e,a*f+b*c*e),v(c,-a*d,b*d))
end
mt.__index=function(a,k)
    if k=='Rotation' then return transform(v(0,0,0),a.RightVector,a.UpVector,-a.LookVector) end
    if k=='ToObjectSpace' then return function(a,b)
        return transform(inverse(a,b.Position-a.Position),inverse(a,b.RightVector),inverse(a,b.UpVector),inverse(a,-b.LookVector))
    end end
    if k=='VectorToObjectSpace' then return inverse end
    if k=='PointToWorldSpace' then return function(a,b)return rotation(a,b)+a.Position end end
    if k=='Lerp' then return function(a,b,t)
        local p=a.Position:Lerp(b.Position,t)
        return lookAt(p,p+a.LookVector:Lerp(b.LookVector,t),a.UpVector:Lerp(b.UpVector,t))
    end end
    error(k)
end
mt.__mul=function(a,b)
    return transform(a.Position+rotation(a,b.Position),rotation(a,b.RightVector),rotation(a,b.UpVector),rotation(a,-b.LookVector))
end
mt.__add=function(a,b)return transform(a.Position+b,a.RightVector,a.UpVector,-a.LookVector)end
Color3.fromHex=function(s)return s end
