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
local Run=game:GetService('RunService')
local service
local function send(p,...)
    if p.Parent==Players then wire:FireClient(p,...) end
end
local hub=Hub.new(Combat,Net,function(p,kind,id,...)
    if service and kind=='back' then
        if (...)~='leave' then service:back(p,...) end
    else send(p,kind,id,...) end
end)
local function ping(p)
    local ok,sec=pcall(p.GetNetworkPing,p)
    if ok and sec>0 then return math.round(sec*1000) end
end
if not Run:IsStudio() and game.PlaceId>0 then
    local Service=require(script.Parent:WaitForChild('MatchService'))
    local Queue=require(script.Parent:WaitForChild('MatchQueue'))
    local memory=game:GetService('MemoryStoreService')
    local tp=game:GetService('TeleportService')
    local http=game:GetService('HttpService')
    local location=game:GetService('LocalizationService')
    local prefix='MF07/'..game.PlaceId..'/'
    local arena=game.PrivateServerId~='' and game.PrivateServerOwnerId==0 and string.lower(game.PrivateServerId) or nil
    local function teleport(p,id,payload)
        local options=Instance.new('TeleportOptions')
        if id then options.ReservedServerId=id else options.ForcePublicServer=true end
        options:SetTeleportData(payload)
        tp:TeleportAsync(game.PlaceId,{p},options)
    end
    service=Service.new({
        arena=arena,job=game.JobId,now=os.time,send=send,ping=ping,
        map=memory:GetSortedMap(prefix..'duels'),rooms=memory:GetHashMap(prefix..'rooms'),
        guid=function()return string.lower(http:GenerateGUID(false))end,teleport=teleport,
        country=function(p)return location:GetCountryRegionForPlayerAsync(p)end,
        arrival=function(p)
            local info=p:GetJoinData()
            if info.SourcePlaceId==game.PlaceId then return info.TeleportData end
        end,
    },Queue,hub,Hub.loadout)
    tp.TeleportInitFailed:Connect(function(p,_,_,place,options)
        if place==game.PlaceId and options then
            local payload=options:GetTeleportData()
            if type(payload)=='table' then service:failed(p,payload.nonce) end
        end
    end)
    if not arena then
        task.spawn(function()
            while true do task.wait(3);task.spawn(service.scan,service) end
        end)
    end
end
wire.OnServerEvent:Connect(function(player,kind,id,data)
    if service then service:message(player,kind,id,data)
    elseif kind=='hello' then send(player,'restore',0,{studio=true})
    else hub:message(player,kind,id,data) end
end)
Players.PlayerRemoving:Connect(function(player)
    if service then service:remove(player) else hub:remove(player) end
end)
local elapsed=0
Run.Heartbeat:Connect(function(dt)
    hub:step(dt)
    elapsed+=dt
    if elapsed<.5 then return end
    elapsed=0
    if service then service:probe() end
    for p,m in hub.links do
        local other=m.players[p==m.players[1] and 2 or 1]
        send(p,'ping',m.id,ping(p) or 0,ping(other) or 0)
    end
end)
