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
