local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    KeyLabel = require(Package.Components.Labels.Key),
    DarkTag = require(Package.Components.Labels.DarkTag)
}
export type Properties = StyledBlock.Properties & {
    Inputs: Fusion.UsedAs<{
        [string]: StyledTextLabel.Properties & {
            TagText: Fusion.UsedAs<string>?
        }
    }>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundColor3 = Colors.Black,
    BackgroundTransparency = 0,
    CornerRadius = Constants.CornerRadius.Tooltip,
    Padding = UDim.new(0, 4),
    LayoutOrder = 100
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:StyledBlock(Utils.merge(props, {
        BackgroundTransparency = 1,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 6),
                PaddingBottom = UDim.new(0, 6),
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8)
            },
            scope:ForPairs(scope:StableKeys(props.Inputs), function(use, scope: typeof(scope), inputName: number)
                local textProps = scope:KeyOf(props.Inputs, inputName)
                local isValid = scope:IsValid(textProps, "table")

                return inputName,
                    scope:Computed(function(use, scope: typeof(scope))
                        if use(isValid) then
                            local tagText = scope:KeyOf(textProps, "TagText")
                            local hasTag = scope:IsValid(tagText)

                            return scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 8),

                                [Children] = {
                                    scope:KeyLabel({
                                        Size = UDim2.fromOffset(28, 28),
                                        Icon = scope:Switch(inputName)(Images.InputIcons)
                                    }),
                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                        local textProps = use(textProps) or {}
                                        local isDisabled = textProps.Disabled

                                        return scope:DarkGrayBlock({
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            CornerRadius = UDim.new(0, 4),
                                            LayoutOrder = 10,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 6),
                                                    PaddingBottom = UDim.new(0, 6),
                                                    PaddingLeft = UDim.new(0, 12),
                                                    PaddingRight = UDim.new(0, 12)
                                                },
                                                scope:StyledTextLabel(Utils.merge({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    TextSize = 18,
                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                    TextWrapped = true,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                    TextTransparency = scope:Switch(isDisabled)({
                                                        Default = 0,
                                                        [true] = 0.5
                                                    })
                                                }, textProps))
                                            },
                                            [Children] = scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            }
                                        })
                                    end),
                                    Tag = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasTag) then
                                            return scope:DarkTag({
                                                Text = tagText,
                                                TextSize = 18,
                                                TextGradient = scope:KeyOf(textProps, "Gradient"),
                                                Gradient = scope:KeyOf(textProps, "Gradient"),
                                                HorizontalPadding = UDim.new(0, 12),
                                                VerticalPadding = UDim.new(0, 6),
                                                LayoutOrder = 20
                                            })
                                        end
                                    end)
                                }
                            })
                        end
                    end)
            end)
        },
        Styling = scope:RoundFrame({
            BackgroundColor3 = props.BackgroundColor3,
            BackgroundTransparency = props.BackgroundTransparency,
            CornerRadius = props.CornerRadius,
            CornerPosition = Vector2.new(0.5, 1)
        }),

        Overlay = {
            props.Overlay,

            scope:New "Frame" {
                Size = UDim2.new(1, 0, 0, 2),
                BackgroundColor3 = props.BackgroundColor3,
                BackgroundTransparency = props.BackgroundTransparency
            }
        }
    }))
end
