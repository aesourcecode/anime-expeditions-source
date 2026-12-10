local TweenService = game:GetService("TweenService")

local mesh = script.Parent
local surfaceAppearance = mesh:WaitForChild("Jukebox")

while true do
    local randomStrength = math.random(1, 150)
    local randomTime = math.random(10, 30) / 100

    local tween = TweenService:Create(surfaceAppearance, TweenInfo.new(randomTime, Enum.EasingStyle.Linear), {
        EmissiveStrength = randomStrength
    })

    tween:Play()
    tween.Completed:Wait()
end
