local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local GameModifier = {}
GameModifier.__index = GameModifier

export type Class = typeof(setmetatable(
    {} :: {
        GameClass: Types.GameClass,
        Modifier: string,
        Value: any,
        Maid: Maid.Class
    },
    GameModifier
))

function GameModifier.new(gameClass: Types.GameClass, modifier: string, value: any)
    local self = setmetatable({
        GameClass = gameClass,
        Modifier = modifier,
        Value = value,
        Maid = Maid.new()
    }, GameModifier)

    return self
end

function GameModifier.Initialize(self: Class) end

function GameModifier.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return GameModifier
