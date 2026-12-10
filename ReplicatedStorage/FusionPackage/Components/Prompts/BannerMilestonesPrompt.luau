local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Types = require(Package.Types)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local BannerProcessor = require(Package.Components.Processors.Banner)
local PromptWindow = require(Package.Components.Base.Prompt.Window)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ButtonBase = require(Package.Components.Base.Button),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    MilestoneRewards = require(Package.Components.Base.ScrollingFrame.MilestoneRewards),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    AssetCount = require(Package.Components.Processors.Asset.AssetCount),
    AssetSearcher = require(Package.Components.Processors.Searchers.Assets)
}

type Properties = {
    BannerStates: BannerProcessor.State,
    Milestones: Fusion.UsedAs<{
        [number]: {
            [number]: { Types.RewardEntry }
        }
    }>,
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope
    promptScope = PromptWindow(scope, {
        Size = UDim2.fromOffset(1120, 800),
        AutomaticSize = Enum.AutomaticSize.None,
        Gradient = props.Gradient,
        Padding = UDim.new(0, 12),
        StackOrder = props.StackOrder,
        HideCloseButton = true,

        ContentConstructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            -- States
            local bannerStates = props.BannerStates
            local milestoneIndex =
                scope:TKeyOf(Dependencies.PlayerData, { "BannerData", bannerStates.Banner, "MilestoneIndex" }, 1)
            local claimedMilestones =
                scope:TKeyOf(Dependencies.PlayerData, { "BannerData", bannerStates.Banner, "ClaimedMilestones" }, 0)
            local milestoneProgress =
                scope:TKeyOf(Dependencies.PlayerData, { "BannerData", bannerStates.Banner, "SummonCount" }, 0)

            -- Styling
            local _intro = scope:Intro(12)
            local gradient = props.Gradient

            -- Functions

            return {
                Header = scope:PromptHeader({
                    Text = "Milestone Rewards",
                    Icon = Images.Icons_26px.Gift
                }),
                Content = scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Padding = UDim.new(0, 8),

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12)
                        },
                        scope:DarkGrayVirtualScroller({
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 1,
                            ItemCount = scope:Length(props.Milestones),
                            ItemHeight = 220,
                            ItemPadding = 8,
                            ScrollBarThickness = 10,
                            LayoutOrder = 10,

                            RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                                local rewards = scope:TKeyOf(props.Milestones, { index })
                                local isCompleted = scope:IsGreaterThan(milestoneIndex, index)

                                return scope:ThemedBlock({
                                    Size = UDim2.new(1, 0, 0, 220),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Padding = UDim.new(0, 8),
                                    Theme = "DarkGray",
                                    BackgroundTransparency = 0.5,

                                    Content = {
                                        Header = scope:ThemedBlock({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Theme = "DarkGray",
                                            TopLeftRadius = Constants.CornerRadius.Block,
                                            TopRightRadius = Constants.CornerRadius.Block,
                                            BottomLeftRadius = UDim.new(),
                                            BottomRightRadius = UDim.new(),

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 8),
                                                    PaddingBottom = UDim.new(0, 8),
                                                    PaddingLeft = UDim.new(0, 12),
                                                    PaddingRight = UDim.new(0, 12)
                                                },
                                                scope:StyledTextLabel({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Text = scope:Output(string.format, "Milestone Level #%i", index),
                                                    TextSize = 20,
                                                    TextTransparency = 0.25,
                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                                })
                                            }
                                        }),
                                        scope:MilestoneRewards({
                                            Size = UDim2.fromScale(1, 1),
                                            Value = milestoneProgress,
                                            Rewards = rewards,
                                            ClaimedRewards = scope:Computed(function(use)
                                                local isCompleted = use(isCompleted)
                                                if isCompleted then
                                                    local rewards = use(rewards)
                                                    local output = {}
                                                    for requiredValue in rewards do
                                                        output[tostring(requiredValue)] = true
                                                    end
                                                    return output
                                                end
                                                local claimedMilestones = use(claimedMilestones)
                                                return claimedMilestones
                                            end),
                                            SlotSize = 64,
                                            ItemWidth = 200,
                                            Intro = 1,
                                            Gradient = gradient,
                                            LayoutOrder = 100,

                                            [Children] = scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            }
                                        })
                                    }
                                })
                            end,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        })
                    }
                }),
                Footer = scope:PromptFooter({
                    Content = {
                        Cancel = scope:PrimaryButton({
                            Size = UDim2.fromOffset(0, 64),
                            Text = "Close",
                            Color = Colors.Gray,
                            TextSize = 24,
                            LayoutOrder = 10,

                            [OnEvent("Activated")] = function()
                                promptScope:doCleanup()
                            end
                        })
                    }
                })
            }
        end
    })
    return promptScope
end
