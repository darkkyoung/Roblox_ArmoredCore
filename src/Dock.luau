-- Foundry Dock. The committed loadout, live preview and session slots are separate values.
local Dock={}
local C,V,A=CFrame.new,Vector3.new,CFrame.Angles
local color=Color3.fromHex
local coal,iron,edge,ink,muted,orange,teal=color('0D151D'),color('202F3A'),color('3B464E'),color('F5EFDF'),color('C7D6DF'),color('FFAA4C'),color('78E1E6')
local shades={'B84B16','262B31','932F27','667946','CDD1D3','34597C'}
local trims={'C9BD99','F6A829','CF4932','27333F','80D4D6','F5F4EB'}
local names={'FOUNDRY','STEALTH','BREAKER','SENTINEL','FROST','COBALT'}
local station={
    {-18,433,'L03   /   SWIFT',1},{-18,411,'D07   /   FOUNDRY',2},
    {-18,389,'H09   /   ANVIL',3},{-18,367,'S14   /   KILN',4},
    {10,419,'정비소',0},{12,406,'정비소',0},{10,354,'출격',-1},{-5,351,'출격',-1},{23,366,'AI 훈련',-2},
}
local function box(parent,class,name,x,y,w,h,tint)
    local b=Instance.new(class)
    b.Name=name;b.BorderSizePixel=0;b.Position=UDim2.fromOffset(x,y);b.Size=UDim2.fromOffset(w,h)
    b.BackgroundColor3=tint or coal;b.BackgroundTransparency=tint and 0 or 1
    b.Parent=parent
    return b
end
local function line(parent,name,x,y,w,h,tint)
    return box(parent,'Frame',name,x,y,w,h,tint)
end
local function text(parent,name,x,y,w,h,label,size,tint,align)
    local b=box(parent,'TextLabel',name,x,y,w,h)
    b.Text=label;b.TextSize=size;b.TextColor3=tint;b.Font=Enum.Font.GothamBold
    b.TextXAlignment=align or Enum.TextXAlignment.Left
    return b
end
local function button(parent,name,x,y,w,h,label,fn)
    local b=box(parent,'TextButton',name,x,y,w,h,iron)
    b.TextColor3=ink;b.TextSize=16;b.Font=Enum.Font.GothamBold;b.Text=label
    b.Activated:Connect(fn)
    return b
end
local function accent(b,on)
    b.BackgroundColor3=on and orange or iron;b.TextColor3=on and coal or ink
end
local function nameFor(a)
    return a.frame.code..'  '..a.frame.name..'    /    M0'..a.mid..'   R0'..a.rid
end
local function copy(t) return table.clone(t) end
function Dock.new(player,Combat,input,style,initial)
    local self={mode='lobby',saved=copy(initial),draft=copy(initial),slots={},tab=1,busy=true,
        yaw=-1.14,zoom=25,style=style,training=false,opponent=Combat.defaultBot,map=1}
    local gui=Instance.new('ScreenGui')
    gui.Name='FoundryDock';gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false;gui.DisplayOrder=9
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=player:WaitForChild('PlayerGui')
    function self:colors(build)
        return shades[build[4]],trims[build[5]]
    end
    local scales={}
    local function panel(n,u,v,ax,ay,w,h)
        local p=line(gui,n,0,0,w,h,coal)
        p.BackgroundTransparency=.055;p.AnchorPoint=Vector2.new(ax,ay);p.Position=UDim2.fromScale(u,v)
        local scale=Instance.new('UIScale');scale.Parent=p;table.insert(scales,scale)
        return p
    end
    local nav=panel('Lobby',.5,.965,.5,1,946,70)
    line(nav,'Accent',0,0,4,70,orange)
    text(nav,'Zone',19,7,330,27,'포지 연방    /    격납고',18,ink)
    local current=text(nav,'Current',19,33,327,26,'',14,muted)
    local duel=button(nav,'Duel',776,12,158,46,'1대1 결투',function()
        if self.waiting then
            if self.retryHome then self.retryHome();return end
            if self.cancelable then self.cancelQueue() end
        elseif not self.busy then
            self:setQueue('상대 찾는 중…',true)
            self.join(self.saved)
        end
    end)
    duel.BackgroundColor3=teal;duel.TextColor3=coal
    local expand=button(nav,'Expand',503,12,264,46,'전 세계로 확대  ·  핑 증가 가능',function()
        if self.waiting and self.allowWorld then self.expand() end
    end)
    expand.Visible=false;expand.TextColor3=orange
    local prompt=panel('Interaction',.5,.778,.5,1,360,41)
    local action=button(prompt,'Use',0,0,360,41,'',function() self:use() end)
    action.TextColor3=orange
    local panelLeft=panel('Garage',.025,.534,0,.5,452,649)
    line(panelLeft,'Keyline',0,0,452,4,orange)
    text(panelLeft,'Title',21,12,206,43,'정비소',26,ink)
    local quality=text(panelLeft,'Material',225,18,204,31,'',13,teal,Enum.TextXAlignment.Right)
    local info=panel('Preview',.971,.07,1,0,319,49)
    local badge=text(info,'Build',0,0,319,49,'',17,ink,Enum.TextXAlignment.Center)
    local guide=panel('Guide',.971,.951,1,1,340,40)
    text(guide,'Orbit',0,0,340,40,'드래그 회전    ·    휠 확대 / 축소',15,ink,Enum.TextXAlignment.Center)
    local tabs,rows,thumbs,swatches,meters,store={},{},{},{},{},{}
    local main=line(panelLeft,'Choices',0,117,452,288)
    local finish=line(panelLeft,'Paint',0,117,452,288)
    local notice=text(panelLeft,'Status',21,549,418,30,'',14,teal)
    local stats=line(panelLeft,'Stats',20,409,412,138)
    local rival=panel('Opponent',.971,.155,1,0,319,70)
    local rivalName=text(rival,'RivalName',44,6,231,27,'',16,orange,Enum.TextXAlignment.Center)
    local tactic=text(rival,'Tactic',44,32,231,27,'',13,muted,Enum.TextXAlignment.Center)
    local frameFields={{'장갑','hp',''},{'이동','speed',' ST/s'},{'가감속','accel','%'},{'선회','turn','%'},
        {'돌진 속도','dash','%'},{'추력 회복','regen','/s'},{'냉각','cool','/s'},{'가드 경감','guard','%'},{'넉백 저항','resist','%'}}
    local toolFields={{'타격 피해','dmg',''},{'발열','heat',''},{'사거리','reach',' ST'},{'대기','cd','s'},
        {'준비','wind','s'},{'넉백','force',''},{'추력 피해','drain',''}}
    for i=1,9 do
        local x,y=(i-1)%2*216,math.floor((i-1)/2)*28
        local cell=line(stats,'Stat'..i,x,y,196,26)
        local label=text(cell,'Label',0,0,94,20,'',14,muted)
        local track=line(cell,'Track',0,21,196,4,edge)
        local bar=line(track,'Value',0,0,196,4,orange)
        local number=text(cell,'Amount',92,0,104,20,'',14,ink,Enum.TextXAlignment.Right)
        meters[i]={label,bar,number,cell}
    end
    local scaleNote=text(stats,'Scale',216,112,196,26,'동종 최고 수치 기준',13,muted,Enum.TextXAlignment.Right)
    local storyButton=button(nav,'Chapter00',0,-47,244,41,'싱글    /    00  조난 신호',function()
        if not self.busy and not self.waiting and self.mode=='lobby' then self.chapter() end
    end)
    storyButton.TextColor3=ink
    line(storyButton,'Accent',0,0,4,41,orange)
    local maps={}
    local function redraw(note)
        for i,b in maps do
            b.Visible=not self.waiting
            b.BackgroundColor3=i==self.map and teal or iron
            b.TextColor3=i==self.map and coal or ink
        end
        storyButton.Visible=not self.waiting
        local d=self.draft
        local a=Combat.new(d[1],d[2],d[3]).a
        local tab=self.tab
        nav.Visible=self.mode=='lobby';panelLeft.Visible=self.mode=='garage'
        guide.Visible=panelLeft.Visible;info.Visible=guide.Visible
        gui.Enabled=self.mode~='arena'
        main.Visible=tab~=4;finish.Visible=tab==4
        current.Text=self.waiting or (self.busy and '기체 준비 중…' or nameFor(a))
        badge.Text=nameFor(a)
        rival.Visible=self.mode~='arena' and not self.waiting
        local f,p=Combat.frames[self.opponent],Combat.bots[self.opponent]
        rivalName.Text='상대 AI    '..f.code..'  '..f.name
        tactic.Text=p.style..'   /   HP '..(p.hp>0 and p.hp or f.hp)..'   M0'..p.melee..'  R0'..p.ranged
        quality.Text=self.style or 'BASIC'
        quality.TextColor3=self.style and teal or orange
        for i,b in tabs do accent(b,i==tab) end
        for i,row in rows do
            local item=tab==5 and self.slots[i] or nil
            local selected=tab<=3 and d[tab]==i
            row[1].BackgroundColor3=selected and color('543422') or iron
            row[2].BackgroundColor3=selected and orange or edge
            row[3].TextColor3=selected and color('FFBD67') or ink
            thumbs[i].Visible=tab==1
            row[3].Position=UDim2.fromOffset(tab==1 and 90 or 17,6)
            row[4].Position=UDim2.fromOffset(tab==1 and 90 or 17,32)
            store[i].Visible=tab==5
            if tab==5 then
                row[3].Text='SLOT  '..i..'    '..(item and Combat.frames[item[1]].name or '빈 슬롯')
                row[4].Text=item and ('M0'..item[2]..'   R0'..item[3]..'   /   '..names[item[4]]..'   ·   불러오기') or '현재 조합을 보관할 수 있어'
                store[i].Text=item and '덮어쓰기' or '보관'
            elseif tab~=4 then
                local data=({Combat.frames,Combat.tools,Combat.guns})[tab][i]
                row[3].Text=tab==1 and (data.code..'   '..data.name..'   /   '..data.label) or ((tab==2 and 'M0' or 'R0')..i..'   '..data.label)
                row[4].Text=tab==1 and ('장갑 '..data.hp..'   ·   이동 '..data.speed..' ST/s   ·   냉각 '..data.cool..'/s') or data.info
            end
        end
        for i,b in swatches do
            local j=(i-1)%6+1
            b.Text=(d[i<=6 and 4 or 5]==j) and '●' or ''
        end
        local weapon=tab==2 or tab==3
        local group=tab==2 and Combat.tools or tab==3 and Combat.guns or Combat.frames
        local spec=tab==2 and a.tool or tab==3 and a.gun or a.frame
        local fields=weapon and toolFields or frameFields
        for i,m in meters do
            local field=fields[i]
            m[4].Visible=field~=nil and spec[field[2]]~=nil
            if m[4].Visible then
                local key=field[2]
                local peak=0
                for _,item in group do peak=math.max(peak,item[key] or 0) end
                m[1].Text=field[1]
                m[2].Size=UDim2.fromScale(peak>0 and math.clamp(spec[key]/peak,0,1) or 0,1)
                m[3].Text=tostring(spec[key])..field[3]
            end
        end
        scaleNote.Text=weapon and '동종 무기 최고 수치 기준' or '4종 중 최고 수치 기준'
        notice.Text=note or (tab==5 and '프리셋은 이번 플레이 세션에만 저장돼.' or (names[d[4]]..'    /    '..a.tool.label..'  +  '..a.gun.label))
    end
    function self:setQueue(status,cancelable,world,retry)
        self.allowWorld=world;expand.Visible=world==true
        self.retryHome=retry
        self.waiting=status;self.busy=status~=nil;self.cancelable=cancelable
        duel.Text=retry and '복귀 재시도' or status and (cancelable and '대기 취소' or '준비 중…') or '1대1 결투'
        for _,b in self.soloButtons do b.Visible=not status end
        if status then prompt.Visible=false end
        redraw()
    end
    function self:message(note)
        current.Text=note
    end
    for i,m in Combat.maps or {} do
        maps[i]=button(nav,'Field'..i,251+(i-1)*175,-47,170,41,m.name,function()
            if self.mode~='lobby' or self.waiting or self.busy then return end
            self.map=i;redraw()
        end)
    end
    function self:versus()
        self.training=false;self.mode='arena';self.drag=false
        self:setQueue(nil)
    end
    local function cycle(step)
        if self.busy or self.mode=='arena' then return end
        self.opponent=(self.opponent-1+step)%#Combat.bots+1
        redraw()
    end
    button(rival,'PrevBot',0,0,42,70,'<',function()cycle(-1)end)
    button(rival,'NextBot',277,0,42,70,'>',function()cycle(1)end)
    function self:updateBuild(nextBuild)
        if self.busy then return false end
        self.busy=true;redraw('기체 조립 중…')
        local ok,result,updated=pcall(self.apply,nextBuild,shades[nextBuild[4]],trims[nextBuild[5]])
        self.busy=false
        if ok and result then
            self.style=updated;self.draft=copy(nextBuild);redraw()
            return true
        end
        warn('Foundry Dock | refit failed',result)
        redraw('장착 실패  ·  기존 조합을 유지했어.')
        return false
    end
    function self:open(frame)
        if self.busy then return end
        self.mode='garage';self.zoom=25;self.yaw=-1.14;self.tab=1
        self.drag=false;prompt.Visible=false;redraw()
        if frame and frame>0 and frame~=self.draft[1] then
            local d=copy(self.draft);d[1]=frame;self:updateBuild(d)
        end
    end
    function self:home()
        self.mode='lobby';self.drag=false;self.yaw=-math.pi/2;self.near=nil
        self.training=false;prompt.Visible=false;redraw()
    end
    function self:deploy(training)
        if self.busy or self.mode=='arena' then return end
        self.busy=true;redraw('상대 기체 준비 중…')
        local ok,err=pcall(self.prepare,self.opponent)
        self.busy=false
        if not ok then
            warn('Opponent assembly',err)
            redraw('상대 기체 조립 실패')
            current.Text='상대 기체 조립 실패'
            return
        end
        self.saved=copy(self.draft);self.mode='arena';self.training=training;self.drag=false
        redraw();self.start()
    end
    function self:use()
        if self.busy or self.mode~='lobby' or not self.near then return end
        local id=self.near[4]
        if id>=0 then self:open(id) else self:deploy(id==-2) end
    end
    for i,name in {'기체','근접','원거리','도색','프리셋'} do
        tabs[i]=button(panelLeft,'Tab'..i,20+(i-1)*83,65,80,40,name,function()
            if not self.busy then self.tab=i;redraw() end
        end)
    end
    for i=1,4 do
        local y=(i-1)*70
        local b=button(main,'Choice'..i,20,y,412,64,'',function()
            if self.busy then return end
            if self.tab==5 then
                if self.slots[i] then self:updateBuild(self.slots[i]) else redraw('아직 저장한 조합이 없어.') end
            elseif self.tab<=3 then
                local d=copy(self.draft);d[self.tab]=i;self:updateBuild(d)
            end
        end)
        local pin=line(b,'Stripe',0,0,4,64,edge)
        thumbs[i]=box(b,'ViewportFrame','Preview',7,2,79,60)
        rows[i]={b,pin,text(b,'Name',17,6,300,25,'',17,ink),text(b,'Detail',17,32,311,24,'',13,muted)}
        store[i]=button(main,'Store'..i,328,y+9,96,46,'',function()
            if self.busy then return end
            self.slots[i]=copy(self.draft);redraw('슬롯 '..i..'에 현재 조합을 저장했어.')
        end)
        store[i].ZIndex=3;store[i].BackgroundColor3=edge
    end
    function self:thumbnail(i,rig,x,z)
        local view=thumbs[i]
        local camera=Instance.new('Camera');camera.Parent=view;camera.FieldOfView=40
        camera.CFrame=CFrame.lookAt(V(x+23,10,z-7),V(x+1,6.6,z))
        view.CurrentCamera=camera;view.Ambient=color('CBCDD2');view.LightColor=ink
        for _,part in rig.parts do
            local clone=part:Clone()
            if clone:IsA('MeshPart') then
                local sa=clone:FindFirstChildOfClass('SurfaceAppearance')
                if sa then sa:Destroy() end
            end
            clone.Parent=view
        end
    end
    for k,palette in {shades,trims} do
        local y=(k-1)*126+9
        text(finish,'Layer',21,y,400,31,k==1 and '장갑 도장' or '식별 마킹',17,ink)
        for i,hex in palette do
            local b=button(finish,'Paint'..k..i,21+(i-1)*70,y+43,60,55,'',function()
                local d=copy(self.draft);d[k+3]=i;self:updateBuild(d)
            end)
            b.BackgroundColor3=color(hex)
            b.TextColor3=(i==5 or (k==2 and i~=4)) and coal or ink
            table.insert(swatches,b)
        end
    end
    button(panelLeft,'Cancel',20,584,106,46,'뒤로',function()
        if self.busy then return end
        if self:updateBuild(self.saved) then self:home() end
    end)
    button(panelLeft,'Save',132,584,136,46,'저장 · 장착',function()
        if self.busy then return end
        self.saved=copy(self.draft);self:home()
    end)
    accent(button(panelLeft,'Launch',274,584,158,46,'AI 출격 [SPACE]',function()self:deploy(false)end),true)
    local openButton=button(nav,'Open',348,12,124,46,'정비소',function()self:open()end)
    local trainButton=button(nav,'Training',478,12,123,46,'AI 훈련',function()self:deploy(true)end)
    local aiButton=button(nav,'Deploy',607,12,160,46,'AI 출격',function()self:deploy(false)end)
    accent(aiButton,true)
    self.soloButtons={openButton,trainButton,aiButton}
    local lastSize,avatar,locked,prevMode
    local hidden={}
    local function hideAvatar(char,freeze)
        for part,old in hidden do
            if part.Parent then part.LocalTransparencyModifier=old end
        end
        table.clear(hidden)
        if freeze then
            for _,part in char:GetDescendants() do
                if part:IsA('BasePart') then
                    hidden[part]=part.LocalTransparencyModifier
                    part.LocalTransparencyModifier=1
                end
            end
        end
    end
    function self:tick()
        local cam=workspace.CurrentCamera
        if not cam then return end
        local size=cam.ViewportSize
        if lastSize~=size then
            lastSize=size
            for _,scale in scales do scale.Scale=math.min(1.65,size.X/1120,size.Y/730) end
        end
        local char=player.Character
        local root=char and char:FindFirstChild('HumanoidRootPart')
        local hum=char and char:FindFirstChildOfClass('Humanoid')
        local freeze=self.mode~='lobby'
        if root and (root~=avatar or locked~=freeze) then
            hideAvatar(char,freeze)
            root.Anchored=freeze;avatar=root;locked=freeze
        end
        if self.mode=='lobby' then
            if prevMode~='lobby' or cam.CameraType~=Enum.CameraType.Custom then
                cam.CameraType=Enum.CameraType.Custom
                input.MouseIconEnabled=true;input.MouseBehavior=Enum.MouseBehavior.Default
                cam.FieldOfView=66
                if root then cam.CFrame=CFrame.lookAt(root.Position+V(4,6,12),root.Position+V(-1,1,-4)) end
            end
            if hum and cam.CameraSubject~=hum then cam.CameraSubject=hum end
            self.near=nil
            if root and not self.busy then
                local best=9.5^2
                for _,s in station do
                    local dist=(root.Position.X-s[1])^2+(root.Position.Z-s[2])^2
                    if dist<best then best=dist;self.near=s end
                end
            end
            prompt.Visible=self.near~=nil
            if self.near then action.Text='[ E ]   '..self.near[3] end
        elseif self.mode=='garage' then
            input.MouseIconEnabled=true;input.MouseBehavior=Enum.MouseBehavior.Default
            cam.CameraType=Enum.CameraType.Scriptable
            local focus=V(24,6.95,406)
            local offset=self.zoom*math.max(1,1.58*size.Y/math.max(1,size.X))
            cam.CFrame=CFrame.lookAt(focus+V(-offset,4.9,0),focus)*C(-.151*offset*size.X/math.max(1,size.Y),0,0)
            cam.Focus=C(focus);cam.FieldOfView=44
        end
        prevMode=self.mode
    end
    input.InputChanged:Connect(function(e)
        if self.mode~='garage' then return end
        if e.UserInputType==Enum.UserInputType.MouseWheel then
            self.zoom=math.clamp(self.zoom-e.Position.Z*1.4,15,32)
        elseif self.drag and e.UserInputType==Enum.UserInputType.MouseMovement then
            self.yaw+=(e.Position.X-self.drag)*.011;self.drag=e.Position.X
        end
    end)
    function self:input(e)
        if self.mode=='lobby' then
            if e.KeyCode==Enum.KeyCode.E then self:use() end
        elseif self.mode=='garage' then
            if e.KeyCode==Enum.KeyCode.Space then self:deploy(false)
            elseif e.UserInputType==Enum.UserInputType.MouseButton1 and e.Position.X>workspace.CurrentCamera.ViewportSize.X*.39 then
                self.drag=e.Position.X
            end
        end
    end
    self:home()
    return self
end
return Dock
