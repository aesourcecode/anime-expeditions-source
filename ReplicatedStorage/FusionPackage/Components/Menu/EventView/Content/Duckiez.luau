-- Duckiez (5.0 Creator Spotlight) event page content, in Layouts.CreatorSpotlight's
-- Content slot. Quest tiers use the Beginner's Path quest buttons; the mute row is the
-- real Settings row.
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    Block = require(Package.Components.Base.Block),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Bar = require(Package.Components.Base.Bar),
    QuestButton = require(Package.Components.Menu.Quests.StandaloneButton),
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    SettingProcessor = require(Package.Components.Processors.Setting),
    Setting = require(Package.Components.Menu.Settings.Setting)
}

type Properties = {
    EventStates: EventProcessor.State,
    [any]: any
}

const QUEST_CATEGORY = "CreatorSpotlight"
const TIER_COUNT = 4
const MUTE_SETTING = "MuteDuckQuacks"

local function countDucks(playerData: any): number
    local eventData = playerData and playerData.EventData or {}
    local spotlightData = eventData.CreatorSpotlight or {}
    local total = 0
    for _, found in spotlightData.Duckiez or {} do
        total += #found
    end
    return total
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- States
    local duckInfo = Dependencies.Information.Events.CreatorSpotlight.Duckiez or {}
    local goal = duckInfo.Goal or 60
    local ducks = scope:Computed(function(use)
        return countDucks(use(Dependencies.PlayerData))
    end)
    local muteStates = scope:SettingProcessor(MUTE_SETTING)

    -- Styling
    local gradient = eventStates.Gradient

    return scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Padding = UDim.new(0, 12),

        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill
            },
            Progress = scope:BlackBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Gradient = gradient,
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
                                TextGradient = gradient,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use)
                                    return `{use(ducks)} / {goal}`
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
                            return math.clamp(use(ducks) / goal, 0, 1)
                        end),
                        Divisions = TIER_COUNT,
                        Gradient = gradient,
                        IdleShine = false,
                        LayoutOrder = 20
                    })
                }
            }),
            Quests = scope:StyledVirtualScroller({
                Size = UDim2.fromScale(1, 0),
                ItemCount = TIER_COUNT,
                ItemHeight = 120,
                ItemPadding = 12,
                Gradient = gradient,
                LayoutOrder = 10,

                PaddingTop = UDim.new(0, 16),
                PaddingBottom = UDim.new(0, 16),
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16),

                RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                    local questStates = scope:QuestDataProcessor({
                        Category = QUEST_CATEGORY,
                        Quest = scope:Output(string.format, "Duckiez%i", index)
                    })
                    return scope:QuestButton({
                        QuestStates = questStates,
                        Gradient = gradient
                    })
                end,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            Mute = scope:Setting({
                Size = UDim2.new(1, 0, 0, 80),
                SettingStates = muteStates,
                Gradient = gradient,
                LayoutOrder = 20,

                OnChange = function(value: boolean)
                    Actions.ChangeSetting(MUTE_SETTING, value)
                end
            })
        }
    })
end
