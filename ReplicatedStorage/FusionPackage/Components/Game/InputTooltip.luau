local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    KeyLabel = require(Package.Components.Labels.Key),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    InputBindingProcessor = require(Package.Components.Processors.InputBinding)
}

type Properties = {
    Inputs: Fusion.UsedAs<{
        [number]: string
    }>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local deviceScale = scope:DeviceScale()

    local _isPlacementAllowed = scope:GetState("PlacementAllowed")

    return scope:Block({
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Top,
        Padding = UDim.new(0, 4),
        Interactable = false,

        [Children] = {
            scope:New "UIScale" {
                Scale = deviceScale
            },
            Inputs = scope:ForPairs(props.Inputs, function(use, scope: typeof(scope), index: number, inputName: string)
                local intro = scope:Intro(15, nil, (index - 1) * 0.05)
                local inputStates = scope:InputBindingProcessor({
                    Input = inputName
                })

                return inputName,
                    scope:New "Frame" {
                        Size = UDim2.fromOffset(0, 36),
                        AutomaticSize = Enum.AutomaticSize.X,
                        BackgroundTransparency = 1,
                        LayoutOrder = index,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = scope:Lerp(UDim.new(0, 48), UDim.new(), intro)
                            },
                            scope:New "UIListLayout" {
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                SortOrder = Enum.SortOrder.LayoutOrder,
                                Padding = UDim.new(0, 4)
                            },
                            scope:KeyLabel({
                                Input = inputName
                            }),
                            scope:StyledBlock({
                                LayoutOrder = 10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 8),
                                        PaddingRight = UDim.new(0, 32),
                                        PaddingTop = UDim.new(0, 6),
                                        PaddingBottom = UDim.new(0, 6)
                                    },
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = inputStates.Input
                                    })
                                },
                                Styling = {
                                    scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundColor3 = Colors.Black,
                                        BackgroundTransparency = 0.5,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = UDim.new(0, 6)
                                            },
                                            scope:New "UIGradient" {
                                                Transparency = NumberSequence.new({
                                                    NumberSequenceKeypoint.new(0, 0),
                                                    NumberSequenceKeypoint.new(0.5, 0),
                                                    NumberSequenceKeypoint.new(1, 1)
                                                })
                                            }
                                        }
                                    }
                                }
                            })
                        }
                    }
            end)
        }
    })
end
