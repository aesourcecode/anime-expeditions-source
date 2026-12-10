local Fusion = require("@packages/Fusion")
local Types = require(script.Parent.Types)
local UI = require(script.Parent.UI)
local G = UI.Theme.Gradients

export type Contract = Types.Quest & { Map: string, Contribution: string }
export type Data = {
    Name: string,
    Motto: string,
    Level: number,
    MemberCount: number,
    MemberLimit: number,
    Role: string,
    Rank: number,
    BannerMap: string,
    ResetLabel: string,
    Contracts: { Contract },
    Members: { { Name: string, Role: string } }?,
    Vault: { Types.Reward }?
}
export type Properties = Types.Properties<Data>

return function(scope: Fusion.Scope, props: Properties)
    local scope = UI.Scope(scope, props)
    local page = scope:Value("Contracts")
    local selection = scope:Value("expeditions")

    return UI.Shell(scope, props, "Guild Operations", G.Guild, 1300, 720, {
        scope:Computed(function(use, scope)
            local data = use(props.Data)
            if not data then
                return UI.Empty(scope, "Join a guild to view its operations.", 0, 0, 1268, 520)
            end
            local contract = data.Contracts[1]
            for _, entry in data.Contracts do
                if entry.Id == use(selection) then
                    contract = entry
                end
            end
            local function contracts()
                return {
                    UI.Panel(scope, "Contracts", 228, 164, 600, 464, {
                        UI.Header(scope, "Weekly Contracts", nil, 12, 12, 576, G.Green, data.ResetLabel, 118, {
                            BadgeIcon = "Clock"
                        }),
                        scope:VirtualScroller({
                            UIScale = props.DeviceScale,
                            Name = "ContractList",
                            Size = UDim2.fromOffset(592, 398),
                            Position = UDim2.fromOffset(4, 58),

                            [Fusion.Children] = UI.Padding(scope, 8, 8, 16, 8),
                            ItemCount = #data.Contracts,
                            ItemHeight = 112,
                            ItemPadding = 12,
                            BackgroundTransparency = 1,
                            ScrollBarThickness = 4,
                            ScrollBarImageColor3 = UI.Theme.Muted,
                            RenderItem = function(rowScope, index)
                                local entry = data.Contracts[index]

                                return rowScope:Button({
                                    Size = UDim2.fromOffset(568, 112),
                                    DisableScaling = true,
                                    Position = UDim2.new(),
                                    AnchorPoint = Vector2.zero,

                                    [Fusion.OnEvent("Activated")] = function()
                                        selection:set(entry.Id)
                                    end,

                                    Content = UI.Panel(
                                        rowScope,
                                        "Contract",
                                        0,
                                        0,
                                        568,
                                        112,
                                        {
                                            UI.Map(rowScope, entry.Map, 12, 12, 96, 88),
                                            if entry == contract
                                                then UI.Decal(rowScope, 114, 0, 454, 112, G.Green)
                                                else nil,
                                            if entry == contract
                                                then rowScope:ShineSwipe({
                                                    Size = UDim2.fromScale(1, 1),
                                                    Gradient = G.Green,
                                                    BackgroundTransparency = 0.85,
                                                    Lifetime = 1,
                                                    Rotation = 0,
                                                    CornerRadius = UDim.new(0, 6),
                                                    ZIndex = 4
                                                })
                                                else nil,
                                            UI.TextStack(
                                                rowScope,
                                                {
                                                    {
                                                        Text = entry.Title,
                                                        Role = "Card",
                                                        Options = { Gradient = G.Yellow }
                                                    },
                                                    {
                                                        Text = entry.Description,
                                                        Role = "Description"
                                                    }
                                                },
                                                124,
                                                36,
                                                428,
                                                {
                                                    Name = "ContractCopy",
                                                    CenterY = true,
                                                    Gap = 2
                                                }
                                            ),
                                            UI.Progress(
                                                rowScope,
                                                124,
                                                70,
                                                428,
                                                entry.Progress,
                                                entry.Goal,
                                                if entry.Progress >= entry.Goal then G.Green else G.BrightBlue,
                                                if entry.Claimed then "Claimed" else nil
                                            )
                                        },
                                        UI.SurfaceOptions(
                                            if entry == contract then G.Green else G.BrightBlue,
                                            entry == contract
                                        )
                                    )
                                })
                            end
                        })
                    }),
                    if contract
                        then UI.Panel(scope, "ContractDetails", 848, 164, 420, 364, {
                            UI.Header(
                                scope,
                                contract.Title,
                                if contract.Progress >= contract.Goal then "Contract Complete" else "Guild Contract",
                                12,
                                12,
                                396,
                                G.Green
                            ),
                            UI.Panel(scope, "TeamProgress", 16, 80, 388, 64, {
                                UI.Text(scope, "Team Progress", 12, 6, 232, 26, "Label"),
                                UI.Text(scope, `{contract.Progress} / {contract.Goal}`, 244, 6, 132, 26, "Label", {
                                    Align = Enum.TextXAlignment.Right,
                                    Color = G.Green.Keypoints[1].Value
                                }),
                                UI.Track(scope, 12, 41, 364, contract.Progress, contract.Goal, G.Green)
                            }, { Black = true }),
                            UI.Rewards(scope, "Rewards", contract.Rewards, 16, 156, 388, {
                                DeviceScale = props.DeviceScale
                            }),
                            UI.Text(scope, "Your Contribution", 16, 332, 196, 24, "Meta", { Color = UI.Theme.Muted }),
                            UI.Text(scope, contract.Contribution, 212, 332, 192, 24, "Meta", {
                                Align = Enum.TextXAlignment.Right
                            })
                        })
                        else UI.Empty(scope, "No contracts are currently available.", 848, 164, 420, 384),
                    if contract
                        then UI.ActionButton(
                            scope,
                            props,
                            if contract.Claimed then "Claimed" else "Claim Reward",
                            848,
                            548,
                            420,
                            G.Green,
                            function()
                                UI.Emit(props, "ClaimGuildContract", { Id = contract.Id })
                            end,
                            {
                                Disabled = contract.Progress < contract.Goal
                                    or contract.Claimed
                                    or props.OnAction == nil,
                                Attention = true
                            }
                        )
                        else nil
                }
            end
            local content
            if use(page) == "Contracts" then
                content = contracts()
            elseif use(page) == "Members" then
                local rows = {}
                for _, member in data.Members or {} do
                    table.insert(rows, { member.Name, member.Role })
                end
                content = UI.Panel(scope, "Members", 228, 164, 1040, 464, {
                    UI.Header(scope, "Guild Members", nil, 16, 16, 1008, G.Green),
                    UI.Stats(scope, rows, 16, 74, 1008, 372, props.DeviceScale)
                })
            elseif use(page) == "Vault" then
                content = UI.Panel(scope, "Vault", 228, 164, 1040, 464, {
                    UI.Rewards(scope, "Guild Vault", data.Vault or {}, 16, 16, 1008, {
                        DeviceScale = props.DeviceScale
                    })
                })
            elseif use(page) == "Settings" then
                content = UI.Panel(scope, "Settings", 228, 164, 1040, 264, {
                    UI.Header(scope, "Guild Settings", nil, 16, 16, 1008, G.Green),
                    UI.Text(
                        scope,
                        "Manage the guild name, banner, and member permissions.",
                        20,
                        86,
                        1000,
                        42,
                        "Body",
                        { Wrap = true }
                    ),
                    UI.ActionButton(scope, props, "Manage Guild", 20, 170, 300, G.Green, function()
                        UI.Emit(props, "OpenGuildSettings")
                    end, {
                        Disabled = props.OnAction == nil or (data.Role ~= "Officer" and data.Role ~= "Leader")
                    })
                })
            else
                content = UI.Panel(scope, "Overview", 228, 164, 1040, 464, {
                    UI.Header(scope, "Guild Overview", nil, 16, 16, 1008, G.Green),
                    UI.Stats(scope, {
                        { "Guild Level", tostring(data.Level) },
                        { "Members", `{data.MemberCount} / {data.MemberLimit}` },
                        { "Rank", `#{data.Rank}` },
                        { "Weekly Contracts", tostring(#data.Contracts) }
                    }, 16, 74, 1008),
                    UI.Button(scope, "View Contracts", 20, 286, 300, G.Green, function()
                        page:set("Contracts")
                    end)
                })
            end

            return {
                UI.Panel(scope, "GuildBanner", 0, 0, 1268, 144, {
                    UI.Map(scope, data.BannerMap, 0, 0, 1268, 144),
                    UI.Frame(scope, "IdentityBacking", 0, 0, 880, 144, {
                        scope:New "UIGradient" { Transparency = NumberSequence.new(0.07, 1) }
                    }, { BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(0, 31, 25) }),
                    scope:New "ImageLabel" {
                        Size = UDim2.fromOffset(108, 108),
                        Position = UDim2.fromOffset(20, 18),
                        BackgroundTransparency = 1,
                        Image = UI.Images.MenuIcons.Guild
                    },
                    UI.TextStack(scope, {
                        { Text = data.Name, Role = "Feature" },
                        { Text = data.Motto, Role = "Helper" }
                    }, 154, 22, 740, { Name = "GuildIdentity" }),
                    UI.Badge(scope, `Level {data.Level}`, 154, 88, 102, nil, 32),
                    UI.Badge(scope, `{data.MemberCount} / {data.MemberLimit} Members`, 268, 88, 194, nil, 32, {
                        Icon = "Friend"
                    }),
                    UI.Badge(scope, data.Role, 474, 88, 120, nil, 32, { Icon = "Shield" }),
                    UI.Panel(scope, "GuildRank", 1076, 24, 168, 96, {
                        scope:New "ImageLabel" {
                            Size = UDim2.fromOffset(44, 44),
                            Position = UDim2.fromOffset(14, 24),
                            BackgroundTransparency = 1,
                            Image = UI.Images.Icons_26px.Trophy,
                            ImageColor3 = G.Yellow.Keypoints[1].Value
                        },
                        UI.TextStack(scope, {
                            {
                                Text = `#{data.Rank}`,
                                Role = "Feature",
                                Options = { Gradient = G.Yellow }
                            },
                            {
                                Text = "Guild Rank",
                                Role = "Meta",
                                Options = { Color = UI.Theme.Muted }
                            }
                        }, 70, 48, 86, { Name = "RankCopy", CenterY = true })
                    }, {
                        Fill = Color3.fromRGB(7, 19, 15),
                        BorderColor = Color3.fromRGB(23, 72, 55)
                    })
                }),
                content
            }
        end),
        UI.Navigation(
            scope,
            { "Overview", "Contracts", "Members", "Vault", "Settings" },
            page,
            0,
            164,
            208,
            464,
            G.Green,
            props.DeviceScale
        )
    })
end
