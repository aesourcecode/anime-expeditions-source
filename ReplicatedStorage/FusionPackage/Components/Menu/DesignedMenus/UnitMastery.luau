local Fusion = require("@packages/Fusion")
local Types = require(script.Parent.Types)
local UI = require(script.Parent.UI)
local G = UI.Theme.Gradients

export type Path = {
    Id: string,
    Name: string,
    Gradient: string,
    Icon: string,
    Nodes: { Types.MasteryNode }
}
export type Data = { Asset: string, Level: number, Points: number, Paths: { Path } }
export type Properties = Types.Properties<Data>

return function(scope: Fusion.Scope, props: Properties)
    local scope = UI.Scope(scope, props)
    local selection = scope:Value("technique3")

    return UI.Shell(scope, props, "Unit Mastery", G.BrightPurple, 1300, 720, {
        scope:Computed(function(use, scope)
            local data = use(props.Data)
            if not data then
                return UI.Empty(scope, "Select a unit to inspect its mastery.", 0, 0, 1268, 560)
            end
            local node, selectedPath, preceding
            local completed, total = 0, 0
            local paths = {}
            for pathIndex, path in data.Paths do
                local gradient = G[path.Gradient] or G.BrightPurple
                local count, nodes = 0, {}
                local pitch = 408 / math.max(1, #path.Nodes - 1)
                for index, entry in path.Nodes do
                    total += 1
                    if entry.Unlocked then
                        completed += 1
                        count += 1
                    end
                    if entry.Id == use(selection) or not node then
                        node, selectedPath, preceding = entry, path, path.Nodes[index - 1]
                    end
                    local active = entry.Id == use(selection)
                    local x = 20 + (index - 1) * pitch
                    if index < #path.Nodes then
                        table.insert(
                            nodes,
                            UI.Line(
                                scope,
                                x + 56,
                                93,
                                pitch - 56,
                                if entry.Unlocked then gradient.Keypoints[#gradient.Keypoints].Value else nil
                            )
                        )
                    end
                    table.insert(
                        nodes,
                        UI.Button(
                            scope,
                            "",
                            x,
                            66,
                            56,
                            if entry.Unlocked or active then gradient else G.DarkGrey,
                            function()
                                selection:set(entry.Id)
                            end,
                            {
                                Height = 56,
                                Selected = active,
                                Icon = UI.Images.Icons_26px[if entry.Unlocked
                                        or active
                                        or index == 1
                                        or path.Nodes[index - 1].Unlocked
                                    then path.Icon
                                    else "Locked"],
                                IconSize = UDim2.fromOffset(28, 28)
                            }
                        )
                    )
                    if entry.Unlocked then
                        table.insert(nodes, UI.Marker(scope, "", x + 42, 58, 20, gradient, "Check"))
                    end
                end
                table.insert(
                    paths,
                    UI.Panel(scope, path.Name, 16, 80 + (pathIndex - 1) * 154, 504, 138, {
                        UI.Header(scope, path.Name, nil, 12, 12, 480, gradient, `{count} / {#path.Nodes}`, 84, {
                            Role = "Minor"
                        }),
                        nodes
                    }, { Black = true })
                )
            end
            local detail
            if node then
                local gradient = G[selectedPath.Gradient] or G.BrightPurple
                local levelReady = data.Level >= node.RequiredLevel
                local pathReady = preceding == nil or preceding.Unlocked
                local ready = levelReady and pathReady and data.Points >= node.Cost and not node.Unlocked
                local requirements = {}
                for index, requirement in
                    {
                        { levelReady, `Unit Level {node.RequiredLevel}` },
                        {
                            pathReady,
                            if preceding
                                then `{selectedPath.Name} Tier {preceding.Tier}`
                                else "No Earlier Tier Required"
                        }
                    }
                do
                    local top = 32 + (index - 1) * 48
                    table.insert(
                        requirements,
                        UI.Icon(
                            scope,
                            if requirement[1] then "Check" else "Locked",
                            16,
                            top + 14,
                            20,
                            if requirement[1] then G.Green else G.Grey
                        )
                    )
                    table.insert(requirements, UI.Text(scope, requirement[2], 48, top, 296, 48, "Meta"))
                    if index == 1 then
                        table.insert(requirements, UI.Line(scope, 12, top + 47, 336))
                    end
                end
                detail = {
                    UI.Panel(scope, "UpgradeDetails", 876, 0, 392, 532, {
                        UI.Header(
                            scope,
                            node.Name,
                            selectedPath.Name .. ` • Tier {node.Tier}`,
                            12,
                            12,
                            368,
                            gradient
                        ),
                        UI.Text(scope, node.Description, 16, 82, 360, 38, "Helper", { Wrap = true }),
                        UI.Panel(scope, "StatComparison", 16, 132, 360, 136, {
                            UI.Text(scope, "Current", 174, 12, 72, 30, "Meta", {
                                Align = Enum.TextXAlignment.Center,
                                Color = UI.Theme.Muted
                            }),
                            UI.Text(scope, "After Unlock", 232, 12, 116, 30, "Meta", {
                                Align = Enum.TextXAlignment.Center,
                                Color = UI.Theme.Muted
                            }),
                            UI.Line(scope, 12, 54, 336),
                            UI.Text(scope, node.Stat, 14, 64, 142, 54, "Meta", { Wrap = true }),
                            UI.Text(scope, node.Current, 174, 64, 72, 54, "Section", {
                                Align = Enum.TextXAlignment.Center
                            }),
                            UI.Icon(scope, "RightArrow", 249, 83, 18, G.Grey),
                            UI.Text(scope, node.Next, 272, 64, 76, 54, "Section", {
                                Align = Enum.TextXAlignment.Center,
                                Color = gradient.Keypoints[1].Value
                            })
                        }, { Black = true }),
                        UI.Panel(scope, "Requirements", 16, 288, 360, 128, {
                            UI.Text(scope, "Requirements", 12, 0, 336, 32, "Label", { Color = UI.Theme.Muted }),
                            UI.Line(scope, 12, 32, 336),
                            requirements
                        }, { Black = true }),
                        UI.Panel(scope, "UnlockCost", 16, 448, 360, 64, {
                            UI.Text(scope, "Unlock Cost", 14, 0, 192, 64, "Label"),
                            UI.Text(scope, `{node.Cost} Points`, 214, 0, 132, 64, "Label", {
                                Align = Enum.TextXAlignment.Right,
                                Color = G.Yellow.Keypoints[1].Value
                            })
                        }, { Black = true })
                    }),
                    UI.ActionButton(
                        scope,
                        props,
                        if node.Unlocked then "Unlocked" else "Unlock",
                        876,
                        556,
                        392,
                        G.Green,
                        function()
                            UI.Emit(props, "UnlockMastery", { Id = node.Id, Path = selectedPath.Id, Asset = data.Asset })
                        end,
                        { Disabled = not ready, Attention = true }
                    )
                }
            else
                detail = UI.Empty(scope, "No upgrades are available for this unit.", 876, 0, 392, 532)
            end

            return {
                UI.Panel(scope, "UnitSummary", 0, 0, 300, 628, {
                    UI.TextStack(scope, {
                        { Text = UI.Name(data.Asset), Role = "Heading" },
                        {
                            Text = (UI.Info(data.Asset).Rarity or "") .. ` • Level {data.Level}`,
                            Role = "Meta",
                            Options = { Color = UI.Gradient(data.Asset).Keypoints[1].Value }
                        }
                    }, 16, 20, 268, { Name = "UnitIdentity" }),
                    UI.Panel(scope, "UnitPreviewWell", 16, 84, 268, 330, {
                        UI.Unit(scope, data.Asset, 0, 0, 268, 330, nil, { CameraDistance = 10.2 })
                    }, {
                        Black = true,
                        Gradient = UI.Gradient(data.Asset),
                        Fade = 1,
                        FadeEnd = 0.86,
                        BorderColor = UI.Theme.Edge,
                        Clip = true
                    }),
                    UI.Panel(scope, "MasterySummary", 16, 434, 268, 160, {
                        UI.Text(scope, "Mastery", 12, 8, 130, 26, "Label"),
                        UI.Badge(
                            scope,
                            `{completed} / {total} ({math.floor(completed / math.max(total, 1) * 100)}%)`,
                            148,
                            8,
                            108
                        ),
                        UI.Track(scope, 12, 46, 244, completed, total, G.BrightPurple),
                        UI.Panel(scope, "AvailablePoints", 12, 74, 244, 36, {
                            UI.Text(scope, "Points Available", 12, 0, 182, 36, "Meta", { Color = UI.Theme.Muted }),
                            UI.Text(scope, tostring(data.Points), 196, 0, 36, 36, "Label", {
                                Align = Enum.TextXAlignment.Right,
                                Color = G.Yellow.Keypoints[1].Value
                            })
                        }),
                        UI.Text(scope, "Earn points in Mastery stages.", 12, 120, 244, 28, "Description", {
                            Wrap = true,
                            Color = UI.Theme.Muted
                        })
                    }, { Black = true, BorderColor = Color3.fromRGB(48, 48, 48) })
                }),
                UI.Panel(scope, "MasteryPaths", 320, 0, 536, 570, {
                    UI.Header(
                        scope,
                        "Mastery Paths",
                        "Choose a node to inspect its bonus.",
                        12,
                        12,
                        512,
                        G.BrightPurple
                    ),
                    paths,
                    UI.Text(scope, "Unlock connected nodes to advance.", 16, 542, 504, 24, "Description", {
                        Color = UI.Theme.Muted
                    })
                }),
                detail
            }
        end)
    })
end
