local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local Package = script:FindFirstAncestor("FusionPackage")
local ClientData = require(Package.ClientData)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local TrialDiscovery = require(Package.Components.Menu.Quests.TrialDiscovery)

return function(scope: Fusion.Scope)
    local scope = Fusion.innerScope(scope, Fusion)

    -- Catalog state
    local revision = scope:Value(0)

    -- Refresh only when trial definitions or their maps change.
    local function refresh()
        revision:set(Fusion.peek(revision) + 1)
    end

    table.insert(
        scope,
        Nodes.MAP_LOADED:Connect(function(gamemode: string)
            if gamemode == "Trial" then
                refresh()
            end
        end)
    )
    table.insert(
        scope,
        Nodes.LIVE_SYNC_SHEET_CHANGED:Connect(function(moduleName: string)
            if moduleName == "UnitTrials" or moduleName == "UnitQuestData" then
                refresh()
            end
        end)
    )

    local currentTrials = scope:Computed(function(use)
        use(revision)
        use(Dependencies.Quests)
        return TrialDiscovery.GetNewTrials(Dependencies.Information)
    end)
    return scope:Computed(function(use, scope: typeof(scope))
        local output = {}
        local player = ClientData.Player:View(scope)
        for trialUnit in use(currentTrials) do
            local viewedUpdate = use(player:Value({ "ViewedTrials", trialUnit }))
            if viewedUpdate ~= Dependencies.Information.Update then
                output[trialUnit] = true
            end
        end
        return output
    end)
end
