local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    MinorStatLabel = require(Package.Components.Menu.UnitInventory.MinorStatLabel)
}

export type Properties = {
    Cards: Fusion.UsedAs<{}>,
    MaxHeight: Fusion.UsedAs<number>,
    UIScale: Fusion.UsedAs<number>,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    LayoutOrder: number?
}

local StatOrder = {
    "Damage",
    "SPA",
    "Range",
    "CritChance",
    "CritDamage",
    "DoTDamage",
    "FollowUpDamage",
    "ArchetypeDamage",
    "ElementDamage",
    "SummonDamage",
    "SummonHealth",
    "PayloadHealth",
    "YenGeneration",
    "EXPMultiplier",
    "BonusMatchRewards"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Collected Bonuses
    local totals = scope:Computed(function(use)
        local groupedStats = {}
        local output = {}

        for _, card in use(props.Cards) or {} do
            if type(card.Stat) ~= "string" or type(card.Value) ~= "number" then
                continue
            end

            local total = groupedStats[card.Stat]
            if not total then
                local statInfo = card.StatInfo or Dependencies.Information.Expeditions.StatAnvils.Stats[card.Stat] or {}
                total = {
                    Stat = card.Stat,
                    Name = Constants.StatDisplayNames[card.Stat] or card.Name or card.Stat,
                    Value = 0,
                    IsFlat = statInfo.Modifier == "Flat"
                }
                groupedStats[card.Stat] = total
                table.insert(output, total)
            end

            -- Saved card values already include their sign and any applied cap.
            total.Value += card.Value
        end

        table.sort(output, function(a, b)
            local aOrder = table.find(StatOrder, a.Stat) or math.huge
            local bOrder = table.find(StatOrder, b.Stat) or math.huge
            if aOrder == bOrder then
                return a.Name < b.Name
            end
            return aOrder < bOrder
        end)

        return output
    end)
    local statCount = scope:Length(totals)
    local hasStats = scope:IsGreaterThan(statCount, 0)

    -- Layout
    local panelSize = scope:Computed(function(use)
        local count = use(statCount)
        local contentHeight = if count > 0 then 96 + count * 46 else 196
        return UDim2.fromOffset(440, math.min(contentHeight, math.max(96, use(props.MaxHeight))))
    end)

    return scope:ThemedBlock({
        Name = "StatAnvilTotals",
        Size = panelSize,
        AutomaticSize = Enum.AutomaticSize.None,
        Theme = "DarkGray",
        CornerRadius = UDim.new(0, 8),
        Padding = UDim.new(0, 12),
        LayoutOrder = props.LayoutOrder,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 16),
                PaddingBottom = UDim.new(0, 16),
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16)
            },
            Header = scope:StyledIconLabel({
                Size = UDim2.new(1, 0, 0, 44),
                AutomaticSize = Enum.AutomaticSize.None,
                Theme = "Black",
                CornerRadius = UDim.new(0, 6),
                Text = "Stat Totals",
                TextSize = 24,
                TextGradient = props.Gradient,
                TextXAlignment = Enum.TextXAlignment.Left
            }),
            Stats = scope:StyledScrollingFrame({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Visible = hasStats,
                UIScale = props.UIScale,
                Padding = UDim.new(0, 6),
                PaddingTop = UDim.new(0, 4),
                PaddingBottom = UDim.new(0, 4),
                PaddingLeft = UDim.new(0, 4),
                PaddingRight = UDim.new(0, 4),
                ScrollBarThickness = 6,
                ScrollBarImageColor3 = Colors.Gray,
                LayoutOrder = 10,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                },

                Content = scope:ForPairs(totals, function(use, scope: typeof(scope), index, total)
                    local value = math.round(total.Value * 10) / 10
                    local prefix = if value > 0 then "+" else ""
                    local suffix = if total.IsFlat then "" else "%"
                    local formattedValue = prefix .. Utils.formatNumber(value, 1) .. suffix

                    return index,
                        scope:MinorStatLabel({
                            Name = total.Stat,
                            Size = UDim2.new(1, 0, 0, 40),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Stat = total.Stat,
                            DisplayName = total.Name,
                            Value = Utils.color(formattedValue, Colors.Green),
                            LayoutOrder = index
                        })
                end)
            }),
            Empty = scope:ThemedBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Visible = scope:Not(hasStats),
                Theme = "Black",
                CornerRadius = UDim.new(0, 6),
                VerticalAlignment = Enum.VerticalAlignment.Center,
                LayoutOrder = 10,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                },

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "Collect Stat Anvils to see your combined bonuses here.",
                        TextSize = 18,
                        TextWrapped = true,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
                    })
                }
            })
        }
    })
end
