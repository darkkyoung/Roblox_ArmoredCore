-- Deterministic planar duel. +yaw turns right. All durations in seconds.
local C = {dt = 1/120, covers = {}}
local sin,cos,sqrt,abs,clamp = math.sin,math.cos,math.sqrt,math.abs,math.clamp
for _,x in {-40,40} do
	for _,z in {-29,29} do table.insert(C.covers,{x=x,z=z}) end
end
-- Same motor, acceleration, turn rates and collision hull for every chassis.
C.frames={
 {code='L03',name='SWIFT',label='경량형',hp=820,regen=23,cool=21,info='장갑 820   ·   추력 회복 빠름'},
 {code='D07',name='FOUNDRY',label='균형형',hp=1000,regen=16,cool=21,info='장갑 1000   ·   표준형'},
 {code='H09',name='ANVIL',label='중량형',hp=1260,regen=12,cool=18,info='장갑 1260   ·   추력 회복 느림'},
 {code='S14',name='KILN',label='화력지원형',hp=920,regen=14,cool=31,info='장갑 920   ·   고속 냉각'},
}
C.tools={
 {label='유압 펀치',info='기본 강타   ·   균형 잡힌 반동',wind=.27,cd=1.04,heat=13,dmg=236,force=76,drain=19,reach=16.4},
 {label='중공업 해머',info='내려치기   ·   가드 압박',wind=.49,cd=1.61,heat=24,dmg=345,force=92,drain=52,reach=16.7},
 {label='회전 절단기',info='누르는 동안 연속 절단   ·   고발열',wind=.14,cd=.58,heat=11,dmg=54,force=9,drain=6,reach=16},
 {label='유압 충격기',info='전진 타격   ·   강한 넉백',wind=.36,cd=1.46,heat=22,dmg=260,force=132,drain=27,reach=18.5},
}
C.guns={
 {label='회전 기관포',info='지속 연사   ·   발열 주의',cd=.098,heat=7.7,dmg=19,reach=220,tip=7.42},
 {label='중형 캐논',info='3점사   ·   중거리 집중 사격',cd=.69,heat=8,dmg=41,reach=180,tip=7.76},
 {label='산탄포',info='7갈래 확산   ·   근거리 특화',cd=.85,heat=27,dmg=29,reach=68,tip=6.72},
 {label='일제 발사기',info='4발 일제 사격   ·   지연 폭발',cd=1.56,heat=39,dmg=62,reach=156,tip=6.4},
}
local function mech(id,z,yaw)
	return {id=id,x=0,z=z,yaw=yaw,vx=0,vz=0,kx=0,kz=0,hp=1000,heat=0,energy=100,hot=false,
		stun=0,guard=false,guardTime=0,dash=0,boostCD=0,gunCD=0,punchCD=0,punch=0,
		charge=id==1 and .27 or .54,flash=0,hurt=0,hit=0,spin=0,walk=0,steps=0,
		queued=0}
end
function C.new(frame,tool,gun)
 local a=mech(1,48,0)
 a.frame=C.frames[frame or 2]
 a.tool=C.tools[tool or 1]
 a.gun=C.guns[gun or 1]
 a.hp=a.frame.hp
 a.charge=a.tool.wind
 a.mid=tool or 1
 a.rid=gun or 1
 return {a=a,salvos={},b=mech(2,-48,math.pi),time=0,stop=0,events={},result=nil}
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
local function confine(a)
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
	local _,block=C.trace(a.x,a.z,b.x-a.x,b.z-a.z,4.6)
	local u={yaw=a.yaw+clamp(ang,-h*2.9,h*2.9),x=0,z=0}
	local t=g.time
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
		local aggressive=t%9<5.8
		u.z=d>34 and 1 or (aggressive and (d>12 and 1 or 0) or (d<25 and -.72 or 0))
		u.x=(math.floor(t/2.6)%2==0 and 1 or -1)*(d<17 and .18 or .48)
		u.guard=b.punch>.06 and b.punch<.24 and d<17 and t%4<1.65
		u.punch=d<14.7 and abs(ang)<.56 and not u.guard
		u.fire=abs(ang)<.085 and d>16 and t%3.35>2.04
		u.dash=aggressive and abs(ang)<.16 and d>26 and d<42 and a.energy>53
	end
	return u
end
local timers={'stun','dash','boostCD','gunCD','punchCD','flash','hurt','hit','queued'}
local function update(g,a,u,h)
	for _,k in timers do a[k]=math.max(0,a[k]-h) end
	a.yaw=u.yaw or a.yaw
	if u.punch then a.queued=.135 end
	a.heat=math.max(0,a.heat-h*(a.gunCD>0 and 1 or (a.frame and a.frame.cool or 21)))
	if a.heat<=32 then a.hot=false end
	if a.dash<=0 then a.energy=math.min(100,a.energy+h*(a.guard and 0 or (a.frame and a.frame.regen or 16))) end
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
		a.energy=math.max(0,a.energy-8*h)
	elseif ready then
		if u.dash and a.boostCD<=0 and a.energy>=34 then
			if x==0 and z==0 then dx,dz=fx,fz end
			a.vx,a.vz=dx*59,dz*59;a.dash=.19;a.boostCD=1.12;a.energy-=34
			emit(g,'dash',a)
		elseif a.queued>0 and a.punchCD<=0 and not a.hot then
			a.punch=a.charge+.38;a.punchCD=a.id==1 and a.tool.cd or 1.72;a.queued=0

			emit(g,'wind',a)
		elseif (u.fire or a.burst) and a.gunCD<=0 and not a.hot then
			a.gunCD=a.gun and a.gun.cd or .19
            if a.rid==2 then
                a.burst=(a.burst or 3)-1
                if a.burst>0 then a.gunCD=.083 else a.burst=nil end
            end
            a.flash=.066;a.heat=math.min(100,a.heat+(a.gun and a.gun.heat or 7.7))
			a.shot=true
			if a.heat>=100 then a.hot=true;emit(g,'hot',a) end
		end
	end
	if a.punch>0 then
		local old=a.punch
		a.punch=math.max(0,old-h)
		if old>.38 and a.punch<=.38 then
			a.slam=true;a.heat=math.min(100,a.heat+(a.tool and a.tool.heat or 13))
			if a.heat>=100 then a.hot=true end
			local push=a.mid==4 and 52 or a.mid==3 and 8 or 22
            a.kx+=fx*push;a.kz+=fz*push
        elseif a.mid==3 and not a.hot and ((old>.26 and a.punch<=.26) or (old>.14 and a.punch<=.14)) then
            a.slam=true;a.heat=math.min(100,a.heat+a.tool.heat)
            if a.heat>=100 then a.hot=true end
		end
	end
	if a.dash<=0 then
		local speed=(a.id==1 and 21 or 16)*(a.guard and .47 or 1)*(a.punch>0 and .46 or 1)*(a.stun>0 and 0 or 1)
		local ax,az=dx*speed-a.vx,dz*speed-a.vz
		local vFast=a.vx*a.vx+a.vz*a.vz>24*24
		local k=math.min(1,(vFast and 240 or (speed==0 and 125 or 103))*h/math.max(.001,sqrt(ax*ax+az*az)))
		a.vx+=ax*k;a.vz+=az*k
	end
	a.x+=(a.vx+a.kx)*h;a.z+=(a.vz+a.kz)*h
	a.kx*=math.exp(-h*6);a.kz*=math.exp(-h*6)
	confine(a)
	local v=sqrt(a.vx^2+a.vz^2)
	a.walk+=math.min(24,v)*h
	local steps=math.floor(a.walk/6.4)
	if steps>a.steps then emit(g,'step',a);a.steps=steps end
	a.spin+=h*(a.gunCD>0 and 27 or 1)
end
local function impact(g,a,b,melee,dx,dz,amount)
    local saw=melee and a.mid==3
    local _,facing=C.relative(b,a)
	local block=b.guard and abs(facing)<1.16
	local perfect=block and melee and b.guardTime<.18
	local damage=amount or (melee and (a.tool and a.tool.dmg or 172) or (a.gun and a.gun.dmg or 14))
	if block then
		b.energy=math.max(0,b.energy-(melee and (a.tool and a.tool.drain or 19) or 2))
		damage=perfect and 0 or math.floor(damage*.2)
		if b.energy<=0 then b.stun=.61;b.guard=false end
	end
	b.hp=math.max(0,b.hp-damage)
	b.hurt=block and .045 or (melee and .32 or .085)
	a.hit=melee and .23 or .12
	if melee then
		g.stop=saw and .017 or (block and .048 or .078)
		if perfect then if saw then a.punch=0 end;a.stun=.67;a.kx=-dx*58;a.kz=-dz*58
		elseif not block then b.stun=saw and .065 or .39;b.punch=0 end
		local force=block and 18 or (a.tool and a.tool.force or 76)
		b.kx+=dx*force;b.kz+=dz*force
	else
		b.kx+=dx*1.55;b.kz+=dz*1.55
	end
	emit(g,perfect and 'parry' or (block and 'block' or 'hit'),a,b,damage)
end
local function strike(g,a,b)
    if not (a.shot or a.slam) then return end
    local melee=a.slam==true
    a.shot,a.slam=false,false
    local d,ang=C.relative(a,b)
    local dx,dz=sin(a.yaw),-cos(a.yaw)
    local reach=melee and (a.tool and a.tool.reach or 16.4) or (a.gun and a.gun.reach or 220)
    local clear=C.trace(a.x,a.z,b.x-a.x,b.z-a.z,0)==1
    if not melee and a.rid==3 then
        local hits=0
        for i=-3,3 do
            local angle=a.yaw+i*.073
            local x,z=sin(angle),-cos(angle)
            local dist=C.trace(a.x,a.z,x*reach,z*reach,0)*reach
            local hit=clear and d<=reach and d-3<dist and abs(ang-i*.073)<1.5 and abs(sin(ang-i*.073)*d)<4.1
            if hit then hits+=1 end
            table.insert(g.events,{kind='pellet',a=a,b=hit and b or nil,x=x,z=z,v=hit and d-2 or dist,first=i==-3})
        end
        if hits>0 then impact(g,a,b,false,dx,dz,hits*a.gun.dmg) end
        return
    end
    if not melee and a.rid==4 then
        local length=math.min(reach,d)
        for j=-3,3,2 do
            local x,z=dx*length-dz*j,dz*length+dx*j
            local t=C.trace(a.x,a.z,x,z,0)
            local shot={x=a.x+x*t,z=a.z+z*t,a=a,b=b,dx=dx,dz=dz,life=.12+length*t/184+(j+3)*.017,blocked=t<1}
            table.insert(g.salvos,shot)
            table.insert(g.events,{kind='launch',a=a,x=shot.x,z=shot.z,v=shot.life,first=j==-3})
        end
        return
    end
    local aim=melee and abs(ang)<.83 or (not melee and abs(ang)<1.5 and abs(sin(ang)*d)<4.1)
    local dist=C.trace(a.x,a.z,dx*reach,dz*reach,0)*reach
    local landed=aim and d<=reach and d-3<dist and clear
    emit(g,melee and 'ram' or 'gun',a,landed and b or nil,dist)
    if landed then impact(g,a,b,melee,dx,dz) end
end
local function fly(g,h)
    for i=#g.salvos,1,-1 do
        local p=g.salvos[i]
        p.life-=h
        if p.life>0 then continue end
        table.remove(g.salvos,i)
        local b=p.b
        local x,z=b.x-p.x,b.z-p.z
        table.insert(g.events,{kind='blast',a=p.a,x=p.x,z=p.z})
        if not p.blocked and x*x+z*z<=8*8 and C.trace(p.x,p.z,x,z,0)==1 then
            impact(g,p.a,b,false,p.dx,p.dz)
        end
    end
end
function C.step(g,u)
	if g.result then return end
	local h=C.dt
	if g.stop>0 then g.stop-=h;return end
	g.time+=h
	local a,b=g.a,g.b
	local bot=ai(g,b,a,h)
	update(g,a,u,h);update(g,b,bot,h)
	separate(a,b);strike(g,a,b);strike(g,b,a);fly(g,h)
	if a.hp<=0 or b.hp<=0 then
		g.result=a.hp==b.hp and 'DRAW' or (a.hp>0 and 'WIN' or 'LOSS')
		emit(g,'ko',a.hp<=0 and a or b)
	end
end
return C
