from pathlib import Path
import xml.etree.ElementTree as ET
xml=ET.parse('build/inspect.rbxlx')
def name(o):return o.findtext('Properties/string[@name="Name"]')
def simple(o):
 n=name(o)
 if o.attrib['class']=='Part':
  v=[i.text for i in o.find('Properties/CoordinateFrame')][:3]
  return "{FindFirstChildOfClass=function()return nil end,Size=v(1,2,3),Name='%s',Position=v(%s),CFrame=cf(%s),Destroy=function(self)self.removed=true end,GetChildren=function()return {}end}"%(n,','.join(v),','.join(v))
 return "obj('%s',{%s})"%(n,','.join(simple(p) for p in o.findall('Item') if name(p) not in ['CastingFloor','Mill','OverheadCrane','Cupola']))
s=Path('tests/stubs.luau').read_text()
foundry=next(i for i in xml.findall('.//Item') if name(i)=='Foundry')
s+="workspace.WaitForChild=function()return "+simple(foundry)+" end\n"
s+='local modules={}\nlocal require=function(s)return modules[s]end\n'
s+=Path('tests/mesh_stubs.luau').read_text()
for mod in xml.findall('.//Item[@class="ModuleScript"]'):
 n=name(mod)
 s+='modules.'+n+'=(function()\n'+mod.findtext('Properties/string[@name="Source"]')+'\nend)()\n'
s+=Path('src/Pilot.client.luau').read_text()
s+="""
if mode=='legacy' then
 assert(not detailed and peak==8 and objects==9 and discarded==8)
 print('PASS reproduced v0.3 BASIC on ninth mutable allocation with budget of eight')
elseif mode=='basic' then
 assert(not detailed and objects==5 and peak==1 and active==0 and discarded==4 and #rigs[1].parts>150)
 print('PASS no partial replacement or scratch leak on actual allocation failure')
else
 assert(detailed==(mode=='paint' and 'MESH' or 'MESH + PBR'))
 assert(#rigs[1].parts==18 and active==0)
 if mode=='import' then
  assert(objects==0 and #images==0)
 else
  assert(peak==1 and objects==14 and triangles==8380 and baked+locked==14)
  assert(locked==(mode=='fixed' and 14 or 0))
  assert(#images==3)
  -- Verify each material region independently, including channel order.
  local rough={.43,.55,.48,.27,.52,.77,.36,.58}
  local metal={.24,.66,.82,.94,.18,.02,.05,.52}
  for k=0,7 do
   local i=4*(math.floor(k/4)*128*512+64*512+(k%4)*128+64)
   assert(buffer.readu8(images[2].data,i)==math.round(rough[k+1]*255))
   assert(buffer.readu8(images[3].data,i)==math.round(metal[k+1]*255))
  end
 end
 local count=0
 for _,p in rigs[1].parts do
  if p.Name:sub(1,4)=='D07_' then
   count+=1
   assert((p.material==nil)==(mode=='paint'))
   assert(p.Anchored and not p.CanCollide and p.Size.X>0 and p.Size.Y>0 and p.Size.Z>0)
  end
 end
 assert(count==14)
 print('PASS',mode,'peak mutable',peak,'PBR or color-only status',detailed)
end
local function press(k,t)input.InputBegan.fn({KeyCode=k,UserInputType=t or 'Keyboard'},false)end
local function release(k,t)input.InputEnded.fn({KeyCode=k,UserInputType=t or 'Keyboard'}) end
local function playFrames(n)
 for i=1,n do list.frame(1/60) end
end
playFrames(2)
press('V');playFrames(2);assert(first)
press('Space');press('W');press('Unknown','MouseButton1')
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
press('R');playFrames(4);assert(g.a.hp==1000 and g.b.hp==1000 and not g.result)
press('Unknown','MouseButton1');release('Unknown','MouseButton1');playFrames(1);assert(g.b.hp==981)
press('F');press('Unknown','MouseButton2');input.WindowFocusReleased.fn();assert(not held.guard)
press('R');assert(not melee)
g.b.z=35;playFrames(26);press('Unknown','MouseButton2');playFrames(11)
assert(g.a.hp==1000 and g.b.stun>0)
print('PASS movement, LMB both modes, quick tap, switching, guard, RMB parry, cameras, focus, pause, loss, rematch')
"""
for mode in ['mock','basic','fixed','paint','import','invalid','legacy']:
 code=s
 if mode=='legacy':
  current=Path('src/Brawler.luau').read_text()
  assert current in s
  code=s.replace(current,Path('build/legacy-brawler.luau').read_text())
 Path('build/'+mode+'.luau').write_text('local mode="'+mode+'"\n'+code)
