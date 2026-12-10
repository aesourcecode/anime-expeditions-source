local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local ClientData = require(Package.ClientData)
local Fusion = require("@packages/Fusion")
local WinterRules = require(ReplicatedStorage.Shared.WinterRules)
local innerScope = Fusion.innerScope

type Properties = {
    RequireGameID: boolean?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion)

    local bosses = scope:ForPairs(ClientData.Enemies:Keys(scope), function(use, scope, enemy)
        local view = ClientData.Enemies:View(scope, enemy)
        local enemyType = use(view:Value("Type"))
        if type(enemyType) ~= "string" or not string.find(enemyType, "Boss") then
            return nil, nil
        end
        if props.RequireGameID and not use(view:Value("GameID")) then
            return nil, nil
        end
        -- Winter captives (and the Captain's ice) are pinned Boss-type enemies, not
        -- bosses
        for key in use(view:Keys("Tags")) do
            if use(ClientData.Enemies:At(scope, enemy, "Tags", key):Value("")) == WinterRules.CaptiveTag then
                return nil, nil
            end
        end

        return enemy,
            {
                SpawnTime = view:Value("SpawnTime"),
                Health = view:Value("Health")
            }
    end)

    return scope:Computed(function(use)
        local entries = use(bosses)
        local output = {}

        for enemy in entries do
            table.insert(output, enemy)
        end
        table.sort(output, function(a, b)
            local spawnTimeA = use(entries[a].SpawnTime) or 0
            local spawnTimeB = use(entries[b].SpawnTime) or 0
            if spawnTimeA ~= spawnTimeB then
                return spawnTimeA < spawnTimeB
            end

            local healthA = use(entries[a].Health) or 0
            local healthB = use(entries[b].Health) or 0
            return healthA > healthB
        end)
        return output
    end)
end
