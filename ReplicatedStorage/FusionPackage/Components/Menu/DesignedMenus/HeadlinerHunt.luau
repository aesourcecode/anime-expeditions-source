local Fusion = require("@packages/Fusion")
local Types = require(script.Parent.Types)
local UI = require(script.Parent.UI)
local G = UI.Theme.Gradients
local Children = Fusion.Children

export type Data = {
    Targets: { Types.Target },
    Events: {
        {
            Id: string,
            Name: string,
            Category: string,
            Timer: string,
            Map: string,
            Label: string?,
            Gradient: string?
        }
    }?
}
export type Properties = Types.Properties<Data>

return function(scope: Fusion.Scope, props: Properties)
    local scope = UI.Scope(scope, props)
    local selection = scope:Value("Benimaru")
    local collapsed = scope:Value({})
    local selected = scope:Computed(function(use)
        local targets = (use(props.Data) or {}).Targets or {}
        for _, target in targets do
            if target.Id == use(selection) then
                return target
            end
        end

        return targets[1]
    end)
    return UI.Screen(scope, props, "Events", G.Red, {

        UI.Panel(scope, "NavigationFoundation", -48, -160, 448, 1080, nil, {
            Black = true,
            Fill = Color3.fromRGB(10, 10, 12),
            Transparency = 0.12
        }),
        UI.Frame(scope, "EventNavigation", 0, 0, 368, 740, {
            scope:Computed(function(use, scope)
                local rows, top = {}, 0
                local events = (use(props.Data) or {}).Events or {}
                for _, category in { "Featured Events", "Active Events" } do
                    local count = 0
                    for _, event in events do
                        if event.Category == category then
                            count += 1
                        end
                    end
                    local isCollapsed = use(collapsed)[category]
                    table.insert(
                        rows,
                        scope:Button({
                            Size = UDim2.fromOffset(368, 34),
                            Position = UDim2.fromOffset(0, top),
                            AnchorPoint = Vector2.zero,
                            DisableScaling = true,

                            [Fusion.OnEvent("Activated")] = function()
                                local value = table.clone(Fusion.peek(collapsed))
                                value[category] = not value[category]
                                collapsed:set(value)
                            end,

                            Content = scope:ThemedBlock({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                Theme = "FutureGray",

                                Overlay = {
                                    UI.Text(scope, `{category} ({count})`, 12, 0, 310, 34, "Label", {
                                        Color = UI.Theme.Muted
                                    }),
                                    scope:Icon_26px({
                                        Size = UDim2.fromOffset(18, 18),
                                        Position = UDim2.fromOffset(336, 8),
                                        Icon = if isCollapsed
                                            then UI.Images.Icons_26px.RightArrow
                                            else UI.Images.Icons_26px.DownArrow
                                    })
                                }
                            })
                        })
                    )
                    top += 48
                    if not isCollapsed then
                        for _, event in events do
                            if event.Category ~= category then
                                continue
                            end
                            local active = event.Id == "HeadlinerHunt"
                            local gradient = G[event.Gradient or "Blue"] or G.Blue
                            table.insert(
                                rows,
                                scope:EventButton({
                                    Name = event.Id,
                                    Size = UDim2.fromOffset(368, 108),
                                    Position = UDim2.fromOffset(0, top),
                                    Selected = active,
                                    TextSize = 20,
                                    LabelTextSize = 14,
                                    TimerTextSize = 14,
                                    TimerGap = 6,
                                    ContentInset = if active then 42 else 20,
                                    DecalTransparency = if active then 0.6 else 1,
                                    FillTransparency = if active then 0.25 else 0.9,
                                    EventStates = {
                                        EventId = event.Id,
                                        DisplayName = event.Name,
                                        Label = event.Label or "Limited Event",
                                        TimerText = event.Timer,
                                        ActiveGradient = gradient,
                                        BackgroundImage = UI.MapImage(event.Map),
                                        HasNotification = false
                                    },

                                    [Fusion.OnEvent("Activated")] = function()
                                        UI.Emit(props, "OpenEvent", { Id = event.Id })
                                    end
                                })
                            )
                            top += 120
                        end
                    end
                    top += 12
                end

                return rows
            end)
        }),
        UI.Panel(scope, "EventNavigationActions", -16, 788, 400, 84, {
            UI.Button(scope, "Back", 16, 14, 168, G.Grey, props.OnClose, { Height = 56 }),
            UI.ActionButton(scope, props, "Calendar", 200, 14, 184, G.Blue, function()
                UI.Emit(props, "OpenCalendar")
            end, { Height = 56, Disabled = props.OnAction == nil })
        }),
        UI.Text(scope, "Headliner", 1160, -128, 630, 88, "Title", {
            TextSize = 72,
            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Heavy, Enum.FontStyle.Italic),
            Stroke = 5
        }),
        UI.Text(scope, "Hunt", 1160, -62, 630, 106, "Title", {
            TextSize = 96,
            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Heavy, Enum.FontStyle.Italic),
            Stroke = 5
        }),
        UI.Badge(scope, "Permanent Event", 1160, 71, 212, nil, 32, { Icon = "Clock" }),
        scope:ScopeDecal({
            Position = UDim2.fromOffset(1688, -104),
            Size = UDim2.fromOffset(92, 92),
            ImageColor3 = Color3.fromRGB(220, 26, 26),

            [Children] = scope:GradientShine({
                Color = G.Red,
                Speed = 0.25,
                Interval = 0.5,
                Rotation = 45
            })
        }),
        scope:Computed(function(use, scope)
            local target = use(selected)
            if not target then
                return UI.Empty(scope, "No headliners are currently available.", 400, 204, 1350, 420)
            end
            local targets = (use(props.Data) or {}).Targets or {}
            local portraits = {}
            for index, entry in targets do
                local x = 20 + (index - 1) * 164
                local active = entry.Id == target.Id
                table.insert(
                    portraits,
                    scope:HeadlinerUnitButton({
                        Name = entry.Id,
                        Size = UDim2.fromOffset(140, 180),
                        Position = UDim2.fromOffset(x, 56),
                        AnchorPoint = Vector2.zero,
                        Unit = entry.Asset,
                        Label = "",
                        TextSize = 18,
                        TextTransparency = 0,
                        CameraDistance = 10,
                        DisplayName = if entry.Locked then "Unknown" else entry.DisplayName,
                        Locked = entry.Locked,
                        Selected = active,
                        Interactable = not entry.Locked,
                        Claimable = not entry.Locked and not entry.Claimed and entry.Level >= entry.Goal,

                        [Fusion.OnEvent("Activated")] = function()
                            if not entry.Locked then
                                selection:set(entry.Id)
                            end
                        end
                    })
                )
            end
            local steps = {}
            for index, label in { "Obtain", "Train", "Evolve" } do
                local detail = if index == 1
                    then (if target.Obtained then "Complete" else "Not Obtained")
                    elseif index == 2 then `Level {target.Level} / {target.Goal}`
                    else (if target.Evolved then "Complete" else "Locked")
                table.insert(
                    steps,
                    UI.Panel(scope, label, 20 + (index - 1) * 220, 44, 192, 56, {
                        if index == 1 and target.Obtained
                            then UI.Marker(scope, "", 8, 13, 30, G.Green, "Check")
                            elseif index == 3 and not target.Evolved then UI.Marker(
                                scope,
                                "",
                                8,
                                13,
                                30,
                                G.Grey,
                                "Locked"
                            )
                            else UI.Marker(scope, tostring(index), 8, 13, 30, G.BrightBlue),
                        UI.TextStack(scope, {
                            { Text = label, Role = "Label" },
                            {
                                Text = detail,
                                Role = "Meta",
                                Options = {
                                    Color = if index == 1 and target.Obtained
                                        then Color3.fromRGB(135, 255, 0)
                                        else UI.Theme.Muted
                                }
                            }
                        }, 48, 28, 132, { Name = "StepCopy", CenterY = true })
                    }, { Black = true, BorderColor = UI.Theme.Edge })
                )
                if index < 3 then
                    table.insert(
                        steps,
                        scope:Icon_26px({
                            Position = UDim2.fromOffset(219 + (index - 1) * 220, 63),
                            Size = UDim2.fromOffset(14, 18),
                            Icon = UI.Images.Icons_26px.RightArrow
                        })
                    )
                end
            end

            return {
                UI.FeaturedUnit(scope, target.Asset, 452, -26, 646, 792, props, {
                    Distance = 7.5,
                    Color = G.Red.Keypoints[1].Value,
                    OutlineColor = G.Red.Keypoints[2].Value,
                    OutlineTransparency = 0.5
                }),
                UI.Frame(scope, "HeadlinerNameplate", 595, 774, 360, 92, {
                    scope:New "ImageLabel" {
                        Size = UDim2.fromOffset(416, 184),
                        Position = UDim2.fromOffset(-28, -46),
                        BackgroundTransparency = 1,
                        Image = UI.Images.MenuHeader.Background,
                        ScaleType = Enum.ScaleType.Stretch,
                        ImageColor3 = Color3.fromRGB(110, 110, 110),

                        [Children] = scope:New "UIGradient" {
                            Color = UI.Gradient(target.Asset),
                            Rotation = 90
                        }
                    },
                    scope:Block({
                        Name = "HeadlinerIdentity",
                        Size = UDim2.fromOffset(312, 0),
                        Position = UDim2.fromOffset(24, 46),
                        AnchorPoint = Vector2.new(0, 0.5),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 4),

                        [Fusion.Children] = {
                            UI.Text(scope, UI.Name(target.Asset), 0, 0, 312, 0, "Feature", {
                                Align = Enum.TextXAlignment.Center,
                                AutomaticSize = Enum.AutomaticSize.Y,
                                LayoutOrder = 1
                            }),
                            UI.Frame(scope, "HeadlinerMetadata", 0, 0, 312, 26, {
                                UI.Text(scope, "Selected Headliner", 20, 0, 156, 26, "Meta", {
                                    Align = Enum.TextXAlignment.Center,
                                    Color = UI.Theme.Muted
                                }),
                                UI.Badge(
                                    scope,
                                    (UI.Info(target.Asset).Rarity or "") .. " Unit",
                                    186,
                                    0,
                                    106,
                                    nil,
                                    26,
                                    { Gradient = UI.Gradient(target.Asset) }
                                )
                            }, { LayoutOrder = 2 })
                        }
                    })
                }),
                UI.Panel(scope, "HeadlinerSelection", 1152, 128, 672, 256, {
                    UI.Text(scope, "Choose a Headliner", 20, 4, 430, 36, "Section"),
                    UI.Badge(scope, `{#targets} Targets`, 532, 9, 120),
                    portraits
                }),
                UI.Panel(scope, "HuntProgress", 1152, 404, 672, 156, {
                    UI.Text(scope, "Hunt Progress", 20, 4, 360, 32, "Section"),
                    UI.Text(scope, target.DisplayName or UI.Name(target.Asset), 400, 4, 252, 32, "Meta", {
                        Align = Enum.TextXAlignment.Right,
                        Color = UI.Theme.Muted
                    }),
                    steps,
                    UI.Track(scope, 20, 124, 632, target.Level, target.Goal, G.BrightBlue)
                }),
                UI.Panel(scope, "TrainingRewards", 1152, 580, 672, 182, {
                    UI.Text(scope, "Training Rewards", 20, 4, 380, 32, "Section"),
                    UI.Panel(scope, "RewardWell", 20, 50, 632, 116, nil, { Black = true, BorderColor = UI.Theme.Edge }),
                    UI.Badge(
                        scope,
                        if target.Claimed
                            then "Claimed"
                            elseif target.Level >= target.Goal then "Ready to Claim"
                            else "In Progress",
                        486,
                        8,
                        166
                    ),
                    UI.Slot(scope, target.Rewards[1] or { Asset = "Gem" }, 40, 68, 80),
                    if target.Rewards[2] then UI.Slot(scope, target.Rewards[2], 144, 68, 80) else nil,
                    UI.Frame(scope, "MilestoneDivider", 252, 66, 2, 84, nil, {
                        BackgroundTransparency = 0,
                        BackgroundColor3 = UI.Theme.Edge
                    }),
                    UI.TextStack(scope, {
                        {
                            Text = "Next Milestone",
                            Role = "Meta",
                            Options = { Color = UI.Theme.Muted }
                        },
                        {
                            Text = `Reach Level {target.Goal}`,
                            Role = "Strong",
                            Options = { TextSize = 20 }
                        },
                        {
                            Text = "More levels to finish training.",
                            Role = "Description",
                            Options = { Color = UI.Theme.Muted }
                        }
                    }, 276, 108, 360, { Name = "MilestoneCopy", CenterY = true, Gap = 2 })
                }),
                UI.Panel(scope, "EventActions", 1152, 780, 672, 84, nil),
                UI.ActionButton(
                    scope,
                    props,
                    if target.Claimed then "Claimed" else "Claim Rewards",
                    1164,
                    794,
                    208,
                    G.Green,
                    function()
                        UI.Emit(props, "ClaimHeadliner", { Id = target.Id, Asset = target.Asset })
                    end,
                    {
                        Height = 56,
                        Attention = true,
                        Disabled = target.Claimed or target.Level < target.Goal or props.OnAction == nil
                    }
                ),
                UI.ActionButton(scope, props, "Event Shop", 1384, 794, 208, G.BrightPurple, function()
                    UI.Emit(props, "OpenEventShop", { Id = "HeadlinerHunt" })
                end, { Height = 56, Disabled = props.OnAction == nil }),
                UI.ActionButton(scope, props, "Event Quests", 1604, 794, 208, G.BrightBlue, function()
                    UI.Emit(props, "OpenEventQuests", { Id = "HeadlinerHunt" })
                end, { Height = 56, Disabled = props.OnAction == nil })
            }
        end)
    }, function(scope)
        return {
            scope:HeadlinerBackground({
                EventStates = {
                    EventId = "HeadlinerHunt",
                    Gradient = G.Red,
                    ActiveGradient = G.Red,
                    IsActive = true
                }
            }),
            scope:ScopeDecal({
                Position = UDim2.fromScale(0.43, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromScale(0.32, 0.57),
                ImageColor3 = Color3.fromRGB(136, 20, 20),
                ImageTransparency = 0.75
            }),
            scope:DirectionalSpecks({
                Gradient = G.Red,
                Direction = -Vector2.yAxis,
                Transparency = 0.3,
                Count = 24,
                ClipsDescendants = true,
                ZIndex = 5
            })
        }
    end)
end
