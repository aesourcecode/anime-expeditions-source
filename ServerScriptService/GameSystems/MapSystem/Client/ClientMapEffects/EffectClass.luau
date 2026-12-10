local Maid = require("@packages/Maid")
local Effects = script.Parent.Effects
local Gamemodes = script.Parent.Gamemodes

local EffectClass = {}
EffectClass.__index = EffectClass

type Parameters = {
    Effects: { [string]: any },
    MapName: string?,
    MapFolder: (Folder | Model)?,
    IsCurrentMap: (() -> boolean)?,
    Gamemode: string?,
    GameParameters: {}?
}

export type Class = typeof(setmetatable(
    {} :: {
        Effects: {},
        Parameters: Parameters,
        Maid: Maid.Class
    },
    EffectClass
))

function EffectClass.new(params: Parameters): Class
    local self: Class = setmetatable({
        Effects = {},
        Parameters = params,
        Maid = Maid.new()
    }, EffectClass)

    self:LoadEffects(params.Effects or {})

    return self
end

function EffectClass.GetEffectModule(self: Class, effectName: string)
    return Effects:FindFirstChild(effectName) or Gamemodes:FindFirstChild(effectName)
end

function EffectClass.LoadEffects(self: Class, effectsData: { [string]: any })
    for effectName, data in effectsData do
        local effectModule = self:GetEffectModule(effectName)
        if not effectModule then
            continue
        end

        local effect = require(effectModule).new(data, self.Parameters)
        self.Effects[effectName] = effect
        self.Maid:GiveTask(effect)
    end
end

function EffectClass.GetEffect(self: Class, effectName: string)
    return self.Effects[effectName]
end

function EffectClass.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return EffectClass
