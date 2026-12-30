-- Fixed-scale instrument clusters, responsive positions. No asset downloads.
local Panel={}
local function color(n) return Color3.fromHex(n) end
local dark,back,steel,ink,dim,orange,red,ice=color('0B131B'),color('162431'),color('516474'),color('FFF8E8'),color('C3D2D9'),color('FFB04C'),color('FF6757'),color('75E8EF')
local function box(parent,name,x,y,w,h,tint,opacity,z,angle)
	local obj=Instance.new('Frame')
	obj.Name=name
	obj.BorderSizePixel=0
	obj.BackgroundColor3=tint
	obj.BackgroundTransparency=opacity or 0
	obj.Position=UDim2.fromOffset(x,y)
	obj.Size=UDim2.fromOffset(w,h)
	obj.ZIndex=z or 5
	obj.Rotation=angle or 0
	obj.Parent=parent
	return obj
end
local function txt(parent,name,x,y,w,h,value,size,tint,align)
	local t=Instance.new('TextLabel')
	t.Name=name;t.Text=value;t.TextSize=size;t.TextColor3=tint;t.Font=Enum.Font.GothamBold
	t.Position=UDim2.fromOffset(x,y);t.Size=UDim2.fromOffset(w,h)
	t.TextXAlignment=align or Enum.TextXAlignment.Left
	t.BackgroundTransparency=1;t.ZIndex=10;t.TextStrokeTransparency=.45;t.Parent=parent
	return t
end
-- Native gauges and line art scale with the viewport and do not require a decal grant.
local function feather(parent,degrees)
    local grad=Instance.new('UIGradient')
    grad.Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.78,.04),NumberSequenceKeypoint.new(1,.43)})
    grad.Rotation=degrees;grad.Parent=parent
end
local function keyline(parent,w,tint)
    local edge=box(parent,'Edge',0,0,w,1,steel,.24,6)
    box(parent,'Accent',0,0,44,2,tint,0,7)
    return edge
end
local center,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
function Panel.new(player)
	local ui=Instance.new('ScreenGui')
	ui.Name='Mechfight';ui.IgnoreGuiInset=true;ui.ResetOnSpawn=false;ui.DisplayOrder=7
	ui.ZIndexBehavior=Enum.ZIndexBehavior.Global
	ui.Parent=player:WaitForChild('PlayerGui')
	local scales={}
	local function dock(name,x,y,ax,ay,w,h,visible)
		local f=box(ui,name,0,0,w,h,dark,visible and .135 or 1)
		f.Position=UDim2.fromScale(x,y);f.AnchorPoint=Vector2.new(ax,ay)
		local s=Instance.new('UIScale');s.Parent=f;table.insert(scales,s)
		return f
	end
	local cab=box(ui,'Cab',0,0,1,1,dark,1,1)
	cab.Size=UDim2.fromScale(1,1)
    -- Short corner braces keep the instruments readable on wide displays.
    for _,side in {0,1} do
        for _,edge in {0,1} do
            local f=box(cab,'Strut',0,0,1,1,back,.16,2)
            f.Size=UDim2.fromScale(.011,.23)
            f.Position=UDim2.fromScale(side*.989,edge*.77)
            local bar=box(cab,'Trim',0,0,1,1,orange,.32,3)
            bar.Size=UDim2.fromScale(.075,.005)
            bar.Position=UDim2.fromScale(side*.925,edge*.995)
        end
    end
    local visor=box(cab,'Impact',0,0,1,1,red,1,3)
    visor.Size=UDim2.fromScale(1,1)
    local edges={}
    for _,i in {0,1} do
        for j=1,5 do
            local f=box(cab,'Visor',0,0,1,1,red,1,4)
            f.Size=UDim2.fromScale(1,.019)
            f.Position=UDim2.fromScale(0,i==0 and (j-1)*.019 or 1-j*.019)
            table.insert(edges,{f,1-j/6})
        end
    end
    local guardMarks={}
    for _,side in {-1,1} do
        local m=dock('Brace',.5,.5,.5,.5,2,2,false)
        local strip=box(m,'Block',side*79,29,4,48,ice,.18,9,side*32)
        table.insert(guardMarks,strip)
    end
    local severity,impactTint=0,red
    local bearing=dock('Bearing',.5,.5,.5,.5,2,2,false)
    local sector=box(bearing,'Hit direction',-24,-103,48,5,red,1,9)
    for _,side in {0,1} do
        local cheek=box(cab,'Cheek',0,0,1,1,back,.22,2,side==0 and 32 or -32)
        cheek.AnchorPoint=Vector2.new(.5,.5)
        cheek.Size=UDim2.fromScale(.11,.016)
        cheek.Position=UDim2.fromScale(.033+side*.934,.958)
        local seam=box(cab,'Canopy',0,0,1,1,steel,.34,2,side==0 and -28 or 28)
        seam.AnchorPoint=Vector2.new(.5,.5);seam.Size=UDim2.fromScale(.13,.009)
        seam.Position=UDim2.fromScale(.04+side*.92,.034)
    end
    local function meter(parent,name,y,w,h,tint)
        local b=box(parent,name,15,y,w,h,steel,.41,6)
        local fill=box(b,'Level',0,0,w,h,tint,0,7)
        local ticks={}
        for i=1,9 do ticks[i]=box(b,'Tick',math.round(w*i/10)-1,0,2,h,dark,.04,8) end
        return function(n,c)
            fill.Size=UDim2.fromScale(math.clamp(n,0,1),1)
            fill.BackgroundColor3=c or tint
        end,function(compact)
            local width=compact and 126 or w
            b.Position=UDim2.fromOffset(compact and 11 or 15,y)
            b.Size=UDim2.fromOffset(width,h)
            for i,t in ticks do t.Position=UDim2.fromOffset(math.round(width*i/10)-1,0) end
        end
    end
    local status=dock('Foundry',.025,.952,0,1,255,80,true)
    feather(status,0)
    local hullEdge=keyline(status,255,orange)
    for _,j in {-1,1} do
        box(status,'Shield',21+j*5,13,3,10,orange,0,8)
        box(status,'Shield',21+j*3,20,3,8,orange,0,8,57*j)
    end
    box(status,'Shield',16,12,13,3,orange,0,8)
    local identity=txt(status,'ID',38,7,139,24,'',15,ink)
    local hull=txt(status,'Hull',176,4,64,29,'',22,ink,right)
    local hp,hpLayout=meter(status,'Armor',36,225,10,orange)
    local speed=txt(status,'Drive',15,50,105,23,'',14,dim)
    local drive=txt(status,'Cycle',107,50,133,23,'',14,ice,right)
    local arm=dock('Power',.975,.952,1,1,255,80,true)
    feather(arm,180)
    local powerEdge=keyline(arm,255,ice)
    for i=-1,1 do box(arm,'Vent',20+i*5,14,2,10-2*math.abs(i),orange,0,8,21) end
    for i=0,1 do
        for _,j in {-1,1} do box(arm,'Jet',21+j*3,45+6*i,2,8,ice,0,8,-56*j) end
    end
    local heatTxt=txt(arm,'Heat',35,7,154,23,'',14,dim)
    local heatValue=txt(arm,'HeatValue',183,6,57,23,'',16,orange,right)
    local heat,heatLayout=meter(arm,'HeatGauge',31,225,6,orange)
    local boostTxt=txt(arm,'Pressure',35,40,154,22,'',14,dim)
    local thrustValue=txt(arm,'ThrustValue',183,39,57,23,'',16,ice,right)
    local boost,boostLayout=meter(arm,'ChargeGauge',63,225,7,ice)
    local enemy=dock('Breaker',.5,.038,.5,0,312,51,true)
    local rival=txt(enemy,'ID',15,4,210,24,'',15,ink)
    rival.TextTruncate=Enum.TextTruncate.AtEnd
    local eh=txt(enemy,'Hull',225,4,72,24,'',17,ink,right)
    local enemyHp=meter(enemy,'Armor',31,282,7,red)
    local mode=txt(enemy,'View',0,52,312,22,'',14,ink,center)
    local ping=txt(enemy,'Ping',0,74,312,21,'',14,ice,center)
    mode.TextStrokeTransparency=.21;ping.TextStrokeTransparency=.21
    local target=dock('PilotTarget',.5,.4,.5,.5,22,11,false)
    for _,j in {-1,1} do
        box(target,'Shadow',9+j*5,-2,5,15,dark,.13,7,55*j)
        box(target,'Tip',10+j*5,-1,3,13,red,0,8,55*j)
    end
    target.Visible=false
    local scope=dock('Sight',.5,.5,.5,.5,100,100,false)
	local brackets={}
	for _,s in {-1,1} do
		for _,k in {-1,1} do
			box(scope,'Outline',48+s*16,44+k*12,4,11,dark,.18,7)
            box(scope,'Outline',44+s*12,48+k*16,11,4,dark,.18,7)
            table.insert(brackets,box(scope,'Vertical',49+s*16,45+k*12,2,9,ink,0,8))
			table.insert(brackets,box(scope,'Horizontal',45+s*12,49+k*16,9,2,ink,0,8))
		end
	end
	box(scope,'Outline',47,47,6,6,dark,.04,7)
    box(scope,'Aim',48,48,4,4,ink,0,8)
	local cross={}
	for i=0,3 do
		local a=math.pi*(.25+i*.5)
		table.insert(cross,box(scope,'Confirm',49+math.cos(a)*11,45+math.sin(a)*11,2.5,10,orange,0,9,math.deg(a)-90))
	end
	local range=txt(scope,'Range',-4,76,108,17,'',13,ink,center)
    range.TextStrokeTransparency=.14
    -- Use game events, never a second ammunition counter. The four shells
    -- are the weapon pictogram, not four more rounds of reserve ammunition.
    local loadout=dock('Loadout',.5,.952,.5,1,256,80,true)
    feather(loadout,0)
    local activeRail=box(loadout,'Active',0,0,256,2,ice,.12,7)
    local code=txt(loadout,'Mount',13,7,40,26,'',15,ice)
    local weapon=txt(loadout,'Weapon',56,4,161,33,'',23,ink)
    local key=box(loadout,'Switch',217,9,26,23,steel,.47,7)
    txt(key,'Key',0,0,26,23,'F',15,ink,center)
    local rounds=txt(loadout,'Rounds',57,35,182,38,'',28,ink)
    local rail=box(loadout,'Supply',14,71,227,3,steel,.38,6)
    local quantity=box(rail,'Amount',0,0,227,3,ice,0,7)
    local glint=box(loadout,'Discharge',0,36,256,37,orange,1,6)
    local ammo=box(loadout,'Cartridges',13,41,39,25,dark,1,7)
    local cases={}
    for i=0,2 do
        local x=i*11+2
        cases[i+1]={
            box(ammo,'Tip',x+1,3,5,5,ice,0,8,45),
            box(ammo,'Jacket',x+1,5,5,6,ice,0,8),
            box(ammo,'Case',x,10,7,10,ice,0,8),
            box(ammo,'Rim',x,21,7,2,ice,0,8)}
    end
    local fist=box(loadout,'Knuckles',14,42,35,24,dark,1,7)
    for i=0,3 do box(fist,'Plate',i*8,1,6,12,orange,0,8) end
    box(fist,'Palm',2,15,26,6,orange,0,8)
    local shotAge,cycle=1,0
	local alert=txt(scope,'Warning',-148,-34,396,25,'',18,orange,center)
	local hit=txt(scope,'Damage',85,22,137,22,'',18,orange)
    alert.TextStrokeTransparency=.18;hit.TextStrokeTransparency=.14
	local help=dock('Keys',.5,.98,.5,1,520,39,true)
	txt(help,'Keys',0,0,520,39,'LMB 공격   RMB 가드   F 전환   E 투척   Shift 돌진   V 시점   Q 보조',14,ink,center)
	local card=dock('Round',.5,.625,.5,.5,536,139,true)
	local rule=box(card,'Rule',0,0,536,3,orange)
	local title=txt(card,'Title',0,9,536,36,'',26,ink,center)
	local note=txt(card,'Detail',0,47,536,24,'',15,dim,center)
	local start=txt(card,'Action',0,80,536,30,'',19,orange,center)
	local detail=txt(card,'Skin',0,110,536,23,'',15,ink,center)
	local flash={}
	for _,i in {0,1} do
		local f=box(ui,'Damage',0,0,1,1,red,1,1)
		f.Size=UDim2.fromScale(.014,1);f.Position=UDim2.fromScale(i*.986,0);table.insert(flash,f)
	end
	local lastSize,damage,hold=nil,'',0
    -- In the cockpit keep both roof plates clear. The two existing gauges
    -- stay inside the original 480-unit clear strip between both weapons.
    local lastCompact
    local function instruments(size,sc,compact)
        local inset=.5-240*sc/math.max(1,size.X)
        local width=compact and 148 or 255
        local bottom=compact and .974 or .952
        local plate=compact and 176 or 256
        loadout.Position=UDim2.fromScale(.5,bottom)
        loadout.Size=UDim2.fromOffset(plate,80)
        code.Visible=not compact
        weapon.Position=UDim2.fromOffset(compact and 10 or 56,4)
        weapon.Size=UDim2.fromOffset(compact and 131 or 161,33)
        weapon.TextSize=compact and 22 or 23
        key.Position=UDim2.fromOffset(plate-35,9)
        rounds.Size=UDim2.fromOffset(plate-62,38)
        glint.Size=UDim2.fromOffset(plate,37)
        rail.Size=UDim2.fromOffset(plate-28,3)
        status.Position=UDim2.fromScale(compact and inset or .025,bottom)
        arm.Position=UDim2.fromScale(compact and 1-inset or .975,bottom)
        status.Size=UDim2.fromOffset(width,80)
        arm.Size=status.Size
        hullEdge.Size=UDim2.fromOffset(width,1)
        powerEdge.Size=hullEdge.Size
        local function field(label,y,h,x,w,narrow,span)
            label.Position=UDim2.fromOffset(compact and narrow or x,y)
            label.Size=UDim2.fromOffset(compact and span or w,h)
        end
        field(identity,7,24,38,139,36,40)
        field(hull,4,29,176,64,76,61)
        field(speed,50,23,15,105,10,59)
        field(drive,50,23,107,133,70,68)
        field(heatTxt,7,23,35,154,32,61)
        field(heatValue,6,23,183,57,94,44)
        field(boostTxt,40,23,35,154,32,61)
        field(thrustValue,39,23,183,57,94,44)
        hpLayout(compact)
        heatLayout(compact)
        boostLayout(compact)
    end
	local self={}
    local countdown=dock('Countdown',.5,.365,.5,.5,354,56,true)
    local call=txt(countdown,'Count',0,0,354,56,'',22,orange,center)
    countdown.Visible=false
    local function button(parent,name,x,y,w,h,label,tint,fg)
        local b=Instance.new('TextButton')
        b.Name=name;b.Text=label;b.Font=Enum.Font.GothamBold;b.TextSize=17
        b.Size=UDim2.fromOffset(w,h);b.Position=UDim2.fromOffset(x,y)
        b.BackgroundColor3=tint;b.TextColor3=fg;b.BorderSizePixel=0;b.ZIndex=12
        b.Parent=parent
        return b
    end
    ui.Enabled=false
    function self:show(value) ui.Enabled=value end
    local practice=dock('TrainingStats',.026,.084,0,0,257,66,true)
    local trainingTitle=txt(practice,'Title',14,5,230,24,'TRAINING  /  IRON PIT',15,orange)
    local stats=txt(practice,'Stats',14,30,235,26,'',14,ink)
    function self:practice(enabled) practice.Visible=enabled;hold=0;severity=0;shotAge=1 end
    function self:shot()
        cycle=cycle%3+1
        shotAge=0
    end
    local change=button(card,'Refit',0,148,260,40,'정비소',back,orange)
    local home=button(card,'Return',276,148,260,40,'격납고로 복귀',back,ink)
    change.Activated:Connect(function()self.refit(true)end)
    home.Activated:Connect(function()self.refit(false)end)
	function self:feedback(e)
		if e.b and e.b.id==1 then
            bearing.Rotation=math.deg(math.atan2(e.a.x-e.b.x,e.b.z-e.a.z)-e.b.yaw)
            impactTint=e.kind=='parry' and ink or e.kind=='block' and ice or red
            severity=math.max(severity,e.kind=='hit' and math.clamp((e.v or 0)/90,.52,1) or .82)
            damage=e.kind=='parry' and 'PARRY' or e.kind=='block' and 'BLOCK' or ''
            hold=.27
        elseif e.a.id==1 then
			damage=e.kind=='parry' and 'PARRY' or (e.kind=='block' and 'BLOCK' or ('−'..tostring(e.v)))
			hold=.37
		end
	end
	function self:update(g,d,first,lock,ready,paused,dt,aim,time,melee,changeTime,detailed)
		local size=workspace.CurrentCamera.ViewportSize
		local compact=first and not paused and not g.result
		if size~=lastSize or compact~=lastCompact then
			lastSize=size
			lastCompact=compact
			local sc=math.clamp(math.min(size.X/1040,size.Y/665),.4,1.33)
			for _,v in scales do v.Scale=sc end
			instruments(size,sc,compact)
		end
		local a,b=g.a,g.b
        if practice.Visible then
            trainingTitle.Text='TRAINING  /  '..(g.arena and g.arena.map.name or 'IRON PIT')
            local dmg=b.maxHp-b.hp
            stats.Text=string.format('피해 %d     %.1f DPS     %.1fs',dmg,dmg/math.max(.1,g.time),g.time)
        end
		cab.Visible=first
        bearing.Visible=first and severity>.05
        sector.BackgroundColor3=impactTint;sector.BackgroundTransparency=1-severity
        severity=math.max(0,severity-3.35*dt)
        visor.BackgroundColor3=impactTint;visor.BackgroundTransparency=1-.16*severity
        local critical=a.hp>0 and a.hp<=a.maxHp*.25
        identity.TextColor3=critical and red or ink
        local pulse=critical and .13*(1+math.sin(g.time*5)) or 0
        for _,edge in edges do
            edge[1].BackgroundColor3=severity>pulse and impactTint or red
            edge[1].BackgroundTransparency=1-.64*math.max(severity,pulse)*edge[2]
        end
        for _,strip in guardMarks do
            strip.Visible=first and a.guard
            strip.BackgroundColor3=severity>.35 and ink or ice
        end
		rival.Text=g.pvp and ('PVP   '..b.frame.code..'   '..string.sub(g.rival,1,14)) or ('AI   /   '..b.frame.code..'   '..b.frame.name)
        if g.ship then rival.Text=b.name end
        countdown.Visible=g.count~=nil
        if g.count then call.Text='DUEL     /     '..g.count end
        change.Visible=not g.pvp or g.result~=nil
        home.Text=g.pvp and not g.result and '기권 후 격납고로' or '격납고로 복귀'
        hp(a.hp/a.maxHp,critical and red or orange);enemyHp(b.hp/b.maxHp)
        heat(a.heat*.01,(a.hot or a.heat>=85) and red or orange);boost(a.energy*.01)
		hull.Text=string.format('%04d',a.hp);eh.Text=string.format('%04d',b.hp)
        speed.Text=string.format('%.0f ST/s',math.sqrt(a.vx*a.vx+a.vz*a.vz))
        drive.Text=a.guard and '가드' or a.punchCD>0 and string.format(compact and 'M0%d %.1fs' or 'M0%d   %.1f s',a.mid,a.punchCD) or ('M0'..a.mid..(compact and ' 준비' or '   준비'))
        drive.TextColor3=a.guard and ice or dim
        heatTxt.Text=a.hot and (compact and '과열 냉각' or '과열   /   냉각 중') or '발열'
        heatValue.Text=string.format('%d%%',a.heat)
        heatValue.TextColor3=(a.hot or a.heat>=85) and red or orange
        boostTxt.Text=a.boostCD>0 and string.format(compact and '추력 %.1fs' or '추력   /   %.1f s',a.boostCD) or '추력'
        thrustValue.Text=string.format('%d%%',a.energy)
		mode.Text=(first and 'COCKPIT' or 'CHASE')..'    /    '..(not lock and 'MANUAL' or melee and 'TRACK' or g.assist and 'ASSIST +' or 'ASSIST')
        ping.Visible=g.pvp==true and g.ms~=nil
        if ping.Visible then
            local function latency(v) return v>0 and tostring(v) or '–' end
            ping.Text='내 핑  '..latency(g.ms)..' ms      /      상대  '..latency(g.peerMs)..' ms'
            ping.TextColor3=math.max(g.ms,g.peerMs)>150 and red or math.max(g.ms,g.peerMs)>100 and orange or ice
        end
        if g.pvp then
            local seconds=math.max(0,math.ceil(g.remaining or 180))
            mode.Text=mode.Text..string.format('    %d:%02d',math.floor(seconds/60),seconds%60)
        end
		range.Text=string.format('%.0f ST',d)
        local claw=g.shipWeapon=='작업용 집게'
        local launcher=g.ship and g.salvoCount and g.salvoCount>0
        local close=melee or claw
        local accent=close and orange or ice
        local switched=math.clamp(1-(time-changeTime)/.20,0,1)
        loadout.Visible=not ready and not g.result and not paused and not g.count
        key.Visible=not claw
        code.Text=claw and '01' or close and 'M0'..a.mid or launcher and 'R04' or 'R0'..a.rid
        code.TextColor3=accent
        weapon.Text=claw and '작업용 집게' or close and a.tool.label or launcher and '일제 발사기' or a.gun.label
        weapon.TextColor3=switched>.25 and accent or ink
        activeRail.BackgroundColor3=accent
        activeRail.Size=UDim2.fromOffset(compact and 176 or 256,2+3*switched)
        ammo.Visible=not close
        fist.Visible=close
        local qty=launcher and g.salvoCount or g.ammoCount
        local cap=launcher and 3 or 96
        local low=not close and qty and (qty==0 or qty<=(launcher and 1 or 12))
        local tint=low and (qty==0 and red or orange) or accent
        local fill=1
        if close then
            fill=1-math.clamp(a.punchCD/math.max(.01,a.tool.cd),0,1)
            rounds.Text=a.guard and '가드 중' or a.punchCD>0 and string.format('대기   %.1f s',a.punchCD) or a.hot and '과열 냉각' or a.stun>0 and '경직' or '공격 준비'
        elseif qty then
            fill=qty/cap
            rounds.Text=launcher and (qty..' / 3   회') or (qty..' / 96')
        else
            rounds.Text='∞   무제한'
        end
        local flashStrength=not close and math.max(0,1-shotAge/.112) or 0
        local bright=flashStrength>.53
        rounds.TextSize=(close and 19 or qty and (compact and 24 or 27) or 22)+math.floor(3*flashStrength)
        rounds.TextColor3=bright and ink or tint
        quantity.Size=UDim2.fromScale(math.clamp(fill,0,1),1)
        quantity.BackgroundColor3=tint
        glint.BackgroundTransparency=1-.18*flashStrength
        for i,bullet in cases do
            local c=i==cycle and flashStrength>.12 and ink or tint
            for _,piece in bullet do piece.BackgroundColor3=c end
        end
        ammo.Position=UDim2.fromOffset(13,41-3*flashStrength)
        shotAge=math.min(1,shotAge+dt)
		detail.TextColor3=(detailed=='MESH + PBR' or detailed=='MESH + PBR + N') and ice or orange
		detail.Text='v0.9    •    '..a.frame.code..'   /   '..(detailed or 'BASIC')
		for _,f in brackets do f.BackgroundColor3=aim and ice or ink end
		for _,f in cross do f.Visible=a.hit>0 end
		for _,f in flash do f.BackgroundTransparency=1-math.min(.95,a.hurt*5) end
		hold-=dt;hit.Text=hold>0 and damage or ''
		alert.Text=a.hot and '과열  /  냉각 중' or (a.stun>0 and '충격  /  경직' or (b.punch>.38 and d<24 and (g.ship and '강타 경고' or '강타 경고  •  우클릭 가드') or (a.guard and '방어 중' or '')))
		if a.carry then
            weapon.Text='잔해 투척';rounds.Text='E   던지기';rounds.TextSize=19
            key.Visible=false;ammo.Visible=false;fist.Visible=true;code.Text='E'
        elseif g.pick and alert.Text=='' and not g.ship then alert.Text='E   잔해 들기' end
        if critical and alert.Text=='' then alert.Text='장갑 위험' end
        identity.Text=compact and a.frame.code or a.frame.code..'  /  '..a.frame.name
        card.Visible=not ready and (paused or g.result~=nil)
        
        enemy.Visible=not ready and not g.noTarget and not b.infantry;status.Visible=not ready;arm.Visible=not ready
        scope.Visible=not ready and not card.Visible and not g.count
		target.Visible=false
        if g.ship and not g.noTarget and not g.hideMark and scope.Visible and d>16 and b.hp>0 then
            local spot,visible=workspace.CurrentCamera:WorldToViewportPoint(Vector3.new(b.x,b.infantry and 6.53 or b.kind=='boss' and 15.05 or 13.9,b.z))
            local px,py=spot.X/size.X,spot.Y/size.Y
            if visible and px>.055 and px<.945 and py>.205 and py<.736 and (math.abs(px-.5)>.054 or math.abs(py-.5)>.091) then
                target.Position=UDim2.fromScale(px,py)
                target.Visible=true
            end
        end
        -- Let the winner occupy the upper frame and retain the original
        -- rematch/refit controls. A result must not retain a cockpit overlay.
        if g.result then
            local elapsed=g.ceremonyTime or 0
            local rise=math.clamp((elapsed-.48)/.34,0,1)
            card.AnchorPoint=Vector2.new(.5,1)
            card.Position=UDim2.fromScale(.5,.966-(49-18*(1-rise)^2)*scales[1].Scale/math.max(1,size.Y))
            card.Visible=elapsed>=.48
            cab.Visible=false;scope.Visible=false;enemy.Visible=false
            status.Visible=false;arm.Visible=false;bearing.Visible=false
            practice.Visible=false;countdown.Visible=false
            for _,strip in guardMarks do strip.Visible=false end
            for _,f in flash do f.BackgroundTransparency=1 end
            title.TextSize=29
            rule.BackgroundColor3=g.result=='WIN' and orange or g.result=='DRAW' and dim or red
            title.TextColor3=rule.BackgroundColor3
        else
            card.AnchorPoint=Vector2.new(.5,.5)
            card.Position=UDim2.fromScale(.5,.625)
            title.TextSize=26;title.TextColor3=ink;rule.BackgroundColor3=orange
        end
        if ready then
            title.Text='MECHFIGHT   /   '..(g.arena and g.arena.map.name or 'IRON PIT')
			note.Text='WASD 이동   •   마우스 조준   •   Q 조준 보조   •   V 시점'
			start.Text='[ SPACE ]   전투 시작'
		elseif g.result then
            local decider=({ko='K.O.',time='시간 종료',forfeit='기권',disconnect='연결 종료'})[g.reason] or 'K.O.'
            local draw=g.result=='DRAW'
            title.Text=(draw and '무승부' or g.result=='WIN' and '승리' or '패배')..'   /   '..decider
            local champion=g.result=='WIN' and a or b
            local pilot=g.result=='WIN' and (player.Name or 'PILOT') or (g.pvp and g.rival or 'AI')
            note.Text=draw and '승자 없음' or ('승자    '..pilot..'      /      '..champion.frame.code..'  '..champion.frame.name)
            note.TextColor3=ink;note.TextSize=18;note.TextTruncate=Enum.TextTruncate.AtEnd
            detail.TextColor3=dim
            detail.Text=string.format('교전 %.1f초     •     내 장갑 %d%%     •     상대 장갑 %d%%',g.time,math.round(100*a.hp/a.maxHp),math.round(100*b.hp/b.maxHp))
            start.Text=g.pvp and (g.closed and '재경기 종료   ·   격납고로 돌아가세요' or g.vote or '[ R ]   재경기 요청') or '[ R ]   재경기'
		elseif paused then
            note.TextSize=15;note.TextColor3=dim
			title.Text='일시 정지';note.Text='R 재시작    •    V 시점 전환';start.Text='[ P ]   계속'
            if g.pvp then
                title.Text='DUEL   /   경기 진행 중';note.Text='메뉴를 열어도 상대는 계속 움직입니다.'
                start.Text='[ P ]   전투로'
            end
		end
		if g.ship then range.Visible=not g.noTarget else range.Visible=true end
        help.Visible=not g.ship and not ready and paused and not g.result
	end
	return self
end
return Panel
