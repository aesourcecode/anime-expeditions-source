local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = StyledBlock.Properties & {
    Name: Fusion.UsedAs<string>?,
    Description: Fusion.UsedAs<string>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 80),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12),
    CornerRadius = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local hasDescription = scope:IsValid(props.Description)

    return scope:StyledBlock(Utils.merge(props, {
        Name = "",
        Content = {
            props.Content,

            Left = scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 0),
                LayoutOrder = -10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16)
                    },
                    Name = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = props.Name,
                        TextSize = 22,
                        TextTransparency = 0.15,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true
                    }),
                    Description = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasDescription) then
                            return scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = props.Description,
                                TextSize = 18,
                                TextTransparency = 0.5,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                TextWrapped = true,
                                LayoutOrder = 10
                            })
                        end
                    end)
                }
            })
        },
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0,
                BackgroundColor3 = Colors.DarkerGray,

                [Children] = scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            }
        }
    }))
end
