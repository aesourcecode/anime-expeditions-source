local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = {
    OnExit: () -> (),
    OnPrevious: () -> (),
    OnNext: () -> (),
    SelectedIndex: Fusion.UsedAs<number>,
    SpectatorModes: Fusion.UsedAs<{ string }>,
    [any]: any
}
local DefaultProperties = {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local selectedMode = scope:KeyOf(props.SpectatorModes, props.SelectedIndex)

    -- Styling
    local _intro = scope:Intro(12)
    local deviceScale = scope:DeviceScale()

    return scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        Padding = scope:Lerp(UDim.new(), UDim.new(0, 16), deviceScale),
        Parent = props.Parent,

        [Children] = {
            scope:New "UIPadding" {
                PaddingBottom = scope:Lerp(UDim.new(), UDim.new(0, 32), deviceScale)
            },
            scope:Block({
                Size = UDim2.new(1, 0, 0, 56),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 16),

                [Children] = {
                    scope:New "UIScale" {
                        Scale = deviceScale
                    },
                    scope:PrimaryButton({
                        Size = UDim2.fromScale(1, 1),
                        Icon = Images.Icons_26px.RightArrow,
                        Gradient = Colors.Gradients.Grey,
                        IconMirrorXAxis = true,

                        [OnEvent("Activated")] = props.OnPrevious,

                        [Children] = scope:New "UIAspectRatioConstraint" {
                            AspectRatio = 1.5
                        }
                    }),

                    scope:BlackBlock({
                        Size = UDim2.new(0, 320, 1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        LayoutOrder = 10,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 16),
                                PaddingRight = UDim.new(0, 16)
                            },
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = selectedMode,
                                TextSize = 28,
                                TextWrapped = true
                            })
                        },
                        Overlay = scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Position = UDim2.fromScale(0, 0),
                            AnchorPoint = Vector2.new(0, 0.5),
                            Text = "Spectate Mode",
                            TextSize = 20,
                            TextTransparency = 0.25,
                            TextWrapped = true,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                        })
                    }),

                    scope:PrimaryButton({
                        Size = UDim2.fromScale(1, 1),
                        Icon = Images.Icons_26px.RightArrow,
                        Gradient = Colors.Gradients.Grey,
                        LayoutOrder = 20,

                        [OnEvent("Activated")] = props.OnNext,

                        [Children] = scope:New "UIAspectRatioConstraint" {
                            AspectRatio = 1.5
                        }
                    })
                }
            }),
            scope:Block({
                Size = UDim2.new(1, 0, 0, 64),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, 16),

                [Children] = {
                    scope:New "UIScale" {
                        Scale = deviceScale
                    },
                    scope:PrimaryButton({
                        Size = UDim2.new(0, 240, 1, 0),
                        Text = "Stop Spectating",
                        TextSize = 24,
                        Gradient = Colors.Gradients.Red,
                        IconMirrorXAxis = true,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = props.OnExit
                    })
                }
            })
        }
    })
end
