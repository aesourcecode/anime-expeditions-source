local Fusion = require("@packages/Fusion")
local Types = require(script.Parent.Types)
local UI = require(script.Parent.UI)
local G = UI.Theme.Gradients

export type Boss = {
    Id: string,
    Asset: string,
    Map: string,
    Stage: string,
    DisplayName: string?,
    Locked: boolean?,
    Briefing: { { Title: string, Description: string } },
    Attacks: { { Title: string, Description: string } },
    Rewards: { Types.Reward },
    TeamTip: string
}
export type Data = { Bosses: { Boss } }
export type Properties = Types.Properties<Data>

return function(scope: Fusion.Scope, props: Properties)
    local scope = UI.Scope(scope, props)
    local selection = scope:Value("Burns")
    local tab = scope:Value("Overview")

    return UI.Screen(scope, props, "Boss Intel", G.Orange, {
        scope:Computed(function(use, scope)
            local bosses = (use(props.Data) or {}).Bosses or {}
            local boss = bosses[1]
            for _, entry in bosses do
                if entry.Id == use(selection) then
                    boss = entry
                end
            end
            if not boss then
                return UI.Empty(scope, "No boss intel is available.", 0, 0, 1824, 636)
            end
            local nav, rows = {}, {}
            for index, entry in bosses do
                local selected = entry == boss
                table.insert(
                    nav,
                    scope:Button({
                        Size = UDim2.fromOffset(268, if entry.Locked then 112 else 116),
                        Position = UDim2.fromOffset(16, 260 + (index - 1) * 132),
                        AnchorPoint = Vector2.zero,
                        DisableScaling = true,
                        Interactable = not entry.Locked,

                        [Fusion.OnEvent("Activated")] = function()
                            if not entry.Locked then
                                selection:set(entry.Id)
                            end
                        end,

                        Content = UI.Panel(
                            scope,
                            "BossChoice",
                            0,
                            0,
                            268,
                            if entry.Locked then 112 else 116,
                            {
                                if not entry.Locked
                                    then UI.Unit(scope, entry.Asset, 12, 12, 76, 92, nil, { CameraDistance = 8 })
                                    else UI.Icon(scope, "Locked", 24, 39, 34),
                                UI.TextStack(
                                    scope,
                                    {
                                        {
                                            Text = if entry.Locked
                                                then "Unknown"
                                                else entry.DisplayName or UI.Name(entry.Asset),
                                            Role = "Meta"
                                        },
                                        {
                                            Text = if entry.Locked
                                                then "Defeat the previous boss."
                                                elseif selected then "Selected Boss"
                                                else "View Boss",
                                            Role = "Description",
                                            Options = { Wrap = true, Color = UI.Theme.Muted }
                                        }
                                    },
                                    102,
                                    if entry.Locked then 56 else 58,
                                    150,
                                    { Name = "BossChoiceCopy", CenterY = true, Gap = 2 }
                                ),
                                if selected then UI.Decal(scope, 0, 0, 268, 116, G.Orange) else nil,
                                if selected
                                    then scope:ShineSwipe({
                                        Size = UDim2.fromScale(1, 1),
                                        Gradient = G.Orange,
                                        BackgroundTransparency = 0.85,
                                        Lifetime = 1,
                                        Rotation = 0,
                                        CornerRadius = UDim.new(0, 6),
                                        ZIndex = 4
                                    })
                                    else nil
                            },
                            if entry.Locked
                                then { Black = true, BorderColor = UI.Theme.Edge }
                                else UI.SurfaceOptions(G.Orange, selected)
                        )
                    })
                )
            end
            local entries = if use(tab) == "Attacks" then boss.Attacks else boss.Briefing
            local icons = { "Target", "Compass", "Fire" }
            local gradients = { G.BrightBlue, G.Orange, G.Red }
            for index, entry in entries do
                table.insert(
                    rows,
                    UI.BriefingRow(
                        scope,
                        entry.Title,
                        entry.Description,
                        icons[(index - 1) % 3 + 1],
                        gradients[(index - 1) % 3 + 1],
                        16,
                        150 + (index - 1) * 76,
                        652
                    )
                )
            end
            local name = UI.Name(boss.Asset)
            local nameWidth = math.clamp(game:GetService("TextService"):GetTextSize(
                name,
                20,
                Enum.Font.FredokaOne,
                Vector2.new(600, 32)
            ).X + 36, 220, 480)
            return {
                UI.Panel(scope, "BossNavigation", 0, 0, 300, 764, {
                    UI.Panel(scope, "MapWell", 16, 16, 268, 224, { UI.Map(scope, boss.Map, 4, -4, 260, 230, true) }, {
                        Black = true,
                        Clip = true
                    }),
                    UI.Badge(scope, boss.Stage, 28, 184, 244, nil, 40),
                    nav
                }),
                UI.Panel(scope, "BackActions", 0, 784, 300, 88, {
                    UI.Button(scope, "Back", 12, 16, 276, G.Grey, props.OnClose)
                }),
                UI.FeaturedUnit(scope, boss.Asset, 312, 44, 806, 720, props, {
                    Distance = 8.5,
                    Rotation = 0.25,
                    Color = G.Orange.Keypoints[1].Value
                }),
                UI.Panel(scope, "BossNameplate", 720 - nameWidth / 2, 794, nameWidth, 64, {
                    UI.TextStack(
                        scope,
                        {
                            { Text = name, Role = "Card" },
                            {
                                Text = boss.Stage .. " • Boss",
                                Role = "Meta",
                                Options = { Color = UI.Theme.Muted }
                            }
                        },
                        14,
                        32,
                        nameWidth - 28,
                        {
                            Name = "BossIdentity",
                            CenterY = true,
                            Align = Enum.TextXAlignment.Center
                        }
                    )
                }, { Gradient = G.Orange, Fade = 0.87, BorderColor = Color3.fromRGB(74, 50, 25) }),
                UI.Panel(scope, "BattleBriefing", 1140, 0, 684, 382, {
                    UI.Tabs(scope, { "Overview", "Attacks", "Rewards" }, tab, 16, 16, 652, G.Orange, 52),
                    UI.Header(
                        scope,
                        if use(tab) == "Attacks"
                            then "Boss Attacks"
                            elseif use(tab) == "Rewards" then "Boss Rewards"
                            else "Battle Briefing",
                        "Study the fight and prepare your team.",
                        16,
                        82,
                        652,
                        G.Orange
                    ),
                    if use(tab) == "Rewards"
                        then UI.Rewards(scope, "Possible Rewards", boss.Rewards, 16, 150, 652, {
                            DeviceScale = props.DeviceScale
                        })
                        else rows
                }),
                UI.Panel(scope, "RewardDetails", 1140, 402, 684, 268, {
                    UI.Rewards(scope, "Possible Rewards", boss.Rewards, 16, 16, 652, {
                        DeviceScale = props.DeviceScale
                    }),
                    UI.BriefingRow(scope, "Team Tip", boss.TeamTip, "Shield", G.BrightBlue, 16, 188, 652)
                }),
                UI.Panel(scope, "BossActions", 1140, 690, 684, 88, {
                    UI.ActionButton(scope, props, "Edit Team", 16, 16, 232, G.BrightPurple, function()
                        UI.Emit(props, "EditTeam")
                    end),
                    UI.ActionButton(scope, props, "View Stage", 264, 16, 404, G.Green, function()
                        UI.Emit(props, "ViewStage", { Id = boss.Id, Map = boss.Map })
                    end, { Disabled = boss.Locked })
                })
            }
        end)
    }, function(scope)
        return scope:Computed(function(use, scope)
            local bosses = (use(props.Data) or {}).Bosses or {}
            local boss = bosses[1]
            for _, entry in bosses do
                if entry.Id == use(selection) then
                    boss = entry
                end
            end

            return {
                if boss
                    then scope:New "ImageLabel" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        Image = UI.MapImage(boss.Map),
                        ScaleType = Enum.ScaleType.Crop,
                        ImageTransparency = 0.78
                    }
                    else nil,
                scope:Shine({
                    Position = UDim2.fromScale(0.4, 0.6),
                    Size = UDim2.fromScale(0.6, 1.2),
                    Gradient = G.Orange,
                    Transparency = 0.7
                }),
                scope:DirectionalSpecks({
                    Gradient = G.Orange,
                    Direction = -Vector2.yAxis,
                    Count = 24,
                    Transparency = 0.4,
                    ClipsDescendants = true
                })
            }
        end)
    end)
end
