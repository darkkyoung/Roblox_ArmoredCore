-- Deterministic duel with planar locomotion and elevated aim. +yaw turns right. All durations in seconds.
local C = {dt = 1/120, covers = {}}
local sin,cos,sqrt,abs,clamp = math.sin,math.cos,math.sqrt,math.abs,math.clamp
for _,x in {-40,40} do
	for _,z in {-29,29} do table.insert(C.covers,{x=x,z=z}) end
end
local B=if game then require(game:GetService('ReplicatedStorage'):WaitForChild('BalanceConfig')) else require('./BalanceConfig')
C.frames,C.tools,C.guns,C.bots=B.frames,B.tools,B.guns,B.bots
C.defaultBot=B.defaultBot
local drive,rules=B.drive,B.rules
C.drive=drive
local function mech(id,z,yaw,frame,tool,gun)
    local f,t,w=B.frames[frame],B.tools[tool],B.guns[gun]
    return {id=id,pitch=0,x=0,z=z,yaw=yaw,vx=0,vz=0,kx=0,kz=0,hp=f.hp,maxHp=f.hp,heat=0,energy=100,hot=false,
        stun=0,guard=false,guardTime=0,dash=0,boostCD=0,gunCD=0,punchCD=0,punch=0,
        frame=f,tool=t,gun=w,mid=tool,rid=gun,charge=t.wind,flash=0,hurt=0,hit=0,spin=0,walk=0,steps=0,queued=0}
end
local Arena=if game then require(game:GetService('ReplicatedStorage'):WaitForChild('Arena')) else require('./Arena')
C.maps=Arena.maps
function C.new(frame,tool,gun,opponent,map)
    local a=mech(1,48,0,frame or 2,tool or 1,gun or 1)
    local index=opponent or B.defaultBot
    local profile=B.bots[index]
    local b=mech(2,-48,math.pi,index,profile.melee,profile.ranged)
    b.profile=profile
    b.charge+=profile.telegraph or 0
    if profile.hp>0 then b.hp=profile.hp;b.maxHp=b.hp end
    return Arena.attach({a=a,salvos={},b=b,time=0,stop=0,events={},result=nil},map)
end
-- Both pilots use player loadouts. No bot profile, delays or damage modifiers.
function C.duel(left,right,map)
    return Arena.attach({a=mech(1,48,0,left[1],left[2],left[3]),
        b=mech(2,-48,math.pi,right[1],right[2],right[3]),
        events={},salvos={},time=0,stop=0,pvp=true},map)
end
function C.wrap(t) return math.atan2(sin(t),cos(t)) end
function C.relative(a,b)
	local x,z=b.x-a.x,b.z-a.z
	return sqrt(x*x+z*z), C.wrap(math.atan2(x,-z)-a.yaw)
end
local function emit(g,kind,a,b,value)
	table.insert(g.events,{kind=kind,a=a,b=b,v=value})
end
-- Segment vs the four mold blocks. Return the fraction to the first obstruction.
function C.trace(x,z,dx,dz,pad)
	local first,obj=1,nil
	for _,r in C.covers do
		local x0,x1=r.x-7.2-pad,r.x+7.2+pad
		local z0,z1=r.z-8.2-pad,r.z+8.2+pad
		local ax,bx=(x0-x)/(dx==0 and 1e-9 or dx),(x1-x)/(dx==0 and 1e-9 or dx)
		local az,bz=(z0-z)/(dz==0 and 1e-9 or dz),(z1-z)/(dz==0 and 1e-9 or dz)
		local lo=math.max(0,math.min(ax,bx),math.min(az,bz))
		if lo<first and lo<=math.min(1,math.max(ax,bx),math.max(az,bz)) then first,obj=lo,r end
	end
	return first,obj
end
-- The sensor ray starts at the visor. Positive pitch points upward.
C.pitchLimit=math.rad(66)
function C.elevate(value,mouse)
    return clamp(value-(mouse or 0)*drive.mouse*.77,-C.pitchLimit,C.pitchLimit)
end
function C.height(a,depth)
    if a.infantry then return 3.55 end
    return 11.2+math.tan(a.pitch or 0)*math.max(0,depth-1.8)
end
function C.vertical(a,b,d,melee)
    local y=C.height(a,d)+(a.rise or 0)-(b.rise or 0)
    local top=b.infantry and 5.8 or b.kind=='supply' and 4.6 or 13
    local spread=melee and 2 or 0
    return y>=-spread and y<=top+spread
end
function C.endPoint(a,d)
    local y=C.height(a,d)
    if y<0 then return 1.8-11.2/math.tan(a.pitch),0 end
    if C.ceiling and y>C.ceiling then return 1.8+(C.ceiling-11.2)/math.tan(a.pitch),C.ceiling end
    return d,y
end
function C.sight(a,b)
    if not a.arena then return C.trace(a.x,a.z,b.x-a.x,b.z-a.z,0) end
    local d=C.relative(a,b)
    return a.arena:trace(a.x,a.z,b.x-a.x,b.z-a.z,0,a.rise+11.2,a.rise+C.height(a,d))
end
local function cast(a,dx,dz,len)
    if not a.arena then
        local depth,y=C.endPoint(a,C.trace(a.x,a.z,dx,dz,0)*len)
        return depth,y,nil
    end
    local y=a.rise+11.2
    local t,box=a.arena:trace(a.x,a.z,dx,dz,0,y,a.rise+C.height(a,len))
    local edge=a.arena:limit(a.x,a.z,dx,dz,0)
    if edge<t then t=edge;box=nil end
    return len*t,a.rise+C.height(a,len*t),box
end
function C.assist(a,b)
    local d,angle=C.relative(a,b)
    return C.vertical(a,b,d,false) and d<=a.gun.reach and math.abs(angle)<=math.rad(B.aim.degrees)
        and C.sight(a,b)==1
end
-- Ranged assistance can only reduce user input. It never turns toward a target.
function C.manual(a,b,mouse,keys,dt,assist)
    local sensitivity=assist and C.assist(a,b) and B.aim.sensitivity or 1
    return (mouse*drive.mouse*sensitivity+keys*dt*drive.keyTurn)*(a.frame.turn/100)
end
function C.follow(a,b,dt)
    local _,delta=C.relative(a,b)
    local limit=dt*drive.turn*(a.frame.turn/100)
    return C.wrap(a.yaw+clamp(delta,-limit,limit))
end
local function confine(a)
    if a.arena then a.arena:clip(a);return end
	local x,z=clamp(a.x,-67,67),clamp(a.z,-81,81)
	for _,r in C.covers do
		local dx,dz=x-r.x,z-r.z
		if abs(dx)<12 and abs(dz)<13 then
			if 12-abs(dx)<13-abs(dz) then x=r.x+(dx>=0 and 12 or -12)
			else z=r.z+(dz>=0 and 13 or -13) end
		end
	end
	if x~=a.x then a.vx=0; a.kx=0 end
	if z~=a.z then a.vz=0; a.kz=0 end
	a.x,a.z=x,z
end
local function separate(a,b)
	for _=1,6 do
		local dx,dz=b.x-a.x,b.z-a.z
		local d=sqrt(dx*dx+dz*dz)
		if d>=12.1 then return end
		if d<.001 then dx,dz,d=0,.001,.001 end
		local push=(12.1-d)*.5/d
		a.x-=dx*push; a.z-=dz*push; b.x+=dx*push; b.z+=dz*push
		confine(a);confine(b)
	end
end
local function ai(g,a,b,h)
	local d,ang=C.relative(a,b)
	local _,block
    if a.arena then _,block=a.arena:trace(a.x,a.z,b.x-a.x,b.z-a.z,4.65)
    else _,block=C.trace(a.x,a.z,b.x-a.x,b.z-a.z,4.6) end
	local turn=h*drive.turn*(a.frame.turn/100)
	local u={yaw=a.yaw+clamp(ang,-turn,turn),x=0,z=0}
	local t=g.time
	if a.arena then
        u.pitch=math.atan2(b.rise-a.rise-2.4,math.max(1,d-1.8))
        if block then
            local dx,dz=a.arena:steer(a,b,t)
            local len=math.max(.1,sqrt(dx*dx+dz*dz))
            u.x=(dx*cos(a.yaw)+dz*sin(a.yaw))/len
            u.z=(dx*sin(a.yaw)-dz*cos(a.yaw))/len
            u.fire=block.slot~=nil and abs(ang)<.085 and t%3.35>=3.35*(1-a.profile.fireDuty)
            return u
        end
    end
    if block then
        -- Choose a visible outside corner which shortens the remaining route.
		local best=math.huge
		for _,sx in {-1,1} do
			for _,sz in {-1,1} do
				local x,z=block.x+sx*14,block.z+sz*15
				local dx,dz=x-a.x,z-a.z
				local len=sqrt(dx*dx+dz*dz)
				if len>1 and C.trace(a.x,a.z,dx,dz,4.6)==1 then
					local cost=len+sqrt((b.x-x)^2+(b.z-z)^2)
					if C.trace(x,z,b.x-x,b.z-z,4.6)<1 then cost+=14 end
					if cost<best then
						best=cost
						u.x=(dx*cos(a.yaw)+dz*sin(a.yaw))/len
						u.z=(dx*sin(a.yaw)-dz*cos(a.yaw))/len
					end
				end
			end
		end
		if best==math.huge then u.x=1 end
	else
		local p=a.profile
        local phase=(t%p.period)/p.period
        local side=math.floor(2*t/p.period)%2==0 and 1 or -1
        local close=math.max(12.35,a.tool.reach-1.7)
        local range=math.min(p.range,a.gun.reach*.78)
        local safe=math.min(1.4,math.max(.2,range*.065))
        local incoming=b.punch>.38 and b.punch<.68 and d<b.tool.reach+2
        local defensive=(t%4)<4*p.guardDuty and a.energy>10
        local code=a.frame.code
        local retreat=code=='S14' or (code=='L03' and phase>.65) or (code=='D07' and phase>.645)
        if retreat and code~='S14' then range=25 end
        u.z=d>range+safe and 1 or (retreat and d<range-safe and -.8 or 0)
        u.x=side*p.strafe*(d<close and .38 or 1)
        u.guard=defensive and incoming
        if code=='H09' then
            u.guard=u.guard or (defensive and b.gunCD>0 and d>close and d<46 and phase<.55)
            if d>close then u.z=1 end
        end
        u.punch=d<close and abs(ang)<.56 and not u.guard
        u.fire=not u.punch and not u.guard and abs(ang)<.085 and d<=a.gun.reach
            and t%3.35>=3.35*(1-p.fireDuty)
        if a.burst then u.punch=false end
        local rush=d>26 and d<42 and not retreat
        local dodge=code=='L03' and (b.flash>0 or incoming) and d<40 and a.punch<=0
        local escape=code=='S14' and d<27 and a.punch<=0 and a.tool.reach<d
        u.dash=(rush or dodge or escape) and abs(ang)<.3 and a.energy>53 and not u.guard and not a.burst
        if u.dash and dodge then u.x=side;u.z=0;u.punch=false
        elseif u.dash and escape then u.x=0;u.z=-1 end
    end
    return u
end
local timers={'stun','dash','boostCD','gunCD','punchCD','flash','hurt','hit','queued'}
local function update(g,a,u,h)
	for _,k in timers do a[k]=math.max(0,a[k]-h) end
	a.yaw=u.yaw or a.yaw
    a.pitch=clamp(u.pitch or a.pitch,-C.pitchLimit,C.pitchLimit)
	if u.punch then a.queued=.135 end
	a.heat=math.max(0,a.heat-h*(a.gunCD>0 and rules.shotCooling or a.frame.cool))
	if a.heat<=rules.hotReset then a.hot=false end
	if a.dash<=0 then a.energy=math.min(100,a.energy+h*(a.guard and 0 or a.frame.regen)) end
	local x,z=u.x or 0,u.z or 0
	local n=math.max(1,sqrt(x*x+z*z));x/=n;z/=n
	local fx,fz=sin(a.yaw),-cos(a.yaw)
	local dx,dz=-fz*x+fx*z,fx*x+fz*z
	if a.burst and (u.guard or u.dash or u.punch or u.cancel or a.hot or a.stun>0) then
        a.burst=nil;a.gunCD=a.gun.cd
    end
    local ready=a.stun<=0 and a.punch<=0 and a.dash<=0
	a.guard=ready and u.guard==true and a.energy>1
	a.guardTime=a.guard and a.guardTime+h or 0
	if a.guard then
		a.energy=math.max(0,a.energy-rules.guardDrain*h)
	elseif ready then
		if u.dash and a.boostCD<=0 and a.energy>=drive.dashCost then
			if x==0 and z==0 then dx,dz=fx,fz end
			local boost=drive.dashSpeed*(a.frame.dash/100)
			a.vx,a.vz=dx*boost,dz*boost;a.dash=drive.dashTime;a.boostCD=drive.dashCD;a.energy-=drive.dashCost
			emit(g,'dash',a)
		elseif a.queued>0 and a.punchCD<=0 and not a.hot then
			a.punch=a.charge+.38;a.punchCD=a.tool.cd+(a.profile and a.profile.meleeDelay or 0);a.queued=0

			emit(g,'wind',a)
		elseif (u.fire or a.burst) and a.gunCD<=0 and not a.hot then
            a.gunCD=a.gun.cd+(a.profile and a.profile.rangedDelay or 0)
            if a.rid==2 then
                a.burst=(a.burst or 3)-1
                if a.burst>0 then a.gunCD=rules.burstGap else a.burst=nil end
            end
            a.flash=.066;a.heat=math.min(100,a.heat+a.gun.heat)
			a.shot=true
			if a.heat>=100 then a.hot=true;emit(g,'hot',a) end
		end
	end
	if a.punch>0 then
		local old=a.punch
		a.punch=math.max(0,old-h)
		if old>.38 and a.punch<=.38 then
			a.slam=true;a.heat=math.min(100,a.heat+a.tool.heat)
			if a.heat>=100 then a.hot=true end
			local push=a.mid==4 and 52 or a.mid==3 and 8 or 22
            a.kx+=fx*push;a.kz+=fz*push
        elseif a.mid==3 and not a.hot and ((old>.26 and a.punch<=.26) or (old>.14 and a.punch<=.14)) then
            a.slam=true;a.heat=math.min(100,a.heat+a.tool.heat)
            if a.heat>=100 then a.hot=true end
		end
	end
	if a.dash<=0 then
		local speed=a.frame.speed*(a.guard and drive.guardSpeed or 1)*(a.punch>0 and drive.swingSpeed or 1)*(a.stun>0 and 0 or 1)
		local ax,az=dx*speed-a.vx,dz*speed-a.vz
		local threshold=math.max(24,a.frame.speed+.1)
		local vFast=a.vx*a.vx+a.vz*a.vz>threshold*threshold
		local k=math.min(1,(vFast and drive.burstBrake or (speed==0 and drive.brake or drive.accel)*(a.frame.accel/100))*h/math.max(.001,sqrt(ax*ax+az*az)))
		a.vx+=ax*k;a.vz+=az*k
	end
	a.x+=(a.vx+a.kx)*h;a.z+=(a.vz+a.kz)*h
	a.kx*=math.exp(-h*6);a.kz*=math.exp(-h*6)
	confine(a)
	local v=sqrt(a.vx^2+a.vz^2)
	a.walk+=math.min(math.max(24,a.frame.speed),v)*h
	local steps=math.floor(a.walk/6.4)
	if steps>a.steps then emit(g,'step',a);a.steps=steps end
	a.spin+=h*(a.gunCD>0 and 27 or 1)
end
-- Presentation-only prediction uses the same motor, without hits or changes to the opponent.
function C.predict(a,u)
    update({events={}},a,u,C.dt)
end
local function impact(g,a,b,melee,dx,dz,amount)
    local saw=melee and a.mid==3
    local _,facing=C.relative(b,a)
	local block=b.guard and abs(facing)<rules.guardArc
	local perfect=block and melee and b.guardTime<rules.parryTime
	local damage=amount or (melee and a.tool.dmg or a.gun.dmg)
    if a.profile then
        damage=math.round(damage*(melee and a.profile.meleePct or a.profile.rangedPct)/100)
    end
    -- D07's original push is the reference at 25% resistance.
    local pushScale=math.clamp(100-b.frame.resist,0,100)/75
	if block then
		b.energy=math.max(0,b.energy-(melee and a.tool.drain or rules.rangedDrain))
		damage=perfect and 0 or math.floor(damage*math.clamp(100-b.frame.guard,0,100)/100)
		if b.energy<=0 then b.stun=rules.guardBreak;b.guard=false end
	end
	b.hp=math.max(0,b.hp-damage)
	b.hurt=block and .045 or (melee and .32 or .085)
	a.hit=melee and .23 or .12
	if melee then
		g.stop=saw and rules.sawStop or (block and rules.guardStop or rules.hitStop)
		if perfect then if saw then a.punch=0 end;a.stun=rules.parryStun;a.kx=-dx*rules.parryPush;a.kz=-dz*rules.parryPush
		elseif not block then b.stun=saw and rules.sawStun or rules.hitStun;b.punch=0 end
		local force=(block and rules.guardPush or a.tool.force)*pushScale
		b.kx+=dx*force;b.kz+=dz*force
	else
		b.kx+=dx*rules.shotPush*pushScale;b.kz+=dz*rules.shotPush*pushScale
	end
	emit(g,perfect and 'parry' or (block and 'block' or 'hit'),a,b,damage)
end
local function strike(g,a,b)
    if not (a.shot or a.slam) then return end
    local melee=a.slam==true
    a.shot,a.slam=false,false
    local d,ang=C.relative(a,b)
    local dx,dz=sin(a.yaw),-cos(a.yaw)
    local reach=melee and a.tool.reach or a.gun.reach
    local clear=C.vertical(a,b,d,melee) and C.sight(a,b)==1
    if not melee and a.rid==3 then
        local hits=0
        for i=-3,3 do
            local angle=a.yaw+i*.073
            local x,z=sin(angle),-cos(angle)
            local dist,py,box=cast(a,x*reach,z*reach,reach)
            local hit=clear and d<=reach and d-3<dist and abs(ang-i*.073)<1.5 and abs(sin(ang-i*.073)*d)<4.1
            if hit then hits+=1 elseif box then a.arena:hurt(box,a.gun.dmg) end
            table.insert(g.events,{kind='pellet',a=a,b=hit and b or nil,x=x,z=z,v=hit and d-2 or dist,y=hit and C.height(a,d)+(a.rise or 0) or py,first=i==-3})
        end
        if hits>0 then impact(g,a,b,false,dx,dz,hits*a.gun.dmg) end
        return
    end
    if not melee and a.rid==4 then
        local length=math.min(reach,d)
        for j=-3,3,2 do
            local x,z=dx*length-dz*j,dz*length+dx*j
            local depth,y,box=cast(a,x,z,length)
            local t=math.min(1,depth/math.max(.001,length))
            local shot={box=box,x=a.x+x*t,z=a.z+z*t,y=y,a=a,b=b,dx=dx,dz=dz,life=.12+length*t/184+(j+3)*.017,blocked=t<1}
            table.insert(g.salvos,shot)
            table.insert(g.events,{kind='launch',a=a,x=shot.x,z=shot.z,y=shot.y,v=shot.life,first=j==-3})
        end
        return
    end
    local aim=melee and abs(ang)<.83 or (not melee and abs(ang)<1.5 and abs(sin(ang)*d)<4.1)
    local dist,py,box=cast(a,dx*reach,dz*reach,reach)
    local landed=aim and d<=reach and d-3<dist and clear
    emit(g,melee and 'ram' or 'gun',a,landed and b or nil,dist)
    g.events[#g.events].y=landed and C.height(a,d)+(a.rise or 0) or py
    if landed then impact(g,a,b,melee,dx,dz)
    elseif box then a.arena:hurt(box,melee and a.tool.dmg or a.gun.dmg) end
end
local function fly(g,h)
    for i=#g.salvos,1,-1 do
        local p=g.salvos[i]
        p.life-=h
        if p.life>0 then continue end
        table.remove(g.salvos,i)
        local b=p.b
        local x,z=b.x-p.x,b.z-p.z
        table.insert(g.events,{kind='blast',a=p.a,x=p.x,z=p.z,y=p.y})
        if p.box then p.a.arena:hurt(p.box,p.a.gun.dmg) end
        if not p.blocked and p.y<=(b.rise or 0)+(b.infantry and 5.8 or 13) and x*x+z*z<=8*8 and
            (g.arena and g.arena:trace(p.x,p.z,x,z,0,p.y,(b.rise or 0)+7) or C.trace(p.x,p.z,x,z,0))==1 then
            impact(g,p.a,b,false,p.dx,p.dz)
        end
    end
end
function C.step(g,u,opponentInput)
	if g.result then return end
	local h=C.dt
	if g.stop>0 then g.stop-=h;return end
	g.time+=h
	local a,b=g.a,g.b
	local bot=opponentInput or (g.pvp and {} or ai(g,b,a,h))
	update(g,a,u,h);update(g,b,bot,h)
	separate(a,b);strike(g,a,b);strike(g,b,a);fly(g,h)
	if a.hp<=0 or b.hp<=0 then
		g.result=a.hp==b.hp and 'DRAW' or (a.hp>0 and 'WIN' or 'LOSS')
		emit(g,'ko',a.hp<=0 and a or b)
	end
end
return C
