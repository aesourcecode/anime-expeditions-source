local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    GameHitboxIndicator = require(FusionPackage.Components.Game.HitboxIndicator.GameUnit)
}

local scope = scoped(Fusion, State, Components)
local selectedUnitModel = scope:Value()
local currentTargetPosition = scope:Value()

local placedUnitData = scope:KeyOf(Dependencies.GameUnits, selectedUnitModel)
local isIndicatorDisabled = scope:KeyOf(placedUnitData, "HideHitboxIndicator")
local selectedUnitData = scope:KeyOf(placedUnitData, "UnitData")
local isUnitSelected = scope:IsValid(selectedUnitData, "table")

scope:Hydrate(workspace) {
    [Children] = {
        GameUnit = scope:Computed(function(use, scope: typeof(scope))
            if use(isUnitSelected) and not use(isIndicatorDisabled) then
                return scope:GameHitboxIndicator({
                    GameUnit = selectedUnitModel,
                    GameUnitData = placedUnitData,
                    TargetPosition = currentTargetPosition
                })
            end
        end)
    }
}

Nodes.HOOK_NODE_VALUE:InvokeSelf(Nodes.SELECTED_INSTANCE, selectedUnitModel)

Nodes.SELECTED_INSTANCE.Signal:Connect(function(newSelection: Model)
    if newSelection and newSelection:HasTag("Unit") then
        local targetPosition = Nodes.GET_UNIT_TARGET_POSITION:InvokeSelf(newSelection)
        currentTargetPosition:set(targetPosition)
    end
end)
Nodes.UNIT_TARGET_POSITION_CHANGED_CLIENT:Connect(function(replica, unitModel: Model, newPosition: Vector3)
    if unitModel ~= peek(selectedUnitModel) then
        return
    end
    currentTargetPosition:set(newPosition)
end)
