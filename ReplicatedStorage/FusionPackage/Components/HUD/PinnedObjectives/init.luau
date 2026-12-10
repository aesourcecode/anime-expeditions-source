local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local ClientData = require(Package.ClientData)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local RecipePins = require(ReplicatedStorage.Shared.RecipePins)
local Shared = require(Package.Shared)
local State = require(Package.State)
local TutorialSteps = require(ReplicatedStorage.Shared.Information.TutorialSteps)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Block = require(Package.Components.Base.Block)
local components = {
    ExpeditionUpgradeModifier = require(Package.Components.Processors.Expeditions.ExpeditionUpgradeModifier),
    CheckBox = require(Package.Components.Base.Button.CheckBox),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PinnedObjectivesProcessor = require(Package.Components.Processors.PinnedObjectives),
    PinnedRecipeDisplay = require(script.Recipe),
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    GameMapProcessor = require(Package.Components.Processors.GameMap),
    SettingProcessor = require(Package.Components.Processors.Setting),
    TopButton = require(Package.Components.HUD.TopBar.Button),
    QuestDisplay = require(script.Quest),
    HighlightInput = require(Package.Components.Effects.HighlightInput)
}
export type Properties = Block.Properties & {
    PlayerSource: any?,
    GamePlayerSource: any?,
    QuestData: Fusion.UsedAs<{}>?,
    Expanded: Fusion.UsedAs<boolean>?,
    OnToggle: (() -> ())?,
    OnPinRecipe: (({}, boolean) -> ())?,
    OnPinQuest: ((string, string) -> ())?,
    OnViewQuest: ((string, string) -> ())?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(),
    AutomaticSize = Enum.AutomaticSize.XY,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 2)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, components)
    local props = Utils.merge(DefaultProperties, props)

    local localSetting = scope:GetState("PinnedObjectivesEnabled")
    local displaySetting = scope:SettingProcessor("DisplayPinnedObjectives")
    local isGameVisible = scope:Fallback(localSetting, displaySetting.Value)
    local isLobbyVisible = scope:Value(false)
    -- The tutorial forces one pinned quest; keep the list open in the lobby until it's
    -- done.
    local forcedQuest = scope:KeyOf(Dependencies.PlayerData, "Tutorial", "ForcedQuest")
    local isVisible = if props.Expanded ~= nil
        then props.Expanded
        else scope:Switch(Shared.IsInGame)({
            [false] = scope:Or(isLobbyVisible, scope:IsValid(forcedQuest)),
            [true] = isGameVisible
        })

    local playerSource = props.PlayerSource or ClientData.Player
    local pinnedStates = scope:PinnedObjectivesProcessor({
        PlayerSource = playerSource
    })
    local forgeSpriteReduction = scope:ExpeditionUpgradeModifier({ "ForgeSpriteReduction" })
    local mapStates = scope:GameMapProcessor()
    local gamePlayerSource = props.GamePlayerSource or ClientData.GamePlayer
    local sessionView = gamePlayerSource:View(scope, { "SessionQuests" })
    local sessionQuests = scope:ForPairs(sessionView:Keys(), function(use, scope, questId)
        local view = gamePlayerSource:View(scope, { "SessionQuests", questId })
        local data = scope:KeyOf(Dependencies.GamePlayerState, "SessionQuests", questId)
        return questId,
            {
                Quest = questId,
                Category = "Stage",
                StartTime = view:Value("StartTime"),
                Data = data,
                Info = data
            }
    end)
    local forcedQuests = scope:Computed(function(use)
        if not use(Shared.IsInGame) then
            return {}
        end

        local quests = use(Dependencies.Quests) or {}
        local output = {}
        for _, quest in use(sessionQuests) do
            table.insert(output, quest)
        end
        table.sort(output, function(a, b)
            local timeA, timeB = use(a.StartTime) or 0, use(b.StartTime) or 0
            return if timeA ~= timeB then timeA < timeB else a.Quest < b.Quest
        end)

        local starQuests = (quests.Quests or {}).Star or {}
        local starMissionKey = use(mapStates.StarMissionKey)
        if starMissionKey then
            for index = 1, 3 do
                local questKey = starMissionKey .. index
                if starQuests[questKey] then
                    table.insert(output, { Quest = questKey, Category = "Star" })
                end
            end
        end
        return output
    end)

    -- Stable identity keys preserve rows when another objective is added or removed.
    local orderedQuests = scope:Computed(function(use)
        local entries, order, manual = {}, {}, {}
        local function add(record)
            local key = `{#record.Category}:{record.Category}:{record.Quest}`
            if entries[key] then
                return
            end
            entries[key] = record
            table.insert(order, key)
        end
        for _, record in use(forcedQuests) do
            add(record)
        end
        for _, record in use(pinnedStates.Quests) do
            table.insert(manual, record)
        end
        table.sort(manual, function(a, b)
            if a.PinnedAt ~= b.PinnedAt then
                return a.PinnedAt < b.PinnedAt
            end
            if a.Category ~= b.Category then
                return a.Category < b.Category
            end
            return a.Quest < b.Quest
        end)
        for _, record in manual do
            add(record)
        end
        local layout = {}
        for index, key in order do
            layout[key] = index
        end
        return { Entries = entries, Layout = layout, Count = #order }
    end)
    local displayedQuests = scope:KeyOf(orderedQuests, "Entries")
    local questLayout = scope:KeyOf(orderedQuests, "Layout")
    local recipeLayout = scope:Computed(function(use)
        local keys = {}
        local pins = use(pinnedStates.Recipes)
        for key in pins do
            table.insert(keys, key)
        end
        table.sort(keys, function(a, b)
            local timeA = use(pins[a]).PinnedAt or 0
            local timeB = use(pins[b]).PinnedAt or 0
            return if timeA ~= timeB then timeA < timeB else a < b
        end)
        local output = {}
        local offset = use(orderedQuests).Count
        for index, key in keys do
            output[key] = offset + index
        end
        return output
    end)
    local hasObjectives = scope:Or(scope:IsFilled(displayedQuests), scope:IsFilled(pinnedStates.Recipes))

    -- Styling
    local isRightAligned = scope:IsEqual(props.HorizontalAlignment, Enum.HorizontalAlignment.Right)
    local textXAlignment = scope:Switch(props.HorizontalAlignment)({
        Default = Enum.TextXAlignment.Left,
        [Enum.HorizontalAlignment.Center] = Enum.TextXAlignment.Center,
        [Enum.HorizontalAlignment.Right] = Enum.TextXAlignment.Right
    })
    local intro = scope:Intro(12)
    -- The forced pin's glow spreads past the list, and clipping it leaves a hard-edged
    -- box.
    local hasForcedPin = scope:And(scope:IsValid(forcedQuest), scope:Not(Shared.IsInGame))

    scope:Observer(isVisible):onChange(function()
        intro:setPosition(0)
    end)

    -- Functions
    local function onTogglePinnedObjectives()
        if props.OnToggle then
            props.OnToggle()
            return
        end
        if not peek(Shared.IsInGame) then
            isLobbyVisible:set(not peek(isLobbyVisible))
        elseif peek(localSetting) ~= nil then
            localSetting:set(not peek(localSetting))
        else
            local newValue = not peek(displaySetting.Value)
            Actions.ChangeSetting("DisplayPinnedObjectives", newValue)

            if not newValue then
                Actions.SendDefault("Re-enable Pinned Objectives in the top left menu!", 5)
            end
        end
    end

    return {
        -- Add TopBar button/dropdown
        TopBarButton = scope:Computed(function(use, scope: typeof(scope))
            if not use(hasObjectives) then
                return
            end

            if use(Shared.IsSmallDisplay) then
                table.insert(scope, Actions.AddTopBarDropdownAction("TogglePinnedObjectives", onTogglePinnedObjectives))
            else
                table.insert(
                    scope,
                    Actions.AddTopBarButton(
                        "Left",
                        scope:TopButton({
                            Icon = "bookmark",
                            LayoutOrder = 10,
                            Selected = isVisible,

                            [Keys.Tooltip] = "Pinned Objectives",
                            [Keys.TooltipPosition] = Vector2.new(0.5, 1),
                            [OnEvent("Activated")] = onTogglePinnedObjectives
                        })
                    )
                )
            end
        end),

        Component = scope:Computed(function(use, scope: typeof(scope))
            if use(isVisible) and use(hasObjectives) then
                local width = scope:Computed(function(use)
                    return if use(Shared.DisplaySize) == Enum.DisplaySize.Small then 320 else 400
                end)
                local initialSize = scope:Computed(function(use)
                    return UDim2.fromOffset(use(width), 0)
                end)
                local goalSize = scope:Computed(function(use)
                    local height = if use(Shared.DisplaySize) == Enum.DisplaySize.Small then 200 else 360
                    return UDim2.fromOffset(use(width), height)
                end)

                return scope:Block(Utils.merge(props, {
                    [Children] = {
                        props[Children],

                        scope:New "UIPadding" {
                            PaddingBottom = UDim.new(0, 64)
                        },
                        Header = scope:StyledBlock({
                            Size = UDim2.new(0, 0, 0, 36),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = props.HorizontalAlignment,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 8),

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 6),
                                    PaddingBottom = UDim.new(0, 6),
                                    PaddingLeft = scope:Switch(isRightAligned)({
                                        [false] = UDim.new(0, 8),
                                        [true] = UDim.new(0, 10)
                                    }),
                                    PaddingRight = scope:Switch(isRightAligned)({
                                        [false] = UDim.new(0, 10),
                                        [true] = UDim.new(0, 8)
                                    })
                                },
                                scope:Icon_26px({
                                    Icon = Images.Icons_26px.Close,
                                    ImageTransparency = 0.25,
                                    LayoutOrder = scope:Switch(isRightAligned)({
                                        [false] = 0,
                                        [true] = 20
                                    })
                                }),
                                scope:StyledTextLabel({
                                    Size = UDim2.new(),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = "Pinned Objectives",
                                    TextSize = 18,
                                    TextTransparency = 0.25,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                    TextXAlignment = textXAlignment,
                                    LayoutOrder = 10,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                })
                            },
                            Styling = {
                                scope:New "TextButton" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 1,
                                    TextTransparency = 1,

                                    [Keys.Tooltip] = "Hide Pinned Objectives",
                                    [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                    [OnEvent("Activated")] = onTogglePinnedObjectives
                                },
                                scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 0.25,
                                    BackgroundColor3 = Colors.Black,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = UDim.new(0, 6)
                                        },
                                        scope:New "UIGradient" {
                                            Transparency = NumberSequence.new(0, 1),
                                            Rotation = scope:Switch(isRightAligned)({
                                                [false] = 0,
                                                [true] = 180
                                            })
                                        }
                                    }
                                }
                            },
                            [Children] = scope:New "UIFlexItem" {
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            }
                        }),
                        Objectives = scope:StyledScrollingFrame({
                            UIScale = props.UIScale,
                            Size = scope:Lerp(initialSize, goalSize, intro),
                            ScrollBarImageColor3 = Colors.Black,
                            ScrollBarImageTransparency = 0.5,
                            ScrollBarThickness = 10,
                            Padding = UDim.new(0, 2),
                            PaddingTop = UDim.new(0, 4),
                            PaddingBottom = UDim.new(0, 12),
                            PaddingLeft = UDim.new(0, 2),
                            PaddingRight = UDim.new(0, 2),
                            ClipsDescendants = scope:Not(hasForcedPin),
                            LayoutOrder = 10,

                            Content = {
                                scope:ForPairs(pinnedStates.Recipes, function(use, scope, key, record)
                                    local layoutOrder = scope:Fallback(scope:KeyOf(recipeLayout, key), 0)
                                    return key,
                                        scope:Computed(function(use, scope)
                                            local pin = use(record)
                                            if not pin or not pin.Asset then
                                                return nil
                                            end
                                            local reduction = if pin.CraftingStation == "Armory Forge"
                                                then use(forgeSpriteReduction)
                                                else nil
                                            local recipe = RecipePins.Resolve(pin, Dependencies.Information, reduction)
                                            return scope:PinnedRecipeDisplay({
                                                Pin = pin,
                                                Recipe = recipe,
                                                PlayerSource = props.PlayerSource,
                                                OnPin = props.OnPinRecipe,
                                                HorizontalAlignment = props.HorizontalAlignment,
                                                LayoutOrder = layoutOrder
                                            })
                                        end)
                                end),
                                scope:ForPairs(
                                    scope:StableKeys(displayedQuests),
                                    function(use, scope: typeof(scope), key: string)
                                        local info = scope:KeyOf(displayedQuests, key)
                                        local questCategory = scope:KeyOf(info, "Category")
                                        local questName = scope:KeyOf(info, "Quest")
                                        local suppliedQuest = if props.QuestData
                                            then scope:KeyOf(props.QuestData, questCategory, "Quests", questName)
                                            else nil

                                        local questStates = scope:QuestDataProcessor({
                                            Quest = questName,
                                            Category = questCategory,
                                            Data = scope:Fallback(scope:KeyOf(info, "Data"), suppliedQuest),
                                            Info = scope:KeyOf(info, "Info")
                                        })

                                        return key,
                                            scope:Computed(function(use, scope: typeof(scope))
                                                if not use(questStates.Claimed) then
                                                    local isTutorialPin = use(questCategory)
                                                        == TutorialSteps.QuestCategory
                                                    local display = scope:QuestDisplay({
                                                        QuestStates = questStates,
                                                        ForceInteractable = isTutorialPin,
                                                        HorizontalAlignment = props.HorizontalAlignment,
                                                        LayoutOrder = scope:Fallback(scope:KeyOf(questLayout, key), 0),

                                                        OnUnpin = function()
                                                            (props.OnPinQuest or Actions.PinQuest)(
                                                                peek(questCategory),
                                                                peek(questName)
                                                            )
                                                        end,
                                                        [OnEvent("Activated")] = function()
                                                            -- Tutorial pins go straight
                                                            -- to the quest instead of the
                                                            -- Quests menu, which hides
                                                            -- them.
                                                            local guideAction = peek(questStates.GuideAction)
                                                            if
                                                                isTutorialPin
                                                                and guideAction
                                                                and Actions[guideAction]
                                                            then
                                                                Actions[guideAction](
                                                                    table.unpack(peek(questStates.GuideArguments) or {})
                                                                )
                                                                return
                                                            end
                                                            (props.OnViewQuest or Actions.ViewQuest)(
                                                                peek(questCategory),
                                                                peek(questName)
                                                            )
                                                        end
                                                    })
                                                    if
                                                        isTutorialPin
                                                        and use(forcedQuest) == use(questName)
                                                        and not use(Shared.IsInGame)
                                                    then
                                                        scope:HighlightInput({
                                                            GuiObjects = { display },
                                                            Shine = false
                                                        })
                                                    end
                                                    return display
                                                end
                                            end)
                                    end
                                )
                            }
                        })
                    }
                }))
            end
        end)
    }
end
