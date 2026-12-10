local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Design = require(script.Parent.Parent.Design)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    ShopItem = require(Package.Components.Shop.ShopItem),
    ShopItemProcessor = require(Package.Components.Processors.ShopItem),
    QuestButton = require(Package.Components.Menu.Quests.QuestButton),
    QuestView = require(Package.Components.Menu.Quests.QuestView),
    QuestDataProcessor = require(Package.Components.Processors.QuestData)
}

export type Properties = {
    Data: any,
    EventStates: any,
    Gradient: Fusion.UsedAs<ColorSequence>,
    Preview: boolean?,
    Navigate: ((page: string) -> ())?,
    OnAction: ((name: string, callback: () -> ()) -> ())?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Design.Components, Components)
    local data = props.Data
    -- Both scrollers receive the complete inherited scale, including UI Labs zoom.
    local absoluteSize = scope:Value(Vector2.new(1280, 620))
    local uiScale = scope:Computed(function(use)
        return math.max(use(absoluteSize).X / 1280, 0.01)
    end)
    local scrollbarSize = scope:Computed(function(use)
        return 8 * use(uiScale)
    end)
    local selectedMission = scope:Value({})
    local missionCount = scope:Length(data.FilteredMissions)
    local function claimDisabled(entry)
        local info = entry.Info or {}
        return info.ServerControlled == true or info.Claimable == false or info.ClaimAllowed == false
    end
    local selectedEntry = scope:Computed(function(use)
        local selected = use(selectedMission)
        for _, entry in use(data.FilteredMissions) or {} do
            if entry.Category == selected.Category and entry.Quest == selected.Quest then
                return entry
            end
        end
        return {}
    end)
    local claimableCount = scope:Computed(function(use)
        local count = 0
        for _, entry in use(data.FilteredMissions) or {} do
            if entry.Claimable and not claimDisabled(entry) then
                count += 1
            end
        end
        return count
    end)

    local function reconcileSelection()
        local entries = peek(data.FilteredMissions) or {}
        local selected = peek(selectedMission)
        for _, entry in entries do
            if entry.Category == selected.Category and entry.Quest == selected.Quest then
                return
            end
        end
        selectedMission:set(entries[1] or {})
    end
    scope:Observer(data.FilteredMissions):onBind(reconcileSelection)

    local function action(name: string, callback: () -> ())
        if props.OnAction then
            props.OnAction(name, callback)
        elseif not props.Preview then
            callback()
        end
    end

    local function claim(category: string, quest: string)
        for _, entry in peek(data.FilteredMissions) or {} do
            if entry.Category == category and entry.Quest == quest and entry.Claimable and not claimDisabled(entry) then
                action("Claim Mission", function()
                    Actions.ClaimQuest(category, quest)
                end)
                return
            end
        end
    end

    local function pin(category: string, quest: string)
        action("Pin Mission", function()
            Actions.PinQuest(category, quest)
        end)
    end

    local function tab(scope, label: string, state, value: string, size: UDim2, position: UDim2)
        return scope:PrimaryButton({
            Size = size,
            Position = position,
            AnchorPoint = Vector2.zero,
            Text = label,
            TextSize = 22,
            Gradient = scope:Computed(function(use)
                return if use(state) == value then use(props.Gradient) else Colors.Gradients.DarkGrey
            end),
            [OnEvent("Activated")] = function()
                state:set(value)
            end
        })
    end

    return scope:New "Frame" {
        Name = "Exchange",
        Size = UDim2.fromOffset(1280, 620),
        BackgroundTransparency = 1,
        [Out("AbsoluteSize")] = absoluteSize,
        [Children] = {
            tab(scope, "Event Shop", data.ExchangeSection, "Shop", UDim2.fromOffset(204, 48), UDim2.fromOffset(8, 8)),
            tab(
                scope,
                "Missions",
                data.ExchangeSection,
                "Missions",
                UDim2.fromOffset(204, 48),
                UDim2.fromOffset(224, 8)
            ),
            scope:Computed(function(use, scope: typeof(scope))
                if use(data.ExchangeSection) == "Shop" then
                    return {
                        scope:Text({
                            Text = "Earn event currency in missions and exchange it for rewards.",
                            Size = UDim2.fromOffset(770, 40),
                            Position = UDim2.fromOffset(464, 12),
                            TextSize = 18,
                            Body = true
                        }),
                        scope:BlackVirtualScroller({
                            Size = UDim2.fromOffset(1264, 544),
                            Position = UDim2.fromOffset(8, 68),
                            AnchorPoint = Vector2.zero,
                            Gradient = props.Gradient,
                            UIScale = uiScale,
                            ScrollBarThickness = scrollbarSize,
                            ScrollingDirection = Enum.ScrollingDirection.Y,
                            ScrollingFrameConstructor = Components.VirtualGrid,
                            ItemWidth = 224,
                            ItemHeight = 320,
                            ItemPadding = 12,
                            ItemCount = scope:Length(data.Shop.Items),
                            PaddingLeft = UDim.new(0, 16),
                            PaddingRight = UDim.new(0, 16),
                            PaddingTop = UDim.new(0, 16),
                            PaddingBottom = UDim.new(0, 16),
                            RenderItem = function(itemScope, index)
                                local itemStates = itemScope:ShopItemProcessor({
                                    ShopStates = data.Shop,
                                    Info = itemScope:KeyOf(data.Shop.Items, index)
                                })
                                return itemScope:ShopItem({
                                    Size = UDim2.fromOffset(224, 320),
                                    AnchorPoint = Vector2.zero,
                                    ItemStates = itemStates,
                                    OnPurchase = function(amount: number?)
                                        local itemIndex = peek(index)
                                        action("Purchase Event Reward", function()
                                            Actions.ShopPurchaseItem(
                                                peek(data.Shop.DataKey),
                                                peek(data.Shop.ShopKey),
                                                itemIndex,
                                                amount
                                            )
                                        end)
                                    end
                                })
                            end
                        }),
                        scope:Computed(function(use, scope: typeof(scope))
                            if #(use(data.Shop.Items) or {}) == 0 then
                                return scope:Text({
                                    Text = "No event rewards are available yet.",
                                    Size = UDim2.fromOffset(900, 48),
                                    Position = UDim2.fromOffset(190, 292),
                                    TextSize = 24,
                                    TextXAlignment = Enum.TextXAlignment.Center
                                })
                            end
                        end)
                    }
                end

                local questStates = scope:QuestDataProcessor({
                    Category = scope:KeyOf(selectedEntry, "Category"),
                    Quest = scope:KeyOf(selectedEntry, "Quest"),
                    Info = scope:KeyOf(selectedEntry, "Info"),
                    Data = scope:KeyOf(selectedEntry, "Data")
                })
                local categories = {}
                for index, category in { "Repeatable", "Daily", "Weekly", "Event" } do
                    table.insert(
                        categories,
                        tab(
                            scope,
                            category,
                            data.MissionType,
                            category,
                            UDim2.fromOffset(171, 40),
                            UDim2.fromOffset(8 + (index - 1) * 181, 72)
                        )
                    )
                end

                return {
                    categories,
                    scope:Text({
                        Text = "Complete objectives to earn event rewards.",
                        Size = UDim2.fromOffset(770, 40),
                        Position = UDim2.fromOffset(464, 12),
                        TextSize = 18,
                        Body = true
                    }),
                    scope:BlackVirtualScroller({
                        Size = scope:Computed(function(use)
                            return UDim2.fromOffset(716, if use(claimableCount) > 0 then 428 else 492)
                        end),
                        Position = UDim2.fromOffset(8, 120),
                        AnchorPoint = Vector2.zero,
                        Gradient = props.Gradient,
                        UIScale = uiScale,
                        ScrollBarThickness = scrollbarSize,
                        ItemCount = missionCount,
                        ItemHeight = 108,
                        ItemPadding = 12,
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 20),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12),
                        RenderItem = function(itemScope, index: number)
                            local entry = itemScope:KeyOf(data.FilteredMissions, index)
                            local category = itemScope:KeyOf(entry, "Category")
                            local quest = itemScope:KeyOf(entry, "Quest")
                            local itemQuestStates = itemScope:QuestDataProcessor({
                                Category = category,
                                Quest = quest,
                                Info = itemScope:KeyOf(entry, "Info"),
                                Data = itemScope:KeyOf(entry, "Data")
                            })
                            return itemScope:QuestButton({
                                QuestStates = itemQuestStates,
                                ClaimDisabled = itemScope:Computed(function(use)
                                    return claimDisabled(use(entry) or {})
                                end),
                                Gradient = props.Gradient,
                                Selected = itemScope:Computed(function(use)
                                    local selected = use(selectedMission)
                                    return selected.Category == use(category) and selected.Quest == use(quest)
                                end),
                                OnClaim = claim,
                                OnPin = pin,
                                [OnEvent("Activated")] = function()
                                    selectedMission:set(peek(entry))
                                end
                            })
                        end
                    }),
                    scope:Computed(function(use, scope: typeof(scope))
                        if use(claimableCount) > 0 then
                            return scope:PrimaryButton({
                                Size = UDim2.fromOffset(716, 56),
                                Position = UDim2.fromOffset(8, 556),
                                AnchorPoint = Vector2.zero,
                                Text = "Claim All",
                                TextSize = 24,
                                Gradient = Colors.Gradients.Green,
                                [OnEvent("Activated")] = function()
                                    local entries = peek(data.FilteredMissions) or {}
                                    action("Claim All Missions", function()
                                        for _, entry in entries do
                                            if entry.Claimable and not claimDisabled(entry) then
                                                Actions.ClaimQuest(entry.Category, entry.Quest)
                                            end
                                        end
                                    end)
                                end
                            })
                        end
                    end),
                    scope:New "Frame" {
                        Name = "MissionDetails",
                        Size = UDim2.fromOffset(536, 540),
                        Position = UDim2.fromOffset(736, 72),
                        BackgroundTransparency = 1,
                        [Children] = scope:QuestView({
                            Size = UDim2.fromScale(1, 1),
                            Selection = selectedMission,
                            QuestStates = questStates,
                            ClaimDisabled = scope:Computed(function(use)
                                return claimDisabled(use(selectedEntry))
                            end),
                            CategoryStates = data.Missions,
                            Gradient = props.Gradient,
                            UIScale = uiScale,
                            OnClaim = claim,
                            OnPin = pin
                        })
                    },
                    scope:Computed(function(use, scope: typeof(scope))
                        if use(missionCount) == 0 then
                            return scope:Surface({
                                Size = UDim2.fromOffset(536, 540),
                                Position = UDim2.fromOffset(736, 72),
                                Gradient = props.Gradient,
                                Content = {
                                    scope:Text({
                                        Text = "No Missions Available",
                                        Size = UDim2.fromOffset(472, 48),
                                        Position = UDim2.fromOffset(32, 208),
                                        TextSize = 28,
                                        TextXAlignment = Enum.TextXAlignment.Center
                                    }),
                                    scope:Text({
                                        Text = "Select another mission type to see its objectives and rewards.",
                                        Size = UDim2.fromOffset(448, 64),
                                        Position = UDim2.fromOffset(44, 258),
                                        TextSize = 18,
                                        Body = true,
                                        TextXAlignment = Enum.TextXAlignment.Center
                                    })
                                }
                            })
                        end
                    end)
                }
            end)
        }
    }
end
