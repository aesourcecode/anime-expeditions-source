local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    StyledBlock = require(Package.Components.Base.StyledBlock)
}

type Properties = StyledBlock.Properties & {}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(0, 44),
    AutomaticSize = Enum.AutomaticSize.X,
    BackgroundTransparency = 0.08,
    BackgroundColor3 = Colors.RobloxBlack,
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 2),
    CornerRadius = UDim.new(1, 0)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States

    -- Styling

    return scope:StyledBlock(Utils.merge(props, {
        BackgroundTransparency = 1,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 4),
                PaddingBottom = UDim.new(0, 4),
                PaddingLeft = UDim.new(0, 4),
                PaddingRight = UDim.new(0, 4)
            },
            props.Content
        },
        Styling = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = props.BackgroundColor3,
                BackgroundTransparency = props.BackgroundTransparency,

                [Children] = scope:New "UICorner" {
                    CornerRadius = UDim.new(1, 0)
                }
            }
        }
    }))
end
