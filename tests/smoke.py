from pathlib import Path
import xml.etree.ElementTree as ET
xml=ET.parse('build/inspect.rbxlx')
def name(o):return o.findtext('Properties/string[@name="Name"]')
def simple(o):
 n=name(o)
 if o.attrib['class']=='Part':
  v=[i.text for i in o.find('Properties/CoordinateFrame')][:3]
  return "{Clone=function()return {IsA=function()return false end} end,FindFirstChildOfClass=function()return nil end,Size=v(1,2,3),Name='%s',Position=v(%s),CFrame=cf(%s),Destroy=function(self)self.removed=true end,GetChildren=function()return {}end}"%(n,','.join(v),','.join(v))
 return "obj('%s',{%s})"%(n,','.join(simple(p) for p in o.findall('Item') if name(p) not in ['CastingFloor','Mill','OverheadCrane','Cupola']))
s=Path('tests/stubs.luau').read_text()
foundry=next(i for i in xml.findall('.//Item') if name(i)=='Foundry')
sockets=next(i for i in xml.findall('.//Item') if name(i)=='Sockets')
s+="local showroom=obj('FoundryDock',{"+simple(sockets)+"})\n"
s+="workspace.WaitForChild=function(_,key)if key=='FoundryDock' then return showroom end;return "+simple(foundry)+" end\n" 
s+='local modules={}\nlocal meshReads={}\nlocal require=function(s) meshReads[s]=(meshReads[s] or 0)+1;return modules[s] end\n'
s+=Path('tests/mesh_stubs.luau').read_text()
for mod in sorted(xml.findall('.//Item[@class="ModuleScript"]'),key=lambda o:name(o)!='BalanceConfig'):
 n=name(mod)
 s+='modules.'+n+'=(function()\n'+mod.findtext('Properties/string[@name="Source"]')+'\nend)()\n'
Path('build/show.luau').write_text('local mode="mock"\n'+s.replace('local modules={}',Path('tests/pose_math.luau').read_text()+'\nlocal modules={}')+Path('tests/presentation.luau').read_text())
# Keep pilot locals separate from the mesh and services test fixtures.
s+='local function runPilot()\n'+Path('src/Pilot.client.luau').read_text()
Path("build/skin083.luau").write_text('local mode="mock"\n'+s+Path("tests/skin083.luau").read_text()+'\nend\nrunPilot()')
s+="""
assert(shadowMask and services.Lighting.AmbientOcclusionIntensity==1.15)
if mode=='legacy' then
 assert(not detailed and peak==8 and objects==9 and discarded==8)
 print('PASS reproduced v0.3 BASIC on ninth mutable allocation with budget of eight')
elseif mode=='basic' then
 assert(not detailed and objects==5 and peak==1 and active==0 and discarded==4 and #rigs[1].parts>150)
 print('PASS no partial replacement or scratch leak on actual allocation failure')
else
 local colorOnly=mode=='paint' or mode=='color'
 local normals=not colorOnly and mode~='import' and mode~='budget' and mode~='normal'
 assert(detailed==(colorOnly and 'MESH' or (normals and 'MESH + PBR + N' or 'MESH + PBR')))
 assert(#rigs[1].parts==18 and active==0)
 if mode=='import' then
  assert(objects==0 and #images==0)
 else
  assert(peak==1 and objects==14 and triangles==19434 and baked+locked==14)
  assert(locked==(mode=='fixed' and 14 or 0))
  assert(live==(colorOnly and 1 or (normals and 4 or 3)))
  local compact=mode=='budget' or mode=='low' or mode=='color'
  assert(images[1].width==(compact and 512 or 1024))
  if mode=='budget' then assert(freed==6) end
  if mode=='low' then assert(freed==2) end
  if mode=='mock' then
   -- Compare every reconstructed texel to the saved Blender source.
   for j=1,4 do
    local pixels=images[j].data
    local sum=0
    for k=0,buffer.len(pixels)-1 do sum=(sum*257+buffer.readu8(pixels,k))%2147483647 end
    assert(sum==expected[j],tostring(j)..' checksum '..tostring(sum))
   end
  end
 end
 local count=0
 for _,p in rigs[1].parts do
  if p.Name:sub(1,4)=='D07_' then
   count+=1
   assert((p.material==nil)==colorOnly)
   if normals then assert(p.material.NormalMapContent==images[4] and p.CastShadow) end
   assert(p.Anchored and not p.CanCollide and p.Size.X>0 and p.Size.Y>0 and p.Size.Z>0)
  end
 end
 assert(count==14)
 print('PASS',mode,'peak mutable',peak,'PBR or color-only status',detailed)
end
local function click(name)
 for _,o in created do if o.Name==name and o.ClassName=='TextButton' then o.Activated.fn();return end end
 error(name)
end
local function press(k,t)input.InputBegan.fn({KeyCode=k,UserInputType=t or 'Keyboard'},false)end
local function release(k,t)input.InputEnded.fn({KeyCode=k,UserInputType=t or 'Keyboard'}) end
local function playFrames(n)
 for i=1,n do list.frame(1/60) end
end
playFrames(2)
local pads=0
for _,o in created do
 if o.Name=='SoleShadow' then
  pads+=1
  assert(o.CFrame and o.Anchored and not o.CanCollide and not o.CanQuery and not o.CastShadow)
 end
end
assert(pads==4)
local plumes=0
for _,o in created do
 if o.Name=='HotAir' or o.Name=='FurnaceHaze' then
  plumes+=1
  assert(o.Parent.Name=='ThermalVent' and o.Parent.Parent.Name=='FurnaceMouth')
 end
end
assert(plumes==8)
assert(dock.mode=='lobby' and ready and not root.Anchored)
if mode=='mock' then
 deferred[2]()
 assert(dock.busy and table.remove(sent,1)[1]=='hello')
 mockWire.OnClientEvent.fn('restore',0,{studio=true,chapter=true})
 assert(dock.busy and table.remove(sent,1)[1]=='readChapter')
 mockWire.OnClientEvent.fn('progress',5)
 assert(not dock.busy and objects==61 and peak==1 and live==4)
else
 dock.busy=false;dock:home()
end
root.Position=v(10,3,422);playFrames(1);press('E');playFrames(1)
assert(dock.mode=='garage' and root.Anchored)
press('Space');press('V');playFrames(2);assert(first)
press('W');press('Unknown','MouseButton1')
playFrames(32);press('LeftShift');playFrames(24)
press('F');press('V');playFrames(2)
assert(not first and melee and not held.fire and g.a.walk>0 and g.b.hp<1000 and g.a.punch==0)
release('Unknown','MouseButton1')
press('Unknown','MouseButton2');playFrames(3)
assert(g.a.guard and g.a.punch==0)
release('Unknown','MouseButton2');playFrames(1);assert(not g.a.guard)
press('Unknown','MouseButton1');playFrames(2);assert(g.a.punch>0)
local wind=g.a.punch
press('F');playFrames(1);assert(not melee and g.a.punch>0 and g.a.punch<wind and not held.fire)
press('P');local t=g.time;playFrames(4);assert(g.time==t and paused)
press('P');press('Q');playFrames(35);assert(not tracking)
input.WindowFocusReleased.fn()
press('R');playFrames(1200);assert(g.result=='LOSS')
playFrames(90);assert(rigs[2].clip and not rigs[1].clip and not rigs[1].inside)
local function assertResult(who)
 local visible=false
 for _,o in created do
    if o.Name=='Detail' and o.Parent.Name=='Round' then
        assert(o.Parent.Visible and o.Text:find(who,1,true),o.Text)
        visible=true
    end
    if o.Name=='Cab' or o.Name=='Loadout' or o.Name=='Sight' then assert(not o.Visible) end
 end
 assert(visible)
end
assertResult('AI')
press('R');playFrames(3);assert(not rigs[1].clip and not rigs[2].clip)
g.result='DRAW';playFrames(80);assertResult('승자 없음');assert(not rigs[1].clip and not rigs[2].clip)
print('PASS AI winner, draw, clean result frame and pose reset')
press('R');playFrames(4);assert(g.a.hp==1000 and g.b.hp==1000 and not g.result)
press('Unknown','MouseButton1');release('Unknown','MouseButton1');playFrames(1);assert(g.b.hp==981)
press('F');press('Unknown','MouseButton2');input.WindowFocusReleased.fn();assert(not held.guard)
press('R');assert(not melee)
g.b.z=35;playFrames(26);press('Unknown','MouseButton2');playFrames(11)
assert(g.a.hp==1000 and g.b.stun>0)
if mode=='mock' then
 press('P');click('Refit');assert(ready)
 local combos={}
 for f=1,4 do
  click('Tab1');click('Choice'..f)
  for m=1,4 do
   click('Tab2');click('Choice'..m)
   for r=1,4 do
    click('Tab3');click('Choice'..r);playFrames(1)
    local a=g.a
    local id=a.frame.code..a.mid..a.rid
    assert(not combos[id] and detailed=='MESH + PBR + N')
    combos[id]=true
    assert(a.hp==a.frame.hp and #rigs[1].parts>=16 and #rigs[1].parts<=18)
    click('Launch');assert(not ready)
    g.b.z=34
    press('Unknown','MouseButton1');playFrames(23);release('Unknown','MouseButton1')
    press('F');press('Unknown','MouseButton1');playFrames(21);release('Unknown','MouseButton1')
    assert(g.b.hp<1000 and g.a.punchCD>0)
    press('V');playFrames(1);press('V')
    press('P');click('Refit');assert(ready)
   end
  end
 end
 assert(objects==61 and peak==1 and live==5)
 for _,key in {'Hull','ArmL','Drive','Ram','Gun','Rotor','M03_Ram','R04_Rotor'} do
    assert(meshReads[key]==1,key..' read count '..tostring(meshReads[key]))
 end
 print('PASS cached parts retain bounds across all refits without repeated mesh reads')
 print('PASS 64 unique combinations, refit, preview, attack and cameras; meshes',objects,'atlas maps',live)
 click('Tab4');click('Paint13');click('Paint25')
 assert(dock.draft[4]==3 and dock.draft[5]==5 and detailed=='MESH + PBR + N' and live==6)
 local colorMap=images[6].data
 local changed=0
 for j=0,buffer.len(colorMap)-1,4 do
    if buffer.readu32(colorMap,j)~=buffer.readu32(images[1].data,j) then changed+=1 end
 end
 assert(changed>50000 and changed<300000)
 -- Trim 5 is 80D4D6. Every new Forge stencil must use this accent at 84%.
 -- The amber warning inside the neighbouring lock island must stay amber.
 for slot=0,5 do
    local u=544+112*(slot%2)
    local v=262+84*math.floor(slot/2)
    local colored=0
    for y=v,v+75 do
        for x=u,u+103 do
            local i=4*(1024*y+x)
            if buffer.readu8(colorMap,i)==108 and buffer.readu8(colorMap,i+1)==178
                and buffer.readu8(colorMap,i+2)==180 then colored+=1 end
        end
    end
    assert((slot==1 and colored==0) or (slot~=1 and colored>700),slot)
 end
 print('PASS garage accent on anvil and all four ID masks, safety marking isolated')
 click('Tab5');click('Store2');click('Save');playFrames(2)
 assert(dock.mode=='lobby' and not root.Anchored and dock.saved[4]==3)
 click('Open');click('Tab4');click('Paint16');click('Cancel');playFrames(2)
 assert(choice[4]==3 and dock.mode=='lobby')
 click('Open');click('Tab1');click('Choice2');click('Tab5');click('Choice2')
 assert(choice[1]==4 and choice[4]==3 and choice[5]==5)
 input.InputBegan.fn({KeyCode='Unknown',UserInputType='MouseButton1',Position={X=900}},false)
 local angle=dock.yaw
 input.InputChanged.fn({UserInputType='MouseMovement',Position={X=924}})
 input.InputChanged.fn({UserInputType='MouseWheel',Position={Z=1}})
 assert(dock.yaw~=angle and dock.zoom<25)
 click('Save');playFrames(1);click('Training');playFrames(2)
 assert(not ready and dock.training and root.Anchored)
 press('P');click('Return');playFrames(2)
 assert(ready and dock.mode=='lobby' and not root.Anchored)
 root.Position=v(-5,3,353);playFrames(1);press('E');playFrames(2)
 assert(not ready and not dock.training)
 g.b.hp=0;playFrames(2);assert(g.result)
 click('Return');playFrames(2)
 assert(ready and not root.Anchored and dock.mode=='lobby')
 local function widget(name,parent)
  for _,o in created do
    if o.Name==name and (not parent or o.Parent==parent) then return o end
  end
  error(name)
 end
 click('Open');click('Tab1')
 local frame=Combat.frames[4]
 local oldHP=frame.hp
 frame.hp=1800
 click('Choice4')
 local stat=widget('Stat1')
 local bar=widget('Value',widget('Track',stat))
 assert(widget('Amount',stat).Text=='1800' and bar.Size.x==1)
 assert(string.find(widget('Detail',widget('Choice4')).Text,'1800'))
 click('Choice2')
 assert(math.abs(bar.Size.x-1000/1800)<.0001)
 frame.hp=oldHP
 assert(widget('Amount',widget('Stat2')).Text=='21 ST/s')
 click('Tab2');assert(widget('Stat7').Visible and not widget('Stat8').Visible)
 click('Tab3');assert(not widget('Stat5').Visible)
 click('Save')
 for _,i in {3,4,1,2} do
   click('NextBot');assert(dock.opponent==i)
   local profile=Combat.bots[i]
   if i==3 then profile.hp=1660 end
   click('Training');playFrames(2)
   local b=g.b
   assert(b.frame==Combat.frames[i] and b.mid==profile.melee and b.rid==profile.ranged)
   assert(b.maxHp==(profile.hp>0 and profile.hp or b.frame.hp))
   local seen={}
   for _,part in rigs[2].parts do seen[part.Name]=true end
   assert(seen[b.frame.code=='D07' and 'Hull' or b.frame.code..'_Hull'])
   assert(seen[b.rid==1 and 'Gun' or 'R0'..b.rid..'_Gun'])
   assert(seen[b.mid==1 and 'Ram' or 'M0'..b.mid..'_Ram'])
   b.hp=b.maxHp/2;playFrames(1)
   assert(widget('Level',widget('Armor',widget('Breaker'))).Size.x==.5)
   assert(string.find(widget('Stats',widget('TrainingStats')).Text,tostring(b.maxHp/2)))
   press('P');press('R');playFrames(1);assert(g.b.hp==b.maxHp)
   playFrames(260)
   press('P');click('Return');playFrames(2)
   if i==3 then profile.hp=0 end
 end
 assert(live==6 and peak==1)
 print('PASS dynamic garage scale, opponent selector, AI meshes, weapons, training and rematch')
 local client,peer={Name='Local'},{Name='Remote'}
 local incoming={}
 local server=modules.DuelHub.new(Combat,Net,function(p,...)
    if p==client then table.insert(incoming,{...}) end
 end)
 local function pump()
    while #sent+#incoming>0 do
        while #sent>0 do server:message(client,table.unpack(table.remove(sent,1))) end
        while #incoming>0 do mockWire.OnClientEvent.fn(table.unpack(table.remove(incoming,1))) end
    end
 end
 local function advance(n)
    for _=1,n do playFrames(1);pump();server:step(1/60);pump() end
 end
 click('Duel');pump();assert(dock.waiting and server.line.player==client)
 click('Duel');pump();assert(not dock.waiting and not server.line and ready)
 server:message(peer,'join',0,{1,3,2,6,2})
 click('Duel');pump()
 local session=server.links[client]
 local function round()
    server:message(peer,'ready',session.id);pump()
    assert(match.seat==2 and g.count=='3' and g.a.z==-48 and g.rival=='Remote')
    assert(g.b.frame==Combat.frames[1] and g.b.mid==3 and g.b.rid==2)
    for _=1,3 do server:step(1);pump();playFrames(1) end
    assert(match.live and not g.count)
 end
 round()
 if not tracking then press('Q') end
 press('W');advance(20);release('W')
 assert(g.a.z>-48 and g.assist)
 press('Unknown','MouseButton1');release('Unknown','MouseButton1');advance(55)
 assert(g.b.hp<g.b.maxHp and g.b.hp==session.g.a.hp)
 press('Unknown','MouseButton2');advance(1);assert(session.input[2].guard)
 release('Unknown','MouseButton2');advance(1);assert(not session.input[2].guard)
 press('F');advance(3);assert(session.input[2].lock)
 press('Q');advance(3);assert(not session.input[2].lock)
 press('V');advance(1);press('V')
 press('P');local stamp=g.time;advance(10)
 assert(paused and g.time>stamp and session.input[2].x==0 and session.input[2].z==0)
 session.g.a.hp=0;advance(3)
 assert(g.result=='WIN' and not paused)
 playFrames(82);assert(rigs[1].clip and not rigs[2].clip)
 assertResult('승자')
 assert(not rigs[1].inside and g.b.hp==0)
 print('PASS seat 2 winner and external pose before rematch')
 press('R');pump();assert(g.vote)
 server:message(peer,'again',session.id);pump();round()
 press('P');playFrames(1);click('Return');pump();playFrames(2)
 assert(ready and not match and not server.links[peer] and session.g.result=='WIN')
 click('Training');playFrames(2);assert(not g.pvp and g.b.profile)
 press('P');click('Return');playFrames(2)
 print('PASS Pilot + Hub seat 2: queue, controls, shots, tracking, menu, KO, rematch, forfeit and solo return')
 local recv=mockWire.OnClientEvent.fn
 local kit={3,2,1,3,4}
 recv('restore',0,{kit=kit,slots={false,kit,false,false},bot=4})
 assert(online and not dedicated and choice[1]==3 and dock.slots[2][4]==3)
 click('Duel')
 local send=table.remove(sent,1)
 assert(send[1]=='join' and send[3].kit[2]==2 and send[3].slots[2][1]==3)
 recv('route',0,'near',true,true);assert(widget('Expand').Visible)
 click('Expand');assert(table.remove(sent,1)[1]=='expand')
 recv('route',0,'world',true,false);assert(not widget('Expand').Visible)
 recv('route',0,'depart',false,false)
 recv('restore',0,{arena=true,kit=kit,slots={},bot=4})
 assert(dedicated and table.remove(sent,1)[1]=='installed')
 recv('prepare',37,1,kit,{2,1,1,2,1},'Other')
 assert(table.remove(sent,1)[1]=='ready')
 recv('go',37);recv('ping',37,42,76);playFrames(1)
 assert(g.ms==42 and widget('Ping').Visible and widget('Ping').Text:find('76'))
 press('P');playFrames(1);click('Return')
 local lastCmd=table.remove(sent,1)
 assert(lastCmd[1]=='input' and lastCmd[2]==37 and lastCmd[3].cancel)
 assert(dock.waiting and table.remove(sent,1)[1]=='leave')
 recv('route',0,'stranded',false,false);click('Duel')
 assert(table.remove(sent,1)[1]=='retryHome')
 recv('restore',0,{kit=kit,slots={},bot=4,garage=true})
 assert(dock.mode=='garage' and not dedicated)
 print('PASS live Pilot routing, opt-in, equipment, ping HUD, failed return retry and garage')
 print('PASS paint texels changed',changed,'save, cancel, presets, rotation, zoom, training, dispatch, return')
end
print('PASS movement, LMB both modes, quick tap, switching, guard, RMB parry, cameras, focus, pause, loss, rematch')
"""
s+='\nend\nrunPilot()'
from PIL import Image
def checksum(im):
 value=0
 for byte in im.convert('RGBA').tobytes():value=(value*257+byte)%2147483647
 return value
orm=Image.open('build/D07_ORM.png')
maps=[Image.open('build/D07_Paint.png'),orm.getchannel('G'),orm.getchannel('B'),Image.open('build/D07_Normal.png')]
assert all(im.size==(1024,512) for im in maps)
s='local expected={'+','.join(map(str,map(checksum,maps)))+'}\n'+s
for mode in ['low','color','normal','budget','mock','basic','fixed','paint','import','invalid','legacy']:
 code=s
 if mode=='legacy':
  current=Path('src/Brawler.luau').read_text()
  assert current in s
  code=s.replace(current,Path('build/legacy-brawler.luau').read_text())
  code=code.replace(Path('build/Enamel.luau').read_text(),Path('build/legacy-enamel.luau').read_text())
 Path('build/'+mode+'.luau').write_text('local mode="'+mode+'"\n'+code)
