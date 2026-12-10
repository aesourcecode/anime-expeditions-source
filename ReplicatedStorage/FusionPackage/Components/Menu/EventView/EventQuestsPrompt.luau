local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    PromptMenu = require(Package.Components.Base.Prompt.Menu),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    QuestList = require(Package.Components.Menu.Quests.QuestList),
    QuestView = require(Package.Components.Menu.Quests.QuestView),
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory)
}

type Properties = {
    Title: Fusion.UsedAs<string>?,
    Category: Fusion.UsedAs<string>,
    Selection: Fusion.UsedAs<{ Category: string, Quest: string }>?,
    Categories: Fusion.UsedAs<{ string }>,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    OnClose: () -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local _intro = scope:Intro(12)

    local selectedInfo = scope:Value(peek(props.Selection) or {})
    local categoryStates = scope:QuestCategoryProcessor(props)

    scope:PromptMenu({
        Size = Constants.Size.Menu,
        Title = scope:Fallback(props.Title, categoryStates.DisplayName, "Event Quests"),
        Gradient = props.Gradient,
        Padding = UDim.new(0, 8),
        HeaderHeight = 64,
        UniqueID = "EventMenuPrompt",

        HeaderChildren = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            Padding = UDim.new(0, 8)
        }),

        [Children] = scope:Block({
            Size = UDim2.new(1, 0, 0, 640),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            LayoutOrder = 10,

            [Children] = {
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 4),
                    PaddingRight = UDim.new(0, 4),
                    PaddingBottom = UDim.new(0, 4)
                },
                QuestList = scope:QuestList({
                    CategoryStates = categoryStates,
                    Selection = selectedInfo,
                    Gradient = props.Gradient,

                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }),
                QuestView = scope:QuestView({
                    CategoryStates = categoryStates,
                    Selection = selectedInfo,
                    Gradient = props.Gradient,
                    LayoutOrder = 10
                })
            }
        })
    })
    return scope
end
