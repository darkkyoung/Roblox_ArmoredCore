-- Local pose solver. A single BulkMoveTo per fighter keeps moving parts anchored.
local Rig={}
Rig.__index=Rig
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local clamp,cos,sin=math.clamp,math.cos,math.sin
function Rig.new(model,enemy)
	local self=setmetatable({parts={},frames={},groups={},feet={},hidden={},enemy=enemy},Rig)
	for _,limb in model:GetChildren() do
		local pivot=C(limb:WaitForChild('Joint').Position)*A(0,enemy and math.pi or 0,0)
		local group={}
		self.groups[limb.Name]=group
		for _,part in limb:GetChildren() do
			if part.Name=='Joint' then continue end
			local idx=#self.parts+1
			self.parts[idx]=part
			group[idx]=pivot:ToObjectSpace(part.CFrame)
			if limb.Name=='Hull' or limb.Name=='Head' or limb.Name=='ArmL' or limb.Name=='ArmR' then
				table.insert(self.hidden,part)
			end
		end
	end
	return self
end
function Rig:cockpit(on)
    self.inside=on
	for _,p in self.hidden do
		p.LocalTransparencyModifier=on and 1 or 0
		for _,d in p:GetChildren() do
			if d.Name=='Patina' then d.LocalTransparencyModifier=on and 1 or 0 end
			if d:IsA('SurfaceGui') then d.Enabled=not on end
		end
	end
end
function Rig:pose(name,frame)
	for idx,offset in self.groups[name] do self.frames[idx]=frame*offset end
end
local function segment(top,bottom,frame)
	return CFrame.lookAt(top,bottom,frame.LookVector)*A(math.pi/2,0,0)
end
function Rig:draw(m,delta,ko,staging)
	-- Settled machines do not re-submit hundreds of transforms in pause / staging.
	if (delta==0 or staging) and self.rendered then return end
	if m.hp<=0 and ko>1.35 and self.settled then return end
	self.settled=m.hp<=0 and ko>1.35
	self.rendered=true
	local root=C(m.x,m.rise or 0,m.z)*A(0,-m.yaw,0)
	local v=V(m.vx,0,m.vz)
	local speed=math.min(1,v.Magnitude/20)
	local phase=m.walk*math.pi/6.4
	local recoil=clamp(m.flash/.066,0,1)
	local p=m.punch
	local wind=p>.38 and clamp((m.charge+.38-p)/(.74*m.charge),0,1)*clamp((p-.38)/.085,0,1) or 0
	local extension=clamp((.465-p)/.085,0,1)
	local slam=p>0 and extension*extension*clamp(p/.29,0,1) or 0
	self.guard=(self.guard or 0)+((m.guard and 1 or 0)-(self.guard or 0))*(1-math.exp(-delta*24))
	local guard=self.guard
	local hit=clamp(m.hurt/.29,0,1)
	local dead=m.hp<=0 and clamp(ko*1.6,0,1) or 0
	local down=.41*speed*math.abs(cos(phase))^3+.42*wind+.72*guard+.53*hit+dead*3.6
	local pose=self.clip
    if pose then down-=pose[2] end
    local lean=root:VectorToObjectSpace(v)
	local twist=sin(phase)*speed*.061
	local pitch=m.pitch or 0
    self.bend=(self.bend or pitch)+(pitch-(self.bend or pitch))*(1-math.exp(-delta*17))
    local bend=self.bend*.34
    local torso=root*C(.23*sin(phase)*speed,8.7-down,.62*hit+.43*wind-.76*slam)
		*A(bend+.005*lean.Z+.23*hit-.18*slam-.74*dead,.29*slam-.24*wind+twist,-.005*lean.X+.08*hit+.22*dead+twist*.68)
	if pose then
        torso=torso*C(pose[1],0,pose[3])*A(math.rad(pose[4]),math.rad(pose[5]),math.rad(pose[6]))
    end
    self:pose('Hull',torso)
	local head=torso*C(0,2.8,-.22)*A(pitch-bend+.05*recoil-.39*dead,-.25*slam+.22*wind,0)
    if pose then head=head*A(math.rad(pose[7]),math.rad(pose[8]),math.rad(pose[9])) end
    self:pose('Head',head)
    -- Mount the eye on the head, keeping aim orientation independent of gait and roll.
    local mount=C(head.Position)*root.Rotation*A(pitch,0,0)
    self.eye=(mount*C(0,-.3,-1.58)).Position
	for _,side in {-1,1} do
		local id=side<0 and 'L' or 'R'
		local neutral=(root*C(side*2.22,1,0)).Position
		local foot=self.feet[id]
		if not foot then foot={pos=neutral,start=neutral};self.feet[id]=foot end
		local t=(m.walk/12.8+(side==1 and .5 or 0))%1
		local swing=t<.5 and speed>.04
		local lift=0
        if self.march then
            -- Pin the planted foot to the deck during the entrance. Distances
            -- follow the root curve, so impacts never drift at a low frame rate.
            local stride=6.3
            local n=self.march*10
            local turn=math.min(9,math.floor(n))
            local u=n-turn
            local moving=turn%2==(side==-1 and 0 or 1)
            local start=math.max(0,turn-.5)
            local stop=math.min(10,turn+1.5)
            local along=moving and start+(stop-start)*u*u*(3-2*u) or turn+.5
            if turn==0 and not moving then along=0 end
            if turn==9 and not moving then along=9.5+.5*u end
            foot.pos=neutral+root.LookVector*((along-n)*stride)
            foot.start=foot.pos
            lift=moving and 1.21*sin(math.pi*u) or 0
        elseif speed<.04 or m.dash>0 or dead>0 then
			foot.pos=foot.pos:Lerp(neutral,1-math.exp(-delta*20))
			foot.start=foot.pos
		elseif swing then
			local f=2*t
			local nextPlant=neutral+v.Unit*(3.2+6.4*(1-f))
			foot.pos=foot.start:Lerp(nextPlant,f*f*(3-2*f))
			lift=sin(math.pi*f)*1.34
		else
			foot.start=foot.pos
		end
		local drift=foot.pos-neutral
		if drift.Magnitude>3.55 then foot.pos=neutral+drift.Unit*3.55;foot.start=foot.pos end
		local ankle=foot.pos+V(0,lift,0)
        local slope=A(0,0,0)
        if m.arena then
            local a=m.arena
            local x,z=ankle.X,ankle.Z
            ankle=V(x,a:height(x,z)+1+lift,z)
            local n=V(a:height(x-1,z)-a:height(x+1,z),2,a:height(x,z-1)-a:height(x,z+1)).Unit
            local up=root:VectorToObjectSpace(n)
            slope=A(math.atan2(up.Z,up.Y),0,-math.asin(math.clamp(up.X,-1,1)))
        end
		local hip=(root*C(side*1.87,6.24-down*.86,0)).Position
		local mid=(ankle+hip)*.5
		local bone=ankle-hip
		local k=math.sqrt(math.max(.16,3.22^2-bone.Magnitude^2*.25))
		local dir=bone:Cross(root.RightVector)
		local knee=mid-(dir.Magnitude>.01 and dir.Unit or -root.LookVector)*k
		self:pose('Thigh'..id,segment(hip,knee,root))
		self:pose('Shin'..id,segment(knee,ankle,root))
		self:pose('Boot'..id,C(ankle)*root.Rotation*slope*A(-lift*.12,0,0))
		local arm=torso*C(side*4.12,.53,0)*A(.07*speed*side*sin(phase)+(side==1 and (wind*.5-slam*.48) or recoil*.09)-guard*.76,0,0)
		if pose then arm=arm*A(math.rad(pose[side<0 and 10 or 11]),0,math.rad(side*pose[12])) end
        if side==1 then
            local prev=self.hoist or 0
            self.hoist=prev+((m.carry and 1 or 0)-prev)*(1-math.exp(-delta*15))
            if self.hoist<.001 then self.hoist=0 end
            if m.carry then self.toss=0
            elseif prev>.58 and self.toss==0 then self.toss=.001
            elseif self.toss and self.toss>0 then self.toss=math.min(1,self.toss+delta*4.4) end
            self.reach=self.toss and self.toss<1 and sin(math.pi*self.toss) or 0
            if self.hoist>0 then arm*=A(.46*self.hoist,0,.09*self.hoist) end
        end
        self:pose('Arm'..id,arm)
		local elbow=arm*C(0,-2.51,0)
		local base=C(elbow.Position)*root.Rotation*A(pitch,0,0)
        -- Use the existing weapon geometry. Brace both wrists below the visor,
        -- leaving a viewing slit between them even at full elevation.
        if self.inside then
            base=mount*C(side*(4.25-.91*guard),-4.72+1.76*guard+.19*speed*sin(phase),-1.08-1.17*guard)
        end
        if pose then
            base=base*A(math.rad(pose[side<0 and 13 or 14]),0,0)*C(side*(self.install or 0),0,0)
        end
        if side==1 and self.reach>0 then base*=C(-.68*self.reach,.88*self.reach,-2.4*self.reach)*A(.17*self.reach,0,0) end
        if side==1 and self.hoist>0 then base*=C(-.45*self.hoist,.33*self.hoist,0)*A(.29*self.hoist,0,0) end
        if side==-1 then self.leftSocket=base else self.rightSocket=base end
        local brace=self.inside and .29 or 1
		if side==-1 then
			local gun=base*C(0,.24+guard*.6,recoil*.49)*A(.075+.075*recoil+.54*guard*brace-.84*dead,-.052-guard*.15,0)
			self:pose('Gun',gun)
			self:pose('Rotor',gun*C(0,0,-3.17)*A(0,0,(not m.rid or m.rid==1) and (m.spin+(pose and math.rad(pose[15]) or 0)) or 0))
			self.muzzle=(gun*C(0,0,-(m.gun and m.gun.tip or 7.42))).Position
		else
			local drive=base*C(-guard*.62*brace,.12+wind*.86+slam*.66,wind*.48)*A(.045+.19*wind+guard*.8*brace-.91*dead,.1+.22*slam+.27*guard*brace,0)
			if m.mid==2 then drive=drive*C(0,wind*1.35,0)*A(.71*wind-.12*slam,0,0) end
            self:pose('Drive',drive)
			local ram=drive*C(0,0,-5-4.64*slam+wind*.83)
			if m.mid==3 then ram=drive*C(0,0,-5.4-1.05*slam)*A(-m.spin*4,0,0) end
            self:pose('Ram',ram)
			self.fist=(ram*C(0,0,-2)).Position
		end
	end
	workspace:BulkMoveTo(self.parts,self.frames,Enum.BulkMoveMode.FireCFrameChanged)
end
return Rig
