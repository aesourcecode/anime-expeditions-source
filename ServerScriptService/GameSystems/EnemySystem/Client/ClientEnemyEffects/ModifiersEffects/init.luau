local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EnemyUtils = require(Shared:WaitForChild("EnemyUtils"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local function runModule(modifier, action, ...)
    local effectModule = script:FindFirstChild(modifier)
    if not effectModule then
        return
    end

    local effect = require(effectModule)
    task.spawn(effect[action], ...)

    -- print(action, ...)
end

-- Follows the modifiers in effect (EnemyUtils:GetActiveModifiers), so suppressed ones
-- lose their VFX
return function(enemyModel: Model, replica: ReplicaClient.Replica)
    local isEnabled = Nodes.GET_SETTING_VALUE:InvokeSelf("DisplayEnemyEffects")
    local modifiers = EnemyUtils:GetActiveModifiers(replica.Data)
    local applied = {}

    local function add(modifier)
        if applied[modifier] then
            return
        end
        applied[modifier] = true
        runModule(modifier, "Add", enemyModel, replica)
    end

    local function remove(modifier)
        if not applied[modifier] then
            return
        end
        applied[modifier] = nil
        runModule(modifier, "Remove", enemyModel, replica)
    end

    if isEnabled then
        for _, modifier in modifiers do
            add(modifier)
        end
    end

    local function update(allModifiers, isSuppressed)
        local newTags = EnemyUtils:GetActiveModifiers({
            Modifiers = allModifiers,
            ModifiersSuppressed = isSuppressed
        })

        for _, modifier in modifiers do
            if not table.find(newTags, modifier) then
                remove(modifier)
            end
        end
        if isEnabled then
            for _, modifier in newTags do
                add(modifier)
            end
        end
        modifiers = newTags
    end

    replica.Maid:Add(replica:OnSet({ "Modifiers" }, function(newTags)
        update(newTags, replica.Data.ModifiersSuppressed)
    end))

    replica.Maid:Add(replica:OnSet({ "ModifiersSuppressed" }, function(isSuppressed)
        update(replica.Data.Modifiers, isSuppressed)
    end))

    replica.Maid:Add(Nodes.CONNECT_SETTING:InvokeSelf("DisplayEnemyEffects", function(newValue)
        isEnabled = newValue
        if newValue then
            for _, modifier in modifiers do
                add(modifier)
            end
        else
            for _, modifier in modifiers do
                remove(modifier)
            end
        end
    end))

    replica.Maid:Add(function()
        for modifier in applied do
            runModule(modifier, "Remove", enemyModel, replica)
        end
        table.clear(applied)
    end)
end
