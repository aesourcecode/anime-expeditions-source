local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local Maid = require("@packages/Maid")
local StatusEffectClass = require(ServerScriptService.GameSystems.StatusEffectSystem.StatusEffectClass)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)

-- !! UNUSED - but keeping logic in case for future ig.

local BaseTotemSlow = {}
BaseTotemSlow.__index = BaseTotemSlow

export type Class = typeof(setmetatable(
    {} :: {
        GameClass: GameClass.Class,
        Maid: Maid.Class,
        Zone: ZoneClass.Class
    },
    BaseTotemSlow
))

function BaseTotemSlow.new(gameClass: GameClass.Class): Class
    local self = setmetatable({}, BaseTotemSlow)

    self.GameClass = gameClass
    self.Maid = Maid.new()

    self.Zone = nil

    return self
end

function BaseTotemSlow.HasPushback(self: Class): boolean
    local hostPlayerClass = self.GameClass:GetHostPlayerClass()
    if not hostPlayerClass then
        return false
    end

    local hasBaseKnockback = self.GameClass:GetExpeditionUpgradeModifier(hostPlayerClass, { "BaseKnockback" }) or 0
    if hasBaseKnockback <= 0 then
        return false
    end

    return true
end

function BaseTotemSlow.Initialize(self: Class)
    if not self:HasPushback() then
        self:Destroy()
        return
    end

    if not self.MapClass:IsLoaded() then
        self.MapClass.MapLoaded:Wait()
    end

    local payload = self.GameClass.MapClass:GetPayload()
    self.Zone = ZoneClass.New({
        Size = 40,
        CFrame = payload.PrimaryPart.CFrame,
        Owner = self.GameClass
    })
    self.Zone:ConnectTargets(self.GameClass)
    self.Maid:Add(self.Zone)

    self:TrackHealthChange()
end

function BaseTotemSlow.ApplyKnockback(self: Class, enemy, effectParams)
    local parameters = TableUtils.Reconcile({
        EffectName = "Knockback",
        Source = "Game",
        Damage = 0,
        TimeManager = self.GameClass.TimeManager
    }, effectParams or {})

    local effectClass = StatusEffectClass.GetClass("Knockback")
    local statusEffect = effectClass.new(enemy, parameters)

    if statusEffect:CanApply() then
        statusEffect:Apply()
        return statusEffect
    else
        statusEffect:Destroy()
        return false
    end
end

function BaseTotemSlow.TrackHealthChange(self: Class)
    self.Maid:GiveTask(self.GameClass.BaseHealthChanged:Once(function(newHealth: number)
        local inside = self.Zone.Inside
        for _, enemy in inside do
            self:ApplyKnockback(enemy, {
                Duration = 3,
                IgnoreCooldown = true
            })
        end
    end))
end

function BaseTotemSlow.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return BaseTotemSlow
