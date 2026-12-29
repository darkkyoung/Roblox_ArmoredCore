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
    return {pack(g.a),pack(g.b),g.time,g.stop,fx,g.result or ''}
end
local function decode(m,values)
    for i,key in fields do m[key]=values[i] end
    m.burst=values[#fields+1]>0 and values[#fields+1] or nil
end
function Net.receive(g,seat,state)
    decode(g.a,state[seat]);decode(g.b,state[3-seat])
    g.time=state[3];g.stop=state[4]
    local function actor(i)
        if i~=0 then return i==seat and g.a or g.b end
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
function Net.view(C,seat,left,right)
    local g=C.duel(left,right)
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
            C.predict(a,{x=cmd.x,z=cmd.z,yaw=cmd.yaw,pitch=cmd.pitch,guard=cmd.guard,dash=tick==1 and cmd.dash,
                punch=cmd.melee and (cmd.hold or (tick==1 and cmd.tap)),cancel=cmd.cancel})
        end
    end
    return a
end
return Net
