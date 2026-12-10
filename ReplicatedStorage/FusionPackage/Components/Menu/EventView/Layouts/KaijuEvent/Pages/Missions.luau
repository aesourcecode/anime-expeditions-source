local Package = script:FindFirstAncestor("FusionPackage")
local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local UI = require(script.Parent.Parent.UI)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local Components = {
    Notification = require(Package.Components.Icons.Notification),
    StandaloneButton = require(Package.Components.Menu.Quests.StandaloneButton),
    QuestData = require(Package.Components.Processors.QuestData),
    QuestCategory = require(Package.Components.Processors.QuestCategory),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel)
}
local tabs = {
    { Name = "Repeatable", Category = "KaijuEvent", Repeatable = true },
    { Name = "Event", Category = "KaijuEvent", Repeatable = false },
    { Name = "Daily", Category = "KaijuEvent_Daily" },
    { Name = "Weekly", Category = "KaijuEvent_Weekly" }
}

local function tabHasClaimableQuest(tab, records)
    for _, record in records or {} do
        if record.Category ~= tab.Category or not record.Claimable then
            continue
        end
        if tab.Repeatable ~= nil and ((record.Info or {}).Repeatable == true) ~= tab.Repeatable then
            continue
        end
        return true
    end
    return false
end

export type Properties = {
    Data: any,
    Gradient: Fusion.UsedAs<ColorSequence>,
    UIScale: Fusion.UsedAs<number>?,
    Preview: boolean?,
    Request: (name: string, callback: (() -> ())?) -> (),
    [any]: any
}

return function(parentScope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(parentScope, Fusion, State, UI, Components)
    local selectedTab = scope:Value(1)
    local canvasPosition = scope:Value(Vector2.zero)
    local category = scope:Computed(function(use)
        return tabs[use(selectedTab)].Category
    end)
    local nativeCategory = scope:QuestCategory({ Category = category })
    local serverTime = scope:ServerTime()
    local resetTime = scope:KeyOf(nativeCategory.CategoryInfo, "ResetTime")
    local hasResetTime = scope:Computed(function(use)
        local interval = use(resetTime)
        return type(interval) == "number" and interval > 0
    end)
    local resetText = scope:Computed(function(use)
        if not use(hasResetTime) then
            return ""
        end

        local interval = use(resetTime)
        local timeLeft = interval - use(serverTime) % interval
        return `Resets in {Utils.formatTime(timeLeft, 2, "Short")}`
    end)
    local listTop = scope:Computed(function(use)
        return if use(hasResetTime) then 44 else 0
    end)
    local eventCategories = scope:QuestCategory({
        Categories = props.Data.QuestCategories
    })
    local definitions = Dependencies.Quests
    local previewInitial = {}

    -- Preview values belong to this mount. Quest text, goals, rewards and categories
    -- remain live data.
    if props.Preview then
        local catalog = peek(definitions) or {}
        for _, categoryName in { "KaijuEvent", "KaijuEvent_Daily", "KaijuEvent_Weekly" } do
            local ordered = {}
            for name, info in (catalog.Quests or {})[categoryName] or {} do
                table.insert(ordered, { Name = name, Info = info })
            end
            table.sort(ordered, function(a, b)
                return (a.Info.LayoutOrder or 0) < (b.Info.LayoutOrder or 0)
            end)
            for index, item in ordered do
                local progress = {}
                local complete = index == 1
                for name, objective in item.Info.Objectives or {} do
                    progress[name] = if complete then objective.Goal else math.floor((objective.Goal or 1) * 0.4)
                end
                previewInitial[categoryName .. "/" .. item.Name] = {
                    Completed = complete,
                    Claimed = false,
                    ObjectiveProgress = progress
                }
            end
        end
    end
    local previewData = scope:Value(previewInitial)

    -- Claim All covers the event's repeatable, event, daily and weekly missions.
    local hasClaimableQuests = scope:Computed(function(use)
        if not props.Preview then
            return use(eventCategories.HasClaimableQuests)
        end

        for _, data in use(previewData) do
            if data.Completed and not data.Claimed then
                return true
            end
        end
        return false
    end)
    local records = scope:Computed(function(use)
        local tab = tabs[use(selectedTab)]
        local output = {}
        if props.Preview then
            local catalog = use(definitions) or {}
            for questName, info in (catalog.Quests or {})[tab.Category] or {} do
                if tab.Repeatable ~= nil and (info.Repeatable == true) ~= tab.Repeatable then
                    continue
                end
                table.insert(output, { Category = tab.Category, Quest = questName, Info = info })
            end
        else
            for _, record in use(nativeCategory.QuestArray) or {} do
                local info = record.Info or {}
                if tab.Repeatable ~= nil and (info.Repeatable == true) ~= tab.Repeatable then
                    continue
                end
                table.insert(output, record)
            end
        end
        table.sort(output, function(a, b)
            local left, right = (a.Info or {}).LayoutOrder or 0, (b.Info or {}).LayoutOrder or 0
            if left == right then
                return a.Quest < b.Quest
            end
            return left < right
        end)
        if props.Preview and (tab.Name == "Daily" or tab.Name == "Weekly") then
            while #output > 3 do
                table.remove(output)
            end
        end
        return output
    end)

    local function makeStates(childScope, record)
        local questCategory = childScope:KeyOf(record, "Category")
        local questName = childScope:KeyOf(record, "Quest")
        local localData
        if props.Preview then
            localData = childScope:Computed(function(use)
                local key = tostring(use(questCategory)) .. "/" .. tostring(use(questName))
                return (use(previewData) or {})[key]
            end)
        end
        return Components.QuestData(childScope, {
            Category = questCategory,
            Quest = questName,
            Info = childScope:KeyOf(record, "Info"),
            Data = localData
        })
    end

    local function claim(questCategory, questName)
        if props.Preview then
            local key = questCategory .. "/" .. questName
            local all = table.clone(peek(previewData))
            local current = all[key]
            if not current or not current.Completed or current.Claimed then
                return
            end
            local updated = table.clone(current)
            local info = (((peek(definitions) or {}).Quests or {})[questCategory] or {})[questName] or {}
            if info.Repeatable then
                updated.Completed = false
                updated.ObjectiveProgress = {}
                for objective in info.Objectives or {} do
                    updated.ObjectiveProgress[objective] = 0
                end
            else
                updated.Claimed = true
            end
            all[key] = updated
            previewData:set(all)
            props.Request("ClaimQuest preview")
        else
            props.Request("ClaimQuest", function()
                Actions.ClaimQuest(questCategory, questName)
            end)
        end
    end
    local function claimAll()
        if not peek(hasClaimableQuests) then
            return
        end

        if props.Preview then
            local catalog = peek(definitions) or {}
            for _, categoryName in peek(eventCategories.Categories) or {} do
                for questName in (catalog.Quests or {})[categoryName] or {} do
                    claim(categoryName, questName)
                end
            end
            props.Request("Claim All preview")
        else
            props.Request("Claim All", function()
                Actions.ClaimQuestCategories(peek(eventCategories.Categories))
            end)
        end
    end

    local function pin(questCategory, questName)
        if props.Preview then
            local key = questCategory .. "/" .. questName
            local all = table.clone(peek(previewData))
            local current = all[key]
            if not current then
                return
            end
            local updated = table.clone(current)
            updated.Pinned = if current.Pinned then nil else os.clock()
            all[key] = updated
            previewData:set(all)
            props.Request("PinQuest preview")
        else
            props.Request("PinQuest", function()
                Actions.PinQuest(questCategory, questName)
            end)
        end
    end

    local function guide(actionName, arguments)
        props.Request(
            actionName,
            if props.Preview
                then nil
                else function()
                    Actions[actionName](table.unpack(arguments))
                end
        )
    end

    local tabButtons = {}
    for index, tab in tabs do
        local tabClaimable = scope:Computed(function(use)
            if not props.Preview then
                return tabHasClaimableQuest(tab, use(eventCategories.QuestArray))
            end
            local catalog = use(definitions) or {}
            local data = use(previewData) or {}
            local records = {}
            for questName, info in (catalog.Quests or {})[tab.Category] or {} do
                local current = data[tab.Category .. "/" .. questName] or {}
                local allowed = info.ClaimAllowed ~= false and current.Completed and not current.Claimed
                for _, requiredQuest in info.Prerequisites or {} do
                    if not (data[tab.Category .. "/" .. requiredQuest] or {}).Claimed then
                        allowed = false
                    end
                end
                table.insert(records, { Category = tab.Category, Claimable = allowed, Info = info })
            end
            return tabHasClaimableQuest(tab, records)
        end)
        table.insert(
            tabButtons,
            scope:New "Frame" {
                Name = "MissionTab" .. tab.Name,
                Position = UDim2.fromOffset(32 + (index - 1) * 308, 112),
                Size = UDim2.fromOffset(292, 48),
                BackgroundTransparency = 1,
                [Children] = {
                    scope:Action({
                        Name = "Mission" .. tab.Name,
                        Position = UDim2.new(),
                        Size = UDim2.fromScale(1, 1),
                        Text = tab.Name,
                        TextSize = 22,
                        Gradient = scope:Computed(function(use)
                            return if use(selectedTab) == index then use(props.Gradient) else Colors.Gradients.DarkGrey
                        end),
                        OnActivated = function()
                            selectedTab:set(index)
                            canvasPosition:set(Vector2.zero)
                        end
                    }),
                    scope:Notification({ Visible = tabClaimable, ZIndex = 200 })
                }
            }
        )
    end

    return scope:New "Frame" {
        Name = "Missions",
        Size = UDim2.fromOffset(1280, 700),
        BackgroundTransparency = 1,
        [Children] = {
            scope:Tray({
                Position = UDim2.fromOffset(32, 18),
                Size = UDim2.fromOffset(1216, 78),
                Gradient = props.Gradient,
                Content = {
                    scope:Identity({
                        Position = UDim2.fromOffset(16, 0),
                        Size = UDim2.fromOffset(944, 78),
                        Title = "Frontline Missions",
                        Subtitle = "Earn event currency across the clash and your daily battles",
                        TitleSize = 30,
                        Gradient = props.Gradient
                    }),
                    scope:Action({
                        Name = "MissionClaimAll",
                        Position = UDim2.fromOffset(976, 11),
                        Size = UDim2.fromOffset(224, 56),
                        Text = "Claim All",
                        TextSize = 24,
                        Gradient = Colors.Gradients.Green,
                        Disabled = scope:Not(hasClaimableQuests),
                        OnActivated = claimAll
                    })
                }
            }),
            tabButtons,
            scope:Tray({
                Neutral = true,
                Position = UDim2.fromOffset(32, 176),
                Size = UDim2.fromOffset(1216, 512),
                Gradient = props.Gradient,
                Content = {
                    scope:StyledIconLabel({
                        Name = "MissionResetTimer",
                        Position = UDim2.fromOffset(20, 12),
                        Size = UDim2.fromOffset(0, 32),
                        AutomaticSize = Enum.AutomaticSize.X,
                        Visible = hasResetTime,
                        Icon = Images.Icons_26px.Clock,
                        Text = resetText,
                        TextSize = 22,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                        TextColor3 = Color3.fromRGB(209, 227, 231),
                        Padding = UDim.new(0, 6),
                        PaddingLeft = UDim.new(),
                        PaddingRight = UDim.new(),
                        StyledBlockConstructor = Components.StyledBlock
                    }),
                    scope:VirtualScroller({
                        Name = "MissionList",
                        Position = scope:Computed(function(use)
                            return UDim2.fromOffset(0, use(listTop))
                        end),
                        Size = scope:Computed(function(use)
                            return UDim2.new(1, 0, 1, -use(listTop))
                        end),
                        ItemCount = scope:Length(records),
                        ItemHeight = 120,
                        ItemPadding = 12,
                        UIScale = props.UIScale,
                        CanvasPosition = canvasPosition,
                        ScrollBarThickness = 8,
                        ScrollBarImageColor3 = scope:KeyOf(props.Gradient, "Keypoints", 1, "Value"),
                        RenderItem = function(rowScope, index)
                            local record = rowScope:KeyOf(records, index)
                            local states = makeStates(rowScope, record)
                            return Components.StandaloneButton(rowScope, {
                                QuestStates = states,
                                Gradient = props.Gradient,
                                Selected = false,
                                OnClaim = claim,
                                OnPin = pin,
                                OnGuide = guide
                            })
                        end,
                        [Children] = scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 20),
                            PaddingRight = UDim.new(0, 28),
                            PaddingTop = UDim.new(0, 16),
                            PaddingBottom = UDim.new(0, 16)
                        }
                    }),
                    Empty = scope:Computed(function(use, childScope)
                        if #use(records) > 0 then
                            return
                        end
                        return UI.Copy(childScope, {
                            Position = UDim2.fromOffset(24, 212),
                            Size = UDim2.fromOffset(1168, 96),
                            Text = "No missions are assigned in this category.",
                            TextSize = 22,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            TextWrapped = true
                        })
                    end)
                }
            })
        }
    }
end
