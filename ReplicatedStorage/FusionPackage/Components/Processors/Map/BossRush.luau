local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local MapProcessor = require(Package.Components.Processors.Map)
local Components = {
    MapProcessor = require(Package.Components.Processors.Map)
}

type Properties = MapProcessor.Properties & {
    GateIndex: Fusion.UsedAs<number>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Fusion.UsedAs<Properties>)
    local scope = innerScope(scope, Fusion, State, Components)

    local mapStates = scope:MapProcessor(props)

    local gameSettings = scope:TKeyOf(Shared.GameStates.Parameters, { "Settings" })
    local maxPortalCount = scope:TKeyOf(gameSettings, { "GateCount" }, 6)
    local portalCount = scope:TKeyOf(Dependencies.GameState, { "ActiveGateCount" }, maxPortalCount)
    local portalsCleared = scope:Computed(function(use)
        local maxPortalCount = use(maxPortalCount)
        local portalCount = use(portalCount)
        return maxPortalCount - portalCount
    end)
    local gateIndex = scope:TKeyOf(props, { "GateIndex" }, portalsCleared)

    -- Extend map's act info to force display final boss
    local actInfo = scope:Computed(function(use)
        local sourceInfo = use(mapStates.ActInfo)
        if not sourceInfo then
            return
        end

        local output = Utils.Table.Copy(sourceInfo, true)
        local waves = output.Waves
        if waves then
            table.insert(waves, {
                [10] = {
                    { Type = "Boss 6", Count = 1, Modifiers = {} }
                }
            })
        end
        return output
    end)

    return Utils.merge(mapStates, {
        ActInfo = actInfo,
        Rewards = scope:Computed(function(use)
            local mapName = use(mapStates.MapName)
            local clearDrops = Dependencies.Information.StageDrops:GetDrops({
                Gamemode = "BossRush",
                MapName = mapName
            })
            local output = table.clone(clearDrops)
            local goalIndex = use(gateIndex)

            if goalIndex > 0 then
                for gateIndex = 1, goalIndex do
                    local gateDrops = Dependencies.Information.StageDrops:GetDrops({
                        Gamemode = "BossRush",
                        MapName = mapName,
                        ActName = `Gate {gateIndex}`
                    })
                    for index, rewardEntry in gateDrops do
                        if clearDrops[index] == rewardEntry then
                            continue
                        end
                        table.insert(output, rewardEntry)
                    end
                end
                Dependencies.Information:MergeRewardEntries(output)
            end
            return output
        end)
    })
end

export type State = typeof(processor())
return processor
