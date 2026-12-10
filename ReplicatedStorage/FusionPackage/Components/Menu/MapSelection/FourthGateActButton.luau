local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Rules = require(ReplicatedStorage.Shared.FourthGateRules)
local State = require(Package.State)

local Components = {
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ActButton = require(Package.Components.Base.PrimaryButton.Act),
    FourthGateProcessor = require(Package.Components.Processors.FourthGate)
}

return function(parentScope: Fusion.Scope, props)
    local scope = Fusion.innerScope(parentScope, Fusion, State, Components)
    local gate = props.FourthGateStates or scope:FourthGateProcessor()

    return scope:Computed(function(use, scope)
        if not use(gate.IsActive) or use(props.MapStates.MapName) ~= Rules.MapName then
            return
        end
        return scope:New "Frame" {
            Name = "FourthGateEntry",
            Size = UDim2.fromOffset(80, 104),
            BackgroundTransparency = 1,
            LayoutOrder = props.LayoutOrder,
            ZIndex = props.ZIndex,
            [Fusion.Children] = scope:ActButton({
                Name = "FourthGateAct",
                Position = UDim2.fromScale(0, 1),
                AnchorPoint = Vector2.new(0, 1),
                Label = scope:Computed(function(use)
                    return `{use(gate.ClearCount)}/{Rules.StageCount}`
                end),
                Content = scope:AssetIcon({
                    Size = UDim2.fromOffset(56, 56),
                    Asset = Rules.Item,
                    HideText = true
                }),
                Gradient = Colors.Gradients.FourthGate,
                Highlighted = true,
                Selected = props.Selected,
                Index = 1,
                LayoutOrder = props.LayoutOrder,
                ZIndex = props.ZIndex,
                [Fusion.OnEvent("Activated")] = function()
                    local route = Rules.GetQueueData(Fusion.peek(gate.Run))
                    if route then
                        props.OnSelect(route)
                    end
                end
            })
        }
    end)
end
