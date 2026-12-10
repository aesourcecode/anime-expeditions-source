local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local FooterInputs = require(Package.Components.Tooltips.Styling.Footer.Inputs)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    FooterInputs = require(Package.Components.Tooltips.Styling.Footer.Inputs)
}

export type Properties = StyledBlock.Properties & FooterInputs.Properties & {
    ShowObtainments: Fusion.UsedAs<boolean>?,
    PaddingBottom: Fusion.UsedAs<UDim>?
}
local DefaultProperties = {
    Size = UDim2.new(1, 0, 0, 32),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundColor3 = Colors.Black,
    BackgroundTransparency = 0,
    CornerRadius = Constants.CornerRadius.Tooltip,
    PaddingBottom = UDim.new(0, 4),
    LayoutOrder = 100
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local inputs = scope:Computed(function(use, scope: typeof(scope))
        local showObtainments = use(props.ShowObtainments)
        local output = use(props.Inputs) or {}

        if showObtainments then
            output.MouseLeftButton = { Text = "View Obtainment Methods" }
        end
        return output
    end)
    local hasContent = scope:Computed(function(use, scope: typeof(scope))
        local content = use(props.Content) or {}

        if typeof(content) == "Instance" then
            return true
        end
        for _, child in content do
            local child = use(child)
            if child then
                return true
            end
        end
        return false
    end)
    local hasInputs = scope:IsFilled(inputs)
    local isVisible = scope:Or(hasContent, hasInputs)

    return scope:Computed(function(use, scope: typeof(scope))
        if use(isVisible) then
            return scope:StyledBlock(Utils.merge(props, {
                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 2)
                    },
                    InnerContent = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasContent) then
                            return scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 8),

                                [Children] = {
                                    props.Content,

                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 8),
                                        PaddingRight = UDim.new(0, 8),
                                        PaddingTop = UDim.new(0, 6),
                                        PaddingBottom = UDim.new(0, 8)
                                    }
                                }
                            })
                        end
                    end),
                    Inputs = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasInputs) then
                            return scope:FooterInputs({
                                Inputs = inputs,
                                BackgroundColor3 = scope:Switch(props.BackgroundColor3)({
                                    [Colors.Black] = Colors.DarkerGray,
                                    Default = Colors.Black
                                }),
                                BackgroundTransparency = scope:Switch(hasContent)({
                                    [false] = 1,
                                    [true] = 0.35
                                }),
                                CornerRadius = props.CornerRadius,
                                LayoutOrder = 100
                            })
                        end
                    end)
                },
                Styling = {
                    props.Styling,

                    scope:RoundFrame({
                        BackgroundColor3 = props.BackgroundColor3,
                        BackgroundTransparency = props.BackgroundTransparency,
                        CornerRadius = props.CornerRadius,
                        CornerPosition = Vector2.new(0.5, 1)
                    })
                },
                Overlay = {
                    props.Overlay,

                    Stroke = scope:New "Frame" {
                        Size = UDim2.new(1, 0, 0, 2),
                        AnchorPoint = Vector2.yAxis,
                        BackgroundColor3 = Colors.White,
                        BackgroundTransparency = 0.95
                    }
                }
            }))
        end
        return scope:New "Frame" {
            Size = scope:Computed(function(use, scope: typeof(scope))
                local paddingBottom = use(props.PaddingBottom) or UDim.new()
                return UDim2.new(1, 0, paddingBottom.Scale, paddingBottom.Offset)
            end),
            BackgroundTransparency = 1,
            LayoutOrder = props.LayoutOrder
        }
    end)
end
