-- Interface doubles for Luau CLI. No rendering, physics or CFrame orientation math.
local noop=function() end
local UDim={new=noop}
local list={}
local mt={}
local vec={}
local function v(x,y,z) return setmetatable({X=x,Y=y,Z=z},vec) end
vec.__index=function(a,k)
 if k=='Magnitude' then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z) end
 if k=='Unit' then return a*(1/a.Magnitude) end
 if k=='Lerp' then return function(a,b,t) return a+(b-a)*t end end
 if k=='Cross' then return function(a,b)return v(a.Y*b.Z-a.Z*b.Y,a.Z*b.X-a.X*b.Z,a.X*b.Y-a.Y*b.X) end end
 error(k)
end
vec.__add=function(a,b)return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
vec.__sub=function(a,b)return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
vec.__unm=function(a)return v(-a.X,-a.Y,-a.Z)end
vec.__mul=function(a,k)return v(a.X*k,a.Y*k,a.Z*k)end
local Vector3={new=v}
local function cf(x,y,z)
 local p=type(x)=='table' and x or v(x or 0,y or 0,z or 0)
 assert(p.X==p.X and p.Y==p.Y and p.Z==p.Z)
 return setmetatable({Position=p,RightVector=v(1,0,0),LookVector=v(0,0,-1)},mt)
end
mt.__mul=function(a,b) return cf(a.Position+b.Position) end
mt.__index=function(a,k)
 if k=='Rotation' then return cf() end
 if k=='ToObjectSpace' then return function(a,b)return cf(b.Position-a.Position)end end
 if k=='VectorToObjectSpace' then return function(a,b)return b end end
 if k=='PointToWorldSpace' then return function(a,b)return a.Position+b end end
 error(k)
end
local CFrame={new=cf,Angles=function()return cf() end,lookAt=cf}
local Enum=setmetatable({RenderPriority={Camera={Value=200}}},{__index=function(t,k) t[k]=setmetatable({},{__index=function(_,a)return a end});return t[k] end})
local created={}
local Instance={new=function(n)
 local o={ClassName=n,raw={},Destroy=noop,Activated={Connect=function(self,fn)self.fn=fn end},Play=noop,Emit=noop,Clear=noop}
 table.insert(created,o)
 return o
end}
local Random={new=function()return {NextNumber=function(_,a,b)return a or .5 end}end}
local Color3={fromRGB=noop,fromHex=noop}
local UDim2={fromOffset=noop,fromScale=function(x,y)return {x=x,y=y}end}
local Vector2={new=v}
local function obj(name,children)
 return {Name=name,FindFirstChild=noop,GetDescendants=function() return {} end,Destroy=noop,Clone=function()
    local function copy(x)
        if type(x)~='table' or getmetatable(x) then return x end
        local t={}
        for key,value in x do t[key]=copy(value) end
        if t.raw then return obj(t.Name,t.raw) end
        return t
    end
    return obj(name,copy(children))
 end,GetChildren=function()local t={} for _,p in children do if not p.removed then table.insert(t,p) end end return t end,raw=children,WaitForChild=function(_,key)for _,o in children do if o.Name==key then return o end end error(key) end}
end
local function signal()return {Connect=function(self,f)self.fn=f end}end
local input={InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),WindowFocusReleased=signal(),GetFocusedTextBox=noop,GetMouseDelta=function()return {X=0}end}
local run={BindToRenderStep=function(_,_,_,f)list.frame=f end}
local workspace=obj('workspace',{})
workspace.CurrentCamera={ViewportSize={X=1366,Y=768}}
workspace.BulkMoveTo=function(self,parts,frames)assert(#parts==#frames and #frames>=16) for i,p in parts do p.CFrame=frames[i] end end
local services={Lighting={},Players={LocalPlayer=obj('player',{obj('PlayerGui',{})})},UserInputService=input,RunService=run,ReplicatedStorage={WaitForChild=function(_,s)return s end},SoundService={},GuiService={MenuOpened=signal()},StarterGui={SetCoreGuiEnabled=noop}}
local game={GetService=function(_,k)return services[k] end,IsLoaded=function()return true end}
local NumberRange={new=noop}
local ColorSequence={new=noop}
local NumberSequence={new=noop}
local NumberSequenceKeypoint={new=noop}
local root={Position=v(-5,3,439)}
services.Players.LocalPlayer.Character={GetDescendants=function()return {}end,FindFirstChild=function()return root end,FindFirstChildOfClass=function()return 'avatar' end}
local deferred={}
local task={defer=function(fn)table.insert(deferred,fn)end,wait=noop}
local sent={}
local mockWire={OnClientEvent=signal(),FireServer=function(_,...) table.insert(sent,{...}) end}
function services.ReplicatedStorage:WaitForChild(n) return n=='DuelWire' and mockWire or n end
