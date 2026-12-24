-- Deterministic planar duel. +yaw turns right. All durations in seconds.
local C = {dt = 1/120, covers = {}}
local sin,cos,sqrt,abs,clamp = math.sin,math.cos,math.sqrt,math.abs,math.clamp
for _,x in {-40,40} do
	for _,z in {-29,29} do table.insert(C.covers,{x=x,z=z}) end
end
local function mech(id,z,yaw)
	return {id=id,x=0,z=z,yaw=yaw,vx=0,vz=0,kx=0,kz=0,hp=1000,heat=0,energy=100,hot=false,
		stun=0,guard=false,guardTime=0,dash=0,boostCD=0,gunCD=0,punchCD=0,punch=0,
		charge=id==1 and .27 or .54,flash=0,hurt=0,hit=0,spin=0,walk=0,steps=0,
		queued=0}
end
function C.new()
	return {a=mech(1,48,0),b=mech(2,-48,math.pi),time=0,stop=0,events={},result=nil}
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
	a.heat=math.max(0,a.heat-h*(a.gunCD>0 and 1 or 21))
	if a.heat<=32 then a.hot=false end
	if a.dash<=0 then a.energy=math.min(100,a.energy+h*(a.guard and 0 or 16)) end
	local x,z=u.x or 0,u.z or 0
	local n=math.max(1,sqrt(x*x+z*z));x/=n;z/=n
	local fx,fz=sin(a.yaw),-cos(a.yaw)
	local dx,dz=-fz*x+fx*z,fx*x+fz*z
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
			a.punch=a.charge+.38;a.punchCD=a.id==1 and 1.04 or 1.72;a.queued=0

			emit(g,'wind',a)
		elseif u.fire and a.gunCD<=0 and not a.hot then
			a.gunCD=a.id==1 and .098 or .19;a.flash=.066;a.heat=math.min(100,a.heat+7.7)
			a.shot=true
			if a.heat>=100 then a.hot=true;emit(g,'hot',a) end
		end
	end
	if a.punch>0 then
		local old=a.punch
		a.punch=math.max(0,old-h)
		if old>.38 and a.punch<=.38 then
			a.slam=true;a.heat=math.min(100,a.heat+13)
			if a.heat>=100 then a.hot=true end
			a.kx+=fx*22;a.kz+=fz*22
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
local function strike(g,a,b)
	if not (a.shot or a.slam) then return end
	local melee=a.slam==true
	a.shot,a.slam=false,false
	local d,ang=C.relative(a,b)
	local dx,dz=sin(a.yaw),-cos(a.yaw)
	local reach=melee and 16.4 or 220
	local aim=melee and abs(ang)<.83 or (not melee and abs(ang)<1.5 and abs(sin(ang)*d)<4.1)
	local dist=C.trace(a.x,a.z,dx*reach,dz*reach,0)*reach
	local landed=aim and d<=reach and d-3<dist and C.trace(a.x,a.z,b.x-a.x,b.z-a.z,0)==1
	emit(g,melee and 'ram' or 'gun',a,landed and b or nil,dist)
	if not landed then return end
	local _,facing=C.relative(b,a)
	local block=b.guard and abs(facing)<1.16
	local perfect=block and melee and b.guardTime<.18
	local damage=melee and (a.id==1 and 236 or 172) or (a.id==1 and 19 or 14)
	if block then
		b.energy=math.max(0,b.energy-(melee and 19 or 2))
		damage=perfect and 0 or math.floor(damage*.2)
		if b.energy<=0 then b.stun=.61;b.guard=false end
	end
	b.hp=math.max(0,b.hp-damage)
	b.hurt=block and .045 or (melee and .32 or .085)
	a.hit=melee and .23 or .12
	if melee then
		g.stop=block and .048 or .078
		if perfect then a.stun=.67;a.kx=-dx*58;a.kz=-dz*58
		elseif not block then b.stun=.39;b.punch=0 end
		local force=block and 18 or 76
		b.kx+=dx*force;b.kz+=dz*force
	else
		b.kx+=dx*1.55;b.kz+=dz*1.55
	end
	emit(g,perfect and 'parry' or (block and 'block' or 'hit'),a,b,damage)
end
function C.step(g,u)
	if g.result then return end
	local h=C.dt
	if g.stop>0 then g.stop-=h;return end
	g.time+=h
	local a,b=g.a,g.b
	local bot=ai(g,b,a,h)
	update(g,a,u,h);update(g,b,bot,h)
	separate(a,b);strike(g,a,b);strike(g,b,a)
	if a.hp<=0 or b.hp<=0 then
		g.result=a.hp==b.hp and 'DRAW' or (a.hp>0 and 'WIN' or 'LOSS')
		emit(g,'ko',a.hp<=0 and a or b)
	end
end
return C
