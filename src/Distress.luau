-- One isolated simulation per local chapter. Layout rows advance toward -Z.
local D={}
local function z(s) return -400-s end
D.z=z
D.tiles={
 {-1,0,1},{-1,0,1},{-1,0,1},
 {0},{0},{0},{0},{-1,0,1},{-1,0,1},
 {0},{0},{-1,0},{0},
 {-2,-1,0,1,2},{-2,-1,0,1,2},{-2,-1,0,1,2},{-2,-1,0,1,2},
 {0},{-2,-1,0,1,2},{-2,-1,0,1,2}
}
D.bays={}
D.pod=751
D.apron=D.pod-13
D.lifts={{-23,639},{23,639}}
D.route={{0,96},{0,153},{0,228},{0,300},{0,358},{0,411},{0,482},{0,529},{0,702},{16,D.apron}}
D.checkpoints={{0,35},{0,300},{0,529},{0,649}}
D.supplies={{0,153,'repair'},{-76,567,'ammo'},{72,619,'repair'}}
D.cargo={{-40,540},{40,540},{-40,608},{40,608},{-38,28},{39,58},{-36,86},{43,8},{42,319},{-42,291}}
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
    local Net=if game then require(game:GetService('ReplicatedStorage'):WaitForChild('DuelNet')) else require('./DuelNet')
    local g=M.new()
    g.ship=true
    local a=g.a
    local spawn=D.checkpoints[cp]
    a.x,a.z=spawn[1],z(spawn[2])
    local s={g=g,cp=cp,actors={},boxes=D.layout(),loot={},ammo=cp<=2 and 10 or 48,bonus=0,repaired=cp>1,phase=({'cargo','armed','boss','exit'})[cp],
        route=({1,5,8,9})[cp],elapsed=0,serial=1}
    if cp==1 then a.hp=math.round(a.maxHp*.65) end
    function M.trace(...)return trace(s.boxes,...)end
    function M.clip(m)
        if m==a then
            if not s.repaired and m.z<z(137) then
                m.x=math.clamp(m.x,-11,11);m.z=math.max(m.z,z(144))
            end
            if s.phase=='armed' and not s.rangeClear then m.z=math.max(m.z,z(439)) end
        end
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
    s.shop=gate(0,340,20,cp>1)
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
        self.phase='boss';self.lessons={};self.opened=g.time;g.scrap=nil;a.carry=nil
        self.chief=self:add(0,611,870,'12 / BREAKER','boss')
        self:target()
    end
    function s:secondWave()
        self.phase='relief';self.lessons=nil;self.volley=nil
        self.reinforce=g.time;self.wait=nil
        self.ammo=math.min(96,self.ammo+36)
        a.hp=math.min(a.maxHp,a.hp+230)
        self.notice='후방 격벽 경보   /   증원 2대   ·   긴급 수리 및 보급';self.untilTime=g.time+2.65
        for i,role in {'light','support'} do
            local b=self:add(0,682,i==1 and 380 or 340,i==1 and '03 / LANCER' or '07 / WARDEN',role)
            b.arrival=0;b.delay=i==1 and .85 or 1.86
            b.lane=i==1 and -1 or 1
            b.profile.range=i==1 and 12 or 40
            b.profile.strafe=i==1 and .19 or .45
            b.profile.fireDuty=i==1 and 0 or .33
            b.profile.meleePct=i==1 and 30 or 17
            b.profile.rangedPct=34
            b.profile.rangedDelay=.23
        end
    end
    function s:equip()
        self.route=5;self.phase='armed';self.shop.open=true;self.cp=2
        self.ammo=10
        Net.stock(g,true)
        for i=-1,1 do
            local b=self:add(i*10,478+4*math.abs(i),57,'바르켄 보병','trooper')
            b.arrival=0;b.lane=i
        end
    end
    if cp==2 then s:equip() elseif cp==3 then s:boss() end
    local function enter(m,pos,h)
        if not m.infantry then
            m.arrival+=h
            local t=math.clamp((m.arrival-m.delay)/1.74,0,1)
            local f=t*t*(3-2*t)
            m.x=m.lane*(7+7*f);m.z=z(682-46*f)
            m.yaw=math.pi-m.lane*.15;m.walk=46*f
            m.vz=158.62*t*(1-t)
            if t>=1 then m.arrival=nil;m.vz=0;m.steps=math.floor(m.walk/6.4) end
            return
        end
        if pos<366 and m.arrival==0 then return end
        m.arrival+=h
        local u=math.clamp((m.arrival-.18*math.abs(m.lane))/1.14,0,1)
        m.z=z(498-(20-4*math.abs(m.lane))*u)
        m.walk=18*u
        if u==1 then m.arrival=nil end
    end
    local function reward(item)
        if item.kind=='ammo' then s.ammo=math.min(96,s.ammo+42);s.notice='기관포 탄약 보급'
        else
            local old=a.hp
            if not s.repaired then a.hp=a.maxHp;s.repaired=true
            else a.hp=math.min(a.maxHp,a.hp+260) end
            s.notice='장갑 수리   +'..(a.hp-old)
        end
        item.taken=true;s.untilTime=g.time+2
    end
    local function impactBox()
        local dist=math.huge
        local found
        for _,p in s.loot do
            if p.taken then continue end
            local d,t=M.relative(a,p)
            if (a.slam and a.pitch<.25 or not a.slam and M.height(a,d)<=6.75 and M.height(a,d)>=-.2) and d<dist and math.abs(t)<(a.slam and .96 or .8) and (a.slam and d<17 or a.shot and d<95 and math.abs(math.sin(t)*d)<4)
                and M.trace(a.x,a.z,p.x-a.x,p.z-a.z,0)==1 then dist=d;found=p end
        end
        return found,dist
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
        if self.ammo<=0 then u.fire=false end
        if self.phase=='armed' then Net.handle(M,g,a,u) end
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
            if m.infantry then
                cmd.yaw=M.follow(m,a,h)
                cmd.fire=canSee and d<83 and math.abs(ang)<.16 and g.time%3.5<.55
                m.profile.rangedPct=10
            elseif m==self.chief and not self.lessons.guard and canSee then
                cmd.yaw=M.follow(m,a,h)
                if not self.lessons.dash then
                    cmd.z=d>13 and 1 or 0
                    cmd.dash=d>24 and math.abs(ang)<.35 and not self.rushed
                    if cmd.dash then self.rushed=true end
                    cmd.punch=d<14 and math.abs(ang)<.34 and a.boostCD<=0
                        and a.stun==0 and a.energy>=M.drive.dashCost and a.punch==0
                elseif m.punch<=0 then
                    cmd.z=d<21 and -1 or 0
                    if math.abs(ang)<.15 and g.time-self.dodged>.72 and a.punch<=0 and a.stun<=0 and a.dash<=0 and a.energy>1 then
                        self.wait='guard';self.lessons.guard=true;self.volley=g.time
                    end
                end
            elseif self.volley and g.time-self.volley<.78 and canSee then
                cmd.yaw=M.follow(m,a,h);cmd.fire=math.abs(ang)<.2
            else
                cmd=M.brain(g,m,a,h)
            end
            M.motor(g,m,cmd,h)
            if not m.infantry then
                M.split(a,m)
                for _,j in active do if j~=m and not j.infantry then M.split(m,j) end end
            end
        end
        if a.slam and a.pitch<.28 and not self.debris.open and math.abs(a.z-z(110))<=18 and math.cos(a.yaw)>.2 then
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
            if shot then self.ammo-=1 end
            local dummy={x=a.x+math.sin(a.yaw)*300,z=a.z-math.cos(a.yaw)*300}
            M.attack(g,a,target or dummy)
            if box then
                local e=g.events[#g.events]
                if e.kind=='gun' then e.v=len;e.y=math.clamp(M.height(a,len),.1,4.6) end
                reward(box)
            end

        end
        for _,m in active do M.attack(g,m,a) end
        Net.projectiles(M,g,active)
        for _,m in active do
            if m.hp<=0 then
                table.insert(g.events,{kind='ko',a=m});m.down=g.time
                if m.kind=='boss' and a.hp>0 then self:secondWave() end
            end
        end
        if a.hp<=0 then self.dead=true;table.insert(g.events,{kind='ko',a=a});return end
        if self.phase=='relief' and cleared() then
            self.phase='exit';self.exit.open=true;self.route=9;self.cp=4
            self.notice='격벽 개방   /   04번 강하 포드';self.untilTime=g.time+1.7
        end
        local learned=self.lessons
        if learned and not self.wait then
            local chief=self.chief
            local range=M.relative(a,chief)
            if not learned.dash and chief.punch>.525 and chief.punch<=.61 and a.dash==0 and a.boostCD<=0
                and a.stun==0 and a.punch==0 and a.energy>=M.drive.dashCost then
                self.wait='dash';learned.dash=true;self.dodged=g.time
            elseif learned.guard and not learned.track and a.punch>.46 and a.punch<.38+a.charge
                and range<66 and self:target()==chief then
                learned.track=true
                if not u.tracking then self.wait='track' end
            end
        end
        if self.phase=='armed' and not self.rangeClear and cleared() then
            self.rangeClear=true;self.ammo=48;g.scrap=nil;a.carry=nil
            self.notice='보병 격퇴   /   기관포 48발 보급';self.untilTime=g.time+2
        end
        local p=D.route[self.route]
        if p and near(a,p[1],p[2],19) then self.route+=1 end
        if cargo then
            if not self.debris.open then self.route=1
            elseif not self.repaired then self.route=2
            elseif pos<207 then self.route=3 else self.route=4 end
        elseif self.phase=='armed' then
            if self.rangeClear then self.route=pos<458 and 7 or 8
            else self.route=pos<340 and 5 or 6 end
        end
        if cargo and self.repaired and (near(a,0,300,16) or pos>310 and math.abs(a.x)<15) then
            self.cut='refit'
        elseif self.phase=='armed' and self.rangeClear and pos>520 then
            self.cp=3;self.cut='intro';table.clear(g.salvos);self.ammo=math.max(36,self.ammo)
        elseif self.phase=='exit' and near(a,16,D.apron,10) then self.cut='drop' end
        self:target()
    end
    s:target()
    return s
end
return D
