local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StyledBlock = require(Package.Components.Base.StyledBlock)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    CanScroll = require(Package.Components.Processors.CanScroll),
    PrimaryStats = require(script.PrimaryStats),
    ExpandedStats = require(script.ExpandedStats)
}

export type Properties = StyledBlock.Properties & {
    UnitStates: UnitProcessor.State & UnitStatsProcessor.State,
    IsExpanded: Fusion.UsedAs<boolean>?,
    OnExpandedChanged: ((boolean) -> ())?,
    HideEquipmentMultipliers: Fusion.UsedAs<boolean>?,
    IsGameUnit: Fusion.UsedAs<boolean>?,
    ExpandedPadding: Fusion.UsedAs<UDim>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    HideFooter: Fusion.UsedAs<boolean>?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 0.5,
    CornerRadius = UDim.new(0, 8),
    ExpandedPadding = UDim.new(0, -9),
    HideFooter = false
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local isExpanded = if Utils.isState(props.IsExpanded)
        then props.IsExpanded
        else scope:Value(props.IsExpanded == true)
    local canToggleExpanded = props.OnExpandedChanged ~= nil or type(isExpanded.set) == "function"
    local showDetailedStats = scope:Or(props.IsGameUnit, isExpanded)
    local unitStates: UnitProcessor.State & UnitStatsProcessor.State = props.UnitStates

    -- Equipment bonuses
    local isEquipmentMultiplierVisible = scope:Computed(function(use)
        return use(isExpanded) and not use(props.IsGameUnit) and not use(props.HideEquipmentMultipliers)
    end)
    local equipmentStatMultipliers = scope:Computed(function(use)
        if not use(isEquipmentMultiplierVisible) then
            return nil
        end

        local equipment = use(unitStates.EquipmentData) or use(unitStates.Equipment) or {}
        local inventory
        local output = {}

        for _, entry in equipment do
            local data = use(entry)
            if type(data) == "string" then
                inventory = inventory or use(Dependencies.EquipmentData) or {}
                data = use(inventory[data])
            end
            if type(data) ~= "table" then
                continue
            end

            local calculatedStats = Dependencies.Information.Equipment:GetCalculatedStats(data) or {}
            for _, statData in calculatedStats do
                local stat, value = statData.Stat, statData.Value
                output[stat] = (output[stat] or 0) + value
            end
        end
        return output
    end)

    -- Styling
    local scrollingFrame = scope:Value()
    local canScroll = scope:And(scope:CanScroll(scrollingFrame), isExpanded)

    local expansionSpring = scope:Spring(
        scope:Switch(isExpanded)({
            [false] = 0,
            [true] = 1
        }),
        25
    )
    local statsPadding = scope:Lerp(UDim.new(), props.ExpandedPadding, expansionSpring)

    -- Callbacks
    local function onToggleExpanded()
        local expanded = not peek(isExpanded)
        if type(isExpanded.set) == "function" then
            isExpanded:set(expanded)
        end
        if props.OnExpandedChanged then
            props.OnExpandedChanged(expanded)
        end
    end

    scope:Observer(isExpanded):onChange(function()
        local frame = peek(scrollingFrame)
        if frame and not peek(isExpanded) then
            frame.CanvasPosition = Vector2.zero
        end
    end)

    return scope:StyledBlock(Utils.merge(props, {
        FillDirection = Enum.FillDirection.Vertical,
        Active = isExpanded,
        Padding = UDim.new(),

        Content = {
            props.Content,

            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = props.AutomaticSize,
                Padding = UDim.new(0, 8),
                ClipsDescendants = true,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = scope:Switch(props.AutomaticSize)({
                            Default = Enum.UIFlexMode.Fill,
                            [Enum.AutomaticSize.Y] = Enum.UIFlexMode.None
                        })
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8)
                    },
                    scrollingFrame:set(scope:New "ScrollingFrame" {
                        Size = UDim2.fromScale(1, 0),
                        CanvasSize = UDim2.fromScale(1, 0),
                        AutomaticSize = props.AutomaticSize,
                        AutomaticCanvasSize = Enum.AutomaticSize.Y,
                        BackgroundTransparency = 1,
                        ScrollingDirection = Enum.ScrollingDirection.Y,
                        ScrollingEnabled = isExpanded,
                        ScrollBarThickness = 8,
                        ScrollBarImageColor3 = Colors.White,
                        ScrollBarImageTransparency = scope:Lerp(1, 0, expansionSpring),
                        ClipsDescendants = false,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = scope:Switch(props.AutomaticSize)({
                                    Default = Enum.UIFlexMode.Fill,
                                    [Enum.AutomaticSize.Y] = Enum.UIFlexMode.None
                                })
                            },
                            scope:New "UIPadding" {
                                PaddingRight = scope:Spring(
                                    scope:Switch(canScroll)({
                                        [false] = UDim.new(),
                                        [true] = UDim.new(0, 16)
                                    }),
                                    25
                                )
                            },
                            scope:New "UIListLayout" {
                                SortOrder = Enum.SortOrder.LayoutOrder,
                                Padding = UDim.new(0, 12)
                            },

                            PrimaryStats = scope:PrimaryStats({
                                UnitStates = unitStates,
                                IsDetailed = showDetailedStats,
                                IsGameUnit = props.IsGameUnit,
                                EquipmentStatMultipliers = equipmentStatMultipliers
                            }),
                            ExpandedStats = scope:Computed(function(use, scope: typeof(scope))
                                if use(isExpanded) then
                                    return scope:ExpandedStats({
                                        UnitStates = unitStates,
                                        IsGameUnit = props.IsGameUnit,
                                        EquipmentStatMultipliers = equipmentStatMultipliers
                                    })
                                end
                            end)
                        }
                    })
                }
            }),
            Footer = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.HideFooter) and canToggleExpanded then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingBottom = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8)
                            },
                            Expand = scope:DarkGrayButton({
                                Size = UDim2.new(1, 0, 0, 40),
                                Icon = Images.Icons_26px.DownArrow,
                                MirrorYAxis = isExpanded,
                                LayoutOrder = 100,

                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                [Keys.Tooltip] = scope:Switch(isExpanded)({
                                    [false] = "More Stats",
                                    [true] = "Less Stats"
                                }),

                                [OnEvent("Activated")] = onToggleExpanded
                            })
                        }
                    })
                end
            end)
        },
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = scope:Lerp(0.5, 0.25, expansionSpring),

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            }
        },
        Overlay = {
            props.Overlay,

            scope:Stroke({
                Thickness = 3,
                Inset = 3,
                Transparency = scope:Lerp(1, 0, expansionSpring),
                Color = Colors.Black,
                CornerRadius = props.CornerRadius,

                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new(0, 1),
                    Rotation = 90
                }
            })
        },
        [Children] = {
            props[Children],

            scope:New "UIPadding" {
                PaddingBottom = statsPadding,
                PaddingLeft = statsPadding,
                PaddingRight = statsPadding
            }
        }
    }))
end
