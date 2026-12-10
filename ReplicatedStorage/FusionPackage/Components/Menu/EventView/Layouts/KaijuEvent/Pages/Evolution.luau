local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local UI = require(script.Parent.Parent.UI)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    RequirementProcessor = require(Package.Components.Processors.Requirements),
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    RequirementScroller = require(Package.Components.Base.VirtualScroller.Requirements),
    StandaloneButton = require(Package.Components.Menu.Quests.StandaloneButton)
}

export type Properties = {
    Data: any,
    Gradient: Fusion.UsedAs<ColorSequence>,
    UIScale: Fusion.UsedAs<number>,
    Preview: boolean?,
    Request: (string, (() -> ())?) -> ()
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, UI, Components)

    -- Recipe and automatically awarded stone quest
    local data = props.Data
    local requirements = data.EvolutionRequirementStates
        or scope:RequirementProcessor({
            Requirements = data.EvolutionRequirements,
            Locked = true,
            Equipped = true
        })
    local stoneQuest = data.StoneQuestStates
        or scope:QuestDataProcessor({
            Category = "IneptStone",
            Quest = "Charge"
        })

    -- Callbacks
    local function viewStoneQuest()
        props.Request("PromptEventQuests", function()
            Actions.PromptEventQuests({ "IneptStone" })
        end)
    end
    local function openEvolution()
        props.Request("ToggleMenu:Evolve", function()
            Actions.ToggleMenu("Evolve", true)
        end)
    end

    return scope:New "Frame" {
        Name = "Evolution",
        Size = UDim2.fromOffset(1280, 700),
        BackgroundTransparency = 1,

        [Children] = {
            Inputs = scope:Block({
                Size = UDim2.fromOffset(704, 670),
                Position = UDim2.fromOffset(32, 18),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 16),

                [Children] = {
                    Brothers = scope:New "Frame" {
                        Size = UDim2.new(1, 0, 0, 326),
                        BackgroundTransparency = 1,

                        [Children] = {
                            Edward = scope:UnitPreview({
                                Asset = data.Edward,
                                Size = UDim2.fromOffset(332, 326),
                                Rotation = math.rad(8)
                            }),
                            Combine = scope:Icon_26px({
                                Icon = Images.Icons_26px.Add,
                                Position = UDim2.fromScale(0.5, 0.55),
                                AnchorPoint = Vector2.new(0.5, 0.5)
                            }),
                            Alphonse = scope:UnitPreview({
                                Asset = data.Alphonse,
                                Size = UDim2.fromOffset(332, 326),
                                Position = UDim2.fromOffset(372, 0),
                                Rotation = math.rad(-8)
                            })
                        }
                    },
                    Requirements = scope:Tray({
                        Name = "EvolutionRequirements",
                        Size = UDim2.new(1, 0, 0, 172),
                        Neutral = true,
                        LayoutOrder = 10,
                        Content = scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Padding = UDim.new(0, 4),

                            [Children] = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 16),
                                    PaddingRight = UDim.new(0, 16),
                                    PaddingTop = UDim.new(0, 12),
                                    PaddingBottom = UDim.new(0, 8)
                                },
                                scope:Copy({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = scope:Computed(function(use)
                                        return `Required Items ({use(requirements.RequirementsMet) or 0}/{use(
                                            requirements.RequirementCount
                                        ) or 0})`
                                    end),
                                    TextSize = 20,
                                    Body = true,
                                    Weight = Enum.FontWeight.Bold
                                }),
                                scope:RequirementScroller({
                                    Size = UDim2.new(1, 0, 0, 124),
                                    Requirements = data.EvolutionRequirements,
                                    RequirementStates = requirements,
                                    Amount = 1,
                                    ScrollingDirection = Enum.ScrollingDirection.X,
                                    ItemHeight = 88,
                                    SlotSize = 100,
                                    ItemPadding = 16,
                                    UIScale = props.UIScale,
                                    ScrollBarThickness = 5,
                                    ScrollBarImageColor3 = scope:KeyOf(props.Gradient, "Keypoints", 1, "Value"),
                                    LayoutOrder = 10,

                                    [Children] = scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 8),
                                        PaddingRight = UDim.new(0, 8),
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingBottom = UDim.new(0, 12)
                                    }
                                })
                            }
                        })
                    }),
                    StoneQuest = scope:New "Frame" {
                        Name = "StoneQuest",
                        Size = UDim2.new(1, 0, 0, 140),
                        BackgroundTransparency = 1,
                        LayoutOrder = 20,

                        [Children] = {
                            NativeQuest = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 1,
                                Interactable = not props.Preview,

                                [Children] = scope:StandaloneButton({
                                    QuestStates = stoneQuest,
                                    Gradient = props.Gradient,
                                    Navigation = false,
                                    ClaimDisabled = true,
                                    OnClaim = viewStoneQuest
                                })
                            },
                            PreviewAction = if props.Preview
                                then scope:New "TextButton" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 1,
                                    Text = "",
                                    ZIndex = 20,

                                    [OnEvent("Activated")] = viewStoneQuest
                                }
                                else nil
                        }
                    }
                }
            }),
            Direction = scope:Icon_26px({
                Icon = Images.Icons_26px.RightArrow,
                Size = UDim2.fromOffset(40, 40),
                Position = UDim2.fromOffset(768, 194),
                AnchorPoint = Vector2.new(0.5, 0.5),

                [Children] = scope:New "UIGradient" { Color = props.Gradient }
            }),
            Result = scope:Block({
                Size = UDim2.fromOffset(448, 670),
                Position = UDim2.fromOffset(800, 18),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 16),

                [Children] = {
                    scope:UnitPreview({
                        Name = "EvolutionResult",
                        Asset = data.Result,
                        Size = UDim2.new(1, 0, 0, 598),
                        Rotation = math.rad(-8)
                    }),
                    scope:Action({
                        Name = "OpenEvolution",
                        TextSize = 24,
                        Size = UDim2.new(1, 0, 0, 56),
                        Text = "Open Evolution",
                        Gradient = Colors.Gradients.Green,
                        LayoutOrder = 10,
                        OnActivated = openEvolution
                    })
                }
            })
        }
    }
end
