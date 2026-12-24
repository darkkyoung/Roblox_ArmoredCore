local C=require('../src/Combat')
local function run(g,t,input)
	for _=1,math.floor(t/C.dt+.5) do C.step(g,input or {}) end
end
local function check(x,name)
	assert(x,name)
	print('PASS',name)
end
local g=C.new()
run(g,.5,{z=1})
check(g.a.z<42 and g.a.vz<=-20,'forward acceleration')
local z=g.a.z
run(g,.5)
check(g.a.z<z and math.abs(g.a.vz)<.01,'braking travel and stop')
g=C.new();run(g,.1,{dash=true})
check(g.a.dash>0 and g.a.energy==66,'burst consumes energy only once')
g=C.new();g.b.z=34;run(g,.21,{punch=true})
check(g.b.hp==1000,'windup')
run(g,.1)
check(g.b.hp==764 and g.b.stun>0 and g.stop>0,'ram hit and hit stop')
z=g.b.z;run(g,.3);check(g.b.z<z-5,'knockback')
g=C.new();g.a.yaw=math.pi;g.b.z=34;run(g,.35,{punch=true})
check(g.b.hp==1000,'no backwards hit')
g=C.new();g.a.x=40;g.b.x=40;g.b.z=10
run(g,.15,{fire=true})
check(g.b.hp==1000,'no shooting through a mold')
run(g,.9,{z=1,dash=true})
check(g.a.z>=42,'dash respects cover')
g=C.new();run(g,.05,{fire=true})
check(g.b.hp==981,'cannon hit')
run(g,1.36,{fire=true})
check(g.a.hot and g.a.heat>90,'overheat lock')
run(g,3.8);check(not g.a.hot,'automatic cooling')
g=C.new();g.b.z=35;run(g,.65,{guard=true})
check(g.a.hp==966,'front guard')
g=C.new();g.b.z=35;run(g,.44);run(g,.17,{guard=true})
check(g.a.hp==1000 and g.b.stun>0,'timed parry')
g=C.new();g.b.hp=10;run(g,.03,{fire=true})
check(g.result=='WIN','win')
run(g,5);check(g.a.hp==1000,'KO freezes round')
g=C.new();run(g,60)
print('Idle defeat at',g.time)
check(g.result=='LOSS','bot closes and defeats idle pilot')
g=C.new()
for _=1,120*40 do
	local d,ang=C.relative(g.a,g.b)
	C.step(g,{yaw=g.a.yaw+ang,fire=d>16,punch=d<=16,z=d>14 and 1 or 0})
	if g.result then break end
end
print('duel',g.result,g.time,g.a.hp,g.b.hp)
check(g.result=='WIN','basic attack combination wins')
local count=0
math.randomseed(11)
for round=1,24 do
	g=C.new()
	for tick=1,7200 do
		C.step(g,{x=math.sin(tick*.002),z=math.cos(tick*.007),yaw=round+tick*.003,fire=tick%90>15,punch=tick%47==0,dash=tick%181==0})
		for _,m in {g.a,g.b} do
			assert(math.abs(m.x)<=67 and math.abs(m.z)<=81 and m.hp>=0 and m.hp<=1000)
			assert(m.energy>=0 and m.energy<=100 and m.heat>=0 and m.heat<=100)
			for _,r in C.covers do assert(math.abs(m.x-r.x)>=12 or math.abs(m.z-r.z)>=13) end
		end
		count+=1
		if g.result then break end
	end
end
print('PASS containment and gauge bounds',count)
