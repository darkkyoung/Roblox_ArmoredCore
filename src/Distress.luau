-- One isolated simulation per local chapter. Layout rows advance toward -Z.
local D={}
local function z(s) return -400-s end
D.z=z
D.tiles={
 {-1,0,1},{-1,0,1},{-1,0,1},
 {0},{-1,0,1,2},{2},{2,3},{1,2,3},{1,2,3},
 {0,1,2},{0},{-1,0},{0},
 {-2,-1,0,1,2},{-2,-1,0,1,2},{-2,-1,0,1,2},{-2,-1,0,1,2},
 {0},{0,1},{-2,-1,0,1,2},{-2,-1,0,1,2}
}
-- Each hatch is set into a closed edge of a deck tile. The wall remains
-- authoritative for projectiles and pilots while the boarding party crosses.
D.bays={
    {x=40,d=180,dir=-1,trigger=111,finish=156},
    {x=80,d=140,dir=1,trigger=129,finish=164},
    {x=-20,d=400,dir=1,trigger=350,finish=-1,side=true},
}
D.lifts={{-23,639},{23,639}}
D.route={{0,80},{0,160},{80,160},{80,300},{80,360},{0,360},{0,490},{0,570},{0,725},{16,790}}
D.checkpoints={{0,35},{80,300},{0,529},{0,649}}
D.supplies={{-40,160,'repair'},{120,240,'repair'},{-40,440,'salvo'},{-76,567,'ammo'},{72,619,'repair'},{42,730,'ammo'}}
D.cargo={{-40,540},{40,540},{-40,608},{40,608},{-38,28},{39,58},{-36,86},{43,8},{123,319},{44,291}}
function D.layout()
    local map,boxes={},{}
    for i,row in D.tiles do
        map[i]={}
        for _,x in row do map[i][x]=true end
    end
    for i,row in D.tiles do
        for _,x in row do
            for _,off in {{1,0},{-1,0},{0,1},{0,-1}} do
                local u,v=off[1],off[2]
                if not (map[i+v] and map[i+v][x+u]) then
                    table.insert(boxes,{x=40*x+20*u,z=z(40*(i-1)+20*v),w=u==0 and 20 or 1,h=v==0 and 20 or 1,wall=true})
                end
            end
        end
    end
    table.insert(boxes,{x=40,z=z(340),w=20,h=1,wall=true})
    for _,p in D.cargo do table.insert(boxes,{x=p[1],z=z(p[2]),w=7,h=8}) end
    return boxes
end
local function near(a,x,s,r) return (a.x-x)^2+(a.z-z(s))^2<r*r end
local function trace(boxes,x,y,u,v,pad)
    local first,block=1,nil
    for _,r in boxes do
        if r.open then continue end
        local dx,dy=r.x-x,r.z-y
        local w,h=r.w+pad,r.h+pad
        if math.abs(dx)>math.abs(u)+w or math.abs(dy)>math.abs(v)+h then continue end
        local a,b=(dx-w)/(u==0 and 1e-9 or u),(dx+w)/(u==0 and 1e-9 or u)
        local c,d=(dy-h)/(v==0 and 1e-9 or v),(dy+h)/(v==0 and 1e-9 or v)
        local t=math.max(0,math.min(a,b),math.min(c,d))
        if t<first and t<=math.min(1,math.max(a,b),math.max(c,d)) then first,block=t,r end
    end
    return first,block
end
function D.start(M,cp)
    local g=M.new()
    local a=g.a
    local spawn=D.checkpoints[cp]
    a.x,a.z=spawn[1],z(spawn[2])
    local s={g=g,cp=cp,actors={},boxes=D.layout(),loot={},ammo=48,bonus=0,phase=({'cargo','armed','boss','exit'})[cp],
        route=({1,5,8,9})[cp],elapsed=0,serial=1}
    function M.trace(...)return trace(s.boxes,...)end
    function M.clip(m)
        local pad=m.infantry and 1.8 or 5.7
        for _,r in s.boxes do
            if r.open then continue end
            local x,y=m.x-r.x,m.z-r.z
            local w,h=r.w+pad,r.h+pad
            if math.abs(x)<w and math.abs(y)<h then
                if w-math.abs(x)<h-math.abs(y) then
                    m.x=r.x+(x>=0 and w or -w);m.vx=0;m.kx=0
                else m.z=r.z+(y>=0 and h or -h);m.vz=0;m.kz=0 end
            end
        end
    end
    local function gate(x,d,w,open)
        local b={x=x,z=z(d),w=w,h=1,open=open}
        table.insert(s.boxes,b)
        return b
    end
    s.debris=gate(0,110,20,cp>1)
    s.shop=gate(80,340,20,cp>1)
    s.exit=gate(0,660,20,cp==4)
    s.entry=gate(0,500,20,cp~=3)
    for _,p in D.supplies do
        if p[2]>spawn[2] then table.insert(s.loot,{x=p[1],z=z(p[2]),kind=p[3]}) end
    end
    function s:add(x,d,hp,name,kind)
        local b=M.new(nil,nil,nil,2).b
        self.serial+=1
        b.id=self.serial;b.x=x;b.z=z(d);b.hp=hp;b.maxHp=hp;b.name=name;b.kind=kind
        b.infantry=kind=='trooper'
        b.profile=table.clone(b.profile)
        b.profile.meleePct=kind=='boss' and 55 or 24
        b.profile.rangedPct=b.infantry and 23 or 42
        b.profile.rangedDelay=b.infantry and .47 or .24
        b.profile.fireDuty=.36
        if kind=='light' then b.frame=M.frames[1] end
        if self.phase=='wave' or self.phase=='last' then
            b.lift=x<0 and 1 or 2
            local pad=D.lifts[b.lift]
            b.x=pad[1];b.z=z(pad[2]);b.rise=-17;b.arrival=0
        end
        table.insert(self.actors,b)
        return b
    end
    function s:target()
        local score,best=math.huge,nil
        for _,b in self.actors do
            if b.hp<=0 or b.arrival then continue end
            local d,t=M.relative(a,b)
            if M.trace(a.x,a.z,b.x-a.x,b.z-a.z,0)<1 then continue end
            local w=d+math.abs(t)*24
            if w<score then score=w;best=b end
        end
        g.b=best or self.empty
        return best
    end
    s.empty=M.new().b
    s.empty.name='';s.empty.hp=0
    function s:boss()
        self.entry.open=false
        self.phase='boss';self.lessons={}
        self.chief=self:add(0,611,870,'12 / BREAKER','boss')
        self:target()
    end
    local function breach(index)
        local port=D.bays[index]
        local scout=index==3
        local b=s:add(port.x,port.d,scout and 160 or 65,scout and '바르켄 정찰대' or '바르켄 보병',scout and 'light' or 'trooper')
        b.bay=index;b.arrival=0;b.yaw=port.side and math.pi/2 or port.dir==1 and 0 or math.pi
        if port.side then b.x-=9 else b.z=z(port.d-9*port.dir) end
    end
    if cp==1 then
        breach(1);breach(2)
        s:add(81,221,155,'초계 메카','patrol')
    elseif cp==2 then breach(3)
    elseif cp==3 then s:boss() end
    function s:equip()
        self.route=5;self.phase='armed';self.shop.open=true;self.cp=2
        breach(3)
    end
    local function enter(m,pos,h)
        local port=m.bay and D.bays[m.bay]
        if port and pos<port.trigger and m.arrival==0 then return end
        m.arrival+=h
        local t=math.clamp((m.arrival-.65)/1.55,0,1)
        if port then
            local start=port.side and port.x-9 or port.d-9*port.dir
            local x=start+(port.finish-start)*t
            if port.side then m.x=x else m.z=z(x) end
            m.walk=t*math.abs(port.finish-start)
        else
            m.rise=-17*(1-t*t*(3-2*t))
        end
        if t==1 then m.arrival=nil end
    end
    local function reward(item)
        if item.kind=='ammo' then s.ammo=math.min(96,s.ammo+42);s.notice='기관포 탄약 보급'
        elseif item.kind=='repair' then a.hp=math.min(a.maxHp,a.hp+260);s.notice='장갑 수리'
        else s.bonus=3;s.pickup=4;s.notice=nil end
        item.taken=true;s.untilTime=g.time+2
    end
    local function impactBox()
        local dist=math.huge
        local found
        for _,p in s.loot do
            if p.taken then continue end
            local d,t=M.relative(a,p)
            if M.vertical(a,{kind='supply'},d,a.slam) and d<dist and math.abs(t)<(a.slam and .96 or .8) and (a.slam and d<17 or a.shot and d<95 and math.abs(math.sin(t)*d)<4)
                and M.trace(a.x,a.z,p.x-a.x,p.z-a.z,0)==1 then dist=d;found=p end
        end
        return found,dist
    end
    local function drop(m,kind)
        local d=math.max(1,M.relative(a,m))
        for _,angle in {0,1.57,-1.57,3.14} do
            local x,z=(a.x-m.x)/d,(a.z-m.z)/d
            local dx,dz=10*(x*math.cos(angle)-z*math.sin(angle)),10*(z*math.cos(angle)+x*math.sin(angle))
            if M.trace(m.x,m.z,dx,dz,3.7)==1 then
                table.insert(s.loot,{x=m.x+dx,z=m.z+dz,kind=kind});return
            end
        end
        table.insert(s.loot,{x=m.x,z=m.z,kind=kind})
    end
    local function cleared()
        for _,m in s.actors do if m.hp>0 then return false end end
        return true
    end
    function s:tick(u)
        if self.wait or self.cut or self.dead or self.done then return end
        local h=M.dt
        if g.stop>0 then g.stop-=h;return end
        g.time+=h
        local pos=-400-a.z
        local b=self:target()
        local cargo=self.phase=='cargo'
        if cargo then u.fire=false end
        if self.ammo<=0 and self.bonus==0 then u.fire=false end
        local volley=self.bonus>0
        local hpBefore=a.hp
        a.rid=volley and 4 or 1;a.gun=M.guns[a.rid]
        M.motor(g,a,u,h)
        local active={}
        local arriving=false
        for _,m in self.actors do
            if m.hp<=0 then continue end
            if m.arrival then
                enter(m,pos,h)
                if m.arrival then arriving=true;continue end
            end
            table.insert(active,m)
            local d,ang=M.relative(m,a)
            local cmd={}
            local canSee=M.trace(m.x,m.z,a.x-m.x,a.z-m.z,0)==1
            if m==self.chief and canSee and not self.lessons.dash then
                -- Open with real fire, then close for a telegraphed punch. Never steer
                -- the player or apply fake damage to force a prompt.
                cmd.yaw=M.follow(m,a,h)
                cmd.z=d>12.9 and 1 or 0
                cmd.fire=d>18 and math.abs(ang)<.065 and not self.lessons.guard
                cmd.punch=d<14 and math.abs(ang)<.38
            elseif m.infantry or m.kind=='patrol' or (m.kind=='light' and self.phase=='armed') then
                if canSee and d<65 then
                    cmd.yaw=M.follow(m,a,h)
                    cmd.fire=d>12 and math.abs(ang)<.1
                    cmd.punch=not m.infantry and d<=15
                    cmd.z=not m.infantry and d>14 and 1 or 0
                end
            else
                cmd=M.brain(g,m,a,h)
                if #active>1 and g.time%3<1.4 then cmd.fire=false;cmd.punch=false;cmd.dash=false end
            end
            M.motor(g,m,cmd,h)
            if not m.infantry then
                M.split(a,m)
                for _,j in active do if j~=m and not j.infantry then M.split(m,j) end end
            end
        end
        if a.slam and not self.debris.open and math.abs(a.z-z(110))<=18 and math.cos(a.yaw)>.2 then
            self.debris.open=true;self.broke=true
        end
        if a.shot or a.slam then
            local target,short=nil,math.huge
            for _,m in active do
                local d,t=M.relative(a,m)
                if M.vertical(a,m,d,a.slam) and d<short and math.abs(t)<(a.slam and .83 or 1.5) and (a.slam or math.abs(math.sin(t)*d)<4.1)
                    and M.trace(a.x,a.z,m.x-a.x,m.z-a.z,0)==1 then short=d;target=m end
            end
            local box,len=impactBox()
            if box and len<short then target=nil else box=nil end
            local shot=a.shot
            if shot then
                if volley then self.bonus-=1 else self.ammo-=1 end
            end
            local dummy={x=a.x+math.sin(a.yaw)*300,z=a.z-math.cos(a.yaw)*300}
            -- End a picked-up launcher volley on the box instead of the far bulkhead.
            if box and volley and shot then
                dummy.x=a.x+math.sin(a.yaw)*len
                dummy.z=a.z-math.cos(a.yaw)*len
            end
            M.attack(g,a,target or dummy)
            if box then
                local e=g.events[#g.events]
                if e.kind=='gun' then e.v=len;e.y=math.clamp(M.height(a,len),.1,4.6) end
                reward(box)
            end

        end
        for _,m in active do M.attack(g,m,a) end
        -- In-flight damage must use the launcher even after the last salvo.
        if #g.salvos>0 then
            local gun=a.gun;a.gun=M.guns[4];M.flight(g,h);a.gun=gun
        end
        for _,m in active do
            if m.hp<=0 then
                table.insert(g.events,{kind='ko',a=m});m.down=g.time
                if m.kind=='boss' then
                    drop(m,'ammo')
                    self.phase='resupply';self.lessons=nil;self.next=g.time+5
                elseif m.kind=='patrol' then drop(m,'repair')
                elseif m.kind=='light' and self.phase=='armed' then drop(m,'ammo') end
            end
        end
        if a.hp<=0 then self.dead=true;table.insert(g.events,{kind='ko',a=a});return end
        local learned=self.lessons
        if learned then
            local chief=self.chief
            local range=M.relative(a,chief)
            -- Only stop on a real encounter. If two actions coincide the defensive
            -- cue wins. A held guard or an already enabled lock needs no re-press.
            if not learned.guard and a.hp<hpBefore then
                learned.guard=true
                if not a.guard then self.wait='guard' end
            elseif learned.guard and not learned.dash and chief.punch>.525 and chief.punch<=.61
                and range<chief.tool.reach+1 and a.dash==0 and a.boostCD==0
                and a.stun==0 and a.punch==0 and a.energy>=M.drive.dashCost then
                self.wait='dash';learned.dash=true
            elseif not learned.track and a.punch>.46 and a.punch<.38+a.charge
                and range<66 and self:target()==chief then
                learned.track=true
                if not u.tracking then self.wait='track' end
            end
        end
        local p=D.route[self.route]
        if p and near(a,p[1],p[2],19) then self.route+=1 end
        if cargo then
            if pos>=182 or a.x>64 and pos>140 then self.route=4
            elseif pos>=143 then self.route=3
            elseif pos>=102 then self.route=2 end
        elseif self.phase=='armed' then
            if pos>475 then self.route=8
            elseif pos>380 or a.x<14 and pos>340 then self.route=7
            elseif pos>345 then self.route=6 end
        end
        if cargo and near(a,80,300,16) then
            self.cut='refit'
        elseif self.phase=='armed' and pos>520 then
            self.cp=3;self.cut='intro';table.clear(g.salvos);self.ammo=math.max(36,self.ammo)
        elseif self.phase=='resupply' and g.time>=self.next then
            self.phase='wave';self:add(-21,637,255,'L03 / SWIFT','light')
        elseif self.phase=='wave' and not arriving and cleared() then
            self.phase='last';self:add(-19,635,295,'L03 / SWIFT','light');self:add(19,636,410,'D07 / RAIDER','heavy')
        elseif self.phase=='last' and not arriving and cleared() then
            self.cp=4;self.phase='exit';self.bonus=0;self.exit.open=true;self.route=9
        elseif self.phase=='exit' and near(a,16,790,10) then self.cut='drop' end
        self:target()
    end
    s:target()
    return s
end
return D
