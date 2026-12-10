local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local Metrics = require(script.Parent.Metrics)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    Button = require(Package.Components.Base.Button),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Bar = require(Package.Components.Base.Bar),
    Slot = require(Package.Components.Base.Slot),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit)
}

export type Properties = {
    Row: Fusion.UsedAs<Metrics.Row?>,
    TotalDamage: Fusion.UsedAs<number>,
    Rank: number,
    Team: Fusion.UsedAs<boolean>,
    OnSelect: (id: string) -> ()
}

local WIDTHS = table.freeze({ Damage = 0.22, DPS = 0.14, Kills = 0.10, Assists = 0.10, Yen = 0.14 })
local NUMBER_FONT = Font.fromName("Montserrat", Enum.FontWeight.Bold)
local META_FONT = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Row state stays bound to a virtual slot; polling never reconstructs it.
    local name = scope:KeyOf(props.Row, "Name")
    local damage = scope:KeyOf(props.Row, "Damage")
    local share = scope:Computed(function(use)
        local total = use(props.TotalDamage) or 0
        return if total > 0 then math.clamp((use(damage) or 0) / total, 0, 1) else 0
    end)
    local metadata = scope:Computed(function(use)
        local row = use(props.Row)
        if not row then
            return ""
        end
        local role = if row.IsFarm then "Farm" else "Placed"
        local owner = if use(props.Team) then ` · {row.OwnerName}` else ""
        return `Upgrade {row.Upgrade} · {role}{owner}`
    end)
    local hovering = scope:Value(false)

    -- Portrait inputs depend only on appearance, so stat ticks do not reload models.
    local asset = scope:KeyOf(props.Row, "Asset")
    local shiny = scope:KeyOf(props.Row, "Shiny")
    local skinName = scope:KeyOf(props.Row, "SkinName")
    local transformation = scope:KeyOf(props.Row, "Transformation")
    local portraitData = scope:Computed(function(use)
        return {
            Asset = use(asset),
            Shiny = use(shiny),
            SkinName = use(skinName)
        }
    end)
    local unitStates = scope:UnitProcessor({
        Asset = asset,
        Data = portraitData,
        Transformation = scope:Computed(function(use)
            return if use(skinName) then nil else use(transformation)
        end)
    })
    unitStates.Accessory = scope:KeyOf(props.Row, "AccessoryName")

    -- Styling
    local background = scope:Switch(hovering)({
        Default = if props.Rank % 2 == 0 then Colors.DarkerGray else Colors.Black,
        [true] = Colors.DarkGray
    })

    -- Callbacks
    local function selectUnit()
        local row = peek(props.Row)
        if row then
            props.OnSelect(row.ID)
        end
    end

    local cells = {}
    for index, metric in Metrics.Columns do
        local value = scope:KeyOf(props.Row, metric)
        local label = scope:Computed(function(use)
            local number = use(value) or 0
            local formatted = Utils.convertNumber(number)
            return if metric == "Yen" then `¥{formatted}` else formatted
        end)
        local detail = scope:Computed(function(use)
            return if metric == "Damage" then `{math.floor(use(share) * 1000 + 0.5) / 10}%` else ""
        end)

        cells[metric] = scope:Block({
            Name = metric,
            Size = UDim2.new(WIDTHS[metric], 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.None,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 6),
            LayoutOrder = index,

            [Children] = {
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 10),
                    PaddingRight = UDim.new(0, 10)
                },
                scope:Block({
                    Size = UDim2.new(1, 0, 0, 26),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,

                    [Children] = {
                        scope:StyledTextLabel({
                            Name = "Value",
                            Size = UDim2.fromScale(if metric == "Damage" then 0.67 else 1, 1),
                            Text = label,
                            TextSize = 20,
                            TextXAlignment = Enum.TextXAlignment.Right,
                            FontFace = NUMBER_FONT,
                            TextColor3 = if metric == "Yen" then Colors.Yellow else Colors.White,
                            [Keys.Tooltip] = scope:Computed(function(use)
                                return Utils.formatNumber(math.floor((use(value) or 0) * 100) / 100)
                            end)
                        }),
                        if metric == "Damage"
                            then scope:StyledTextLabel({
                                Name = "Share",
                                Size = UDim2.fromScale(0.33, 1),
                                Text = detail,
                                TextSize = 14,
                                TextXAlignment = Enum.TextXAlignment.Right,
                                FontFace = META_FONT,
                                TextTransparency = 0.25,
                                LayoutOrder = 1
                            })
                            else nil
                    }
                }),
                if metric == "Damage"
                    then scope:Bar({
                        Name = "DamageShare",
                        Size = UDim2.new(1, 0, 0, 8),
                        Progress = share,
                        Gradient = Colors.Gradients.BrightBlue,
                        Divisions = 0,
                        UseSpring = false,
                        IdleShine = false,
                        ShineOnProgress = false,
                        BounceOnProgress = false,
                        LayoutOrder = 1
                    })
                    else nil
            }
        })
    end

    return scope:New "Frame" {
        Name = "PerformanceRow",
        Size = UDim2.new(1, -12, 0, 76),
        BackgroundColor3 = background,
        BackgroundTransparency = 0.1,

        [Children] = {
            scope:New "UICorner" {
                CornerRadius = UDim.new(0, 6)
            },
            scope:Button({
                Name = "SelectUnit",
                Size = UDim2.fromScale(1, 1),
                DisableScaling = true,
                [Keys.Tooltip] = "Select this placed unit",

                [OnEvent("Activated")] = selectUnit,
                [OnEvent("MouseEnter")] = function()
                    hovering:set(true)
                end,
                [OnEvent("MouseLeave")] = function()
                    hovering:set(false)
                end,

                [Children] = scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,

                    [Children] = {
                        scope:Block({
                            Name = "Identity",
                            Size = UDim2.fromScale(0.30, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            HorizontalAlignment = Enum.HorizontalAlignment.Left,
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 12),

                            [Children] = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 16),
                                    PaddingRight = UDim.new(0, 8)
                                },
                                scope:Slot({
                                    Size = UDim2.fromOffset(56, 56),
                                    AssetStates = unitStates,
                                    UnitStates = unitStates,
                                    DisplayType = "Textless",
                                    Header = "",
                                    HideIcons = true,
                                    -- Animated = false,
                                    Shining = false,
                                    ShowObtainments = false,
                                    [Keys.Tooltip] = "Select this placed unit",

                                    [OnEvent("Activated")] = selectUnit
                                }),
                                scope:Block({
                                    Size = UDim2.new(1, -68, 1, 0),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                    Padding = UDim.new(0, 2),
                                    LayoutOrder = 1,

                                    [Children] = {
                                        scope:StyledTextLabel({
                                            Name = "UnitName",
                                            Size = UDim2.new(1, 0, 0, 27),
                                            Text = name,
                                            TextSize = 22,
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            TextTruncate = Enum.TextTruncate.AtEnd,
                                            RichText = false
                                        }),
                                        scope:StyledTextLabel({
                                            Size = UDim2.new(1, 0, 0, 23),
                                            Text = metadata,
                                            TextSize = 14,
                                            FontFace = META_FONT,
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            TextTruncate = Enum.TextTruncate.AtEnd,
                                            TextTransparency = 0.25,
                                            RichText = false,
                                            LayoutOrder = 1
                                        })
                                    }
                                })
                            }
                        }),
                        cells
                    }
                })
            })
        }
    }
end
