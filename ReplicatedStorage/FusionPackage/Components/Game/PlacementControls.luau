local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Key = require(Package.Components.Labels.Key),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    InputBinding = require(Package.Components.Processors.InputBinding)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local placementState = scope:GetState("PlacementState")
    local isPlacingUnit = scope:IsValid(placementState)

    local preferredInput = scope:PreferredInput()
    local isTouchInput = scope:IsEqual(preferredInput, Enum.PreferredInput.Touch)

    scope
        :Observer(scope:Computed(function(use, scope: typeof(scope))
            if use(isPlacingUnit) and not use(isTouchInput) then
                local deviceScale = scope:DeviceScale()

                local isQuickPlacementAllowed = scope:TKeyOf(placementState, { "IsQuickPlacementAllowed" }, false)
                local displayedInputs = scope:Computed(function(use)
                    local isQuickPlacementAllowed = use(isQuickPlacementAllowed)
                    local output = {
                        "PlaceGameUnit",
                        "RotateUnit",
                        "CancelUnitPlacement"
                    }
                    if isQuickPlacementAllowed then
                        table.insert(output, "QuickPlacement")
                    end
                    return output
                end)

                local content = scope:Block({
                    Size = UDim2.fromOffset(120, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 6),

                    [Children] = {
                        scope:New "UIScale" {
                            Scale = deviceScale
                        },
                        Keys = scope:ForPairs(
                            displayedInputs,
                            function(use, scope: typeof(scope), index: number, input: string)
                                local inputStates = scope:InputBinding(input)
                                local intro = scope:Intro(12, nil, (index - 1) * 0.05)
                                local transparency = scope:Lerp(1, 0, intro)

                                return index,
                                    scope:Computed(function(use, scope: typeof(scope))
                                        if use(inputStates.HasBinding) then
                                            return scope:Block({
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                LayoutOrder = index,

                                                [Children] = {
                                                    scope:New "UIPadding" {
                                                        PaddingLeft = scope:Lerp(UDim.new(0, 24), UDim.new(), intro)
                                                    },
                                                    scope:Key({
                                                        Size = UDim2.fromOffset(32, 32),
                                                        AutomaticSize = Enum.AutomaticSize.X,
                                                        InputStates = inputStates,
                                                        TextSize = 18,
                                                        Transparency = transparency,
                                                        CornerRadius = UDim.new(0, 4),
                                                        ZIndex = 10
                                                    }),
                                                    scope:StyledBlock({
                                                        Size = UDim2.fromOffset(120, 0),
                                                        LayoutOrder = 10,

                                                        Content = {
                                                            scope:New "UIPadding" {
                                                                PaddingTop = UDim.new(0, 6),
                                                                PaddingBottom = UDim.new(0, 6),
                                                                PaddingLeft = UDim.new(0, 12),
                                                                PaddingRight = UDim.new(0, 36)
                                                            },
                                                            scope:StyledTextLabel({
                                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                                Text = inputStates.ShortName,
                                                                TextSize = 18,
                                                                TextTransparency = transparency,
                                                                StrokeTransparency = transparency,
                                                                FontFace = Font.fromName(
                                                                    "Montserrat",
                                                                    Enum.FontWeight.Bold
                                                                )
                                                            })
                                                        },
                                                        Styling = {
                                                            scope:New "Frame" {
                                                                Size = UDim2.fromScale(1, 1),
                                                                BackgroundColor3 = Colors.Black,
                                                                BackgroundTransparency = transparency,

                                                                [Children] = scope:New "UIGradient" {
                                                                    Transparency = NumberSequence.new(0, 1)
                                                                }
                                                            }
                                                        }
                                                    })
                                                }
                                            })
                                        end
                                    end)
                            end
                        )
                    }
                })

                Dependencies.ForcedTooltipHover:set(true)
                Dependencies.ForcedTooltipContent:set(content)

                table.insert(scope, function()
                    if peek(Dependencies.ForcedTooltipContent) == content then
                        Dependencies.ForcedTooltipContent:set(nil)
                        Dependencies.ForcedTooltipHover:set(nil)
                    end
                end)
            end
        end))
        :onChange(function() end)
end
