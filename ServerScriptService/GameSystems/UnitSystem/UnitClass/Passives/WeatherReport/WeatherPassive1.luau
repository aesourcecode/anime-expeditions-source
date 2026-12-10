local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)

local CLOUD_SIZE = 5

--[[
This unit has $WeatherMeter, starting at {1}

Every hit from $WeatherAbility1:
- Increase $WeatherMeter by {2}

When $WeatherMeter is at {3}:
- $WeatherAbility1 turns into $WeatherPassive2
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local meterStartValue = parameters[1] or 0
    local increment = parameters[2] or 1
    local meterMaxValue = parameters[3] or 10

    local newMeter = unit:GetMeter(script.Name, {
        FillGradient = "Storm",
        Passive = parameters.Passive,
        DisplayName = "Climate Meter",
        Value = meterStartValue,
        MaxValue = meterMaxValue
    })
    maid:Add(newMeter)

    maid:Add(unit:GetSignal("IncreaseWeatherMeter"):Connect(function(amount: number?)
        newMeter:Add(amount or increment)
    end))

    local cloudDamageMulti = 0.5
    local cloudDamageInterval = 1
    local activeCloudCFrame = nil

    local cloudMaid = Maid.new()
    maid:Add(cloudMaid)

    local function startCloud(cloudCFrame: CFrame)
        cloudMaid:Destroy()

        local cloudZone = ZoneClass.New({
            Owner = unit,
            CFrame = cloudCFrame,
            Size = CLOUD_SIZE,
            Name = "WeatherAbility1",
            Color = Color3.fromRGB(120, 160, 220)
        })
        cloudZone:ConnectTargets(gameClass)
        cloudMaid:Add(cloudZone)

        activeCloudCFrame = cloudCFrame

        cloudMaid:Add(PassiveUtils:RunInterval(unit, cloudDamageInterval, function()
            local damage = unit:GetDamage() * cloudDamageMulti

            for _, enemy in table.clone(cloudZone.Inside) do
                if not PassiveUtils:IsValidEnemy(enemy) then
                    continue
                end
                unit:DamageEnemy(enemy, { Damage = damage, AttackType = "Zone", SkillName = "WeatherAbility1" })
            end

            if #cloudZone.Inside > 0 then
                unit:GetSignal("IncreaseWeatherMeter"):Fire()
            end
        end, unit.MatchTimeManager))

        cloudMaid:Add(function()
            activeCloudCFrame = nil
        end)
    end

    maid:Add(unit:GetSignal("WeatherCloudPlaced"):Connect(function(
        cloudCFrame: CFrame,
        damageMulti: number?,
        damageInterval: number?
    )
        cloudDamageMulti = damageMulti or cloudDamageMulti
        cloudDamageInterval = damageInterval or cloudDamageInterval

        if unit:GetAttribute("WeatherStormActive") then
            return
        end
        if activeCloudCFrame and activeCloudCFrame == cloudCFrame then
            return
        end

        startCloud(cloudCFrame)
    end))

    maid:Add(unit:GetSignal("WeatherStormStarted"):Connect(function()
        cloudMaid:Destroy()
    end))

    maid:Add(unit:GetSignal("WeatherStormEnded"):Connect(function()
        local cloudCFrame = unit:GetAttribute("WeatherCloudCFrame")
        if not cloudCFrame then
            return
        end

        startCloud(cloudCFrame)
    end))
end
