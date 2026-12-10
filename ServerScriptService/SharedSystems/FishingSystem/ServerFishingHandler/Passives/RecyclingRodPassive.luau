local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")

return function(player: Player, maid: Maid.Class)
    local parameters = Information.Passives:GetParameterValues(script.Name)
    local nth = parameters[1]

    local _random = Random.new()
    local _catchCount = 0
end
