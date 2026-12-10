local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local AbilityUtils = require(ServerScriptService.GameSystems.UnitSystem.AbilityUtils)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)

--[[
    67
]]

local Ability = {}

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local originalDuration = cooldown:GetDuration()
    cooldown:SetDuration(999_999)

    local newCFrame = AbilityUtils:UnitPlacement({
        Ability = parameters.Ability,
        UnitClass = unit,
        RestrictRange = true,
        Maid = abilityMaid
    })

    if not newCFrame then
        cooldown:Destroy()
        return "Unable to teleport to this location!"
    end

    cooldown:ResetStartTime()
    cooldown:SetDuration(originalDuration)

    local hasPlaced = unit:SetCFrame(newCFrame, true)
    if not hasPlaced or gameClass:GetGamemode() ~= "Expedition" then
        return
    end

    local expedition = gameClass :: any
    -- Defense placements are temporary; keep the chosen payload offset for the return
    -- trip.
    if expedition:IsWaveNode(expedition:GetStatus()) then
        return
    end

    local followUnit = (unit :: any).FollowUnit
    if not followUnit or not next(followUnit) or followUnit.IsDestroying then
        return
    end
    (unit :: any).FollowOffset = followUnit:GetCFrame():ToObjectSpace(newCFrame)
end

return Ability
