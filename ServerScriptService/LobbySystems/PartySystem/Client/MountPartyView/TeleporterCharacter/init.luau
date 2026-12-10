local Maid = require("@packages/Maid")
local defaultModel = script.Model
local defaultDescription = defaultModel.Humanoid:GetAppliedDescription()

type Model = typeof(defaultModel)

local TeleporterCharacter = {}
TeleporterCharacter.__index = TeleporterCharacter

export type Class = typeof(setmetatable(
    {} :: {
        Model: Model,
        Player: Player?,
        Maid: Maid.Class
    },
    TeleporterCharacter
))

function TeleporterCharacter.new(cframe: CFrame): Class
    local self: Class = setmetatable({
        Model = defaultModel:Clone(),
        Player = nil,
        Maid = Maid.new()
    }, TeleporterCharacter)

    self.Model:PivotTo(cframe)
    self.Model:AddTag("Highlighted")
    self.Model.Parent = workspace
    self.Maid:GiveTask(self.Model)

    return self
end

function TeleporterCharacter.SetPlayer(self: Class, player: Player)
    if self.Player == player then
        return
    end

    local character = player.Character
    local humanoid: Humanoid = character.Humanoid
    local playerDescription = humanoid:GetAppliedDescription()

    self.Model.Humanoid:ApplyDescription(playerDescription)
end

function TeleporterCharacter.Reset(self: Class)
    self.Player = nil
    self.Model.Humanoid:ApplyDescription(defaultDescription)
end

function TeleporterCharacter.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return TeleporterCharacter
