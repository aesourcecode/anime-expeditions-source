local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
On placement:
- $CrocodilePassive1 appears at this unit's location

$CrocodilePassive1 will:
- Increase {1}% in size every {2} seconds (Capacity: {3}%}
- Apply $Sandstorm

After $CrocodilePassive1 has been at {3}% for {5} seconds:
- Reset $CrocodilePassive1 size to {6}%
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local increase = parameters[1] and parameters[1] / 100 or 0.01
    local interval = parameters[2] or 1
    local maxSize = parameters[3] and parameters[3] / 100 or 1
    local slowMultiplier = parameters[4] and parameters[4] / 100 or 0.5
    local maxSizeDuration = parameters[5] or 10
    local minSize = parameters[6] and parameters[6] / 100 or 0.2
    local appliedEffects = {}

    local isEnabled = true
    local passiveMaid = Maid.new()
    maid:Add(passiveMaid)

    local resetMaid = Maid.new()
    passiveMaid:Add(resetMaid)

    local newZone = PassiveUtils:CreateZone(unit, {
        SizeMultiplier = minSize,
        Color = Color3.new(0.839216, 0.647059, 0.380392)
    })
    unit.Passive1Zone = newZone

    local function startResetTimer()
        resetMaid:Destroy()

        local newTimer = unit:GetTimer(script.Name, {
            Interval = maxSizeDuration,
            FillGradient = "GeoBrown",
            Passive = parameters.Passive
        })
        resetMaid:Add(newTimer)

        resetMaid:Add(newTimer.Ticked:Connect(function()
            newZone:SetProperty("SizeMultiplier", minSize)
            resetMaid:Destroy()
        end))
    end

    local function startPassive()
        if newZone and next(newZone) then
            newZone:SetProperty("SizeMultiplier", minSize)
        end

        passiveMaid:Add(PassiveUtils:RunInterval(unit, interval, function()
            local oldSize = newZone:GetSizeMultiplier()
            local newSize = math.clamp(oldSize + increase, minSize, maxSize)
            newZone:SetProperty("SizeMultiplier", newSize)
        end))

        passiveMaid:Add(PassiveUtils:RunInterval(unit, 0.5, function()
            for _, enemy in newZone.Inside do
                if enemy:HasStatusEffect("Sandstorm") then
                    continue
                end
                local newSlow = unit:ApplyStatusEffect(enemy, "Sandstorm", {
                    Duration = 999_999,
                    IgnoreDuration = true,
                    Cooldown = 0
                })
                appliedEffects[enemy] = newSlow
            end
        end, unit.MatchTimeManager))

        passiveMaid:Add(newZone.Exited:Connect(function(enemy)
            if appliedEffects[enemy] and next(appliedEffects[enemy]) then
                appliedEffects[enemy]:Destroy()
                appliedEffects[enemy] = nil
            end
        end))

        passiveMaid:Add(function()
            for enemy, slowEffect in appliedEffects do
                if slowEffect and next(slowEffect) then
                    slowEffect:Destroy()
                end
            end
            table.clear(appliedEffects)
        end)

        passiveMaid:Add(newZone.Changed:Connect(function(propertyName, newValue)
            if propertyName ~= "SizeMultiplier" then
                return
            end
            if newValue < maxSize then
                return
            end
            startResetTimer()
        end))

        passiveMaid:Add(function()
            if newZone and next(newZone) then
                newZone:SetProperty("SizeMultiplier", minSize)
            end
            resetMaid:Destroy()
        end)
    end
    startPassive()

    unit:GetSignal("TogglePassive1"):Connect(function(state: boolean?)
        local newState = if state ~= nil then state else not isEnabled
        isEnabled = newState
        passiveMaid:Destroy()

        if newState then
            startPassive()
        end
    end)
end
