local Colors = require("@game/ReplicatedStorage/FusionPackage/Colors")
local Constants = require("@game/ReplicatedStorage/FusionPackage/Constants")
local Dependencies = require("@game/ReplicatedStorage/FusionPackage/Dependencies")
local Fusion = require("@packages/Fusion")
local State = require("@game/ReplicatedStorage/FusionPackage/State")
local Utils = require("@game/ReplicatedStorage/FusionPackage/Utils")
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require("@game/ReplicatedStorage/FusionPackage/Components/Base/Block"),
    StyledBlock = require("@game/ReplicatedStorage/FusionPackage/Components/Base/StyledBlock"),
    Stroke = require("@game/ReplicatedStorage/FusionPackage/Components/Base/Stroke"),
    StyledTextLabel = require("@game/ReplicatedStorage/FusionPackage/Components/Base/StyledTextLabel"),
    DarkTag = require("@game/ReplicatedStorage/FusionPackage/Components/Labels/DarkTag"),
    ScrollingGradient = require("@game/ReplicatedStorage/FusionPackage/Components/Effects/ScrollingGradient"),
    PromptWindow = require("@game/ReplicatedStorage/FusionPackage/Components/Base/Prompt/Window"),
    PromptHeader = require("@game/ReplicatedStorage/FusionPackage/Components/Base/Prompt/Window/Header")
}

export type Properties = {
    Potion: string,
    Title: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Banner: Fusion.UsedAs<string>?,
    CurrentLuck: Fusion.UsedAs<number>?,
    PotionActive: Fusion.UsedAs<boolean>?,
    StackOrder: number?,
    [any]: any
}

local ROW_HEIGHT = 48
local ROW_INSET = 10
local BAND_TRANSPARENCY = 0.95
local VALUE_WIDTH = 170

local function formatMultiplier(luck: number): string
    local text = string.format("%.2f", 1 + luck)
    text = string.gsub(text, "0+$", "")
    text = string.gsub(text, "%.$", "")
    return text
end

local function formatChance(chance: number): string
    local text = string.format("%.4f", chance)
    text = string.gsub(text, "0+$", "")
    text = string.gsub(text, "%.$", "")
    return text .. "%"
end

local function joinNames(names: { string }): string
    if #names <= 1 then
        return names[1] or ""
    end
    return table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names]
end

return function(scope: any, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local Information = Dependencies.Information

    local bannerId = scope:Fallback(props.Banner, "Standard")
    local potionInfo = Information.Potions:GetInfo(props.Potion) or {}
    local potionLuck = (tonumber(potionInfo.BannerLuck) or 0) / 100
    local durationMinutes = math.round((potionInfo.Duration or 0) / 60)

    local bannerInfo = scope:Computed(function(use)
        local info = Information.BannerInfo.Banners[use(bannerId)]
        return info or Information.BannerInfo.Banners.Standard
    end)
    local boostable = scope:Computed(function(use)
        return use(bannerInfo).BoostableRarities or Information.BannerInfo.BoostableRarities
    end)

    local rows = scope:Computed(function(use)
        local info = use(bannerInfo)
        local currentLuck = use(props.CurrentLuck) or 0
        local before = Information.BannerInfo:ApplyLuckToRates(info.Rates, currentLuck, use(boostable))
        -- an active potion of the same kind only gains time, so its luck is already in
        -- currentLuck
        local addedLuck = if use(props.PotionActive) then 0 else potionLuck
        local after = Information.BannerInfo:ApplyLuckToRates(info.Rates, currentLuck + addedLuck, use(boostable))

        local output = {}
        for rarity, rateInfo in before do
            table.insert(output, {
                Rarity = rarity,
                Before = rateInfo.Chance,
                After = after[rarity].Chance
            })
        end
        table.sort(output, function(a, b)
            return (Constants.OrderedRarities[a.Rarity] or 0) < (Constants.OrderedRarities[b.Rarity] or 0)
        end)
        return output
    end)

    local summaryText = `+{potionInfo.BannerLuck or 0}% Luck for {durationMinutes} minutes`
    local explanationText = scope:Computed(function(use: Fusion.Use)
        const resolvedBoostable: { string } = use(boostable)
        local names = table.clone(resolvedBoostable)
        table.sort(names, function(a, b)
            return (Constants.OrderedRarities[a] or 0) < (Constants.OrderedRarities[b] or 0)
        end)
        local donors = table.clone(Information.BannerInfo.LuckDonorRarities or {})
        table.sort(donors, function(a, b)
            return (Constants.OrderedRarities[a] or 0) < (Constants.OrderedRarities[b] or 0)
        end)
        local boosted, donated = joinNames(names), joinNames(donors)
        return `{boosted} chances are multiplied by {formatMultiplier(potionLuck)}. The extra chance is taken from {donated}, so every other rarity stays the same and the total is still 100%.`
    end)
    local footnoteText = scope:Computed(function(use)
        local bannerName = use(bannerInfo).Styling and use(bannerInfo).Styling.Name or use(bannerId)
        return `{bannerName} Banner chances per summon, before pity. Using more of the same potion adds time, not extra luck.`
    end)

    local function cell(scope: any, text: any, layoutOrder: number, textGradient: any?)
        return scope:Block({
            Size = UDim2.new(0, VALUE_WIDTH, 1, 0),
            AutomaticSize = Enum.AutomaticSize.None,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            LayoutOrder = layoutOrder,

            [Children] = scope:DarkTag({
                Text = text,
                TextSize = 20,
                TextGradient = textGradient
            })
        })
    end

    scope:PromptWindow(Utils.merge(props, {
        Size = UDim2.fromOffset(640, 0),
        Gradient = props.Gradient,
        Padding = UDim.new(0, 12),
        NextStackOrder = true,

        [Children] = {
            scope:New "UIPadding" {
                PaddingBottom = UDim.new(0, 12)
            },
            Header = scope:PromptHeader({
                Text = props.Title,
                TextSize = 28,
                TextGradient = scope:ScrollingGradient({
                    ColorSequence = props.Gradient,
                    Keypoints = 4
                }),
                GradientRotation = 0,

                [Children] = {
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Summon Odds",
                        TextSize = 20,
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        LayoutOrder = 10
                    })
                }
            }),
            Body = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Vertical,
                Padding = UDim.new(0, 12),
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    Summary = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Vertical,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        Padding = UDim.new(0, 6),
                        LayoutOrder = 10,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 16),
                                PaddingRight = UDim.new(0, 16)
                            },
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = summaryText,
                                TextSize = 24,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                LayoutOrder = 1
                            }),
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = explanationText,
                                TextSize = 20,
                                TextTransparency = 0.25,
                                TextWrapped = true,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                LayoutOrder = 2
                            })
                        },
                        Styling = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 0.5,
                            BackgroundColor3 = Colors.DarkerGray,

                            [Children] = scope:New "UICorner" {
                                CornerRadius = UDim.new(0, 8)
                            }
                        }
                    }),
                    Table = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Vertical,
                        Padding = UDim.new(0, 0),
                        LayoutOrder = 20,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 10),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 6),
                                PaddingRight = UDim.new(0, 6)
                            },
                            Columns = scope:Block({
                                Size = UDim2.new(1, 0, 0, 32),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Top,
                                LayoutOrder = 0,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, ROW_INSET),
                                        PaddingRight = UDim.new(0, ROW_INSET)
                                    },
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(0, 1),
                                        Text = "Rarity",
                                        TextSize = 18,
                                        TextTransparency = 0.25,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        LayoutOrder = 1,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.new(0, VALUE_WIDTH, 1, 0),
                                        Text = "Now",
                                        TextSize = 18,
                                        TextTransparency = 0.25,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        LayoutOrder = 2
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.new(0, VALUE_WIDTH, 1, 0),
                                        Text = "With Potion",
                                        TextSize = 18,
                                        TextTransparency = 0.25,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        LayoutOrder = 3
                                    })
                                }
                            }),
                            Rows = scope:ForPairs(rows, function(use, scope: any, index: number, row)
                                local increased = row.After > row.Before + 1e-9
                                return index,
                                    scope:New "Frame" {
                                        Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
                                        BackgroundColor3 = Colors.White,
                                        BackgroundTransparency = if index % 2 == 1 then BAND_TRANSPARENCY else 1,
                                        BorderSizePixel = 0,
                                        LayoutOrder = index,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = UDim.new(0, 6)
                                            },
                                            scope:Block({
                                                Size = UDim2.fromScale(1, 1),
                                                AutomaticSize = Enum.AutomaticSize.None,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,

                                                [Children] = {
                                                    scope:New "UIPadding" {
                                                        PaddingLeft = UDim.new(0, ROW_INSET),
                                                        PaddingRight = UDim.new(0, ROW_INSET)
                                                    },
                                                    scope:StyledTextLabel({
                                                        Size = UDim2.fromScale(0, 1),
                                                        Text = row.Rarity,
                                                        TextSize = 24,
                                                        TextGradient = Colors.Gradients[row.Rarity],
                                                        GradientRotation = 0,
                                                        TextXAlignment = Enum.TextXAlignment.Left,
                                                        LayoutOrder = 1,

                                                        [Children] = scope:New "UIFlexItem" {
                                                            FlexMode = Enum.UIFlexMode.Fill
                                                        }
                                                    }),
                                                    cell(scope, formatChance(row.Before), 2),
                                                    cell(
                                                        scope,
                                                        formatChance(row.After),
                                                        3,
                                                        if increased then Colors.Gradients.Green else nil
                                                    )
                                                }
                                            })
                                        }
                                    }
                            end),
                            Divider = scope:New "Frame" {
                                Size = UDim2.new(1, 0, 0, 14),
                                BackgroundTransparency = 1,
                                LayoutOrder = 98,

                                [Children] = scope:New "Frame" {
                                    Size = UDim2.new(1, -ROW_INSET * 2, 0, 2),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    BackgroundColor3 = Colors.DarkGray,
                                    BorderSizePixel = 0
                                }
                            },
                            Total = scope:Block({
                                Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                LayoutOrder = 99,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, ROW_INSET),
                                        PaddingRight = UDim.new(0, ROW_INSET)
                                    },
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(0, 1),
                                        Text = "Total",
                                        TextSize = 24,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        LayoutOrder = 1,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }),
                                    cell(scope, "100%", 2),
                                    cell(scope, "100%", 3)
                                }
                            }),
                            Footnote = scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = footnoteText,
                                TextSize = 20,
                                TextTransparency = 0.25,
                                TextWrapped = true,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                LayoutOrder = 100,

                                [Children] = scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 6),
                                    PaddingLeft = UDim.new(0, ROW_INSET),
                                    PaddingRight = UDim.new(0, ROW_INSET)
                                }
                            })
                        },
                        Styling = {
                            Fill = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.DarkerGray,

                                [Children] = scope:New "UICorner" {
                                    CornerRadius = UDim.new(0, 8)
                                }
                            },
                            scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Color = Colors.DarkGray,
                                CornerRadius = UDim.new(0, 8),
                                ZIndex = 10
                            })
                        }
                    })
                }
            })
        }
    }))

    return scope
end
