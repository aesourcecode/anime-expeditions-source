local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    QuestButton = require(Package.Components.Menu.Quests.QuestButton),
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory)
}

type Properties = {
    Selection: Fusion.Value<{}>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    CategoryStates: QuestCategoryProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local categoryStates = props.CategoryStates

    local selectedInfo = props.Selection or scope:Value({})
    local selectedCategory = scope:KeyOf(selectedInfo, "Category")
    local selectedName = scope:KeyOf(selectedInfo, "Quest")

    local questStates = scope:QuestDataProcessor({
        Quest = selectedName,
        Category = selectedCategory
    })
    local gradient = scope:Fallback(props.Gradient, questStates.Gradient)

    local function resetSelection()
        local categories = peek(categoryStates.Categories) or { peek(categoryStates.Category) }
        local currentInfo = peek(selectedInfo) or {}
        local questArray = peek(categoryStates.QuestArray) or {}

        if not next(currentInfo) or not table.find(categories, currentInfo.Category) then
            task.defer(function()
                selectedInfo:set(questArray[1])
            end)
        end
    end
    scope:Observer(categoryStates.Category):onBind(resetSelection)

    return scope:StyledBlock({
        Size = props.Size or UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,

        Content = {
            scope:New "UIPadding" {
                PaddingRight = UDim.new(0, 4)
            },
            scope:VirtualScroller({
                Size = UDim2.fromScale(1, 1),
                ScrollBarImageColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                ScrollBarThickness = 8,
                LayoutOrder = props.LayoutOrder,
                ZIndex = props.ZIndex,

                ItemCount = categoryStates.QuestCount,
                ItemHeight = 108,
                ItemPadding = 12,

                RenderItem = function(scope: typeof(scope), index: number)
                    local packedInfo = scope:KeyOf(categoryStates.QuestArray, index)
                    local category = scope:KeyOf(packedInfo, "Category")
                    local questName = scope:KeyOf(packedInfo, "Quest")

                    local questStates = scope:QuestDataProcessor({
                        Quest = questName,
                        Category = category
                    })

                    local isSelected = scope:Computed(function(use, scope: typeof(scope))
                        return use(questName) == use(selectedName) and use(category) == use(selectedCategory)
                    end)

                    return scope:QuestButton({
                        QuestStates = questStates,
                        Gradient = scope:Fallback(props.Gradient, questStates.Gradient),
                        Selected = isSelected,

                        [OnEvent("Activated")] = function()
                            selectedInfo:set(peek(packedInfo))
                        end
                    })
                end,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 24),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    }
                }
            }),
            Footer = scope:Computed(function(use, scope: typeof(scope))
                if use(categoryStates.HasClaimableQuests) then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8),
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8)
                            },
                            scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 56),
                                Text = "Claim All",
                                TextSize = 24,
                                Gradient = Colors.Gradients.Green,

                                [OnEvent("Activated")] = function()
                                    local category = peek(categoryStates.Category)
                                    local categories = peek(categoryStates.Categories)

                                    if category == "All" then
                                        Actions.ClaimAllQuests()
                                    elseif not category and categories then
                                        Actions.ClaimQuestCategories(categories)
                                    else
                                        Actions.ClaimQuestCategory(category)
                                    end
                                end
                            })
                        }
                    })
                end
            end)
        },
        Styling = {
            scope:RoundFrame({
                BackgroundColor3 = Colors.DarkerGray:Lerp(Colors.Black, 0.25),
                BackgroundTransparency = 0,
                CornerRadius = Constants.CornerRadius.Menu,
                CornerPosition = Vector2.new(0, 1),

                [Children] = scope:New "UIGradient" {
                    Color = ColorSequence.new(Colors.White, Colors.Black),
                    Rotation = 90
                }
            })
        },
        [Children] = props[Children]
    })
end
