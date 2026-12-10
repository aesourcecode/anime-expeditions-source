local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local PromptWindow = require(Package.Components.Base.Prompt.Window)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    Background = require(Package.Components.Base.Menu.Background),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    PassiveAbilityStats = require(Package.Components.Prompts.UnitPassives.PassiveAbilityStats)
}
type Properties = PromptWindow.Properties & {
    Passives: Fusion.UsedAs<{}>,
    Abilities: Fusion.UsedAs<{}>,
    UnitStates: UnitProcessor.State?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(560, 0),
    Padding = UDim.new(0, 12),
    HideCloseButton = true
}

return function(parentScope: Fusion.Scope, props: Properties)
    local scope = innerScope(parentScope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local unitStates = props.UnitStates or {}
    local passives = props.Passives or unitStates.Passives
    local abilities = props.Abilities or unitStates.Abilities

    scope:PromptWindow(Utils.merge(props, {
        [Children] = {
            props[Children],

            Header = scope:PromptHeader({
                Text = "Passives & Abilities"
            }),
            Content = scope:DarkGrayScrollingFrame({
                Size = UDim2.new(1, 0, 0, 480),
                BackgroundTransparency = 1,

                Content = {
                    scope:PassiveAbilityStats({
                        Passives = passives,
                        Abilities = abilities,
                        UnitStates = props.UnitStates,
                        LayoutOrder = 20,

                        [Children] = {}
                    })
                },

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    }
                }
            }),
            Footer = scope:PromptFooter({
                Content = {
                    Close = scope:PrimaryButton({
                        Size = UDim2.fromOffset(200, 56),
                        Text = "Close",
                        Color = Colors.Gray,
                        TextSize = 22,
                        LayoutOrder = 3,

                        [OnEvent("Activated")] = function()
                            scope:doCleanup()
                        end
                    })
                }
            })
        }
    }))
    return scope
end
