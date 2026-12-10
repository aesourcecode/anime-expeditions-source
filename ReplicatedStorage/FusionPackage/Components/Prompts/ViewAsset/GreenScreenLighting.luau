local RunService = game:GetService("RunService")

local Fusion = require("@packages/Fusion")

return function(scope: Fusion.Scope)
    if RunService:IsRunning() then
        return
    end

    local atmosphere = game.Lighting:FindFirstChild("Atmosphere")
    if atmosphere then
        atmosphere.Parent = game.ReplicatedStorage
        table.insert(scope, function()
            atmosphere.Parent = game.Lighting
        end)
    end

    local oldClockTime = game.Lighting.ClockTime
    local oldLatitude = game.Lighting.GeographicLatitude

    game.Lighting.ClockTime = 14.5
    game.Lighting.GeographicLatitude = 70

    table.insert(scope, function()
        game.Lighting.ClockTime = oldClockTime
        game.Lighting.GeographicLatitude = oldLatitude
    end)

    local gameDoF = game.Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
    if gameDoF and gameDoF.Enabled then
        gameDoF.Enabled = false
        table.insert(scope, function()
            gameDoF.Enabled = true
        end)
    end
end
