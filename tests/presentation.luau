-- Add an instance tree and unrotated pivots to the existing CPU doubles.
local rawNew=Instance.new
mt.__add=function(a,b)return cf(a.Position+b)end
vec.__div=function(a,k)return a*(1/k)end
local tree={}
local meta={}
local function children(s)
    local t={}
    for _,v in tree[s] or {} do if v.Parent==s then table.insert(t,v) end end
    return t
end
function meta:__index(k)
    if k=='Parent' then return self._parent end
    if k=='Position' and self.CFrame then return self.CFrame.Position end
    if k=='GetChildren' then return children end
    if k=='FindFirstChild' or k=='WaitForChild' then return function(self,key)
        for _,d in children(self) do if d.Name==key then return d end end
    end end
    if k=='GetPivot' then return function(o) return o.pivot or cf() end end
    if k=='PivotTo' then return function(o,p)o.pivot=p end end
    if k=='GetDescendants' then return function(o)return children(o)end end
    if k=='IsA' then return function(o,cls)return cls==o.ClassName or cls=='BasePart' and o.ClassName=='Part' end end
    if k=='Clone' then return function(o)local m=Instance.new(o.ClassName);m.Name=o.Name;return m end end
    if k~='CFrame' then return self:FindFirstChild(k) end
end
function meta:__newindex(k,v)
    if k=='Parent' then
        rawset(self,'_parent',v)
        if v then tree[v]=tree[v] or {};table.insert(tree[v],self) end
    else rawset(self,k,v) end
end
Instance.new=function(cls)
    local o=rawNew(cls)
    if cls=='Part' then o.Transparency=0 end
    return setmetatable(o,meta)
end
UDim2.new=noop
local rs=services.ReplicatedStorage
for k in modules do rs[k]=k end
workspace.CurrentCamera.WorldToViewportPoint=function(_,p)return v(620,370,1),true end
local function make()
    local m=Instance.new('Model')
    for _,name in {'Gun','Rotor','Drive','Ram','BootR'} do
        local n=Instance.new('Model');n.Name=name;n.Parent=m
        Instance.new('Part').Parent=n
    end
    m.Clone=make;return m
end
local function rig()
    return {cockpit=noop,draw=noop,feet={},fist=v(0,7,0),muzzle=v(0,7,0)}
end
local saved=1
local images,inside,frozen=0,false,false
local args={player={WaitForChild=noop},template=make(),launcher=make(),enemy=make(),scout=make(),Rig={new=rig},
 panel={show=noop,update=noop},input=input,loader={fittings=noop},finish={},play=noop,
 sparks=noop,puff=noop,event=noop,fx=noop,camera=function(_,_,_,view) images+=1;inside=view end,freeze=function(v) frozen=v end,save=function(n) saved=n end}
local story=modules.Prologue.start(args,1)
local sim=story.state
local function frame(n) for _=1,n do story:frame(1/30) end end
local function send(k,down)
    story:key({KeyCode=k,UserInputType=k=='fire' and 'MouseButton1' or k=='guard' and 'MouseButton2' or 'Keyboard'},down)
end
frame(250);send('W',true);frame(330);send('W',false)
send('W',true);frame(125);assert(sim.wait=='claw')
local function checkFreeze(view)
    local before,clock=images,sim.g.time
    frame(18)
    assert(before>0 and images==before and inside==view and frozen and clock==sim.g.time)
end
checkFreeze(false)
send('fire',true);frame(34);assert(sim.debris.open)
local a=sim.g.a
a.z=-700;a.x=80;frame(200);assert(saved==2)
sim.bonus=3;frame(2);assert(a.rid==4)
send('V',true);frame(2);assert(inside)
a.z=-924;a.x=0;frame(106);assert(saved==3 and sim.wait=='fire' and sim.bonus==3)
checkFreeze(true)
send('guard',true);frame(5);assert(sim.wait=='fire')
send('P',true);send('fire',true);frame(3);assert(sim.wait=='fire')
send('P',true)
send('fire',true);send('fire',false);frame(150);assert(sim.wait=='guard');checkFreeze(true)
send('guard',true);send('guard',false);frame(20);assert(sim.wait=='switch')
send('F',true);send('fire',true);frame(45);assert(sim.wait=='dash')
send('LeftShift',true);frame(24);assert(sim.wait=='track')
send('Q',true);assert(sim.wait=='view');send('V',true);frame(5);assert(not sim.wait and sim.bonus==3 and a.rid==4)
story:close()
story=modules.Prologue.start(args,4)
story.state.g.a.x=16;story.state.g.a.z=-1190
frame(510);assert(story.complete)
story:close()
print('PASS rendered state transitions with doubles: wake/foot/board/claw/refit/tutorial/drop/landing')
