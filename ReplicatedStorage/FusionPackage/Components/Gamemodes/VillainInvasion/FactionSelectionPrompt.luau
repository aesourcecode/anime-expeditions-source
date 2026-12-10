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

local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Prompt = require(Package.Components.Base.Prompt),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    EventProcessor = require(Package.Components.Processors.Event),
    FactionSelection = require(Package.Components.Menu.EventView.Layouts.VillainInvasion.FactionSelection),
    EventBackground = require(Package.Components.Menu.EventView.Layouts.VillainInvasion.Background),
    ViewportBackground = require(Package.Components.Menu.EventView.Backgrounds.VillainInvasion)
}

type Properties = Prompt.Properties & {}
local DefaultProperties: Properties = {
    BackgroundTransparency = 1,
    SinkInput = true
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    promptScope:Prompt(Utils.merge(props, {
        Constructor = function(scope: Fusion.Scope)
            local scope = scope:innerScope(Fusion, State, Components)

            -- States
            local selectedFactions = scope:KeyOf(Dependencies.GameState, "Parameters", "Factions")
            local eventStates = scope:EventProcessor({
                EventId = "VillainInvasion"
            })

            -- Styling
            local intro = scope:Intro(6)

            -- Functions
            local function onSelectFaction(faction: string)
                Actions.VillainInvasion_SelectFaction(faction)
            end

            return scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,

                [Children] = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 64),

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 64),
                            PaddingBottom = UDim.new(0, 48),
                            PaddingLeft = UDim.new(0, 48),
                            PaddingRight = UDim.new(0, 48)
                        },
                        Header = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,

                            [Children] = {
                                scope:New "UIPadding" {
                                    PaddingTop = scope:Lerp(UDim.new(0, 160), UDim.new(), intro)
                                },
                                scope:GlowTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = "Villain Factions",
                                    TextSize = 80,
                                    TextGradient = eventStates.Gradient,
                                    GradientRotation = 90,
                                    FontFace = Font.fromId(12187372175)
                                }),
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = "Activate factions to increase both difficulty and rewards!\n"
                                        .. "Each faction opens up a new path, spawning different enemies!",
                                    TextSize = 24,
                                    TextTransparency = 0.25,
                                    TextWrapped = true,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                })
                            }
                        }),
                        Content = scope:Block({
                            Size = UDim2.fromOffset(1080, 0),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 12),
                            LayoutOrder = 10,

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                scope:New "UIPadding" {
                                    PaddingTop = scope:Lerp(UDim.new(0, 160), UDim.new(), intro)
                                },
                                scope:FactionSelection({
                                    SelectedFactions = selectedFactions,
                                    EventStates = eventStates,

                                    OnSelection = onSelectFaction
                                })
                            }
                        }),
                        Footer = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 12),
                            LayoutOrder = 10,

                            [Children] = {
                                scope:PrimaryButton({
                                    Size = UDim2.fromOffset(280, 72),
                                    Text = "Close",
                                    TextSize = 24,
                                    Gradient = Colors.Gradients.Grey,

                                    [OnEvent("Activated")] = function()
                                        promptScope:doCleanup()
                                    end
                                })
                            }
                        })
                    },
                    Styling = {
                        scope:EventBackground({
                            EventStates = eventStates,
                            Intro = intro
                        }),
                        scope:ViewportBackground(Utils.merge(props, {
                            EventStates = eventStates,
                            Scale = 1,
                            PaddingLeft = UDim.new(),
                            ZIndex = -100
                        }))
                    },
                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:New "UIScale" {
                            Scale = scope:DeviceScale()
                        }
                    }
                })
            })
        end
    }))
    return promptScope
end
