-- The dock uses a normal Roblox avatar. Arena fighters stay client-side for solo play.
local Players=game:GetService('Players')
Players.CharacterAutoLoads=true
local spawnPad=workspace:WaitForChild('FoundryDock'):WaitForChild('Apron'):WaitForChild('Arrival')
local function pilot(player)
    player.RespawnLocation=spawnPad
    player.CameraMaxZoomDistance=19
    player.CameraMinZoomDistance=4
end
Players.PlayerAdded:Connect(pilot)
for _,player in Players:GetPlayers() do pilot(player) end

local RS=game:GetService('ReplicatedStorage')
local wire=RS:WaitForChild('DuelWire')
local Combat=require(RS:WaitForChild('Combat'))
local Net=require(RS:WaitForChild('DuelNet'))
local Hub=require(script.Parent:WaitForChild('DuelHub'))
local hub=Hub.new(Combat,Net,function(p,...)
    if p.Parent==Players then wire:FireClient(p,...) end
end)
wire.OnServerEvent:Connect(function(player,kind,id,data)
    hub:message(player,kind,id,data)
end)
Players.PlayerRemoving:Connect(function(player) hub:remove(player) end)
game:GetService('RunService').Heartbeat:Connect(function(dt) hub:step(dt) end)
