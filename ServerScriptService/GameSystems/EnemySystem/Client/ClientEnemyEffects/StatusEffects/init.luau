local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local function runModule(tag, action, ...)
    local effectModule = script:FindFirstChild(tag)
    if not effectModule then
        return
    end

    local effect = require(effectModule)
    task.spawn(effect[action], ...)
end

return function(enemyModel: Model, replica: ReplicaClient.Replica)
    local activeEffects = {}

    replica:OnChange(function(_, path: { any }, value)
        if not enemyModel or not enemyModel.Parent then
            return
        end
        if path[1] ~= "StatusEffects" then
            return
        end
        local effectName = path[2]

        if not activeEffects[effectName] and (value and value > 0) then
            runModule(effectName, "Add", enemyModel, replica)
            activeEffects[effectName] = true
            return
        end

        if activeEffects[effectName] and (not value or value <= 0) then
            runModule(effectName, "Remove", enemyModel, replica)
            activeEffects[effectName] = nil
            return
        end
    end)
    replica.Maid:Add(function()
        for effectName in activeEffects do
            runModule(effectName, "Remove", enemyModel, replica)
        end
    end)
end
