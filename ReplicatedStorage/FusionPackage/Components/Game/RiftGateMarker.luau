local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Bar = require(Package.Components.Base.Bar)
}

export type Properties = {
    PathIndex: number,
    GateNumber: number?,
    IsSealing: boolean,
    Remaining: Fusion.UsedAs<number>?,
    Progress: Fusion.UsedAs<number>?,
    Parent: Instance?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Gate state
    local isSealing = props.IsSealing
    local status = scope:Computed(function(use)
        if not isSealing then
            return "Move Unit Here"
        end
        local seconds = math.ceil(use(props.Remaining) or 0)
        return if seconds > 0 then `Sealing • {seconds}s` else "Finishing..."
    end)
    local showTimer = scope:Computed(function(use)
        return isSealing or (use(props.Remaining) or 0) > 0
    end)

    return scope:ThemedBlock({
        Name = "RiftGateMarker",
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0.04, 0),
        Theme = "DarkGray",
        CornerRadius = UDim.new(0.08, 0),
        BackgroundTransparency = 0.1,
        Interactable = false,
        Parent = props.Parent,

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0.07, 0),
                PaddingRight = UDim.new(0.07, 0),
                PaddingTop = UDim.new(0.1, 0),
                PaddingBottom = UDim.new(0.1, 0)
            },
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0.36),
                Text = `Gate {props.GateNumber or math.max(1, props.PathIndex - 1)}`,
                TextScaled = true,
                TextWrapped = true,
                StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
                StrokeThickness = 0.05,
                TextGradient = Colors.Gradients.Orange,
                LayoutOrder = 10
            }),
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0.3),
                Text = status,
                TextScaled = true,
                TextWrapped = true,
                StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
                StrokeThickness = 0.05,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                LayoutOrder = 20
            }),
            scope:Computed(function(use, scope)
                if not use(showTimer) then
                    return nil
                end
                return scope:Bar({
                    Size = UDim2.fromScale(1, 0.12),
                    Progress = props.Progress or 0,
                    Gradient = Colors.Gradients.Orange,
                    Divisions = 0,
                    IdleShine = false,
                    ShineOnProgress = false,
                    LayoutOrder = 30
                })
            end)
        }
    })
end
