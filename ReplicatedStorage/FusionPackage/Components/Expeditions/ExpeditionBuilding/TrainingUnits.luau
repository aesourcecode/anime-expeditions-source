local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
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

local Block = require(Package.Components.Base.Block)
local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GrayStroke = require(Package.Components.Base.StyledBlock.GrayStroke),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    WorthinessBar = require(Package.Components.Menu.StatReroll.WorthinessBar),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    LevelBar = require(Package.Components.Tooltips.AssetTooltip.Unit.LevelBar),
    GrayLabel = require(Package.Components.Tooltips.AssetTooltip.Unit.GrayLabel),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    FormattedStat = require(Package.Components.Processors.String.FormattedStat),
    UnitSelectionPrompt = require(Package.Components.Prompts.UnitSelection)
}

type Properties = Block.Properties & {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Title: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Title = "Training Units",
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local buildingStates: ExpeditionBuildingProcessor.State = props.BuildingStates
    local osTime = scope:ServerTime()

    local trainingUnits = scope:Fallback(scope:KeyOf(buildingStates.Data, "Units"), {})
    local timePerTick = scope:KeyOf(buildingStates.Info, "TimePerTick")
    local maxTime = scope:KeyOf(buildingStates.Info, "MaxTime")

    local expRate = scope:KeyOf(buildingStates.UpgradeInfo, "ExpRate")
    local worthinessRate = scope:KeyOf(buildingStates.UpgradeInfo, "WorthinessRate")
    local maxUnits = scope:KeyOf(buildingStates.UpgradeInfo, "MaxUnits")

    local stableUnitIds = scope:StableKeys(trainingUnits)
    local trainingCount = scope:Length(trainingUnits)
    local unitExpValues = scope:ForPairs(stableUnitIds, function(use, scope: typeof(scope), unitId: string)
        local unitData = scope:KeyOf(Dependencies.UnitData, unitId)
        return unitId, scope:KeyOf(unitData, "EXP")
    end)
    local orderedUnits = scope:Computed(function(use, scope: typeof(scope))
        local unitExpValues = use(unitExpValues)
        local output = {}

        for unitId, expValue in unitExpValues do
            table.insert(output, unitId)
        end
        table.sort(output, function(a, b)
            local expA = use(unitExpValues[a]) or 0
            local expB = use(unitExpValues[b]) or 0
            if expA ~= expB then
                return expA > expB
            end
            return a < b
        end)
        return output
    end)

    -- Styling
    local gradient = props.Gradient

    -- Functions
    local function selectUnit()
        local thread = coroutine.running()

        scope:UnitSelectionPrompt({
            Title = "Training Grounds",
            Gradient = gradient,
            Filters = {
                Extra = {
                    InTrainingGrounds = false
                },
                Blacklist = {
                    Worthiness = Dependencies.Information.StatPotential.MaxWorthiness
                }
            },
            OnSelect = function(unitId: string)
                coroutine.resume(thread, unitId)
            end,
            OnClose = function()
                coroutine.resume(thread)
            end
        })
        return coroutine.yield(thread)
    end
    local function onSendUnit()
        local unitId = selectUnit()
        if not unitId then
            return
        end

        Actions.ExpeditionBuilding_SendUnit(unitId)
    end
    local function onRemoveUnit(unitId: string)
        Actions.ExpeditionBuilding_RemoveUnit(unitId)
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Title = scope:GlowTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = props.Title,
                TextSize = 20,
                TextGradient = gradient,
                GradientRotation = 90,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            }),
            Info = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                Padding = UDim.new(0, 8),
                LayoutOrder = 10,

                [Children] = {
                    Upgrade = scope:DarkGrayLabel({
                        Label = "Training Units",
                        Text = scope:Output(
                            string.format,
                            `{Utils.weight(Utils.transparency("%i", 0), "ExtraBold")} / %i`,
                            trainingCount,
                            maxUnits
                        ),
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                    }),
                    TimePerTick = scope:DarkGrayLabel({
                        Label = Constants.StatDisplayNames.TimePerTick,
                        Text = scope:FormattedStat({
                            Stat = "TimePerTick",
                            Value = scope:KeyOf(buildingStates.Info, "TimePerTick")
                        }),
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        LayoutOrder = 10
                    })
                }
            }),
            scope:DarkGrayVirtualScroller({
                Size = UDim2.fromScale(1, 1),
                LayoutOrder = 20,

                ItemHeight = 136,
                ItemPadding = 12,
                ItemCount = maxUnits,

                RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                    local scope = innerScope(scope, Fusion, State, Components)

                    local unitId = scope:KeyOf(orderedUnits, index)
                    local unitStates = scope:UnitProcessor({
                        ID = unitId
                    })

                    local startTime = scope:KeyOf(trainingUnits, unitId)
                    local timeElapsed = scope:Computed(function(use, scope: typeof(scope))
                        local startTime = use(startTime) or os.time()
                        local maxTime = use(maxTime) or 24 * 60 * 60
                        local osTime = use(osTime)
                        return math.min(osTime - startTime, maxTime)
                    end)
                    local expGained = scope:Computed(function(use, scope: typeof(scope))
                        local timePerTick = use(timePerTick) or 15 * 60
                        local timeElapsed = use(timeElapsed) or 0
                        local expRate = use(expRate)

                        local ticks = math.floor(timeElapsed / timePerTick)
                        return ticks * expRate
                    end)
                    local worthinessGained = scope:Computed(function(use, scope: typeof(scope))
                        local timePerTick = use(timePerTick) or 15 * 60
                        local timeElapsed = use(timeElapsed) or 0
                        local worthinessRate = use(worthinessRate) or 1

                        local ticks = math.floor(timeElapsed / timePerTick)
                        return ticks * worthinessRate / 100
                    end)
                    local isComplete = scope:IsEqual(timeElapsed, maxTime)
                    local hasUnit = scope:IsValid(unitStates.Data)

                    local previewExp = scope:Computed(function(use, scope: typeof(scope))
                        local currentExp = use(unitStates.TotalExp) or 0
                        local expGained = use(expGained) or 0
                        return currentExp + expGained
                    end)
                    local previewLevel = scope:Computed(function(use, scope: typeof(scope))
                        local UnitLevelInfo = Dependencies.Information.UnitLevelInfo
                        if UnitLevelInfo.GetLevel then
                            local previewExp = use(previewExp)
                            return UnitLevelInfo:GetLevel(previewExp)
                        end
                        return use(unitStates.Level)
                    end)
                    local previewWorthiness = scope:Computed(function(use, scope: typeof(scope))
                        local worthinessGained = use(worthinessGained) or 0
                        local worthinessPerRoll = Dependencies.Information.StatPotential.WorthinessPerRoll
                        local maxWorthiness = Dependencies.Information.StatPotential.MaxWorthiness
                        local worthiness = math.clamp(use(unitStates.RawWorthiness) or 0, 0, maxWorthiness)
                        return math.min(worthiness + worthinessGained * worthinessPerRoll, maxWorthiness)
                    end)
                    local previewWorthinessGained = scope:Computed(function(use, scope: typeof(scope))
                        local previewWorthiness = use(previewWorthiness) or 0
                        local worthinessPerRoll = Dependencies.Information.StatPotential.WorthinessPerRoll
                        local maxWorthiness = Dependencies.Information.StatPotential.MaxWorthiness
                        local worthiness = math.clamp(use(unitStates.RawWorthiness) or 0, 0, maxWorthiness)
                        return math.max(previewWorthiness - worthiness, 0) / worthinessPerRoll
                    end)

                    local unitData = scope:KeyOf(Dependencies.UnitData, unitId)
                    local previewData = scope:Computed(function(use, scope: typeof(scope))
                        local unitData = use(unitData) or {}
                        local previewExp = use(previewExp) or 0
                        local previewLevel = use(previewLevel) or 0
                        local previewWorthiness = use(previewWorthiness) or 0

                        local output = Utils.deepCopy(unitData)
                        output.EXP = previewExp
                        output.Level = previewLevel
                        output.Worthiness = previewWorthiness
                        return output
                    end)
                    local previewStates = scope:UnitProcessor({
                        Data = previewData
                    })

                    return scope:BlackBlock({
                        Size = UDim2.new(1, 0, 0, 128),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 16),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 16),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12)
                            },
                            Filled = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasUnit) then
                                    return {
                                        scope:Slot({
                                            Size = UDim2.fromScale(1, 1),
                                            AssetType = "Unit",
                                            Data = previewStates.Data,
                                            UnitStates = previewStates
                                        }),
                                        scope:Block({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, 16),
                                            LayoutOrder = 10,

                                            [Children] = {
                                                scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                },
                                                scope:LevelBar({
                                                    UnitStates = previewStates,
                                                    BackgroundColor = Colors.Black,
                                                    LayoutOrder = 10
                                                }),
                                                scope:WorthinessBar({
                                                    Size = UDim2.new(1, 0, 0, 8),
                                                    UnitStates = previewStates,
                                                    Style = "TrainingGrounds",
                                                    TextSize = 18,
                                                    LayoutOrder = 15
                                                }),
                                                scope:Block({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    FillDirection = Enum.FillDirection.Horizontal,
                                                    HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                                    Padding = UDim.new(0, 12),
                                                    LayoutOrder = 20,

                                                    [Children] = {
                                                        scope:GrayLabel({
                                                            Size = UDim2.new(1, 0, 0, 40),
                                                            Stat = "Gained EXP",
                                                            Value = scope:Computed(function(use)
                                                                local expGained = use(expGained) or 0
                                                                return `+{Utils.formatNumber(expGained)}`
                                                            end)
                                                        }),
                                                        scope:GrayLabel({
                                                            Size = UDim2.new(1, 0, 0, 40),
                                                            Stat = "Gained Worthiness",
                                                            Value = scope:Computed(function(use)
                                                                local previewWorthinessGained = use(
                                                                    previewWorthinessGained
                                                                ) or 0
                                                                return `+{Utils.formatNumber(
                                                                    previewWorthinessGained * 100
                                                                )}%`
                                                            end)
                                                        }),
                                                        scope:GrayLabel({
                                                            Size = UDim2.new(1, 0, 0, 40),
                                                            Stat = "Time Left",
                                                            Value = scope:Computed(function(use, scope: typeof(scope))
                                                                local timeElapsed = use(timeElapsed) or 0
                                                                local maxTime = use(maxTime) or 24 * 60 * 60
                                                                return Utils.formatTime(
                                                                    maxTime - timeElapsed,
                                                                    2,
                                                                    "Short"
                                                                )
                                                            end),
                                                            LayoutOrder = 10
                                                        })
                                                    }
                                                })
                                            }
                                        })
                                    }
                                end
                            end),
                            scope:PrimaryButton({
                                Size = UDim2.fromOffset(64, 64),
                                Icon = scope:Switch(hasUnit)({
                                    [false] = Images.Icons_26px.Add,
                                    [true] = Images.Icons_26px.Download
                                }),
                                Color = scope:Switch(isComplete)({
                                    [false] = Colors.Gray
                                }),
                                Gradient = scope:Switch(isComplete)({
                                    [true] = Colors.Gradients.Green
                                }),
                                LayoutOrder = 20,

                                [Keys.Tooltip] = scope:Computed(function(use, scope: typeof(scope))
                                    if not use(hasUnit) then
                                        return "Select Unit"
                                    end
                                    if use(isComplete) then
                                        return "Complete"
                                    end
                                    return "Retrieve Unit"
                                end),
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                [OnEvent("Activated")] = function()
                                    if peek(hasUnit) then
                                        onRemoveUnit(peek(unitId))
                                    else
                                        onSendUnit()
                                    end
                                end
                            })
                        }
                    })
                end,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    }
                },
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        }
    }))
end
