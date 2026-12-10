local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameModifierUtil = require(ReplicatedStorage.Shared.Information.GameModifiers)
local Maid = require("@packages/Maid")
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local Signal = require("@packages/Signal")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local replicaToken = ReplicaService.Token("GameModifiers")

local GameModifiers = {}
GameModifiers.__index = GameModifiers

type CanPlaceUnitParams = {
    Player: Player?,
    UnitName: string?,
    UnitID: string?,
    PlacementCFrame: CFrame?,
    GameID: string?,
    MapID: string?
}

type GetUpgradeCapParams = {
    Player: Player?,
    Unit: UnitClass.Class?
}

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,

        GameClass: Types.GameClass,
        Modifiers: { [string]: any },
        Objects: { [string]: any },
        Hooks: { [string]: { (...any) -> ...any } },

        OnModifierAdded: Signal.Signal<UnitClass.Class>,
        Maid: Maid.Class
    },
    GameModifiers
))

function GameModifiers.new(gameClass: Types.GameClass): Class
    local self: Class = setmetatable({
        Replica = ReplicaService.New({
            Token = replicaToken,
            Data = {}
        }),

        GameClass = gameClass,
        Modifiers = {},
        Objects = {},
        Hooks = {},

        Maid = Maid.new()
    }, GameModifiers)

    self.Replica:SetParent(gameClass.Replica)

    return self
end

function GameModifiers.Get(self: Class, modifier: string)
    return self.Replica.Data[modifier]
end

function GameModifiers.GetAll(self: Class)
    return self.Replica.Data
end

function GameModifiers.FireHook(self: Class, hook: string, ...)
    local hookArray = self.Hooks[hook]
    if hookArray then
        for _, callback in hookArray do
            local success, result = pcall(callback, ...)
            if not success then
                warn(`Hook {hook} failed!\n{result}`)
            end
        end
    end
end

function GameModifiers.AddHook<Args..., Results...>(self: Class, hook: string, callback: (Args...) -> Results...)
    local hookArray = self.Hooks[hook]

    if not hookArray then
        hookArray = {}
        self.Hooks[hook] = hookArray
    end

    table.insert(hookArray, callback)

    return function()
        local index = table.find(hookArray, callback)
        if index then
            table.remove(hookArray, index)
        end
    end
end

function GameModifiers.HookModifier(self: Class, modifier: string, value: any)
    if not script:FindFirstChild(modifier) then
        return
    end

    local s, modifierClass = pcall(require, script[modifier])
    if not s then
        warn(`Failed to load modifier {modifier}!`)
        warn(modifierClass)
        return
    end

    local s, modifierObj = pcall(modifierClass.new, self.GameClass, modifier, value)
    if not s then
        warn(`Failed to create modifier object for {modifier}`)
        return
    end

    self.Objects[modifier] = modifierObj

    local s, result = pcall(function()
        if modifierObj.Initialize then
            modifierObj:Initialize()
        end
    end)
end

function GameModifiers.AddModifier(self: Class, modifier: string, value: any?)
    local modifierInfo = GameModifierUtil.List[modifier]
    assert(modifierInfo, `Modifier information not found for {modifier}`)

    local value = value or modifierInfo.DefaultValue or true
    self.Replica:Set({ modifier }, value)
    self:HookModifier(modifier, value)
end

function GameModifiers.RemoveModifier(self: Class, modifier: string)
    if not self:Get(modifier) then
        return
    end

    self.Replica:Set({ modifier }, nil)

    local modifierObj = self.Objects[modifier]
    if modifierObj then
        modifierObj:Destroy()
    end
end

function GameModifiers.RemoveAll(self: Class)
    for modifier in self:GetAll() do
        self:RemoveModifier(modifier)
    end
end

--
function GameModifiers.GetUpgradeCap(self: Class, params: GetUpgradeCapParams?): number?
    local hookArray = self.Hooks["GetUpgradeCap"]
    if not hookArray then
        return nil
    end

    local finalCap: number? = nil
    for _, callback in hookArray do
        local ok, cap = pcall(callback :: (GetUpgradeCapParams) -> number?, params or {})
        if not ok then
            warn(`GetUpgradeCap hook errored:\n{cap}`)
            continue
        end

        if typeof(cap) == "number" then
            if finalCap == nil or cap < finalCap then
                finalCap = cap
            end
        end
    end
    return finalCap
end

function GameModifiers.OnGetUpgradeCap(self: Class, callback: (GetUpgradeCapParams) -> number?)
    return self:AddHook("GetUpgradeCap", callback)
end

function GameModifiers.CanPlaceUnit(self: Class, params: CanPlaceUnitParams): (boolean, string?)
    local hookArray = self.Hooks["CanPlaceUnit"]
    if not hookArray then
        return true
    end

    for _, callback in hookArray do
        local ok, allowed, reason = pcall(callback, params)
        if not ok then
            warn(`CanPlaceUnit hook errored:\n{allowed}`)
            continue
        end

        if allowed == false then
            return false, reason
        end
    end

    return true
end

function GameModifiers.OnCanPlaceUnit(self: Class, callback: (CanPlaceUnitParams) -> (boolean?, string?))
    return self:AddHook("CanPlaceUnit", callback)
end

--
function GameModifiers.Destroy(self: Class)
    for modifier, obj in self.Objects do
        if obj and next(obj) and obj.Destroy then
            obj:Destroy()
        end
    end

    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return GameModifiers
