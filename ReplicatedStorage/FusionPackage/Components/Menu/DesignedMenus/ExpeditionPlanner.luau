local Fusion = require("@packages/Fusion")
local Types = require(script.Parent.Types)
local UI = require(script.Parent.UI)
local G = UI.Theme.Gradients

export type Stage = { Id: string, Map: string, Name: string, Description: string }
export type Data = {
    Stages: { Stage },
    Team: { Types.Reward },
    Rewards: { Types.Reward },
    EstimatedTime: string,
    EntryCost: string,
    CanStart: boolean,
    Difficulty: string,
    Started: boolean?
}
export type Properties = Types.Properties<Data>

-- NodeMapMenu keeps its connection renderer private. Compose this route from ordinary
-- frames, with the same native map previews and stage buttons.
local function routeLine(scope, points)
    local children = {}
    for index = 1, #points - 1 do
        local from, to = points[index], points[index + 1]
        local distance = (to - from).Magnitude
        local steps = math.max(1, math.floor(distance / 22))
        local function point(t)
            return from:Lerp(to, t) + Vector2.new(0, math.sin(t * math.pi) * -22)
        end
        for step = 0, steps - 1 do
            local a, b = point(step / steps), point((step + 0.52) / steps)
            local delta, center = b - a, (a + b) / 2
            table.insert(
                children,
                UI.Frame(scope, "RouteDash", center.X, center.Y, delta.Magnitude, 4, {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(1, 0)
                    },
                    scope:New "UIStroke" {
                        Thickness = 2,
                        Color = Color3.new()
                    }
                }, {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Rotation = math.deg(math.atan2(delta.Y, delta.X)),
                    BackgroundTransparency = 0,
                    BackgroundColor3 = G.Yellow.Keypoints[1].Value
                })
            )
        end
    end

    return UI.Frame(scope, "RouteConnections", 0, 0, 1344, 636, children)
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = UI.Scope(scope, props)
    local selection = scope:Value(2)

    return UI.Screen(scope, props, "Expedition Planner", G.BrightBlue, {
        scope:Computed(function(use, scope)
            local data = use(props.Data)
            if not data or #data.Stages == 0 then
                return UI.Empty(scope, "No expedition routes are available.", 0, 0, 1824, 636)
            end
            local stageIndex = math.clamp(use(selection), 1, #data.Stages)
            local stages, summaries, team, points = {}, {}, {}, {}
            local pitch = 1314 / #data.Stages
            for index, stage in data.Stages do
                local center = 236 + (index - 1) * pitch
                local top = ({ 190, 106, 154 })[(index - 1) % 3 + 1]
                local selected = stageIndex == index
                table.insert(points, Vector2.new(center, top + 18))
                table.insert(
                    stages,
                    scope:Button({
                        Size = UDim2.fromOffset(pitch - 6, 388),
                        Position = UDim2.fromOffset(center - (pitch - 6) / 2, top),
                        AnchorPoint = Vector2.zero,
                        DisableScaling = true,

                        [Fusion.OnEvent("Activated")] = function()
                            selection:set(index)
                        end,

                        Content = {
                            UI.Map(scope, stage.Map, 0, 0, pitch - 6, 342, true),
                            UI.Marker(
                                scope,
                                tostring(index),
                                (pitch - 54) / 2,
                                -6,
                                48,
                                if selected then G.BrightBlue else G.Grey
                            ),
                            UI.Panel(scope, "StageName", (pitch - 382) / 2, 306, 376, 82, {
                                UI.Text(scope, stage.Name, 12, 9, 352, 28, "Card", {
                                    Align = Enum.TextXAlignment.Center
                                }),
                                UI.Badge(
                                    scope,
                                    if selected
                                        then "Selected Stage"
                                        elseif index == 1 then "Starting Stage"
                                        elseif index == #data.Stages then "Final Stage"
                                        else stage.Description,
                                    108,
                                    42,
                                    160,
                                    nil,
                                    28
                                )
                            }, UI.SurfaceOptions(G.BrightBlue, selected))
                        }
                    })
                )
                table.insert(
                    summaries,
                    scope:Button({
                        Size = UDim2.fromOffset(420, 72),
                        Position = UDim2.fromOffset(20, 96 + (index - 1) * 88),
                        AnchorPoint = Vector2.zero,
                        DisableScaling = true,

                        [Fusion.OnEvent("Activated")] = function()
                            selection:set(index)
                        end,

                        Content = UI.Panel(scope, "RouteStage", 0, 0, 420, 72, {
                            UI.Map(scope, stage.Map, 0, 0, 112, 72, true),
                            UI.Marker(scope, tostring(index), 10, 10, 26, G.BrightBlue),
                            UI.TextStack(
                                scope,
                                {
                                    { Text = stage.Name, Role = "Strong" },
                                    {
                                        Text = stage.Description,
                                        Role = "Description",
                                        Options = { Color = UI.Theme.Muted }
                                    }
                                },
                                128,
                                36,
                                278,
                                {
                                    Name = "RouteStageCopy",
                                    CenterY = true,
                                    Gap = 2
                                }
                            )
                        }, UI.SurfaceOptions(G.BrightBlue, selected))
                    })
                )
            end
            for index, unit in data.Team do
                table.insert(
                    team,
                    UI.Slot(scope, unit, 24 + (index - 1) * 140, 10, 96, {
                        Header = if unit.Data and unit.Data.Level then `Lv. {unit.Data.Level}` else nil
                    })
                )
            end

            return {
                UI.Panel(scope, "RouteMap", 0, 0, 1344, 636, {
                    UI.Map(scope, data.Stages[1].Map, 0, 0, 1344, 636, false, 0.84),
                    UI.TextStack(scope, {
                        { Text = "Choose Your Route", Role = "Heading" },
                        {
                            Text = "A three-stage journey with shared rewards.",
                            Role = "Helper",
                            Options = { Color = UI.Theme.Muted }
                        }
                    }, 20, 16, 600, { Name = "RouteHeading" }),
                    UI.Badge(scope, "Route 01", 1196, 16, 128),
                    routeLine(scope, points),
                    stages
                }, { Fill = Color3.fromRGB(11, 15, 19), Clip = true }),
                UI.Panel(scope, "AssignedTeam", 0, 656, 1344, 210, {
                    UI.Header(scope, "Assigned Team", nil, 16, 16, 1312, G.BrightPurple, `{#data.Team} / 6 Units`, 130),
                    UI.Panel(scope, "TeamSlots", 24, 70, 872, 116, team, { Black = true }),
                    UI.Panel(scope, "TeamActions", 920, 70, 400, 116, {
                        UI.Text(scope, "Assigned to every stage.", 20, 10, 360, 24, "Helper", {
                            Color = UI.Theme.Muted
                        }),
                        UI.ActionButton(scope, props, "Edit Team", 16, 48, 368, G.BrightPurple, function()
                            UI.Emit(props, "EditTeam")
                        end)
                    }, { Black = true })
                }),
                UI.Panel(scope, "RouteSummary", 1364, 0, 460, 422, {
                    UI.Header(scope, "Route Summary", nil, 12, 12, 436, G.BrightBlue, data.Difficulty, 130),
                    UI.Text(scope, "Recommended Level 40+", 20, 58, 420, 24, "Meta", { Color = UI.Theme.Muted }),
                    summaries,
                    UI.Panel(scope, "EstimatedTime", 20, 364, 420, 42, {
                        UI.Icon(scope, "Clock", 12, 11, 20),
                        UI.Text(scope, "Estimated Time", 44, 0, 232, 42, "Label"),
                        UI.Badge(scope, data.EstimatedTime, 290, 8, 118, G.Yellow.Keypoints[1].Value)
                    })
                }),
                UI.Panel(scope, "ExpeditionRewards", 1364, 442, 460, 282, {
                    UI.Rewards(scope, "Possible Rewards", data.Rewards, 16, 16, 428, {
                        DeviceScale = props.DeviceScale
                    }),
                    UI.Stats(scope, { { "Entry Cost", data.EntryCost } }, 16, 196, 428),
                    UI.Text(scope, "Entry items are consumed when you start.", 16, 245, 428, 22, "Description", {
                        Color = UI.Theme.Muted
                    })
                }),
                UI.Panel(scope, "RouteActions", 1364, 740, 460, 88, {
                    UI.ActionButton(
                        scope,
                        props,
                        if data.Started then "Expedition Started" else "Start Expedition",
                        12,
                        16,
                        436,
                        G.Green,
                        function()
                            UI.Emit(props, "StartExpedition", {
                                Stage = data.Stages[stageIndex].Id,
                                Difficulty = data.Difficulty
                            })
                        end,
                        { Disabled = not data.CanStart or #data.Team == 0 or data.Started }
                    )
                })
            }
        end)
    })
end
