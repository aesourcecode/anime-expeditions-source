local Fusion = require("@packages/Fusion")
local Types = require(script.Parent.Types)
local UI = require(script.Parent.UI)
local G = UI.Theme.Gradients

export type Data = { Sets: { Types.RelicSet }, Found: number, Total: number }
export type Properties = Types.Properties<Data>

return function(scope: Fusion.Scope, props: Properties)
    local scope = UI.Scope(scope, props)
    local selection = scope:Value("Skybound")
    local relicSelection = scope:Value(nil)
    local selected = scope:Computed(function(use)
        local sets = (use(props.Data) or {}).Sets or {}
        for _, set in sets do
            if set.Id == use(selection) then
                return set
            end
        end

        return sets[1]
    end)
    return UI.Shell(scope, props, "Relic Collection", G.BrightPurple, 1300, 720, {
        scope:Computed(function(use, scope)
            local data = use(props.Data) or { Sets = {}, Found = 0, Total = 0 }
            local labels = {}
            for _, set in data.Sets do
                table.insert(labels, set.Id)
            end

            return {
                UI.Navigation(scope, labels, selection, 0, 0, 236, 272, G.BrightPurple, props.DeviceScale),
                UI.Panel(scope, "CollectionSummary", 0, 288, 236, 152, {
                    UI.Header(scope, "Relics Found", nil, 12, 12, 212, G.BrightPurple, nil, nil, {
                        Role = "Minor",
                        Height = 36
                    }),
                    UI.Progress(
                        scope,
                        16,
                        60,
                        204,
                        data.Found,
                        data.Total,
                        G.BrightPurple,
                        `{data.Found} / {data.Total}`,
                        80
                    ),
                    UI.Text(scope, "Complete sets to unlock their bonuses.", 16, 100, 204, 36, "Description", {
                        Wrap = true,
                        Color = UI.Theme.Muted
                    })
                })
            }
        end),
        scope:Computed(function(use, scope)
            local set = use(selected)
            if not set then
                return UI.Empty(scope, "No relic sets are available.", 256, 0, 1012, 520)
            end
            local found = 0
            local selectedRelic = set.Relics[1]
            local slots, bonusRows = {}, {}
            for _, relic in set.Relics do
                if relic.Owned then
                    found += 1
                end
                if relic.Asset == use(relicSelection) then
                    selectedRelic = relic
                end
            end
            for index, relic in set.Relics do
                local x = 24 + (index - 1) * 154
                local reward = table.clone(relic)
                reward.Data = table.clone(relic.Data or {})
                reward.Data.Locked = not relic.Owned
                table.insert(
                    slots,
                    UI.Slot(scope, reward, x, 24, 130, {
                        Selected = selectedRelic == relic,
                        Disabled = not relic.Owned,
                        HideIcons = relic.Owned,
                        OnActivated = function()
                            relicSelection:set(relic.Asset)
                        end
                    })
                )
                table.insert(
                    slots,
                    UI.Badge(
                        scope,
                        if relic.Owned then "Collected" else "Not Found",
                        x,
                        170,
                        130,
                        if relic.Owned then G.Green.Keypoints[1].Value else UI.Theme.Muted
                    )
                )
            end
            for index, bonus in set.Bonuses do
                local top = 40 + (index - 1) * 48
                table.insert(
                    bonusRows,
                    UI.Icon(
                        scope,
                        if found >= bonus.Count then "Check" else "Locked",
                        16,
                        top + 9,
                        24,
                        if found >= bonus.Count then G.Green else G.Grey
                    )
                )
                table.insert(
                    bonusRows,
                    UI.Text(scope, `{bonus.Count} Pieces: {bonus.Description}`, 52, top, 372, 42, "Meta", {
                        Wrap = true,
                        Color = if found >= bonus.Count then UI.Theme.Text else UI.Theme.Muted
                    })
                )
                if index < #set.Bonuses then
                    table.insert(bonusRows, UI.Line(scope, 16, top + 47, 408))
                end
            end
            local asset = selectedRelic and selectedRelic.Asset

            return {
                UI.Panel(scope, "RelicSet", 256, 0, 520, 612, {
                    UI.Header(
                        scope,
                        set.Name,
                        nil,
                        16,
                        16,
                        488,
                        G.BrightPurple,
                        `{found} / {#set.Relics} Collected`,
                        154
                    ),
                    UI.Panel(scope, "Relics", 16, 70, 488, 210, slots, {
                        Black = true,
                        BorderColor = Color3.fromRGB(42, 42, 42)
                    }),
                    UI.Map(scope, set.Map, 16, 296, 488, 220),
                    UI.Panel(scope, "Location", 28, 432, 464, 68, {
                        UI.Pair(
                            scope,
                            set.Map:gsub("(%l)(%u)", "%1 %2"),
                            "Explore to discover the remaining relics.",
                            16,
                            10,
                            432
                        )
                    }, { Black = true }),
                    UI.Text(
                        scope,
                        if found == #set.Relics then "Set complete!" else "Discover every relic to complete this set.",
                        20,
                        528,
                        396,
                        28,
                        "Helper",
                        { Color = UI.Theme.Muted }
                    ),
                    UI.Text(scope, `{found} / {#set.Relics}`, 420, 528, 80, 28, "Label", {
                        Align = Enum.TextXAlignment.Right,
                        Color = G.BrightPurple.Keypoints[1].Value
                    }),
                    UI.Track(scope, 20, 568, 480, found, #set.Relics, G.BrightPurple)
                }),
                if asset
                    then UI.Panel(scope, "RelicDetails", 796, 0, 472, 528, {
                        UI.Header(
                            scope,
                            UI.Name(asset),
                            (UI.Info(asset).Rarity or "") .. " Material",
                            16,
                            16,
                            440,
                            UI.Gradient(asset)
                        ),
                        UI.AssetPreview(scope, "RelicPreview", 16, 84, 440, 196, UI.Gradient(asset), {
                            scope:AssetIcon({
                                Asset = asset,
                                Size = UDim2.fromOffset(156, 120),
                                Position = UDim2.fromOffset(142, 16),
                                AnchorPoint = Vector2.zero,
                                HideText = true
                            }),
                            UI.Badge(
                                scope,
                                if selectedRelic.Owned then "Collected" else "Not Found",
                                150,
                                156,
                                140,
                                if selectedRelic.Owned then G.Green.Keypoints[1].Value else UI.Theme.Muted
                            )
                        }),
                        UI.Panel(scope, "SetBonuses", 16, 296, 440, 136, {
                            UI.Text(scope, set.Name .. " Bonuses", 16, 0, 408, 32, "Label", { Color = UI.Theme.Muted }),
                            UI.Line(scope, 16, 32, 408),
                            bonusRows
                        }, { Black = true }),
                        UI.Panel(scope, "Origin", 16, 448, 440, 64, {
                            UI.Icon(scope, "Compass", 16, 19, 26, G.BrightBlue),
                            UI.TextStack(scope, {
                                {
                                    Text = "Relic Origin",
                                    Role = "Meta",
                                    Options = { Color = UI.Theme.Muted }
                                },
                                { Text = set.Origin, Role = "Helper" }
                            }, 54, 32, 370, { Name = "OriginCopy", CenterY = true, Gap = 2 })
                        }, { Black = true })
                    })
                    else UI.Empty(scope, "This set has no relics.", 796, 0, 472, 528),
                UI.ActionButton(scope, props, "View Expedition", 796, 548, 472, G.BrightBlue, function()
                    UI.Emit(props, "ViewExpedition", { Map = set.Map, Set = set.Id })
                end, { Disabled = props.OnAction == nil })
            }
        end)
    })
end
