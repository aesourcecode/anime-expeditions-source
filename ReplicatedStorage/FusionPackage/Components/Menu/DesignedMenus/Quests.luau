local Fusion = require("@packages/Fusion")
local Types = require(script.Parent.Types)
local UI = require(script.Parent.UI)
local Theme = UI.Theme
local G = Theme.Gradients
local peek = Fusion.peek

export type Data = { Quests: { Types.Quest }, ResetLabel: string? }
export type Properties = Types.Properties<Data>

return function(scope: Fusion.Scope, props: Properties)
    local scope = UI.Scope(scope, props)
    local category = scope:Value("Daily")
    local selection = scope:Value("mastery")
    local search = scope:Value("")
    local readyOnly = scope:Value(false)
    local filtered = scope:Computed(function(use)
        local data = use(props.Data)
        local output = {}
        for _, quest in (data and data.Quests) or {} do
            local matches = use(category) == "All" or quest.Category == use(category)
            local ready = quest.Progress >= quest.Goal and not quest.Claimed
            if
                matches
                and (not use(readyOnly) or ready)
                and string.find(
                    string.lower(quest.Title .. " " .. quest.Description),
                    string.lower(use(search)),
                    1,
                    true
                )
            then
                table.insert(output, quest)
            end
        end

        return output
    end)
    local selected = scope:Computed(function(use)
        local quests = use(filtered)
        for _, quest in quests do
            if quest.Id == use(selection) then
                return quest
            end
        end

        return quests[1]
    end)
    local claimable = scope:Computed(function(use)
        local count = 0
        for _, quest in (use(props.Data) or {}).Quests or {} do
            if quest.Progress >= quest.Goal and not quest.Claimed then
                count += 1
            end
        end

        return count
    end)
    return UI.Shell(scope, props, "Quests", G.BrightBlue, 1140, 720, {
        UI.Tabs(scope, { "All", "Daily", "Weekly", "Trial", "Event" }, category, 0, 0, 1108, G.BrightBlue, 52),
        scope:VirtualScroller({
            UIScale = props.DeviceScale,
            Name = "QuestList",
            Size = UDim2.fromOffset(646, 508),
            Position = UDim2.fromOffset(-12, 60),
            ItemCount = scope:Computed(function(use)
                return #use(filtered)
            end),
            ItemHeight = 108,
            ItemPadding = 16,
            BackgroundTransparency = 1,
            ScrollBarThickness = 6,
            ScrollBarImageColor3 = Theme.Muted,

            [Fusion.Children] = UI.Padding(scope, 12, 12, 24, 12),
            RenderItem = function(rowScope, index)
                return UI.Frame(rowScope, "QuestRow", 0, 0, 610, 108, {
                    rowScope:Computed(function(use, rowScope)
                        local quest = use(filtered)[use(index)]
                        if not quest then
                            return
                        end

                        return rowScope:QuestButton({
                            Selected = (use(selected) or {}).Id == quest.Id,
                            DisplayNameWidth = if (use(selected) or {}).Id == quest.Id then 516 else 548,
                            Gradient = G.BrightBlue,
                            QuestStates = {
                                Info = rowScope:Value(quest),
                                Quest = quest.Id,
                                Category = quest.Category,
                                CategoryStates = {
                                    DisplayName = quest.Category,
                                    CategoryInfo = {}
                                },
                                DisplayName = quest.Title,
                                Description = quest.Description,
                                Claimed = quest.Claimed == true,
                                Completed = quest.Progress >= quest.Goal,
                                Locked = false,
                                Pinned = quest.Pinned == true
                            },
                            OnPin = function()
                                UI.Emit(props, "PinQuest", {
                                    Id = quest.Id,
                                    Category = quest.Category,
                                    Pinned = not quest.Pinned
                                })
                            end,

                            [Fusion.OnEvent("Activated")] = function()
                                selection:set(quest.Id)
                            end
                        })
                    end)
                })
            end
        }),
        scope:Computed(function(use, scope)
            local quest = use(selected)
            if not quest then
                return UI.Empty(scope, "No quests match these filters.", 642, 72, 466, 396)
            end
            local ready = quest.Progress >= quest.Goal and not quest.Claimed

            return {
                UI.Panel(scope, "QuestDetails", 642, 72, 466, 404, {
                    UI.Header(
                        scope,
                        quest.Title,
                        quest.Category .. " Quest",
                        12,
                        12,
                        442,
                        G.BrightBlue,
                        (use(props.Data) or {}).ResetLabel,
                        104,
                        { BadgeIcon = "Clock" }
                    ),
                    UI.Text(scope, quest.Description, 16, 84, 434, 44, "Helper", { Wrap = true }),
                    UI.Panel(scope, "StageProgress", 16, 132, 434, 76, {
                        UI.Text(scope, "Stage Progress", 12, 6, 410, 24, "Label"),
                        UI.Progress(scope, 12, 36, 410, quest.Progress, quest.Goal, G.BrightBlue)
                    }, { Black = true }),
                    UI.Rewards(scope, "Rewards", quest.Rewards, 16, 224, 434, { DeviceScale = props.DeviceScale })
                }),
                UI.ActionButton(
                    scope,
                    props,
                    if quest.Claimed then "Claimed" elseif ready then "Claim Reward" else "Incomplete",
                    642,
                    496,
                    314,
                    G.Green,
                    function()
                        UI.Emit(props, "ClaimQuest", { Id = quest.Id, Category = quest.Category })
                    end,
                    { Disabled = not ready or props.OnAction == nil, Attention = true }
                ),
                UI.ActionButton(
                    scope,
                    props,
                    if quest.Pinned then "Unpin" else "Pin",
                    968,
                    496,
                    140,
                    G.Grey,
                    function()
                        UI.Emit(props, "PinQuest", {
                            Id = quest.Id,
                            Category = quest.Category,
                            Pinned = not quest.Pinned
                        })
                    end,
                    { Icon = UI.Images.Icons_26px.Pin, Disabled = props.OnAction == nil }
                )
            }
        end),
        UI.ActionButton(
            scope,
            props,
            scope:Computed(function(use)
                return `Claim All ({use(claimable)})`
            end),
            0,
            572,
            214,
            G.Green,
            function()
                if peek(claimable) > 0 then
                    UI.Emit(props, "ClaimAllQuests")
                end
            end,
            {
                Disabled = scope:Computed(function(use)
                    return use(claimable) == 0 or props.OnAction == nil
                end)
            }
        )
    }, {
        UI.Search(scope, search, "Search quests...", 0, 8, 290),
        UI.Button(scope, "", 302, 8, 44, G.Grey, function()
            readyOnly:set(not peek(readyOnly))
        end, { Height = 44, Icon = UI.Images.Icons_26px.Filter, Selected = readyOnly }),
        UI.ActionButton(scope, props, "Achievements", 358, 8, 250, G.Grey, function()
            UI.Emit(props, "OpenAchievements")
        end, { Height = 44, Disabled = props.OnAction == nil })
    }, UI.Images.MenuIcons.Quests)
end
