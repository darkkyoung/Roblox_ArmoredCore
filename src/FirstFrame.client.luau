-- ReplicatedFirst owns just the startup hand-off. Cover the unloaded scene
-- until Pilot has installed its own curtain, including on a slow first join.
local player=game:GetService('Players').LocalPlayer
local ui=player:WaitForChild('PlayerGui')
if ui:FindFirstChild('Transit') then return end
local cover=Instance.new('ScreenGui')
cover.Name='FirstFrame'
cover.IgnoreGuiInset=true
cover.DisplayOrder=88
cover.ResetOnSpawn=false
local panel=Instance.new('Frame')
panel.Size=UDim2.fromScale(1,1)
panel.BorderSizePixel=0
panel.BackgroundColor3=Color3.fromRGB(3,5,7)
panel.Parent=cover
cover.Parent=ui
game:GetService('ReplicatedFirst'):RemoveDefaultLoadingScreen()
task.delay(30,function() if cover.Parent then cover:Destroy() end end)
