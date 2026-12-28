"""Exercise masks on the actual scene hierarchy using Luau buffers, with no GPU."""
from pathlib import Path
import xml.etree.ElementTree as ET
root=ET.parse('build/inspect.rbxlx')
def name(o):return o.findtext('Properties/string[@name="Name"]')
foundry=next(i for i in root.findall('.//Item') if name(i)=='Foundry')
s="""local task={wait=function()end}
local Vector2={new=function(x,y)return {X=x,Y=y} end,zero={}}
local seed
local Random={new=function(k)
 math.randomseed(k)
 return {NextNumber=function(_,a,b) if a then return a+math.random()*(b-a) end return math.random() end,NextInteger=function(_,a,b)return math.random(a,b) end}
end}
local Enum={NormalId={Top=1,Front=2,Back=3,Left=4,Right=5}}
local Content={fromObject=function(i)return i end}
local Instance={new=function()return {}end}
local made=0
local api={CreateEditableImage=function(_,options)
 made+=1
 return {WritePixelsBuffer=function(_,position,size,data)
  assert(buffer.len(data)==4*size.X*size.Y)
  local low,high=255,0
  for i=3,buffer.len(data)-1,4 do
   local a=buffer.readu8(data,i)
   low=math.min(low,a);high=math.max(high,a)
  end
  assert(high-low>80)
 end}
end}
local game={GetService=function()return api end}
local module=(function()
"""+Path('src/Finish.luau').read_text()+"""
end)()
local groups={}
local function p(n,x,y,z,w)
 return {Name=n,IsA=function()return true end,Position={X=x,Y=y,Z=z},Size={X=w},LocalTransparencyModifier=0}
end
"""
for m in foundry.findall('Item'):
 s+="do local parts={\n"
 for o in m.findall(".//Item[@class='Part']"):
  v=[i.text for i in o.find('Properties/CoordinateFrame')][:3]
  s+="p('%s',%s,%s),\n"%(name(o),','.join(v),o.findtext('Properties/Vector3/X'))
 s+="} table.insert(groups,{Name='%s',GetDescendants=function()return parts end}) end\n"%name(m)
s+="""
local count=module.paint({GetChildren=function()return groups end})
assert(count>800 and made==12)
print('PASS',made,'shared masks',count,'coated surfaces')
"""
Path('build/finish_test.luau').write_text(s)
