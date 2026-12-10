local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local UnitCosmeticProcessor = require(Package.Components.Processors.Asset.UnitCosmetics)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    PlayerLabel = require(Package.Components.Labels.PlayerLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitCosmeticProcessor = require(Package.Components.Processors.Asset.UnitCosmetics),
    Background = require(Package.Components.Prompts.Styling.Background),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer)
}

type Properties = {
    CosmeticStates: UnitCosmeticProcessor.State?,
    UnitStates: UnitProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,

    OnToggle: (cosmeticType: string, newValue: boolean) -> (),
    StackOrder: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local unitStates = props.UnitStates
    local cosmeticStates = props.CosmeticStates or scope:UnitCosmeticProcessor(unitStates)

    -- Styling
    local _intro = scope:Intro(12)

    scope:PromptWindow({
        Size = UDim2.fromOffset(360, 0),
        Gradient = props.Gradient,
        HideCloseButton = true,
        StackOrder = props.StackOrder,

        [Children] = {
            Header = scope:PromptHeader({
                Text = "Player Cosmetics",
                Icon = Images.Icons_26px.Sparkle
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:ForPairs(
                        { "All", "VFX", "Model", "Animation" },
                        function(use, scope: typeof(scope), index: number, cosmeticType: string)
                            local typeStates = cosmeticStates[cosmeticType]

                            return index,
                                scope:PrimaryButton({
                                    Size = UDim2.new(1, 0, 0, 56),
                                    Text = cosmeticType,
                                    TextSize = 22,
                                    Gradient = scope:Switch(typeStates.Equipped)({
                                        [true] = Colors.Gradients.Green
                                    }),
                                    Color = scope:Switch(typeStates.Equipped)({
                                        Default = Colors.Gray
                                    }),
                                    Disabled = scope:Not(typeStates.Available),
                                    LayoutOrder = index,

                                    [Keys.Tooltip] = scope:Switch(typeStates.Available)({
                                        [false] = "Unavailable"
                                    }),

                                    [OnEvent("Activated")] = function()
                                        props.OnToggle(cosmeticType, not peek(typeStates.Equipped))
                                    end
                                })
                        end
                    )
                }
            }),
            Footer = scope:PromptFooter({
                Content = {
                    Close = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 56),
                        Text = "Close",
                        Color = Colors.Gray,
                        TextSize = 22,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = function()
                            scope:doCleanup()
                        end
                    })
                }
            })
        }
    })
    return scope
end
