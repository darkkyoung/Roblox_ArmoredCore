local C=require('../src/Combat')
local total=0
for opponent=1,4 do
for _,x in {-64,-40,-26,0,26,40,64} do
	for _,z in {-79,-49,-12,12,49,79} do
		local g=C.new(2,1,1,opponent)
		g.a.x=x;g.a.z=z
		for _=1,120*40 do
			C.step(g,{})
			if g.result then break end
		end
		assert(g.result=='LOSS',string.format('bot %d lost target at %d %d',opponent,x,z))
		total+=1
	end
end
end
print('PASS bot routes to idle targets',total)
