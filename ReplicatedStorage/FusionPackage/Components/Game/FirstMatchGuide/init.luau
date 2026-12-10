local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage.Nodes)
local Shared = require(Package.Shared)
local State = require(Package.State)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    View = require(script.View),
    PlacementMarker = require(script.PlacementMarker)
}

export type Properties = {
    Guide: { [string]: any }
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local guide = props.Guide
    -- The passives panel sits above this overlay, so there is nothing to spotlight.
    if guide.Action == "PassiveInfo" then
        return nil
    end
    local target = scope:GetState("FirstMatchGuideTarget")
    local targetParent = scope:PropertyOf(target, "Parent")

    local stage = scope:Computed(function(use)
        if guide.Action == "Place" then
            return if use(Shared.SelectedHotbarIndex) == guide.SlotIndex then "Place" else "Select"
        end
        -- Unit view lessons: select the unit, then the highlighted button in its view.
        return if use(targetParent) then "Point" else "SelectUnit"
    end)
    local showSpotlight = scope:Computed(function(use)
        return use(stage) == "Select" or use(stage) == "Point"
    end)

    -- Frees the cursor while a target is outlined. Nothing is restored afterwards: a lock
    -- saved here (for example from a held right click) would stick, since the camera only
    -- clears locks it set itself.
    table.insert(
        scope,
        RunService.RenderStepped:Connect(function()
            if peek(showSpotlight) and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
                UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            end
        end)
    )

    if guide.Action == "Place" then
        scope:PlacementMarker({
            Position = guide.Position
        })
    else
        local model = Nodes.GET_UNIT_MODEL_FROM_ID:InvokeSelf(guide.UnitId)
        if model then
            scope:New "Highlight" {
                Adornee = model,
                FillTransparency = 0.8,
                OutlineColor = Colors.LightYellow,
                Parent = model
            }
        end
    end

    return scope:View({
        Guide = guide,
        Stage = stage,
        Target = target
    })
end
