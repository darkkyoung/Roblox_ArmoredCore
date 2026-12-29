-- Fixed-scale instrument clusters, responsive positions. No asset downloads.
local Panel={}
local function color(n) return Color3.fromHex(n) end
local dark,back,steel,ink,dim,orange,red,ice=color('12171B'),color('20272C'),color('546068'),color('F3ECD9'),color('AAB8BB'),color('FFAB43'),color('FF654C'),color('75DFE5')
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
	t.BackgroundTransparency=1;t.ZIndex=10;t.TextStrokeTransparency=.72;t.Parent=parent
	return t
end
local center,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
function Panel.new(player)
	local ui=Instance.new('ScreenGui')
	ui.Name='Mechfight';ui.IgnoreGuiInset=true;ui.ResetOnSpawn=false;ui.DisplayOrder=7
	ui.ZIndexBehavior=Enum.ZIndexBehavior.Global
	ui.Parent=player:WaitForChild('PlayerGui')
	local scales={}
	local function dock(name,x,y,ax,ay,w,h,visible)
		local f=box(ui,name,0,0,w,h,dark,visible and .09 or 1)
		f.Position=UDim2.fromScale(x,y);f.AnchorPoint=Vector2.new(ax,ay)
		local s=Instance.new('UIScale');s.Parent=f;table.insert(scales,s)
		return f
	end
	local cab=box(ui,'Cab',0,0,1,1,dark,1,1)
	cab.Size=UDim2.fromScale(1,1)
	local function bolt(parent,x,y)
		local b=box(parent,'Socket',0,0,12,12,dark,0,5)
		b.AnchorPoint=Vector2.new(.5,.5);b.Position=UDim2.fromScale(x,y)
		box(b,'Cap',2,2,8,8,steel,0,6,45)
		box(b,'Slot',3,5,6,2,dark,0,7,-24)
	end
	local function rail(x,y,w,h,a)
		local f=box(cab,'RollCage',0,0,1,1,dark,0,2,a)
		f.AnchorPoint=Vector2.new(.5,.5);f.Position=UDim2.fromScale(x,y);f.Size=UDim2.fromScale(w,h)
		local trim=box(f,'Casting',0,0,1,1,steel,0,3)
		trim.Size=UDim2.fromScale(.76,.77);trim.Position=UDim2.fromScale(.12,.115)
		local inset=box(trim,'Rubber',0,0,1,1,back,0,4)
		inset.Size=UDim2.fromScale(.94,.91);inset.Position=UDim2.fromScale(.03,.045)
		for i=1,10 do
			local t=(i-.5)/10
			if w>h then bolt(f,t,.5) else bolt(f,.5,t) end
		end
		local rim=box(f,'Rust',0,0,1,1,color('A55A26'),.18,4)
		rim.Size=UDim2.fromScale(w>h and .92 or .058,w>h and .068 or .9)
		rim.Position=UDim2.fromScale(.045,.065)
	end
	for _,s in {-1,1} do
		rail(.5+.487*s,.5,.058,1.62,-s*7)
		rail(.5+.405*s,.09,.32,.066,22*s)
		rail(.5+.395*s,.91,.34,.095,-s*19)
	end
	rail(.5,.014,1.1,.064,0);rail(.5,.981,1.1,.092,0)
	local deck=dock('Console',.5,1,.5,1,394,65,true)
	for i=-3,3 do box(deck,'Hazard',189+i*25,10,13,16,orange,.13,6,28) end
	for _,side in {-1,1} do
		for i=0,3 do box(deck,'Louver',192+side*142+i*7,9,4,21,steel,.24,6,9) end
	end
	local lamp=dock('RoofLight',.5,0,.5,0,172,23,true)
	for i=0,4 do box(lamp,'Lamp',13+i*30,4,26,9,orange,.06,6) end
	local function meter(parent,name,y,w,tint)
		local b=box(parent,name,16,y,w,10,steel,.36,6)
		local fill=box(b,'Level',0,0,w,10,tint,0,7)
		for i=1,9 do box(b,'Tick',w*i/10,0,2,10,dark,0,8) end
		return function(n) fill.Size=UDim2.fromScale(math.clamp(n,0,1),1) end
	end
	local status=dock('Foundry',.026,.955,0,1,280,90,true)
	box(status,'Marker',0,0,5,90,orange)
	local identity=txt(status,'ID',16,8,192,20,'07  /  FOUNDRY',15,ink)
	local hull=txt(status,'Hull',180,6,84,24,'',19,ink,right)
	local hp=meter(status,'Armor',34,248,orange)
	local speed=txt(status,'Drive',16,51,245,29,'',14,dim)
	local arm=dock('Power',.974,.955,1,1,280,90,true)
	local heatTxt=txt(arm,'Heat',16,5,248,20,'',14,orange)
	local heat=meter(arm,'HeatGauge',28,248,red)
	local boostTxt=txt(arm,'Pressure',16,44,248,20,'',14,ice)
	local boost=meter(arm,'ChargeGauge',67,248,ice)
	local enemy=dock('Breaker',.5,.047,.5,0,336,63,true)
	local rival=txt(enemy,'ID',16,6,224,23,'',15,ink)
	local eh=txt(enemy,'Hull',231,6,89,23,'',17,ink,right)
	local enemyHp=meter(enemy,'Armor',33,304,red)
	local mode=txt(enemy,'View',0,65,336,25,'',14,ink,center)
	local ping=txt(enemy,'Ping',0,89,336,22,'',13,ice,center)
    local scope=dock('Sight',.5,.5,.5,.5,100,100,false)
	local brackets={}
	for _,s in {-1,1} do
		for _,k in {-1,1} do
			table.insert(brackets,box(scope,'Vertical',49+s*19,44+k*14,2,12,ink,0,8))
			table.insert(brackets,box(scope,'Horizontal',44+s*14,49+k*19,12,2,ink,0,8))
		end
	end
	box(scope,'Aim',48,48,4,4,ink,0,8)
	local cross={}
	for i=0,3 do
		local a=math.pi*(.25+i*.5)
		table.insert(cross,box(scope,'Confirm',49+math.cos(a)*11,45+math.sin(a)*11,2.5,10,orange,0,9,math.deg(a)-90))
	end
	local range=txt(scope,'Range',-60,77,220,18,'',13,ink,center)
	local weapon=txt(scope,'Weapon',-90,98,280,20,'',14,ink,center)
	local alert=txt(scope,'Warning',-148,-34,396,25,'',18,orange,center)
	local hit=txt(scope,'Damage',81,20,180,22,'',17,orange)
	local help=dock('Keys',.5,.98,.5,1,520,39,true)
	txt(help,'Keys',0,0,520,39,'LMB 공격    RMB 가드    F 무기 전환    Shift 돌진    V 시점    Q 보조',14,ink,center)
	local card=dock('Round',.5,.755,.5,.5,536,139,true)
	box(card,'Rule',0,0,536,3,orange)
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
    function self:practice(enabled) practice.Visible=enabled;hold=0 end
    local change=button(card,'Refit',0,148,260,40,'정비소',back,orange)
    local home=button(card,'Return',276,148,260,40,'격납고로 복귀',back,ink)
    change.Activated:Connect(function()self.refit(true)end)
    home.Activated:Connect(function()self.refit(false)end)
	function self:feedback(e)
		if e.a.id==1 then
			damage=e.kind=='parry' and 'PARRY' or (e.kind=='block' and 'BLOCK' or ('−'..tostring(e.v)))
			hold=.37
		end
	end
	function self:update(g,d,first,lock,ready,paused,dt,aim,time,melee,changeTime,detailed)
		local size=workspace.CurrentCamera.ViewportSize
		if size~=lastSize then
			lastSize=size
			local sc=math.clamp(math.min(size.X/1250,size.Y/685),.51,1.48)
			for _,v in scales do v.Scale=sc end
		end
		local a,b=g.a,g.b
        if practice.Visible then
            local dmg=b.maxHp-b.hp
            stats.Text=string.format('피해 %d     %.1f DPS     %.1fs',dmg,dmg/math.max(.1,g.time),g.time)
        end
		cab.Visible=first;deck.Visible=first;lamp.Visible=first
		rival.Text=g.pvp and ('PVP   '..b.frame.code..'   '..string.sub(g.rival,1,14)) or ('AI   /   '..b.frame.code..'   '..b.frame.name)
        if g.ship then rival.Text=b.name end
        countdown.Visible=g.count~=nil
        if g.count then call.Text='DUEL     /     '..g.count end
        change.Visible=not g.pvp or g.result~=nil
        home.Text=g.pvp and not g.result and '기권 후 격납고로' or '격납고로 복귀'
        hp(a.hp/a.maxHp);enemyHp(b.hp/b.maxHp);heat(a.heat*.01);boost(a.energy*.01)
		hull.Text=string.format('%04d',a.hp);eh.Text=string.format('%04d',b.hp)
		speed.Text=string.format('%.0f ST/s    •    %s',math.sqrt(a.vx*a.vx+a.vz*a.vz),a.guard and 'GUARD' or a.punchCD>0 and string.format('M0%d  %.1fs',a.mid,a.punchCD) or ('M0'..a.mid..'  READY'))
		heatTxt.Text=string.format('HEAT   %d%%     %s',a.heat,a.hot and 'COOLING' or '')
		boostTxt.Text=string.format('THRUST   %d%%    %s',a.energy,a.boostCD>0 and string.format('%.1fs',a.boostCD) or '')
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
		local switched=math.clamp(1-(time-changeTime)/.20,0,1)
		weapon.Text=g.shipWeapon or (melee and a.tool.label or a.gun.label)..'   [F]'
		weapon.TextColor3=melee and orange or ink
		weapon.Position=UDim2.fromOffset(-90,98+6*switched)
		detail.TextColor3=(detailed=='MESH + PBR' or detailed=='MESH + PBR + N') and ice or orange
		detail.Text='v0.8    •    '..a.frame.code..'   /   '..(detailed or 'BASIC')
		for _,f in brackets do f.BackgroundColor3=aim and ice or ink end
		for _,f in cross do f.Visible=a.hit>0 end
		for _,f in flash do f.BackgroundTransparency=1-math.min(.95,a.hurt*5) end
		hold-=dt;hit.Text=hold>0 and damage or ''
		alert.Text=a.hot and '과열  /  냉각 중' or (a.stun>0 and '충격  /  경직' or (b.punch>.38 and d<24 and '강타 경고  •  우클릭 가드' or (a.guard and '방어 중' or '')))
		identity.Text=a.frame.code..'  /  '..a.frame.name
        card.Visible=not ready and (paused or g.result~=nil)
        
        enemy.Visible=not ready and not g.noTarget;status.Visible=not ready;arm.Visible=not ready
        scope.Visible=not ready and not card.Visible and not g.count
		if ready then
			title.Text='MECHFIGHT   /   IRON PIT'
			note.Text='WASD 이동   •   마우스 좌우 조준   •   Q 조준 보조   •   V 시점'
			start.Text='[ SPACE ]   전투 시작'
		elseif g.result then
			title.Text=g.result=='WIN' and '승리   /   K.O.' or (g.result=='DRAW' and '동시 파괴' or '패배   /   K.O.')
			note.Text=string.format('교전 시간 %.1f초    •    남은 장갑 %d',g.time,a.hp)
			start.Text='[ R ]   재경기'
            if g.pvp then
                local reason=({ko='K.O.',time='시간 종료',forfeit='기권',disconnect='연결 종료'})[g.reason] or 'DUEL'
                title.Text=(g.result=='WIN' and '승리' or g.result=='DRAW' and '무승부' or '패배')..'   /   '..reason
                start.Text=g.closed and '재경기 종료   ·   격납고로 돌아가세요' or g.vote or '[ R ]   재경기 요청'
            end
		elseif paused then
			title.Text='일시 정지';note.Text='R 재시작    •    V 시점 전환';start.Text='[ P ]   계속'
            if g.pvp then
                title.Text='DUEL   /   경기 진행 중';note.Text='메뉴를 열어도 상대는 계속 움직입니다.'
                start.Text='[ P ]   전투로'
            end
		end
		if g.ship then range.Visible=not g.noTarget else range.Visible=true end
        help.Visible=not g.ship and not ready and (paused or (not g.result and time<10))
	end
	return self
end
return Panel
