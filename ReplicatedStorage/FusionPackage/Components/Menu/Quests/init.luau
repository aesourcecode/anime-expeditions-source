local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    FilterButton = require(Package.Components.Base.PrimaryButton.Filters),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Menu = require(Package.Components.Base.Menu),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    QuestList = require(Package.Components.Menu.Quests.QuestList),
    QuestView = require(Package.Components.Menu.Quests.QuestView),
    TrialView = require(Package.Components.Menu.Quests.TrialView),
    UnitTrialList = require(Package.Components.Menu.Quests.UnitTrialList),
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory),
    NotificationIcon = require(Package.Components.Icons.Notification),
    AchievementNotificationHandler = require(
        Package.Components.Base.Button.MenuButton.Notifications.Quests.Achievements
    )
}

type Properties = {
    SelectedQuest: Fusion.UsedAs<string>?,
    SelectedCategory: Fusion.UsedAs<string>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States

    -- If player is in-game on a map with quests, display category
    local allowedGamemodes = Dependencies.Information.Quests.AllowedMapQuestGamemodes or {}
    local mapCategory = scope:Computed(function(use)
        local gameParameters = peek(Shared.GameStates.Parameters) or {}
        local gamemode = gameParameters.Gamemode
        if not table.find(allowedGamemodes, gamemode) then
            return
        end

        local questCategory = `Map_{gameParameters.MapName}`
        local mapQuests = Dependencies.Information.Quests.Quests[questCategory]
        if mapQuests ~= nil then
            return questCategory
        end
    end)
    local displayedCategories = scope:Computed(function(use)
        local output = { "All", "Daily", "Weekly", "Trial" }
        local mapCategory = use(mapCategory)
        if mapCategory then
            table.insert(output, "Map")
        end
        return output
    end)
    local viewingCategory = scope:Value("All")
    local selectedInfo = scope:Value({})
    local selectedCategory = scope:KeyOf(selectedInfo, "Category")
    local selectedName = scope:KeyOf(selectedInfo, "Quest")

    local searchText = scope:Value("")
    local filters = scope:Value({})

    local categoryStates = scope:QuestCategoryProcessor({
        Category = scope:Switch(viewingCategory)({
            Default = viewingCategory,
            Map = mapCategory,
            Trial = "Unit"
        }),
        SearchText = searchText,
        Filters = filters,
        Menu = true
    })
    local questStates = scope:QuestDataProcessor({
        Quest = selectedName,
        Category = selectedCategory
    })
    local listConstructor = scope:Switch(categoryStates.Category)({
        Default = Components.QuestList,
        Unit = Components.UnitTrialList
    })

    local function updateExternalSelection()
        local selectedCategory, selectedQuest = peek(props.SelectedCategory), peek(props.SelectedQuest)
        if not selectedCategory then
            return
        end

        if selectedQuest then
            selectedInfo:set({
                Category = selectedCategory,
                Quest = selectedQuest
            })
        elseif selectedCategory == "Unit" then
            selectedInfo:set({})
            viewingCategory:set("Trial")
        elseif selectedCategory == peek(mapCategory) then
            viewingCategory:set(selectedCategory)
        end
    end
    scope:Observer(props.SelectedQuest):onChange(updateExternalSelection)
    scope:Observer(props.SelectedCategory):onBind(updateExternalSelection)

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = scope:Computed(function(use)
        local selection = use(selectedInfo) or {}
        return if selection.TrialUnit then use(categoryStates.Gradient) else use(questStates.Gradient)
    end)
    local hasAchievementNotification = scope:AchievementNotificationHandler()

    return scope:Menu({
        Size = Constants.Size.Menu,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Quests",
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        HeaderChildren = scope:Block({
            Size = UDim2.new(1, 0, 0, 48),
            AutomaticSize = Enum.AutomaticSize.None,
            Position = UDim2.fromScale(0, 0.5),
            AnchorPoint = Vector2.new(0, 0.5),
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 8),

            [Children] = {
                scope:TextBox({
                    Size = UDim2.fromScale(0, 1),
                    Text = searchText,
                    Icon = Images.Icons_26px.Search,
                    TextSize = 20,

                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }),
                scope:FilterButton({
                    Size = UDim2.fromScale(1, 1),
                    Filters = filters,
                    FilterType = "Quest",
                    Gradient = gradient,
                    QuestArray = categoryStates.UnfilteredQuestArray,
                    HideText = true,
                    Disabled = scope:Switch(categoryStates.Category)({
                        Unit = true
                    }),
                    LayoutOrder = 10,

                    [Children] = scope:New "UIAspectRatioConstraint" {}
                }),
                scope:DarkGrayButton({
                    Size = UDim2.new(0, 240, 1, 0),
                    Gradient = Colors.Gradients.Quests,
                    Text = "Achievements",
                    TextSize = 22,
                    FontFace = Font.fromName("FredokaOne"),
                    LayoutOrder = 20,

                    [OnEvent("Activated")] = function()
                        Actions.ToggleMenu("Achievements")
                    end,

                    [Children] = {
                        Notification = scope:Computed(function(use, scope: typeof(scope))
                            if use(hasAchievementNotification) then
                                return scope:NotificationIcon({})
                            end
                        end)
                    }
                })
            }
        }),

        OnClose = function()
            Actions.ToggleMenu("Quests")
        end,

        [Children] = {
            scope:New "UIListLayout" {
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            Header = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Position = UDim2.fromScale(0, 1),
                AnchorPoint = Vector2.yAxis,
                ZIndex = 50,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8)
                    },
                    Categories = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:ForPairs(
                                scope:StableKeys(displayedCategories),
                                function(use, scope: typeof(scope), index: number)
                                    local category = scope:KeyOf(displayedCategories, index)
                                    local gradient = scope:Switch(category)({
                                        Default = categoryStates.Gradient,
                                        All = Colors.Gradients.Yen
                                    })
                                    local selectedGradient = scope:Computed(function(use)
                                        if use(viewingCategory) == use(category) then
                                            return use(gradient)
                                        end
                                        return Colors.Gradients.Grey
                                    end)

                                    return index,
                                        scope:PrimaryButton({
                                            Size = UDim2.fromOffset(0, 52),
                                            Text = category,
                                            TextSize = 22,
                                            Gradient = selectedGradient,
                                            LayoutOrder = 10,

                                            [OnEvent("Activated")] = function()
                                                viewingCategory:set(peek(category))
                                            end
                                        })
                                end
                            )
                        }
                    })
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 2),
                ZIndex = -100,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 4),
                        PaddingRight = UDim.new(0, 4),
                        PaddingBottom = UDim.new(0, 4)
                    },
                    QuestList = scope:Computed(function(use, scope: typeof(scope))
                        local listConstructor = use(listConstructor)
                        return listConstructor(scope, {
                            CategoryStates = categoryStates,
                            Selection = selectedInfo,
                            SearchText = searchText,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        })
                    end),
                    QuestView = scope:Computed(function(use, scope: typeof(scope))
                        local selection = use(selectedInfo) or {}
                        if selection.TrialUnit and use(categoryStates.Category) == "Unit" then
                            return scope:TrialView({
                                TrialUnit = selection.TrialUnit,
                                CategoryStates = categoryStates,
                                Gradient = gradient,
                                LayoutOrder = 10
                            })
                        end
                        return scope:QuestView({
                            CategoryStates = categoryStates,
                            Selection = selectedInfo,
                            LayoutOrder = 10
                        })
                    end)
                }
            })
        }
    })
end
