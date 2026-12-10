local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local Nodes = require(ReplicatedStorage.Nodes)

return function(context, unitName: string)
    local evolvedUnitName = Information.Evolutions:GetFirstEvolvedUnit(unitName)

    Nodes.PROMPT_EVOLVE_UNIT_CUTSCENE:FireClient(context.Executor, { Asset = unitName }, { Asset = evolvedUnitName })
    return "success"
end
