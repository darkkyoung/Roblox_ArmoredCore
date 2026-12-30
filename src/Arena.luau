-- Stateless definitions, one mutable obstacle set per match. All distances in studs.
local A={}
A.__index=A
A.maps=if game then require(game:GetService('ReplicatedStorage'):WaitForChild('ArenaData')) else require('../build/ArenaData')
local min,max,abs,clamp=math.min,math.max,math.abs,math.clamp
function A.attach(g,id)
    if not id then return g end
    local m=A.maps[id] or A.maps[1]
    local a=setmetatable({map=m,boxes={},damage={},revision=0},A)
    for i,b in m.boxes do
        local r=table.clone(b);r.index=i
        if b.hp>0 then
            table.insert(a.damage,b.hp)
            r.slot=#a.damage
        end
        a.boxes[i]=r
    end
    g.arena=a
    for j,p in {g.a,g.b} do
        p.arena=a;p.z=(3-2*j)*m.spawn;p.rise=a:height(p.x,p.z)
    end
    return g
end
function A:set(slot,value)
    if self.damage[slot]==value then return end
    self.damage[slot]=value
    if value==0 then self.revision+=1 end
end
function A:hurt(r,n)
    if r and r.slot then self:set(r.slot,max(0,self.damage[r.slot]-n)) end
end
local function rows(m,z)
    local j=clamp((z+m.depth)/m.step,0,#m.rows-1.00000001)
    local k=math.floor(j)
    return m.rows[k+1],m.rows[k+2],j-k
end
function A:edges(z)
    local a,b,t=rows(self.map,z)
    return a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t
end
-- Barycentric interpolation across the exact same diagonal as the Blender tessellation.
function A:height(x,z)
    local m=self.map
    if m.id==1 then return 0 end
    local a,b,t=rows(m,z)
    local w,v=a[2]-a[1],b[2]-b[1]
    local width=w*(1-t)+v*t
    local u=clamp((x-a[1]-(b[1]-a[1])*t)*m.cols/width,0,m.cols-.0000001)
    local i=math.floor(u);local dx=(u-i)*width
    local p,q,r,s=a[i+3],a[i+4],b[i+3],b[i+4]
    if dx<=w*(1-t) then return p+t*(r-p)+dx/w*(q-p) end
    return s+(1-t)*(q-s)+(t+(w*(1-t)-dx)/v)*(r-s)
end
function A:inside(x,z,pad)
    local l,r=self:edges(z)
    return abs(z)<=self.map.depth-pad and x>=l+pad and x<=r-pad
end
function A:clip(a)
    local x,z=a.x,a.z
    local cap=self.map.depth-6
    for _=1,4 do
        z=clamp(z,-cap,cap)
        local l,r=self:edges(z)
        x=clamp(x,l+6,r-6)
        local clear=true
        for _,b in self.boxes do
            if b.slot and self.damage[b.slot]==0 then continue end
            local w,d=b.w+4.8,b.d+4.8
            local dx,dz=x-b.x,z-b.z
            if abs(dx)<w and abs(dz)<d then
                clear=false
                if w-abs(dx)<d-abs(dz) then x=b.x+(dx>=0 and w or -w)
                else z=b.z+(dz>=0 and d or -d) end
            end
        end
        if clear then break end
    end
    if x~=a.x then a.vx=0;a.kx=0 end
    if z~=a.z then a.vz=0;a.kz=0 end
    a.x=x;a.z=z;a.rise=self:height(x,z)
end
local function slab(p,d,a,b)
    if abs(d)<1e-8 then
        if p<a or p>b then return 2,-1 end
        return -1,2
    end
    local l,h=(a-p)/d,(b-p)/d
    return min(l,h),max(l,h)
end
-- Optional vertical endpoints. Navigation uses the same blockers without a vertical ray.
function A:trace(x,z,dx,dz,pad,y,Y)
    local first,hit=1,nil
    for _,b in self.boxes do
        if b.slot and self.damage[b.slot]==0 then continue end
        local w,d=b.w+pad,b.d+pad
        if abs(x-b.x)>w+abs(dx) or abs(z-b.z)>d+abs(dz) then continue end
        local l,h=slab(x,dx,b.x-w,b.x+w)
        local u,v=slab(z,dz,b.z-d,b.z+d)
        local lo,hi=max(0,l,u),min(1,h,v)
        if y and lo<=hi then
            local a,c=slab(y,Y-y,b.lo-pad,b.hi+pad)
            lo,hi=max(a,lo),min(c,hi)
        end
        if lo<first and lo<=hi then first,hit=lo,b end
    end
    -- Short terrain samples and bisection at first contact. The cover slab test above is analytic.
    if y and min(y,Y)<=14+pad then
        local m=self.map
        local function below(t)
            return y+(Y-y)*t-self:height(x+t*dx,z+t*dz)-pad
        end
        local n=max(1,math.ceil(max(abs(dx),abs(dz))*first/1.5))
        for i=1,n do
            local t=first*i/n
            if below(t)<0 then
                local l=t-first/n
                for _=1,8 do local mid=(l+t)*.5;if below(mid)>0 then l=mid else t=mid end end
                return t,nil
            end
        end
    end
    return first,hit
end
function A:limit(x,z,dx,dz,pad)
    local n=max(1,math.ceil(max(abs(dx),abs(dz))/3))
    for i=1,n do
        if not self:inside(x+dx*i/n,z+dz*i/n,pad) then
            local l,t=(i-1)/n,i/n
            for _=1,6 do
                local u=(l+t)*.5
                if self:inside(x+dx*u,z+dz*u,pad) then l=u else t=u end
            end
            return l
        end
    end
    return 1
end
-- Visibility graph of expanded corners. Re-route after a container breaks.
function A:steer(a,b,time)
    if self.routeTime and time<self.routeTime and self.pathRevision==self.revision then
        return self.tx-a.x,self.tz-a.z
    end
    self.routeTime=time+.24;self.pathRevision=self.revision
    local points={{x=a.x,z=a.z,cost=0},{x=b.x,z=b.z,cost=1e9}}
    for _,q in self.boxes do
        if q.slot and self.damage[q.slot]==0 then continue end
        for _,u in {-1,1} do for _,v in {-1,1} do
            local x,z=q.x+(q.w+6.7)*u,q.z+(q.d+6.7)*v
            if self:inside(x,z,5.7) and self:trace(x,z,0,0,4.75)==1 then
                table.insert(points,{x=x,z=z,cost=1e9})
            end
        end end
    end
    for _=1,#points do
        local p=nil
        for _,r in points do if not r.done and (not p or r.cost<p.cost) then p=r end end
        if p==points[2] or not p or p.cost>=1e9 then break end
        p.done=true
        for _,r in points do
            if r.done then continue end
            local dx,dz=r.x-p.x,r.z-p.z
            local cost=p.cost+math.sqrt(dx*dx+dz*dz)
            if cost<r.cost and self:trace(p.x,p.z,dx,dz,4.68)==1 and self:limit(p.x,p.z,dx,dz,5.5)==1 then
                r.cost=cost;r.via=p.via or r
            end
        end
    end
    local goal=points[2].via or b
    self.tx,self.tz=goal.x,goal.z
    return goal.x-a.x,goal.z-a.z
end
return A
