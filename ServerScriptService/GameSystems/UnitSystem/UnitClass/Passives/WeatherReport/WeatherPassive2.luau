local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)

--[[
Every {1} seconds:
- Decrease $WeatherMeter by {2}

When an enemy comes within {3} range of $WeatherPassive2:
- Enemy will stop moving for {4} seconds

If an enemy dies in $WeatherPassive2:
- Enemy is converted into a $WeatherFrog
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local drainInterval = parameters[1] or 1
    local drainAmount = parameters[2] or 1
    local stormRange = parameters[3] or 3
    local stopDuration = parameters[4] or 5

    maid:Add(task.spawn(function()
        local weatherMeter = unit:WaitForMeter("WeatherPassive1")
        local stormMaid = Maid.new()
        maid:Add(stormMaid)

        local function startStorm()
            local deathConnections = {}
            local zoneMaid = Maid.new()
            stormMaid:Add(zoneMaid)

            local stormCFrame = unit:GetAttribute("WeatherCloudCFrame") or unit:GetCFrame()

            unit:SetAttribute("WeatherStormActive", true)
            unit:GetSignal("WeatherStormStarted"):Fire(stormCFrame)

            local function buildStormZone(zoneCFrame: CFrame)
                zoneMaid:Destroy()

                for enemy, connection in deathConnections do
                    connection:Disconnect()
                    deathConnections[enemy] = nil
                end

                local stormZone = ZoneClass.New({
                    Owner = unit,
                    CFrame = zoneCFrame,
                    Size = stormRange,
                    Name = script.Name,
                    Color = Color3.fromRGB(120, 178, 253)
                })
                stormZone:ConnectTargets(gameClass)
                zoneMaid:Add(stormZone)

                zoneMaid:Add(stormZone.Entered:Connect(function(enemy: UnitClass.Enemy)
                    if not PassiveUtils:IsValidEnemy(enemy) then
                        return
                    end

                    local stunEffect = unit:ApplyStatusEffect(enemy, "Stun", { Duration = stopDuration })
                    if stunEffect then
                        stormMaid:Add(stunEffect)
                    end

                    deathConnections[enemy] = enemy.Died:Connect(function()
                        unit:GetSignal("SpawnWeatherFrog"):Fire(enemy)
                    end)
                end))

                zoneMaid:Add(stormZone.Exited:Connect(function(enemy: UnitClass.Enemy)
                    if deathConnections[enemy] then
                        deathConnections[enemy]:Disconnect()
                        deathConnections[enemy] = nil
                    end
                end))
            end

            buildStormZone(stormCFrame)

            stormMaid:Add(unit:GetSignal("WeatherCloudPlaced"):Connect(function(newCFrame: CFrame)
                buildStormZone(newCFrame)
            end))

            stormMaid:Add(PassiveUtils:RunInterval(unit, drainInterval, function()
                weatherMeter:Remove(drainAmount)
            end))

            stormMaid:Add(function()
                for _, connection in deathConnections do
                    connection:Disconnect()
                end
                table.clear(deathConnections)

                if not PassiveUtils:IsValidUnit(unit) then
                    return
                end
                unit:SetAttribute("WeatherStormActive", nil)
            end)
        end

        maid:Add(weatherMeter.Maxed:Connect(function()
            if unit:GetAttribute("WeatherStormActive") then
                return
            end
            startStorm()
        end))

        maid:Add(weatherMeter.Emptied:Connect(function()
            if not unit:GetAttribute("WeatherStormActive") then
                return
            end

            stormMaid:Destroy()
            unit:GetSignal("WeatherStormEnded"):Fire()
        end))
    end))
end
