-- Compact snapshot format. Never send live fighter references, profiles or geometry.
local Net={}
local fields={'x','z','yaw','vx','vz','kx','kz','hp','heat','energy','stun','dash','boostCD',
    'gunCD','punchCD','punch','flash','hurt','hit','spin','walk','steps','queued','guardTime','guard','hot','pitch'}
local function pack(m)
    local data={}
    for i,key in fields do data[i]=m[key] end
    data[#fields+1]=m.burst or 0
    return data
end
function Net.snapshot(g)
    local fx={}
    for i,e in g.events do
        fx[i]={e.kind,e.a.id,e.b and e.b.id or 0,e.v or 0,e.x or 0,e.z or 0,e.first==true,e.y or 0}
    end
    table.clear(g.events)
    local scrap={}
    for i,r in g.scrap or {} do
        scrap[i]={r.owner or 0,r.lift or 0,r.ready or 0,r.arc and table.clone(r.arc) or false}
    end
    return {pack(g.a),pack(g.b),g.time,g.stop,fx,g.result or '',scrap,g.a.released or -1,g.b.released or -1,g.arena and table.clone(g.arena.damage) or {}}
end
local function decode(m,values)
    for i,key in fields do m[key]=values[i] end
    m.burst=values[#fields+1]>0 and values[#fields+1] or nil
end
function Net.receive(g,seat,state)
    decode(g.a,state[seat]);decode(g.b,state[3-seat])
    g.time=state[3];g.stop=state[4]
    if g.arena then
        for i,v in state[10] do g.arena:set(i,v) end
        for _,a in {g.a,g.b} do a.rise=g.arena:height(a.x,a.z) end
    end
    local function actor(i)
        if i~=0 then return i==seat and g.a or g.b end
    end
    if g.scrap and state[7] then
        g.a.carry=nil;g.b.carry=nil
        g.a.released=state[7+seat];g.b.released=state[10-seat]
        for i,data in state[7] do
            local r=g.scrap[i]
            local holder=actor(data[1])
            r.owner=holder and holder.id;r.lift=data[2];r.ready=data[3];r.arc=data[4]
            if holder then holder.carry=i end
        end
    end
    for _,e in state[5] do
        table.insert(g.events,{kind=e[1],a=actor(e[2]),b=actor(e[3]),v=e[4],x=e[5],z=e[6],first=e[7],y=e[8]})
    end
    if state[6]~='' then
        g.result=state[6]
        if seat==2 and g.result~='DRAW' then g.result=g.result=='WIN' and 'LOSS' or 'WIN' end
    end
end
-- Local views always address the pilot as 1. World coordinates are shared by both cameras.
function Net.view(C,seat,left,right,map)
    local g=C.duel(left,right,map)
    Net.stock(g)
    if seat==2 then g.a,g.b=g.b,g.a;g.a.id=1;g.b.id=2 end
    return g
end
-- Replay only unacknowledged motor input. Authoritative heat, hits and health stay on the server.
function Net.forecast(C,g,history)
    local a=table.clone(g.a)
    local stop=g.stop
    for _,cmd in history do
        for tick=1,cmd.ticks do
            if stop>0 then stop-=C.dt;continue end
            local free=not a.carry and (not a.released or g.time-a.released>=.28)
            C.predict(a,{x=cmd.x,z=cmd.z,yaw=cmd.yaw,pitch=cmd.pitch,guard=free and cmd.guard,dash=tick==1 and cmd.dash,
                punch=free and cmd.melee and (cmd.hold or (tick==1 and cmd.tap)),cancel=cmd.cancel})
        end
    end
    return a
end
-- E carries only a rising input edge. Positions, ownership, timers, cover
-- and impact are calculated here on the server (or the local solo motor).
function Net.stock(g,ship)
    g.scrap={}
    for _,p in (g.arena and g.arena.map.scrap or ship and {{-9,-817},{9,-817},{0,-833}} or {{-14,36},{14,36},{14,-36},{-14,-36}}) do
        table.insert(g.scrap,{x=p[1],z=p[2],rise=g.arena and g.arena:height(p[1],p[2]) or 0})
    end
end
function Net.pick(C,g,a)
    local choice,cost=nil,math.huge
    for i,r in g.scrap or {} do
        if r.owner or r.arc or (r.ready or 0)>g.time then continue end
        local d,angle=C.relative(a,r)
        local score=d+math.abs(angle)*8
        if d<=17 and (d<7 or math.abs(angle)<1.19) and score<cost
            and (g.arena and g.arena:trace(a.x,a.z,r.x-a.x,r.z-a.z,.3) or C.trace(a.x,a.z,r.x-a.x,r.z-a.z,.3))==1 then choice=i;cost=score end
    end
    return choice
end
function Net.path(C,a,ship)
    local d=math.clamp(49+58*(a.pitch or 0),14,85)
    local dx,dz=math.sin(a.yaw)*d,-math.cos(a.yaw)*d
    if a.arena then
        local map=a.arena
        local arc={x=a.x,z=a.z,dx=dx,dz=dz,limit=map:limit(a.x,a.z,dx,dz,1.3),duration=.38+d*.006,age=0,
            start=map:height(a.x,a.z),finish=map:height(a.x+dx,a.z+dz)}
        local x,y,z=Net.point(arc,0)
        for i=1,24 do
            local t=arc.limit*i/24
            local X,Y,Z=Net.point(arc,t)
            local f,block=map:trace(x,z,X-x,Z-z,1.1,y,Y)
            if f<1 then
                arc.limit=arc.limit*(i-1+f)/24
                arc.box=block and block.index
                break
            end
            x,y,z=X,Y,Z
        end
        return arc
    end
    local fraction=C.trace(a.x,a.z,dx,dz,1.3)
    if not ship then
        fraction=math.min(fraction,(70-math.sign(dx)*a.x)/math.max(.01,math.abs(dx)),
            (80-math.sign(dz)*a.z)/math.max(.01,math.abs(dz)))
    end
    return {x=a.x,z=a.z,dx=dx,dz=dz,limit=math.clamp(fraction,0,1),duration=.38+d*.006,age=0}
end
function Net.point(r,t)
    return r.x+r.dx*t,1.25+(1-t)*(7.15+25*t+(r.start or 0))+t*(r.finish or 0),r.z+r.dz*t
end
function Net.handle(C,g,a,u)
    if not g.scrap then return end
    local i=a.carry
    if u.grab and a.stun<=0 and a.punch<=0 and a.dash<=0 and not a.burst and (i or not u.guard) then
        if i and g.time>=g.scrap[i].lift+.18 then
            local r=g.scrap[i]
            r.arc=Net.path(C,{arena=a.arena,x=a.x,z=a.z,yaw=u.yaw or a.yaw,pitch=u.pitch or a.pitch},g.ship);r.arc.by=a.id;r.owner=nil;a.carry=nil
            a.released=g.time
            table.insert(g.events,{kind='hurl',a=a})
        elseif not i then
            local pick=Net.pick(C,g,a)
            if pick then
                local r=g.scrap[pick]
                r.owner=a.id;r.lift=g.time;a.carry=pick
                table.insert(g.events,{kind='lift',a=a})
            end
        end
    end
    if i or a.carry or (a.released and g.time-a.released<.28) then
        u.fire=false;u.punch=false;u.guard=false;a.queued=0
    end
end
function Net.projectiles(C,g,actors)
    if not g.scrap then return end
    for _,r in g.scrap do
        local arc=r.arc
        if not arc then continue end
        local a=arc.by==1 and g.a or g.b
        arc.age+=C.dt
        local t=math.min(arc.limit,arc.age/arc.duration)
        local x,y,z=Net.point(arc,t)
        local hit
        local function los(b)
            if g.arena then return g.arena:trace(x,z,b.x-x,b.z-z,0,y,b.rise+6) end
            return C.trace(x,z,b.x-x,b.z-z,0)
        end
        for _,b in actors do
            if b==a or b.hp<=0 or b.arrival then continue end
            local d2=(b.x-x)^2+(b.z-z)^2
            if y<=(b.rise or 0)+(b.infantry and 7 or 14) and d2<=(b.infantry and 10 or 27)
                and los(b)==1 then hit=true end
        end
        if not hit and t<arc.limit then continue end
        table.insert(g.events,{kind='blast',a=a,x=x,z=z,y=y})
        for _,b in actors do
            if b==a or b.hp<=0 or b.arrival then continue end
            local d2=(b.x-x)^2+(b.z-z)^2
            if d2>(b.infantry and 10 or 8)^2 or y>(b.rise or 0)+(b.infantry and 8 or 14)
                or los(b)<1 then continue end
            local _,face=C.relative(b,{x=arc.x,z=arc.z})
            local blocked=b.guard and math.abs(face)<1.16
            local dmg=blocked and math.floor(108*(100-b.frame.guard)/100) or 108
            b.hp=math.max(0,b.hp-dmg);b.hurt=blocked and .045 or .11;a.hit=.14
            table.insert(g.events,{kind=blocked and 'block' or 'hit',a=a,b=b,v=dmg})
        end
        if not hit and arc.box then g.arena:hurt(g.arena.boxes[arc.box],108) end
        r.arc=nil;r.ready=g.time+(g.ship and 1.2 or 12)
    end
end
function Net.duelStep(C,g,left,right)
    if g.result or g.stop>0 or not g.scrap then C.step(g,left,right);return end
    Net.handle(C,g,g.a,left)
    if right then Net.handle(C,g,g.b,right) end
    C.step(g,left,right)
    if g.result then return end
    for _,r in g.scrap do
        if r.arc then Net.projectiles(C,g,{g.a,g.b});break end
    end
    if g.a.hp<=0 or g.b.hp<=0 then
        g.result=g.a.hp==g.b.hp and 'DRAW' or g.a.hp<=0 and 'LOSS' or 'WIN'
        table.insert(g.events,{kind='ko',a=g.a.hp<=0 and g.a or g.b})
    end
end
return Net
