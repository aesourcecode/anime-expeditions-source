local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    StatIndexLabel = require(Package.Components.Menu.StatReroll.IndexLabel)
}

type Properties = {
    StackOrder: number?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local selectedStat = scope:Value("Damage")
    local orderedGrades = Dependencies.Information.StatPotential:GetOrderedGrades()

    -- Styling
    local _intro = scope:Intro(12)

    return scope:PromptWindow({
        Size = UDim2.fromOffset(640, 0),
        Gradient = props.Gradient,
        Padding = UDim.new(0, 8),
        HideCloseButton = true,
        StackOrder = props.StackOrder,

        [Children] = {
            Header = scope:PromptHeader({
                Text = "Stat Index",
                Icon = Images.Icons_26px.Quests
            }),
            Stats = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                Padding = UDim.new(0, 8),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:ForPairs(
                        { "Damage", "SPA", "Range" },
                        function(use, scope: typeof(scope), index: number, statName: string)
                            local statGradient = Colors.Gradients[`{statName}Stat`]
                            local fillGradient = Utils.overlay(statGradient, Colors.Black, 0.5)
                            local iconGradient = Utils.overlay(statGradient)
                            local isSelected = scope:IsEqual(selectedStat, statName)

                            return index,
                                scope:PrimaryButton({
                                    Size = UDim2.fromOffset(0, 56),
                                    Text = statName,
                                    TextSize = 22,
                                    Icon = Images.StatIcons[statName],
                                    IconGradient = scope:Switch(isSelected)({
                                        Default = statGradient,
                                        [true] = iconGradient
                                    }),
                                    Gradient = scope:Switch(isSelected)({
                                        Default = Colors.Gradients.DarkGrey,
                                        [true] = fillGradient
                                    }),
                                    LayoutOrder = index,

                                    [OnEvent("Activated")] = function()
                                        selectedStat:set(statName)
                                    end
                                })
                        end
                    )
                }
            }),
            Filters = scope:DarkGrayVirtualScroller({
                Size = UDim2.new(1, 0, 0, 320),
                BackgroundTransparency = 1,
                ItemCount = #orderedGrades,
                ItemHeight = 50,
                ItemPadding = 2,
                LayoutOrder = 20,

                RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
                    local scope = innerScope(scope, Fusion, State, Components)
                    local statGrade = scope:KeyOf(orderedGrades, index)

                    return scope:StatIndexLabel({
                        Stat = selectedStat,
                        Potential = statGrade,
                        LayoutOrder = index
                    })
                end,

                [Children] = scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12)
                }
            }),
            Footer = scope:PromptFooter({
                Content = {
                    Close = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 56),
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
    })
end
