local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledFrame = require(Package.Components.Menu.Guild.Frame)
}

type Properties = {
    Value: Fusion.UsedAs<number>?,
    MaxValue: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:StyledBlock({
        Size = UDim2.fromOffset(0, 32),
        AutomaticSize = Enum.AutomaticSize.X,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        LayoutOrder = props.LayoutOrder,

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local value = use(props.Value) or 0
                    local maxValue = use(props.MaxValue) or 0
                    return `{value}/{maxValue} Members`
                end),
                TextSize = 20,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            })
        },
        Styling = scope:StyledFrame({})
    })
end
