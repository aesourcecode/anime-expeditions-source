local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local ClientData = require(FusionPackage.ClientData)
local Colors = require(FusionPackage.Colors)
local Dependencies = require(FusionPackage.Dependencies)
local EnemyTargetBounds = require(ReplicatedStorage.Shared.EnemyTargetBounds)
local Fusion = require("@packages/Fusion")
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    Setting = require(FusionPackage.Components.Processors.Setting),
    UnitStatProcessor = require(FusionPackage.Components.Processors.Asset.UnitStats),
    GameRangeIndicator = require(FusionPackage.Components.Game.RangeIndicator.GameUnit),
    RangeIndicator = require(FusionPackage.Components.Game.RangeIndicator)
}

local scope = scoped(Fusion, State, Components)
local selectedUnitModel = scope:Value()
local selectedGameData = scope:KeyOf(Dependencies.GameUnits, selectedUnitModel)
local selectedUnitData = scope:KeyOf(selectedGameData, "UnitData")
local isUnitSelected = scope:IsValid(selectedUnitData)
local isSelectedDisabled = scope:KeyOf(selectedGameData, "HideRangeIndicator")

local hoveringUnitModel = scope:Value()
local hoveringGameData = scope:KeyOf(Dependencies.GameUnits, hoveringUnitModel)
local hoveringUnitData = scope:KeyOf(hoveringGameData, "UnitData")
local isUnitHovered = scope:IsValid(hoveringUnitData)
local isHoveredDisabled = scope:KeyOf(hoveringGameData, "HideRangeIndicator")
local isHoveringSelected = scope:IsEqual(hoveringUnitModel, selectedUnitModel)

local hoveringEnemyView = ClientData.Enemies:View(scope, hoveringUnitModel)
local hoveringEnemyBounds = hoveringEnemyView:Select({
    { "TargetBounds", "Radius" },
    { "TargetBounds", "Height" },
    { "TargetBounds", "ModelOffset" }
}, function(radius, height, modelOffset)
    local definition = { Radius = radius, Height = height, ModelOffset = modelOffset }
    if EnemyTargetBounds.FromReplica({ TargetBounds = definition }, CFrame.identity) then
        return table.freeze(definition)
    end
end)

local hoveringUpgradeStates = scope:GetState("UpgradeBar_HoveringUpgradeStates")
local _isHoveringUpgrade = scope:IsValid(hoveringUpgradeStates)

scope:Hydrate(workspace) {
    [Children] = {
        Selected = scope:Computed(function(use, scope: typeof(scope))
            if use(isUnitSelected) and not use(isSelectedDisabled) then
                return scope:GameRangeIndicator({
                    GameUnit = selectedUnitModel,
                    GameUnitData = selectedGameData
                })
            end
        end),
        Hovering = scope:Computed(function(use, scope: typeof(scope))
            if
                use(isUnitHovered)
                and not use(isHoveredDisabled)
                and not use(isHoveringSelected)
                and not use(Shared.IsFreeCamEnabled)
            then
                return scope:GameRangeIndicator({
                    GameUnit = hoveringUnitModel,
                    GameUnitData = hoveringGameData,
                    Color = Colors.DarkGray
                })
            end
        end),
        HoveringEnemy = scope:Computed(function(use, scope: typeof(scope))
            if use(Shared.IsFreeCamEnabled) then
                return
            end
            local definition = use(hoveringEnemyBounds)
            local enemy = use(hoveringUnitModel)
            if not definition or not enemy or not enemy.PrimaryPart then
                return
            end

            local rootCFrame = scope:PropertyOf(enemy.PrimaryPart, "CFrame")
            local groundCFrame = scope:Computed(function(use)
                local bounds = EnemyTargetBounds.FromReplica({ TargetBounds = definition }, use(rootCFrame), true)
                return CFrame.new(bounds.Center - Vector3.new(0, bounds.Height / 2, 0))
            end)
            return scope:RangeIndicator({
                Range = definition.Radius,
                Parent = enemy,
                GroundCFrame = groundCFrame
            })
        end),
        HoverUpgrade = scope:Computed(function(use, scope: typeof(scope))
            local hoveringUpgradeStates = use(hoveringUpgradeStates)
            if not hoveringUpgradeStates then
                return
            end

            local unitStates = hoveringUpgradeStates.UnitStates or {}
            local gameUnitId = use(unitStates.GameUnitID)
            if not gameUnitId then
                return
            end

            local useNext = hoveringUpgradeStates.UseNext
            local isNextEqual = useNext and scope:IsEqual(unitStates.Range, unitStates.Next.Range)

            return scope:Computed(function(use, scope: typeof(scope))
                if use(isNextEqual) then
                    return
                end

                return scope:RangeIndicator({
                    Range = if useNext then unitStates.Next.Range else unitStates.Range,
                    Parent = scope:KeyOf(Dependencies.GameUnitModels, gameUnitId),
                    Color = Colors.DarkGray
                })
            end)
        end)
    }
}

Nodes.HOOK_NODE_VALUE:InvokeSelf(Nodes.SELECTED_INSTANCE, selectedUnitModel)
Nodes.HOOK_NODE_VALUE:InvokeSelf(Nodes.HOVERING_INSTANCE, hoveringUnitModel)
