from pathlib import Path
import xml.etree.ElementTree as ET
xml=ET.parse('build/inspect.rbxlx')
def name(o):return o.findtext('Properties/string[@name="Name"]')
def simple(o):
 n=name(o)
 if o.attrib['class']=='Part':
  v=[i.text for i in o.find('Properties/CoordinateFrame')][:3]
  return "{FindFirstChildOfClass=function()return nil end,Size=v(1,2,3),Name='%s',Position=v(%s),CFrame=cf(%s),GetChildren=function()return {}end}"%(n,','.join(v),','.join(v))
 return "obj('%s',{%s})"%(n,','.join(simple(p) for p in o.findall('Item') if name(p) not in ['CastingFloor','Mill','OverheadCrane','Cupola']))
s=Path('tests/stubs.luau').read_text()
foundry=next(i for i in xml.findall('.//Item') if name(i)=='Foundry')
s+="workspace.WaitForChild=function()return "+simple(foundry)+" end\n"
s+='local modules={}\n'
for n in ['Combat','Panel','Rig','Finish','Audio','Atmosphere']:
 s+='modules.'+n+'=(function()\n'+Path('src/'+n+'.luau').read_text()+'\nend)()\n'
s+='local require=function(s)return modules[s]end\n'+Path('src/Pilot.client.luau').read_text()
s+="""
local function press(k,t)input.InputBegan.fn({KeyCode=k,UserInputType=t or 'Keyboard'},false)end
local function playFrames(n)
 for i=1,n do list.frame(1/60) end
end
playFrames(2)
press('V');playFrames(2);assert(first)
press('Space');press('W');press('Unknown','MouseButton1')
playFrames(32);press('LeftShift');playFrames(24)
press('Mouse','MouseButton2');press('V');playFrames(31)
assert(not first and g.a.walk>0 and g.b.hp<1000)
press('P');local t=g.time;playFrames(4);assert(g.time==t and paused)
press('P');press('Q');playFrames(35);assert(not tracking)
input.WindowFocusReleased.fn()
press('R');playFrames(1200);assert(g.result=='LOSS')
press('R');playFrames(4);assert(g.a.hp==1000 and g.b.hp==1000 and not g.result)
print('PASS mocked startup, movement, fire, view toggles, pause, loss, rematch')
"""
Path('build/mock.luau').write_text(s)
