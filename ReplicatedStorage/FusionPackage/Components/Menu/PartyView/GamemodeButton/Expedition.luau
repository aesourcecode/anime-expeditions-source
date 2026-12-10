local Package = script:FindFirstAncestor("FusionPackage")
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    MapProcessor = require(Package.Components.Processors.Map),
    GamemodeProcessor = require(Package.Components.Processors.Gamemode)
}

local Runs = Dependencies.Information.Expeditions.Runs

type Properties = {
    Gamemode: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local gamemodeStates = scope:GamemodeProcessor(props)
    local mapStates = scope:MapProcessor({
        MapName = gamemodeStates.CurrentMap,
        Gamemode = props.Gamemode
    })

    -- Expedition run (PlayerData.ExpeditionRun, see Information.Expeditions.Runs)
    local run = scope:KeyOf(Dependencies.PlayerData, "ExpeditionRun")
    local isActive = scope:Computed(function(use)
        local currentRun = use(run)
        return currentRun ~= nil and currentRun.Status == "Active"
    end)
    local stageNode = scope:Computed(function(use)
        local currentRun = use(run)
        if not currentRun or currentRun.Status ~= "Active" then
            return nil
        end
        return Runs:GetStageNode(currentRun)
    end)
    local stageMapStates = scope:MapProcessor({
        MapName = scope:Computed(function(use)
            local node = use(stageNode)
            return node and node.Stage and node.Stage.MapName
        end),
        Gamemode = scope:Computed(function(use)
            local node = use(stageNode)
            return node and node.Stage and node.Stage.Gamemode
        end)
    })

    return {
        Header = scope:Computed(function(use)
            return if use(isActive) then "Current Stage" else "Expedition Map"
        end),
        Title = scope:Computed(function(use)
            local node = use(stageNode)
            if node then
                local portalAsset = node.Stage and node.Stage.PortalAsset
                if portalAsset then
                    local portalInfo = Dependencies.Information:GetAsset(portalAsset)
                    return portalInfo and portalInfo.DisplayName or portalAsset
                end
                return use(stageMapStates.DisplayName) or ""
            end
            return if use(run) then "Choose Your Route" else "New Expedition"
        end),
        Subtitle = scope:Computed(function(use)
            local node = use(stageNode)
            if node then
                local stageInfo = Runs:GetStageInfo(node.Node) or {}
                return `{stageInfo.Name or node.Node} Stage`
            end
            return `Pick {Runs:GetRowCount()} stages to begin`
        end),
        PreviewImage = scope:Computed(function(use)
            return use(stageMapStates.PreviewImage) or use(mapStates.PreviewImage)
        end),

        Labels = {
            [1] = scope:Computed(function(use)
                local currentRun = use(run)
                if currentRun and currentRun.Status == "Active" then
                    local stage = currentRun.Stage or 1
                    local stageCount = currentRun.Path and #currentRun.Path or Runs:GetRowCount()
                    return `Expedition Progress: {Utils.weight(`{stage - 1}/{stageCount}`, "ExtraBold")}`
                end
                return if currentRun then "Route not set yet" else "No active expedition"
            end)
        }
    }
end
