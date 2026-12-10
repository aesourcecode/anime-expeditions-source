local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Block = require(Package.Components.Base.Block)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GrayStrokeBlock = require(Package.Components.Base.StyledBlock.GrayStroke),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GameModifierProcessor = require(Package.Components.Processors.GameModifier),
    GameModifierButton = require(Package.Components.Game.SandboxControls.GameModifierButton)
}

type Properties = Block.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal
}
local persistentData = {
    ForcedHealth = 0,
    ForcedSpeed = 0,
    HealthMultiplier = 1,
    SpeedMultiplier = 1,
    Shield = 0,
    Amount = 1,
    Modifier1 = nil,
    Modifier2 = nil,
    Modifier3 = nil
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local selectedModifier = scope:Value()
    local searchText = scope:Value()
    local isModifierEnabled = scope:IsValid(scope:KeyOf(Dependencies.GameModifiers, selectedModifier))

    local orderedModifiers = scope:Computed(function(use, scope: typeof(scope))
        local GameModifiers = Dependencies.Information.GameModifiers.List
        local output = {}

        for modifierName, modifierInfo in GameModifiers do
            table.insert(output, modifierName)
        end
        table.sort(output)
        return output
    end)
    local searchedModifiers = scope:Computed(function(use, scope: typeof(scope))
        local orderedModifiers = use(orderedModifiers)
        local searchText = use(searchText) or ""
        if searchText == "" then
            return orderedModifiers
        end

        local lowerText = string.lower(searchText)
        local output = {}

        for _, modifierName in orderedModifiers do
            local modifierInfo = Dependencies.Information.GameModifiers.List[modifierName]
            local lowerName = string.lower(modifierInfo.DisplayName)
            if not string.find(lowerName, lowerText) then
                continue
            end

            table.insert(output, modifierName)
        end
        return output
    end)

    selectedModifier:set(peek(searchedModifiers)[1])

    -- Parameters

    -- Styling
    local gradient = props.Gradient

    -- Functions
    local function onToggleModifier()
        local modifierName = peek(selectedModifier)
        Actions.Sandbox_ToggleModifier(modifierName)
    end
    local function onClearModifiers()
        Actions.Sandbox_ClearModifiers()
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Left = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:TextBox({
                                Text = searchText,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    }),
                    Content = scope:DarkGrayScrollingFrame({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticCanvasSize = Enum.AutomaticSize.Y,
                        AutomaticSize = Enum.AutomaticSize.None,
                        BackgroundTransparency = 1,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 12),

                        Wraps = true,

                        Content = {
                            scope:ForPairs(
                                scope:StableKeys(searchedModifiers),
                                function(use, scope: typeof(scope), index: number)
                                    local modifierName = scope:KeyOf(searchedModifiers, index)
                                    local isSelected = scope:IsEqual(selectedModifier, modifierName)
                                    local isEnabled =
                                        scope:IsValid(scope:KeyOf(Dependencies.GameModifiers, modifierName))

                                    local modifierStates = scope:GameModifierProcessor({
                                        Modifier = modifierName
                                    })

                                    return index,
                                        scope:GameModifierButton({
                                            Size = UDim2.new(1 / 3, -24 / 3 - 1, 0, 120),
                                            ModifierStates = modifierStates,
                                            Selected = isSelected,
                                            Enabled = isEnabled,
                                            LayoutOrder = index,

                                            [OnEvent("Activated")] = function()
                                                selectedModifier:set(peek(modifierName))
                                            end
                                        })
                                end
                            )
                        },
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    Footer = scope:Block({
                        Size = UDim2.new(1, 0, 0, 64),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 100,

                        [Children] = {
                            scope:PrimaryButton({
                                Size = UDim2.fromScale(0, 1),
                                Text = "Clear All Modifiers",
                                TextSize = 24,
                                Gradient = Colors.Gradients.Grey,

                                [OnEvent("Activated")] = onClearModifiers,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Custom,
                                    GrowRatio = 3
                                }
                            }),
                            scope:PrimaryButton({
                                Size = UDim2.fromScale(0, 1),
                                Text = scope:Switch(isModifierEnabled)({
                                    [false] = "Enable Modifier",
                                    [true] = "Disable Modifier"
                                }),
                                TextSize = 24,
                                Gradient = scope:Switch(isModifierEnabled)({
                                    [false] = Colors.Gradients.Green,
                                    [true] = Colors.Gradients.Red
                                }),
                                LayoutOrder = 10,

                                [OnEvent("Activated")] = onToggleModifier,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Custom,
                                    GrowRatio = 7
                                }
                            })
                        }
                    })
                }
            })
        }
    }))
end
