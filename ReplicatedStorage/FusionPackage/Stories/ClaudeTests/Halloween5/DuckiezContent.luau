-- Duckiez event page content (5.0 preview). Sits in EventView.Layouts.CreatorSpotlight's
-- Content slot. Quest tiers use the Beginner's Path quest buttons; the mute row is the
-- normal Settings toggle row.
local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Mock = require(script.Parent.Mock)
local Components = {
    Block = require(Package.Components.Base.Block),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Bar = require(Package.Components.Base.Bar),
    QuestButton = require(Package.Components.Menu.Quests.StandaloneButton),
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    Setting = require(Package.Components.Menu.Settings.Setting)
}

type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence>,
    Ducks: Fusion.UsedAs<number>,
    ClaimedTiers: { [number]: boolean },
    Muted: Fusion.Value<boolean>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local muteStates = {
        Name = "Mute Duck Quacks",
        Description = "Hidden duckies quack when you're close. Turn this on to silence them.",
        InputType = "Toggle",
        Value = props.Muted
    }

    return scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Padding = UDim.new(0, 12),

        [Children] = {
            Progress = scope:BlackBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Gradient = props.Gradient,
                Padding = UDim.new(0, 8),

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 20),
                        PaddingLeft = UDim.new(0, 20),
                        PaddingRight = UDim.new(0, 20)
                    },
                    Header = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,

                        [Children] = {
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Duckiez Found",
                                TextSize = 28,
                                TextGradient = props.Gradient,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use)
                                    return `{use(props.Ducks)} / {Mock.DuckTotal}`
                                end),
                                TextSize = 28,
                                TextXAlignment = Enum.TextXAlignment.Right,
                                LayoutOrder = 10
                            })
                        }
                    }),
                    Hint = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "5 rubber duckies hide on every Story, Raid, Boss Rush and Rift map.",
                        TextSize = 20,
                        TextTransparency = 0.25,
                        TextWrapped = true,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                        LayoutOrder = 10
                    }),
                    Bar = scope:Bar({
                        Size = UDim2.new(1, 0, 0, 12),
                        Progress = scope:Computed(function(use)
                            return use(props.Ducks) / Mock.DuckTotal
                        end),
                        Divisions = #Mock.DuckTiers,
                        Gradient = props.Gradient,
                        IdleShine = false,
                        LayoutOrder = 20
                    })
                }
            }),
            Quests = scope:StyledVirtualScroller({
                Size = UDim2.fromScale(1, 0),
                ItemCount = #Mock.DuckTiers,
                ItemHeight = 120,
                ItemPadding = 12,
                Gradient = props.Gradient,
                LayoutOrder = 10,

                PaddingTop = UDim.new(0, 16),
                PaddingBottom = UDim.new(0, 16),
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16),

                RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                    local questStates = scope:QuestDataProcessor({
                        Category = "CreatorSpotlight",
                        Quest = scope:Output(string.format, "Duckiez%i", index),
                        Info = scope:Output(Mock.DuckQuestInfo, index),
                        Data = scope:Computed(function(use)
                            local index = use(index)
                            return Mock.DuckQuestData(index, use(props.Ducks), props.ClaimedTiers[index])
                        end)
                    })
                    return scope:QuestButton({
                        QuestStates = questStates,
                        Gradient = props.Gradient,
                        OnClaim = function() end,
                        OnPin = function() end
                    })
                end,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            Mute = scope:Setting({
                Size = UDim2.new(1, 0, 0, 80),
                SettingStates = muteStates,
                Gradient = props.Gradient,
                LayoutOrder = 20,

                OnChange = function(value: boolean)
                    props.Muted:set(value)
                end
            })
        }
    })
end
