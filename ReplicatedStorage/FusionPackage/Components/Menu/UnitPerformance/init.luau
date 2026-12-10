local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Metrics = require(script.Metrics)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Menu = require(Package.Components.Base.Menu),
    Block = require(Package.Components.Base.Block),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    TextBox = require(Package.Components.Base.TextBox),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    PerformanceRow = require(script.Row)
}

export type Properties = {
    Rows: Fusion.UsedAs<{ [string]: Metrics.Row }>,
    LocalUserID: number,
    OnSelect: (id: string) -> (),
    OnClose: () -> (),
    DeviceScale: Fusion.UsedAs<number>?,
    Parent: Instance?
}

local WIDTH = 1140
local HEIGHT = 700
local WIDTHS = { Damage = 0.22, DPS = 0.14, Kills = 0.10, Assists = 0.10, Yen = 0.14 }
local LABELS = {
    Damage = "Damage",
    DPS = "DPS (5s)",
    Kills = "Kills",
    Assists = "Assists",
    Yen = "Yen Earned"
}
local DESCRIPTIONS = {
    Damage = "Actual damage dealt, including damage over time and linked clones. Bars show share of placed-unit damage in this ownership view.",
    DPS = "Damage received over the last 5 real seconds, divided by 5. A rolling combat rate, not theoretical damage / SPA.",
    Kills = "Enemies finished by this unit or its linked clones. Each enemy counts once.",
    Assists = "Enemies this unit helped damage but did not finish. Linked clones share their original unit's credit.",
    Yen = "Yen paid out by farm income and tracked income passives. Excludes wave rewards, enemy drops, and selling."
}
local BODY_FONT = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
local STAT_FONT = Font.fromName("Montserrat", Enum.FontWeight.Bold)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Selection and filters
    local team = scope:Value(false)
    local search = scope:Value("")
    local sortMetric = scope:Value("Damage")
    local ascending = scope:Value(false)
    local canvasPosition = scope:Value(Vector2.zero)

    -- Stable order keeps virtual row instances alive between snapshots.
    local projection = scope:Computed(function(use)
        local order, totals = Metrics.Order(
            use(props.Rows) or {},
            props.LocalUserID,
            use(team),
            use(search),
            use(sortMetric),
            use(ascending)
        )
        return { Order = order, Totals = totals }
    end)
    local orderedIDs = scope:Value({})
    local totals = scope:KeyOf(projection, "Totals")
    local totalDamage = scope:KeyOf(totals, "Damage")
    local count = scope:KeyOf(totals, "Count")

    -- The measured scale includes UI Labs zoom and any ancestor UIScale.
    local deviceScale = props.DeviceScale or scope:DeviceScale()
    local listSize = scope:Value(Vector2.zero)
    local effectiveScale = scope:Computed(function(use)
        local width = use(listSize).X
        return if width > 0 then width / (WIDTH - 56) else use(deviceScale)
    end)

    -- Callbacks
    scope:Observer(projection):onBind(function()
        local nextOrder = peek(projection).Order
        if not Metrics.SameOrder(peek(orderedIDs), nextOrder) then
            orderedIDs:set(table.freeze(nextOrder))
        end
    end)

    local function changeSort(metric: string)
        if peek(sortMetric) == metric then
            ascending:set(not peek(ascending))
        else
            sortMetric:set(metric)
            ascending:set(false)
        end
        canvasPosition:set(Vector2.zero)
    end

    -- Summary
    local summary = {}
    for index, metric in { "Damage", "Kills", "Yen" } do
        local value = scope:KeyOf(totals, metric)
        summary[metric] = scope:Block({
            Size = UDim2.new(1 / 3, -8, 1, 0),
            AutomaticSize = Enum.AutomaticSize.None,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            HorizontalAlignment = Enum.HorizontalAlignment.Left,
            Padding = UDim.new(0, 2),
            LayoutOrder = index,

            [Children] = {
                scope:StyledTextLabel({
                    Size = UDim2.new(1, 0, 0, 22),
                    Text = if metric == "Yen" then "Yen Earned" else `Total {metric}`,
                    TextSize = 16,
                    FontFace = BODY_FONT,
                    TextTransparency = 0.2,
                    TextXAlignment = Enum.TextXAlignment.Left
                }),
                scope:StyledTextLabel({
                    Name = `Total{metric}`,
                    Size = UDim2.new(1, 0, 0, 34),
                    Text = scope:Computed(function(use)
                        local number = Utils.convertNumber(use(value) or 0)
                        return if metric == "Yen" then `¥{number}` else number
                    end),
                    TextSize = 28,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextGradient = if metric == "Yen" then Colors.Gradients.Yellow else Colors.Gradients.Cyan,
                    LayoutOrder = 1
                })
            }
        })
    end

    -- Sort controls
    local headers = {}
    for index, metric in Metrics.Columns do
        headers[metric] = scope:Block({
            Size = UDim2.new(WIDTHS[metric], 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.None,
            LayoutOrder = index,

            [Children] = {
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 3),
                    PaddingRight = UDim.new(0, 3)
                },
                scope:PrimaryButton({
                    Name = `Sort{metric}`,
                    Size = UDim2.fromScale(1, 1),
                    Text = scope:Computed(function(use)
                        local marker = if use(sortMetric) == metric
                            then (if use(ascending) then " ↑" else " ↓")
                            else ""
                        return LABELS[metric] .. marker
                    end),
                    TextSize = 16,
                    FontFace = STAT_FONT,
                    Gradient = scope:Switch(scope:IsEqual(sortMetric, metric))({
                        Default = ColorSequence.new(Colors.Gray),
                        [true] = Colors.Gradients.BrightBlue
                    }),
                    PaddingLeft = UDim.new(0, 4),
                    PaddingRight = UDim.new(0, 4),
                    [Keys.Tooltip] = DESCRIPTIONS[metric],

                    [OnEvent("Activated")] = function()
                        changeSort(metric)
                    end
                })
            }
        })
    end

    local ownershipButtons = {}
    for index, label in { "My Units", "Team" } do
        local isTeam = index == 2
        ownershipButtons[index] = scope:PrimaryButton({
            Name = if isTeam then "Team" else "MyUnits",
            Size = UDim2.fromOffset(160, 44),
            Text = label,
            TextSize = 20,
            Gradient = scope:Switch(scope:IsEqual(team, isTeam))({
                Default = ColorSequence.new(Colors.Gray),
                [true] = Colors.Gradients.BrightBlue
            }),
            LayoutOrder = index,

            [OnEvent("Activated")] = function()
                team:set(isTeam)
                canvasPosition:set(Vector2.zero)
            end
        })
    end

    return scope:Menu({
        Name = "UnitPerformance",
        Title = "Unit Stats",
        TitleTextSize = 30,
        Size = UDim2.fromOffset(WIDTH, HEIGHT),
        Gradient = Colors.Gradients.BrightBlue,
        DeviceScale = deviceScale,
        Parent = props.Parent,
        OnClose = props.OnClose,

        HeaderChildren = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,

            [Children] = scope:StyledTextLabel({
                Size = UDim2.new(1, 0, 0, 24),
                Text = scope:Computed(function(use)
                    return `{use(count) or 0} Placed Units · {if use(team) then "Team" else "My Units"}`
                end),
                TextSize = 16,
                FontFace = STAT_FONT,
                TextXAlignment = Enum.TextXAlignment.Right,
                TextTransparency = 0.15
            })
        }),

        [Children] = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            Padding = UDim.new(0, 12),

            [Children] = {
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 20),
                    PaddingBottom = UDim.new(0, 16),
                    PaddingLeft = UDim.new(0, 16),
                    PaddingRight = UDim.new(0, 16)
                },
                scope:ThemedBlock({
                    Name = "Summary",
                    Size = UDim2.new(1, 0, 0, 84),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    Theme = "DarkGray",
                    Padding = UDim.new(0, 12),

                    Content = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 20),
                            PaddingRight = UDim.new(0, 20)
                        },
                        summary
                    }
                }),
                scope:Block({
                    Name = "Filters",
                    Size = UDim2.new(1, 0, 0, 44),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 12),
                    LayoutOrder = 1,

                    [Children] = {
                        ownershipButtons,
                        scope:TextBox({
                            Name = "Search",
                            Size = UDim2.new(1, -344, 1, 0),
                            Text = search,
                            TextSize = 18,
                            PlaceholderText = "Search units or players...",
                            Icon = Images.Icons_26px.Search,
                            LayoutOrder = 3,
                            OnChange = function(text)
                                canvasPosition:set(Vector2.zero)
                                return string.sub(text, 1, 80)
                            end
                        })
                    }
                }),
                scope:ThemedBlock({
                    Name = "PerformanceTable",
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Theme = "DarkGray",
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 2,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 8),
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12)
                        },
                        scope:Block({
                            Name = "ColumnHeaders",
                            Size = UDim2.new(1, -12, 0, 38),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,

                            [Children] = {
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(0.30, 1),
                                    Text = "Placed Unit",
                                    TextSize = 16,
                                    FontFace = STAT_FONT,
                                    TextXAlignment = Enum.TextXAlignment.Left,

                                    [Children] = scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 16)
                                    }
                                }),
                                headers
                            }
                        }),
                        scope:New "Frame" {
                            Name = "ListViewport",
                            Size = UDim2.fromScale(1, 0),
                            BackgroundTransparency = 1,
                            LayoutOrder = 1,
                            [Out("AbsoluteSize")] = listSize,

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                scope:VirtualScroller({
                                    Size = UDim2.fromScale(1, 1),
                                    ItemCount = scope:Length(orderedIDs),
                                    ItemHeight = 76,
                                    ItemPadding = 6,
                                    RenderPadding = 1,
                                    UIScale = effectiveScale,
                                    ScrollBarThickness = 6,
                                    ScrollBarImageColor3 = Colors.Gradients.BrightBlue.Keypoints[1].Value,
                                    ScrollingDirection = Enum.ScrollingDirection.Y,
                                    CanvasPosition = canvasPosition,

                                    RenderItem = function(rowScope: typeof(scope), index: number)
                                        local id = rowScope:KeyOf(orderedIDs, index)
                                        return rowScope:PerformanceRow({
                                            Row = rowScope:KeyOf(props.Rows, id),
                                            TotalDamage = totalDamage,
                                            Rank = index,
                                            Team = team,
                                            OnSelect = props.OnSelect
                                        })
                                    end,

                                    [Children] = scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 4),
                                        PaddingBottom = UDim.new(0, 4)
                                    }
                                }),
                                scope:StyledTextLabel({
                                    Name = "EmptyState",
                                    Size = UDim2.fromScale(1, 1),
                                    Visible = scope:IsEqual(scope:Length(orderedIDs), 0),
                                    Text = scope:Computed(function(use)
                                        return if (use(count) or 0) == 0
                                            then "Place a unit to start tracking its performance."
                                            else "No units match your search."
                                    end),
                                    TextSize = 18,
                                    FontFace = BODY_FONT,
                                    TextTransparency = 0.25
                                })
                            }
                        }
                    },
                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }),
                scope:StyledTextLabel({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = "Current placements only · Select a row to view the unit · DPS: last 5 seconds · Yen: farm payouts",
                    TextSize = 14,
                    FontFace = BODY_FONT,
                    TextWrapped = true,
                    TextTransparency = 0.3,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    LayoutOrder = 3
                })
            }
        })
    })
end
