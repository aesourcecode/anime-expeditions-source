local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel)
}
type Properties = {
    Layout: VirtualMapScroller.Layout,
    [any]: any
}

return function(props: Properties)
    return {
        ItemHeight = 36,
        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
            local scope = innerScope(scope, Fusion, State, Components)
            local layoutItem = scope:KeyOf(props.Layout, index)

            local text = scope:KeyOf(layoutItem, "Text")

            return scope:StyledBlock({
                Size = UDim2.new(1, 0, 0, 36),
                AutomaticSize = Enum.AutomaticSize.None,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                ZIndex = 10000,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16)
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = text,
                        TextSize = 22,
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        TextXAlignment = Enum.TextXAlignment.Left
                    })
                },
                Styling = {
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.DarkerGray,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = UDim.new(1, 6)
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new(0, 1)
                            }
                        }
                    },
                    scope:Stroke({
                        Thickness = 2,
                        Color = Colors.Black,
                        CornerRadius = UDim.new(1, 6),

                        [Children] = {
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new(0, 1)
                            }
                        }
                    })
                }
            })
        end
    }
end
