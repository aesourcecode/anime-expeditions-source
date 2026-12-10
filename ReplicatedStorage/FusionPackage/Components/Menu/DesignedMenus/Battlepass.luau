local Fusion = require("@packages/Fusion")
local Types = require(script.Parent.Types)
local UI = require(script.Parent.UI)
local G = UI.Theme.Gradients

export type Level = {
    Level: number,
    Free: Types.Reward,
    Premium: Types.Reward,
    FreeClaimed: boolean?,
    PremiumClaimed: boolean?
}
export type Data = {
    Season: string,
    Level: number,
    Maximum: number,
    EXP: number,
    NextEXP: number,
    Timer: string,
    Premium: boolean,
    Levels: { Level },
    FeaturedUnit: string
}
export type Properties = Types.Properties<Data>

return function(scope: Fusion.Scope, props: Properties)
    local scope = UI.Scope(scope, props)
    local canvasPosition = scope:Value(Vector2.zero)

    return UI.Shell(scope, props, "Battlepass", G.Battlepass, 1140, 752, {
        scope:Computed(function(use, scope)
            local data = use(props.Data)
            if not data then
                return UI.Empty(scope, "The Battlepass is not available.", 0, 0, 1108, 580)
            end
            local available = 0
            for _, level in data.Levels do
                if level.Level <= data.Level then
                    if not level.FreeClaimed then
                        available += 1
                    end
                    if data.Premium and not level.PremiumClaimed then
                        available += 1
                    end
                end
            end

            return {
                UI.Pair(
                    scope,
                    `Level {data.Level} / {data.Maximum}`,
                    data.Season .. " Battlepass",
                    48,
                    0,
                    180,
                    G.Yellow.Keypoints[1].Value
                ),
                UI.Text(scope, "Battlepass EXP", 236, 0, 224, 22, "Label"),
                UI.Text(scope, `{data.EXP} / {data.NextEXP}`, 460, 0, 144, 22, "Label", {
                    Align = Enum.TextXAlignment.Right
                }),
                UI.Track(scope, 236, 28, 368, data.EXP, data.NextEXP, G.Battlepass),
                UI.Badge(scope, data.Timer, 744, 12, 152, nil, 32, { Icon = "Clock" }),
                UI.ActionButton(scope, props, "Buy Levels", 912, 0, 196, G.Battlepass, function()
                    UI.Emit(props, "BuyLevels")
                end),
                UI.Panel(scope, "PremiumOffer", 0, 80, 292, 580, {
                    UI.ShineOutline(scope, G.Battlepass, 0.6),
                    UI.Header(scope, "Premium Pass", data.Season .. " Rewards", 12, 12, 268, G.Battlepass, nil, nil, {
                        Icon = "Crown",
                        IconGradient = G.Yellow,
                        Color = G.Yellow.Keypoints[1].Value,
                        SubColor = UI.Theme.Muted
                    }),
                    UI.Panel(scope, "PremiumPreview", 12, 80, 268, 340, {
                        scope:Shine({
                            Size = UDim2.fromScale(1.5, 1.5),
                            Gradient = G.Battlepass,
                            Transparency = 0.5
                        }),
                        UI.Unit(
                            scope,
                            data.FeaturedUnit,
                            6,
                            6,
                            256,
                            326,
                            { Asset = data.FeaturedUnit, Shiny = true },
                            { CameraDistance = 9.4 }
                        ),
                        scope:DirectionalSpecks({
                            Gradient = G.Battlepass,
                            Direction = -Vector2.yAxis,
                            Count = 20,
                            Transparency = 0.3,
                            ClipsDescendants = true,
                            ZIndex = 4
                        }),
                        scope:AssetIcon({
                            Asset = "Gem",
                            Size = UDim2.fromOffset(118, 118),
                            Position = UDim2.fromOffset(20, 198),
                            AnchorPoint = Vector2.zero,
                            HideText = true,
                            Rotation = -12,
                            ZIndex = 6
                        }),
                        scope:AssetIcon({
                            Asset = "TraitReroll",
                            Size = UDim2.fromOffset(150, 150),
                            Position = UDim2.fromOffset(105, 164),
                            AnchorPoint = Vector2.zero,
                            HideText = true,
                            Rotation = 12,
                            ZIndex = 7
                        }),
                        scope:AssetIcon({
                            Asset = "EquipmentReroll",
                            Size = UDim2.fromOffset(136, 136),
                            Position = UDim2.fromOffset(63, 192),
                            AnchorPoint = Vector2.zero,
                            HideText = true,
                            Rotation = -8,
                            ZIndex = 8
                        })
                    }, { Black = true, Clip = true }),
                    UI.TextStack(
                        scope,
                        {
                            {
                                Text = "Shiny " .. UI.Name(data.FeaturedUnit),
                                Role = "Minor",
                                Options = { Gradient = G.Yellow }
                            },
                            { Text = `Level {data.Maximum} Premium Reward`, Role = "Meta" }
                        },
                        12,
                        460,
                        268,
                        {
                            Name = "PremiumRewardCopy",
                            CenterY = true,
                            Align = Enum.TextXAlignment.Center
                        }
                    ),
                    UI.ActionButton(
                        scope,
                        props,
                        if data.Premium then "Premium Owned" else "Unlock Premium",
                        16,
                        504,
                        260,
                        G.Battlepass,
                        function()
                            UI.Emit(props, "UnlockPremium")
                        end,
                        { Disabled = data.Premium, Attention = true }
                    )
                }, { Fill = Color3.fromRGB(20, 16, 7), BorderColor = Color3.fromRGB(92, 61, 18) }),
                UI.Panel(scope, "RewardTrack", 316, 80, 792, 452, {
                    scope:VirtualScroller({
                        UIScale = props.DeviceScale,
                        Name = "BattlepassTrack",
                        Size = UDim2.fromOffset(776, 444),
                        Position = UDim2.fromOffset(8, 0),

                        [Fusion.Children] = UI.Padding(scope, 8, 8, 8, 14),
                        ItemCount = #data.Levels,
                        ItemHeight = 144,
                        ItemPadding = 10,
                        CanvasPosition = canvasPosition,
                        ScrollingDirection = Enum.ScrollingDirection.X,
                        BackgroundTransparency = 1,
                        ScrollBarThickness = 6,
                        ScrollBarImageColor3 = UI.Theme.Muted,
                        RenderItem = function(rowScope, index)
                            local level = data.Levels[index]
                            local ready = level.Level <= data.Level
                            local function reward(tier, y)
                                local claimed = level[tier .. "Claimed"]
                                local enabled = ready and (tier == "Free" or data.Premium) and not claimed
                                return UI.Panel(rowScope, tier .. "RewardCell", 0, y, 144, 128, {
                                    if tier == "Premium" then UI.ShineOutline(rowScope, G.Battlepass, 0.75) else nil,
                                    UI.Slot(rowScope, level[tier], 24, 16, 96, {
                                        Claimed = claimed,
                                        Disabled = rowScope:Computed(function(use)
                                            return not enabled or use(props.Busy) or props.OnAction == nil
                                        end),
                                        OnActivated = function()
                                            if enabled then
                                                UI.Emit(props, "ClaimBattlepassReward", {
                                                    Level = level.Level,
                                                    Tier = tier
                                                })
                                            end
                                        end
                                    }),
                                    if not claimed and not enabled
                                        then UI.Badge(rowScope, "", 108, 8, 26, nil, 26, { Icon = "Locked" })
                                        else nil
                                }, {
                                    Fill = if tier == "Premium"
                                        then Color3.fromRGB(25, 20, 10)
                                        else Color3.fromRGB(10, 10, 10),
                                    BorderColor = if tier == "Premium" or level.Level == data.Level
                                        then Color3.fromRGB(92, 65, 23)
                                        else Color3.fromRGB(45, 45, 45)
                                })
                            end

                            return UI.Frame(rowScope, "Level" .. level.Level, 0, 0, 144, 421, {
                                UI.Panel(rowScope, "LevelLabel", 0, 0, 144, 32, {
                                    UI.Text(rowScope, `Level {level.Level}`, 8, 0, 128, 32, "Meta", {
                                        Align = Enum.TextXAlignment.Center
                                    })
                                }, {
                                    Gradient = if level.Level == data.Level then G.Battlepass else nil,
                                    Fill = Color3.fromRGB(24, 18, 9),
                                    BorderColor = Color3.fromRGB(65, 47, 19),
                                    Fade = 0.65,
                                    FadeEnd = 0.15
                                }),
                                reward("Free", 99),
                                reward("Premium", 293)
                            })
                        end
                    }),
                    UI.Subheader(scope, "Free Rewards", 16, 52, 760, {
                        Name = "FreeRewardsHeader",
                        Badge = `{available} Available`,
                        BadgeWidth = 142,
                        BadgeColor = G.Green.Keypoints[1].Value
                    }),
                    UI.Subheader(scope, "Premium Rewards", 16, 246, 760, {
                        Name = "PremiumRewardsHeader",
                        Icon = "Crown",
                        IconGradient = G.Yellow,
                        Color = G.Yellow.Keypoints[1].Value,
                        Gradient = G.Battlepass,
                        Badge = if data.Premium then "Premium Unlocked" else "Premium Pass Required",
                        BadgeWidth = 216
                    })
                }),
                UI.Text(scope, "Complete quests to earn Battlepass EXP.", 316, 550, 792, 24, "Helper", {
                    Color = UI.Theme.Muted
                }),
                UI.ActionButton(scope, props, "View Quests", 316, 588, 232, G.Grey, function()
                    UI.Emit(props, "OpenQuests")
                end, { Disabled = props.OnAction == nil }),
                UI.ActionButton(scope, props, `Claim Available ({available})`, 834, 588, 274, G.Green, function()
                    UI.Emit(props, "ClaimAllBattlepassRewards")
                end, { Disabled = available == 0 or props.OnAction == nil, Attention = true })
            }
        end)
    })
end
