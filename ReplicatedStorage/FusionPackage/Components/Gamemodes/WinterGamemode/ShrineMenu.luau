-- Winter shrine menu, opened from the shrine's prompt. Team cinders are offered to the
-- shrine; lighting it starts the leave vote, and the highest wave milestone reached sets
-- the unit drop chance.
local Players = game:GetService("Players")
local Rules = require("@game/ReplicatedStorage/Shared/WinterRules")

local Actions = require("@game/ReplicatedStorage/FusionPackage/Actions")
local Colors = require("@game/ReplicatedStorage/FusionPackage/Colors")
local Dependencies = require("@game/ReplicatedStorage/FusionPackage/Dependencies")
local Fusion = require("@packages/Fusion")
local Images = require("@game/ReplicatedStorage/FusionPackage/Images")
local Shared = require("@game/ReplicatedStorage/FusionPackage/Shared")
local State = require("@game/ReplicatedStorage/FusionPackage/State")
local Utils = require("@game/ReplicatedStorage/FusionPackage/Utils")
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Block = require("@game/ReplicatedStorage/FusionPackage/Components/Base/Block"),
    StyledBlock = require("@game/ReplicatedStorage/FusionPackage/Components/Base/StyledBlock"),
    Stroke = require("@game/ReplicatedStorage/FusionPackage/Components/Base/Stroke"),
    StyledTextLabel = require("@game/ReplicatedStorage/FusionPackage/Components/Base/StyledTextLabel"),
    PrimaryButton = require("@game/ReplicatedStorage/FusionPackage/Components/Base/PrimaryButton"),
    Bar = require("@game/ReplicatedStorage/FusionPackage/Components/Base/Bar"),
    Menu = require("@game/ReplicatedStorage/FusionPackage/Components/Base/Menu"),
    Icon_26px = require("@game/ReplicatedStorage/FusionPackage/Components/Icons/Icon_26px"),
    AssetIcon = require("@game/ReplicatedStorage/FusionPackage/Components/Icons/AssetIcon"),
    IconLabel = require("@game/ReplicatedStorage/FusionPackage/Components/HUD/Game/TopHUD/IconLabel"),
    UserInfoFromUserID = require("@game/ReplicatedStorage/FusionPackage/Components/Processors/UserInfoFromUserID")
}

export type Properties = {
    OnClose: (() -> ())?,
    Parent: Instance?
}

const CURRENCY = "WinterCinders"
const GRADIENT = Colors.Gradients.FireGradient
const REACHED_COLOR = Color3.fromRGB(40, 30, 20)
const AMOUNTS = { 10, 100 }
const MONTSERRAT_SEMIBOLD = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
const MONTSERRAT_BOLD = Font.fromName("Montserrat", Enum.FontWeight.Bold)

local BRIGHT = Utils.overlay(GRADIENT)

local function text(scope: any, props: { [any]: any })
    return scope:StyledTextLabel(Utils.merge({
        Size = UDim2.fromOffset(0, props.TextSize or 22),
        AutomaticSize = Enum.AutomaticSize.X
    }, props))
end

local function info(scope: any, value: any, layoutOrder: number?, size: number?)
    return text(scope, {
        Text = value,
        TextSize = size or 20,
        TextTransparency = 0.2,
        FontFace = MONTSERRAT_SEMIBOLD,
        LayoutOrder = layoutOrder
    })
end

local function paragraph(scope: any, value: string, layoutOrder: number?)
    return text(scope, {
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Text = value,
        TextSize = 20,
        TextTransparency = 0.2,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        FontFace = MONTSERRAT_SEMIBOLD,
        LayoutOrder = layoutOrder
    })
end

local function fill(scope: any, layoutOrder: number?)
    return scope:New "Frame" {
        Name = "Fill",
        Size = UDim2.fromOffset(0, 1),
        BackgroundTransparency = 1,
        LayoutOrder = layoutOrder,

        [Children] = scope:New "UIFlexItem" {
            FlexMode = Enum.UIFlexMode.Fill
        }
    }
end

-- Dark inner panel (DarkerGray, black stroke), the menus' section surface
local function panel(scope: any, props: { [any]: any })
    local inset = props.Inset or 14
    return scope:StyledBlock({
        Name = props.Name,
        Size = props.Size or UDim2.fromScale(1, 0),
        AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.Y,
        FillDirection = props.FillDirection,
        HorizontalAlignment = props.HorizontalAlignment,
        VerticalAlignment = props.VerticalAlignment,
        Padding = props.Padding or UDim.new(0, 10),
        LayoutOrder = props.LayoutOrder,

        [Children] = props.Outer,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, inset),
                PaddingBottom = UDim.new(0, inset),
                PaddingLeft = UDim.new(0, inset),
                PaddingRight = UDim.new(0, inset)
            },
            props.Content
        },
        Styling = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = props.Color or Colors.DarkerGray,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = UDim.new(0, 8)
                },
                scope:Stroke({
                    Thickness = 2,
                    Inset = 0,
                    CornerRadius = UDim.new(0, 8),
                    Color = Colors.Black
                })
            }
        }
    })
end

local function cinderIcon(scope: any, size: number, props: { [any]: any }?)
    return scope:AssetIcon(Utils.merge({
        Size = UDim2.fromOffset(size, size),
        Asset = CURRENCY,
        HideText = true
    }, props or {}))
end

return function(scope: Fusion.Scope, props: Properties)
    local scope: any = innerScope(scope, Fusion, State, Components)

    -- States
    local localUserId = tostring(Players.LocalPlayer.UserId)
    local shrine = scope:KeyOf(Dependencies.GameState, "Shrine")
    local shrineCinders = scope:Fallback(scope:KeyOf(shrine, "Cinders"), 0)
    local required = scope:Fallback(scope:KeyOf(shrine, "Required"), Rules.Shrine.Required)
    local contributed = scope:Fallback(scope:KeyOf(shrine, "Contributed"), {})
    local isLit = scope:KeyOf(shrine, "IsLit")
    local isVoting = scope:KeyOf(shrine, "IsVoting")
    -- The team pool lives on the game; WinterRules.Cinders.Shared = false moves it onto
    -- each player
    local cinders = scope:Fallback(
        scope:KeyOf(Dependencies.GameState, "Cinders"),
        scope:KeyOf(Dependencies.GamePlayerState, "Cinders"),
        0
    )
    local wave = scope:Fallback(Shared.GameStates.CurrentWave, 0)

    local fraction = scope:Computed(function(use)
        return math.clamp((use(shrineCinders) or 0) / math.max(use(required) or 1, 1), 0, 1)
    end)
    -- One row per contributor, kept while their amount changes
    local contributors = scope:Computed(function(use)
        local output = {}
        for key in use(contributed) or {} do
            output[key] = true
        end
        return output
    end)
    local contributorCount = scope:Computed(function(use)
        local count = 0
        for _ in use(contributed) or {} do
            count += 1
        end
        return count
    end)
    local canOffer = scope:Computed(function(use)
        return not use(isLit) and not use(isVoting) and (use(cinders) or 0) > 0
    end)

    -- Functions
    local function offer(amount: number?)
        if not Fusion.peek(canOffer) then
            return
        end
        Actions.SendGameRequest("ContributeShrine", amount or Fusion.peek(cinders))
    end

    -- Shrine fill: big count, thin bar
    local function progress(scope: any, layoutOrder: number?)
        return scope:Block({
            Name = "Progress",
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Padding = UDim.new(0, 8),
            LayoutOrder = layoutOrder,

            [Children] = {
                Count = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 6),

                    [Children] = {
                        Icon = cinderIcon(scope, 36, { LayoutOrder = 1 }),
                        text(scope, {
                            Text = scope:Computed(function(use)
                                local total = Utils.transparency(`/ {Utils.formatNumber(use(required))}`, 0.3)
                                return `{Utils.formatNumber(use(shrineCinders))} {total}`
                            end),
                            TextSize = 32,
                            TextGradient = BRIGHT,
                            RichText = true,
                            LayoutOrder = 2
                        }),
                        fill(scope, 3),
                        Percent = text(scope, {
                            Text = scope:Computed(function(use)
                                return `{math.floor(use(fraction) * 100)}% lit`
                            end),
                            TextSize = 22,
                            LayoutOrder = 4
                        })
                    }
                }),
                Bar = scope:Bar({
                    Size = UDim2.new(1, 0, 0, 18),
                    Progress = fraction,
                    Gradient = GRADIENT,
                    Divisions = 4,
                    LayoutOrder = 10
                })
            }
        })
    end

    local function offerButton(scope: any, label: any, amount: number?, layoutOrder: number)
        return scope:New "Frame" {
            Name = if amount then `Offer{amount}` else "OfferAll",
            Size = UDim2.fromOffset(0, 56),
            BackgroundTransparency = 1,
            LayoutOrder = layoutOrder,

            [Children] = {
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Custom,
                    GrowRatio = if amount then 1 else 1.6
                },
                scope:PrimaryButton({
                    Text = label,
                    TextSize = 24,
                    Gradient = if amount then GRADIENT else Colors.Gradients.Green,
                    Alignment = "Center",
                    Disabled = scope:Not(canOffer),

                    [OnEvent("Activated")] = function()
                        offer(amount)
                    end,

                    Content = cinderIcon(scope, 26, {
                        ImageTransparency = scope:Switch(canOffer)({
                            [true] = 0,
                            [false] = 0.5
                        })
                    })
                })
            }
        }
    end

    local function contributorRow(scope: any, key: string)
        local amount = scope:Fallback(scope:KeyOf(contributed, key), 0)
        local userId = tonumber(key) or 0
        local isLocal = key == localUserId
        local player = Players:GetPlayerByUserId(userId)
        local name = if isLocal
            then "You"
            elseif player then player.DisplayName
            else scope:UserInfoFromUserID(userId).DisplayName
        -- Ties keep a stable order by user id
        local rank = scope:Computed(function(use)
            local output = 1
            local own = use(amount)
            for otherKey, otherAmount in use(contributed) or {} do
                if otherAmount > own or (otherAmount == own and otherKey < key) then
                    output += 1
                end
            end
            return output
        end)

        return scope:StyledBlock({
            Name = key,
            Size = UDim2.new(1, 0, 0, 48),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 10),
            LayoutOrder = rank,

            Content = {
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 14)
                },
                Rank = text(scope, {
                    Text = scope:Output(tostring, rank),
                    TextSize = 22,
                    TextTransparency = 0.35,
                    LayoutOrder = 1
                }),
                Name = text(scope, {
                    Text = name,
                    TextSize = 22,
                    TextGradient = if isLocal then BRIGHT else nil,
                    LayoutOrder = 2
                }),
                fill(scope, 3),
                Icon = cinderIcon(scope, 26, { LayoutOrder = 4 }),
                Amount = text(scope, {
                    Text = scope:Output(Utils.formatNumber, amount),
                    TextSize = 22,
                    LayoutOrder = 5
                })
            },
            Styling = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = if isLocal then 0 else 0.4,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(0, 6)
                    },
                    if isLocal
                        then scope:Stroke({
                            Thickness = 2,
                            Inset = 1,
                            CornerRadius = UDim.new(0, 6),
                            Color = Colors.White,
                            Transparency = 0.4,

                            [Children] = scope:New "UIGradient" {
                                Color = GRADIENT,
                                Rotation = 90
                            }
                        })
                        else nil
                }
            }
        })
    end

    local function contributorList(scope: any, layoutOrder: number?)
        return scope:Block({
            Name = "Contributors",
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Padding = UDim.new(0, 8),
            LayoutOrder = layoutOrder,

            [Children] = {
                Header = scope:Block({
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 8),

                    [Children] = {
                        text(scope, { Text = "Offered", TextSize = 24, LayoutOrder = 1 }),
                        info(
                            scope,
                            scope:Computed(function(use)
                                local count = use(contributorCount)
                                return if count == 1 then "1 player" else `{count} players`
                            end),
                            2,
                            18
                        )
                    }
                }),
                List = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Padding = UDim.new(0, 6),
                    LayoutOrder = 2,

                    [Children] = scope:ForPairs(contributors, function(use, scope: any, key: string)
                        return key, contributorRow(scope, key)
                    end)
                })
            }
        })
    end

    -- One milestone: wave, drop chance, and whether this run reached it
    local function milestoneCard(scope: any, milestone: { Wave: number, Chance: number }, layoutOrder: number)
        local isReached = scope:Computed(function(use)
            return (use(wave) or 0) >= milestone.Wave
        end)
        local dim = scope:Switch(isReached)({
            [true] = 0,
            [false] = 0.25
        })
        local iconDim = scope:Switch(isReached)({
            [true] = 0,
            [false] = 0.35
        })

        return panel(scope, {
            Name = `Wave{milestone.Wave}`,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Padding = UDim.new(0, 4),
            Inset = 12,
            LayoutOrder = layoutOrder,
            Color = scope:Switch(isReached)({
                [true] = REACHED_COLOR,
                [false] = Colors.DarkerGray
            }),

            Content = {
                Head = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 8),

                    [Children] = {
                        text(scope, {
                            Text = `Wave {milestone.Wave}`,
                            TextSize = 24,
                            TextGradient = scope:Switch(isReached)({
                                [true] = BRIGHT,
                                [false] = Colors.Gradients.White
                            }),
                            TextTransparency = dim,
                            LayoutOrder = 1
                        }),
                        fill(scope, 2),
                        scope:Icon_26px({
                            Size = UDim2.fromOffset(22, 22),
                            Icon = scope:Switch(isReached)({
                                [true] = Images.Icons_26px.Check,
                                [false] = Images.Icons_26px.Locked
                            }),
                            ImageColor3 = scope:Switch(isReached)({
                                [true] = Colors.Green,
                                [false] = Colors.White
                            }),
                            ImageTransparency = iconDim,
                            LayoutOrder = 3
                        }),
                        text(scope, {
                            Text = scope:Computed(function(use)
                                local left = milestone.Wave - (use(wave) or 0)
                                if left <= 0 then
                                    return "Reached"
                                end
                                return if left == 1 then "1 wave to go" else `{left} waves to go`
                            end),
                            TextSize = 18,
                            TextTransparency = dim,
                            TextColor3 = scope:Switch(isReached)({
                                [true] = Colors.Green,
                                [false] = Colors.White
                            }),
                            FontFace = MONTSERRAT_BOLD,
                            LayoutOrder = 4
                        })
                    }
                }),
                Chance = scope:Block({
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 2,

                    [Children] = {
                        scope:Icon_26px({
                            Icon = Images.Icons_26px.Dice,
                            ImageTransparency = iconDim,
                            LayoutOrder = 1
                        }),
                        text(scope, {
                            Text = `{milestone.Chance}%`,
                            TextSize = 24,
                            TextTransparency = dim,
                            LayoutOrder = 2
                        }),
                        info(scope, "unit drop chance", 3)
                    }
                })
            }
        })
    end

    -- Wave track for the milestones: thin bar to the last milestone wave
    local function waveTrack(scope: any, layoutOrder: number?)
        local milestones = Rules.Drops.Milestones
        local lastWave = milestones[#milestones].Wave
        local waveFraction = scope:Computed(function(use)
            return math.clamp((use(wave) or 0) / lastWave, 0, 1)
        end)

        local marks = {}
        for index, milestone in milestones do
            marks[index] = text(scope, {
                Name = `Mark{milestone.Wave}`,
                Text = `{milestone.Wave}`,
                TextSize = 18,
                Position = UDim2.fromScale(milestone.Wave / lastWave, 0),
                AnchorPoint = Vector2.new(if milestone.Wave == lastWave then 1 else 0.5, 0),
                FontFace = MONTSERRAT_BOLD,
                TextTransparency = scope:Computed(function(use)
                    return if (use(wave) or 0) >= milestone.Wave then 0 else 0.35
                end)
            })
        end

        return scope:Block({
            Name = "WaveTrack",
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Padding = UDim.new(0, 4),
            LayoutOrder = layoutOrder,

            [Children] = {
                scope:Bar({
                    Size = UDim2.new(1, 0, 0, 14),
                    Progress = waveFraction,
                    Gradient = GRADIENT,
                    Divisions = #milestones,
                    LayoutOrder = 1
                }),
                Marks = scope:New "Frame" {
                    Size = UDim2.new(1, 0, 0, 18),
                    BackgroundTransparency = 1,
                    LayoutOrder = 2,

                    [Children] = {
                        marks,
                        Current = text(scope, {
                            Text = scope:Output(function(value: number)
                                return `Wave {value}`
                            end, wave),
                            TextSize = 18,
                            TextGradient = BRIGHT,
                            Position = scope:Computed(function(use)
                                return UDim2.fromScale(use(waveFraction), 0)
                            end),
                            AnchorPoint = Vector2.new(0.5, 0),
                            FontFace = MONTSERRAT_BOLD
                        })
                    }
                }
            }
        })
    end

    local milestoneCards = {}
    for index, milestone in Rules.Drops.Milestones do
        milestoneCards[index] = milestoneCard(scope, milestone, index)
    end

    return scope:Menu({
        Size = UDim2.fromOffset(1060, 600),
        Title = "Shrine",
        Gradient = GRADIENT,
        HeaderHeight = 60,
        Parent = props.Parent,
        OnClose = props.OnClose,

        HeaderChildren = scope:Block({
            Size = UDim2.new(1, 0, 0, 60),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,

            [Children] = {
                scope:New "UIPadding" {
                    PaddingRight = UDim.new(0, 72)
                },
                scope:IconLabel({
                    Name = CURRENCY,
                    Icon = "",
                    Label = "Team Cinders",
                    Text = scope:Output(Utils.formatNumber, cinders),
                    Gradient = BRIGHT,
                    ShineOnChange = false,

                    -- The cinder art sits over IconLabel's empty 26px icon slot
                    Overlay = cinderIcon(scope, 26, {
                        Position = UDim2.new(0, 12, 0.5, 0),
                        AnchorPoint = Vector2.new(0, 0.5)
                    })
                })
            }
        }),

        [Children] = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 12),

            [Children] = {
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                },
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 12),
                    PaddingBottom = UDim.new(0, 12),
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12)
                },
                Offer = panel(scope, {
                    Name = "Offer",
                    Size = UDim2.new(0, 500, 1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Padding = UDim.new(0, 14),
                    Inset = 18,
                    LayoutOrder = 1,

                    Content = {
                        text(scope, {
                            Text = "Light the Shrine",
                            TextSize = 28,
                            TextGradient = BRIGHT,
                            LayoutOrder = 1
                        }),
                        progress(scope, 2),
                        paragraph(scope, "Fill the shrine to clear the storm and end the run with your rewards.", 3),
                        contributorList(scope, 4),
                        Spacer = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 0),
                            BackgroundTransparency = 1,
                            LayoutOrder = 5,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        },
                        Buttons = scope:Block({
                            Name = "Contribute",
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 10),
                            LayoutOrder = 6,

                            [Children] = {
                                offerButton(scope, `+{AMOUNTS[1]}`, AMOUNTS[1], 1),
                                offerButton(scope, `+{AMOUNTS[2]}`, AMOUNTS[2], 2),
                                offerButton(
                                    scope,
                                    scope:Computed(function(use)
                                        return `All ({Utils.formatNumber(use(cinders))})`
                                    end),
                                    nil,
                                    3
                                )
                            }
                        })
                    }
                }),
                Drops = panel(scope, {
                    Name = "Drops",
                    Size = UDim2.fromScale(0, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Padding = UDim.new(0, 14),
                    Inset = 18,
                    LayoutOrder = 2,
                    Outer = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },

                    Content = {
                        text(scope, { Text = "Unit Drops", TextSize = 28, TextGradient = BRIGHT, LayoutOrder = 1 }),
                        paragraph(
                            scope,
                            "Units can drop when the shrine is lit. The highest wave your team reaches sets the chance.",
                            2
                        ),
                        waveTrack(scope, 3),
                        Cards = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Padding = UDim.new(0, 8),
                            LayoutOrder = 4,

                            [Children] = milestoneCards
                        }),
                        Spacer = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 0),
                            BackgroundTransparency = 1,
                            LayoutOrder = 5,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        },
                        VoteNote = panel(scope, {
                            Name = "VoteNote",
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 10),
                            Inset = 12,
                            Color = Colors.Black,
                            LayoutOrder = 6,

                            Content = {
                                scope:Icon_26px({
                                    Icon = Images.Icons_26px.Exit,
                                    LayoutOrder = 1
                                }),
                                text(scope, {
                                    Size = UDim2.new(1, -36, 0, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = "Once it's lit, the team votes to leave with rewards or keep playing.",
                                    TextSize = 20,
                                    TextTransparency = 0.2,
                                    TextWrapped = true,
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    FontFace = MONTSERRAT_SEMIBOLD,
                                    LayoutOrder = 2
                                })
                            }
                        })
                    }
                })
            }
        })
    })
end
