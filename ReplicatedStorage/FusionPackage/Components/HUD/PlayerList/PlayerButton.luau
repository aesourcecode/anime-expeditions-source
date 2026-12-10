local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    ButtonBase = require(Package.Components.Base.Button),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    PlayerIcon = require(Package.Components.Icons.Player),
    BuilderIcon = require(Package.Components.Icons.BuilderIcon),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    IsFriend = require(Package.Components.Processors.IsFriend),
    GroupRole = require(Package.Components.Processors.GroupRole),
    GuildColorProcessor = require(Package.Components.Processors.Guild.GuildColor),
    ProfileBannerProcessor = require(Package.Components.Processors.Asset.ProfileBanner)
}

type Properties = StyledBlock.Properties & ButtonBase.Properties & {
    Player: Fusion.UsedAs<Player>,
    Leaderstats: Fusion.UsedAs<{ string }>
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 32),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    CornerRadius = UDim.new(),
    DisableScaling = true
}
local SpecialPlayerIcons = {
    [3574345462] = {
        Icon = "controller",
        Filled = true,
        Tooltip = "Game Manager"
    },
    [1148018991] = {
        Icon = "face-winking",
        Filled = true,
        Tooltip = "Cada"
    },
    [616318543] = {
        Icon = "person-climbing",
        Filled = true,
        Tooltip = "Snej"
    },

    [2480376652] = {
        Icon = "github",
        Filled = true,
        Tooltip = "Solis"
    },

    -- [4065074381] = { Icon = "chart-scatter-plot", Filled = true, Tooltip = "Strange",
    -- },
    [2446781379] = {
        Icon = "moon-with-stars",
        Filled = true,
        Tooltip = "Bryan"
    },
    [5624903669] = {
        Icon = "moon-with-stars",
        Filled = true,
        Tooltip = "Noah"
    },
    [94829677] = {
        Icon = "music-note",
        Filled = true,
        Tooltip = "Damu"
    },
    [111573009] = {
        Icon = "square-face-emoji",
        Filled = true,
        Tooltip = "Mr Bee"
    }
}
local GroupRoleIcons = {
    ["Owner"] = {
        Icon = "crown",
        Filled = true,
        Tooltip = "Owner"
    },
    ["Co-Owner"] = {
        Icon = "crown",
        Filled = true,
        Tooltip = "Co-Owner"
    },
    ["Developer"] = {
        Icon = "hammer-code",
        Filled = true,
        Tooltip = "Developer"
    },
    ["Senior Tester"] = {
        Icon = "lab-beaker",
        Filled = true,
        Tooltip = "Senior Tester"
    },
    ["Wiki Staff"] = {
        Icon = "memory-card",
        Filled = false,
        Tooltip = "Wiki Team"
    },
    ["Planner"] = {
        Icon = "paint-brush",
        Filled = true,
        Tooltip = "Planner"
    }
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local player = props.Player

    -- Icon
    local userId = scope:PropertyOf(player, "UserId")
    local hasVerifiedBadge = scope:PropertyOf(player, "HasVerifiedBadge")
    local hasRobloxPlus = scope:PropertyOf(player, "HasRobloxSubscription")
    local groupRole = scope:GroupRole(player, Dependencies.Information.GroupId)
    local overheadData = scope:KeyOf(Dependencies.PlayerOverheadData, player)
    local isVip = scope:KeyOf(overheadData, "VIP")
    local isFriend = scope:IsFriend(player)

    local icon = scope:Computed(function(use, scope: typeof(scope))
        local userId = use(userId)
        if SpecialPlayerIcons[userId] then
            return SpecialPlayerIcons[userId]
        end
        local groupRole = use(groupRole)
        if GroupRoleIcons[groupRole] then
            return GroupRoleIcons[groupRole]
        end

        if use(isFriend) then
            return {
                Icon = "person-with-smaller-person",
                Filled = true,
                Tooltip = "Friend"
            }
        end
        if use(hasVerifiedBadge) then
            return {
                Icon = "verified-mono",
                Filled = true,
                Tooltip = "Verified",
                ImageColor3 = Color3.fromHex("#0066FF")
            }
        end
        if use(hasRobloxPlus) then
            return {
                Icon = "roblox-plus",
                Tooltip = "Roblox Plus"
            }
        end
    end)
    local iconImage = scope:KeyOf(icon, "Icon")
    local _hasIcon = scope:IsValid(icon)

    -- Profile Banner
    local equippedBanner = scope:TKeyOf(overheadData, { "ProfileData", "EquippedBanner" }, "DefaultBanner")
    local profileBannerStates = scope:ProfileBannerProcessor({
        Asset = equippedBanner
    })

    -- Leaderstats
    local hasLeaderstats = scope:IsFilled(props.Leaderstats)

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local hasStroke = scope:Or(isVip, profileBannerStates.HasAsset)

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8),
                PaddingTop = UDim.new(0, 4),
                PaddingBottom = UDim.new(0, 4)
            },
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:PropertyOf(player, "DisplayName"),
                TextSize = 16,
                TextTransparency = scope:Switch(isVip)({
                    Default = scope:Switch(buttonStates.Hovering)({
                        Default = 0.25,
                        [true] = 0
                    }),
                    [true] = 0
                }),
                TextGradient = scope:ScrollingGradient({
                    ColorSequence = scope:Switch(isVip)({
                        Default = Colors.Gradients.SolidWhite,
                        [true] = Colors.Gradients.Rainbow
                    }),
                    Disabled = scope:Not(isVip)
                }),
                GradientRotation = 0,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.SplitWord,
                StrokeThickness = scope:Switch(hasStroke)({
                    Default = 0,
                    [true] = 2
                }),
                StrokeTransparency = 0.5,
                FontFace = scope:Switch(isVip)({
                    Default = Font.fromName("BuilderSans", Enum.FontWeight.Regular),
                    [true] = Font.fromName("BuilderSans", Enum.FontWeight.SemiBold)
                }),
                LayoutOrder = 10,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            Icon = scope:BuilderIcon({
                Size = UDim2.fromOffset(18, 18),
                Icon = iconImage,
                Filled = scope:KeyOf(icon, "Filled"),
                ImageColor3 = scope:TKeyOf(icon, { "ImageColor3" }, Colors.White),
                LayoutOrder = -10,

                [Keys.TooltipPosition] = Vector2.new(0, 0.5),
                [Keys.Tooltip] = scope:KeyOf(icon, "Tooltip")
            }),
            Leaderstats = scope:Computed(function(use, scope: typeof(scope))
                if use(hasLeaderstats) then
                    local playerLeaderstats = scope:ChildOf(player, "leaderstats")

                    return scope:ForPairs(
                        scope:StableKeys(props.Leaderstats),
                        function(use, scope: typeof(scope), index: number)
                            local statName = scope:KeyOf(props.Leaderstats, index)
                            local valueObject = scope:ChildOf(playerLeaderstats, statName)
                            local statValue = scope:Fallback(scope:PropertyOf(valueObject, "Value"), 0)

                            return index,
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = scope:Output(Utils.convertNumber, statValue),
                                    TextSize = 16,
                                    TextTransparency = scope:Switch(buttonStates.Hovering)({
                                        Default = 0.25,
                                        [true] = 0
                                    }),
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    StrokeThickness = 0,
                                    FontFace = Font.fromName("BuilderSans", Enum.FontWeight.Regular),
                                    LayoutOrder = 100 + index,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                })
                        end
                    )
                end
            end),
            OverheadStats = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasLeaderstats) then
                    local overheadData = scope:KeyOf(Dependencies.PlayerOverheadData, player)
                    local _guildName = scope:KeyOf(overheadData, "GuildName")
                    local guildColor = scope:KeyOf(overheadData, "GuildColor")
                    local guildColorStates = scope:GuildColorProcessor({
                        Color = scope:Output(Color3.fromHex, guildColor)
                    })

                    return {
                        Level = scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = scope:KeyOf(overheadData, "Level"),
                            TextSize = 16,
                            TextTransparency = scope:Switch(buttonStates.Hovering)({
                                Default = 0.25,
                                [true] = 0
                            }),
                            TextXAlignment = Enum.TextXAlignment.Center,
                            StrokeThickness = 0,
                            FontFace = Font.fromName("BuilderSans", Enum.FontWeight.Regular),
                            LayoutOrder = 100,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Custom,
                                GrowRatio = 0.5
                            }
                        }),
                        Guild = scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = scope:KeyOf(overheadData, "GuildName"),
                            TextSize = 16,
                            TextTransparency = 0,
                            TextGradient = guildColorStates.Gradient,
                            StrokeColor = guildColorStates.StrokeColor,
                            GlowGradient = guildColorStates.GlowGradient,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            StrokeThickness = 1.5,
                            Font = Enum.Font.BuilderSansExtraBold,
                            LayoutOrder = 110,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Custom,
                                GrowRatio = 1.2
                            }
                        })
                    }
                end
            end)
        },
        Styling = {
            button:set(scope:ButtonBase(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                ZIndex = -10
            }))),
            Highlight = scope:Computed(function(use, scope: typeof(scope))
                if use(buttonStates.Hovering) and not use(buttonStates.Pressing) then
                    return scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.RobloxHighlight,
                        BackgroundTransparency = 0.92,
                        ZIndex = 10,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    }
                end
            end),
            Banner = scope:Computed(function(use, scope: typeof(scope))
                if use(profileBannerStates.HasAsset) then
                    return scope:Image({
                        Size = UDim2.new(0.5, 0, 1, -1),
                        Image = profileBannerStates.Image,
                        ImageTransparency = scope:Switch(buttonStates.Hovering)({
                            Default = 0.5,
                            [true] = 0.25
                        }),
                        ScaleType = Enum.ScaleType.Crop,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new(0, 1),
                                Rotation = 0
                            }
                        }
                    })
                end
            end)
        }
    }))
end
