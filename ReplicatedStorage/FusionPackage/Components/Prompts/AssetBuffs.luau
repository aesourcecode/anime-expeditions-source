local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local AssetBuffProcessor = require(Package.Components.Processors.AssetBuffs)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ButtonBase = require(Package.Components.Base.Button),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    GrayLabel = require(Package.Components.Tooltips.AssetTooltip.Unit.GrayLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AssetBuffProcessor = require(Package.Components.Processors.AssetBuffs),
    AssetCount = require(Package.Components.Processors.Asset.AssetCount),
    AssetSearcher = require(Package.Components.Processors.Searchers.Assets)
}

type Properties = {
    AssetBuffStates: AssetBuffProcessor.State,
    [any]: any
}

local function compareAssetBuffs(a, b, assetBuffs, activeBuffs): boolean
    local isActiveA = activeBuffs[a] ~= nil
    local isActiveB = activeBuffs[b] ~= nil
    if isActiveA ~= isActiveB then
        return isActiveA
    end

    local buffsA, buffsB = assetBuffs[a], assetBuffs[b]
    if #buffsA ~= #buffsB then
        return #buffsA > #buffsB
    end

    local totalA, totalB = 0, 0
    for _, buffData in buffsA do
        totalA += buffData.Value or 0
    end
    for _, buffData in buffsB do
        totalB += buffData.Value or 0
    end
    if totalA ~= totalB then
        return totalA > totalB
    end
    return a < b
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local promptScope = scope

    -- States
    local assetBuffStates = props.AssetBuffStates
    local selectedType = scope:Value("Unit")

    local orderedBuffs = scope:Computed(function(use, scope: typeof(scope))
        local assetBuffs = use(assetBuffStates.AssetBuffs) or {}
        local activeAssetBuffs = use(assetBuffStates.ActiveAssetBuffs)
        local output = {}

        for assetName, buffs in assetBuffs do
            table.insert(output, assetName)
        end
        table.sort(output, function(a, b)
            return compareAssetBuffs(a, b, assetBuffs, activeAssetBuffs)
        end)
        return output
    end)
    local assetTypes = scope:Computed(function(use, scope: typeof(scope))
        local orderedBuffs = use(orderedBuffs) or {}
        local output = {}

        for _, assetName in orderedBuffs do
            local assetInfo = Actions.GetAssetInfo(assetName) or {}
            local assetType = assetInfo.Type
            if not assetType then
                continue
            end

            if not output[assetType] then
                output[assetType] = {}
            end
            table.insert(output[assetType], assetName)
        end
        return output
    end)
    local visibleBuffs = scope:KeyOf(assetTypes, selectedType)
    local rows = scope:Computed(function(use, scope: typeof(scope))
        local visibleBuffs = use(visibleBuffs) or {}
        return math.ceil(#visibleBuffs / 2)
    end)

    scope:Observer(assetTypes):onBind(function()
        local assetTypes = peek(assetTypes) or {}
        local selection = peek(selectedType)

        if not assetTypes[selection] then
            selectedType:set(next(assetTypes))
        end
    end)

    -- Styling
    local _intro = scope:Intro(12)

    scope:PromptWindow({
        Size = UDim2.fromOffset(1080, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Gradient = props.Gradient,
        Padding = UDim.new(0, 12),
        HideCloseButton = true,
        StackOrder = props.StackOrder,

        [Children] = {
            Header = scope:PromptHeader({
                Text = "Stage Buffs",
                Icon = Images.Icons_26px.Upgrade
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 8),
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Output(
                            string.format,
                            "Gain various buffs for bringing certain %ss to this stage!",
                            scope:Output(string.lower, selectedType)
                        ),
                        TextSize = 20,
                        -- TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                    }),
                    scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        Wraps = true,
                        LayoutOrder = 5,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 4),
                                PaddingBottom = UDim.new(0, 4)
                            },
                            scope:ForPairs(
                                scope:StableKeys(assetBuffStates.PossibleAssetBuffs),
                                function(use, scope: typeof(scope), buffedStat: string)
                                    local statValue = scope:KeyOf(assetBuffStates.CalculatedStats, buffedStat)
                                    local maxValue = scope:KeyOf(assetBuffStates.MaxStats, buffedStat)

                                    return buffedStat,
                                        scope:GrayLabel({
                                            Size = UDim2.new(0.333, -16 / 3, 0, 48),
                                            Stat = buffedStat,
                                            Value = scope:Computed(function(use, scope: typeof(scope))
                                                local statValue = use(statValue) or 0
                                                local maxValue = use(maxValue)
                                                local formattedValue = Utils.formatNumber(statValue * 100)
                                                local prefix = if statValue < 0 then "" else "+"

                                                if maxValue then
                                                    local formattedMax = Utils.formatNumber(maxValue * 100)
                                                    local maxPrefix = if maxValue < 0 then "" else "+"
                                                    local formattedText =
                                                        Utils.transparency(`(Max {maxPrefix}{formattedMax}%)`, 0.5)
                                                    return `{prefix}{formattedValue}% {formattedText}`
                                                end
                                                return `{prefix}{formattedValue}%`
                                            end),
                                            TextSize = 20,
                                            LayoutOrder = scope:Computed(function(use, scope: typeof(scope))
                                                local statValue = use(statValue) or 0
                                                return -statValue
                                            end)
                                        })
                                end
                            )
                        }
                    }),
                    Types = scope:Block({
                        Size = UDim2.new(1, 0, 0, 56),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:ForPairs(
                                scope:StableKeys(assetTypes),
                                function(use, scope: typeof(scope), assetType: string)
                                    local isSelected = scope:IsEqual(selectedType, assetType)
                                    local layoutOrder =
                                        scope:KeyOf(Dependencies.Information.OrderedAssetTypes, assetType)

                                    return assetType,
                                        scope:PrimaryButton({
                                            Size = UDim2.fromScale(0, 1),
                                            Text = assetType,
                                            TextSize = 22,
                                            Gradient = scope:Switch(isSelected)({
                                                Default = Colors.Gradients.DarkGrey,
                                                [true] = Colors.Gradients.BrightBlue
                                            }),
                                            LayoutOrder = scope:Computed(function(use, scope: typeof(scope))
                                                local layoutOrder = use(layoutOrder) or 0
                                                return -layoutOrder
                                            end),

                                            [OnEvent("Activated")] = function()
                                                selectedType:set(assetType)
                                            end
                                        })
                                end
                            )
                        }
                    }),
                    scope:DarkGrayVirtualScroller({
                        Size = UDim2.new(1, 0, 0, 400),
                        BackgroundTransparency = 1,
                        ItemCount = rows,
                        ItemHeight = 108,
                        ItemPadding = 8,
                        ScrollBarThickness = 10,
                        LayoutOrder = 100,

                        RenderItem = function(scope: typeof(scope), rowIndex: Fusion.UsedAs<number>)
                            return scope:Block({
                                Size = UDim2.new(1, 0, 0, 108),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 8),

                                [Children] = {
                                    scope:ForPairs({ 1, 2 }, function(use, scope: typeof(scope), columnIndex: number)
                                        local index = scope:Computed(function(use, scope: typeof(scope))
                                            local rowIndex = use(rowIndex) or 1
                                            return (rowIndex - 1) * 2 + columnIndex
                                        end)
                                        local assetName = scope:KeyOf(visibleBuffs, index)
                                        local hasBuff = scope:IsValid(assetName)

                                        return columnIndex,
                                            scope:Computed(function(use, scope: typeof(scope))
                                                if use(hasBuff) then
                                                    local buffs = scope:KeyOf(assetBuffStates.AssetBuffs, assetName)
                                                    local activeBuffs =
                                                        scope:KeyOf(assetBuffStates.ActiveAssetBuffs, assetName)
                                                    local isActive = scope:IsValid(activeBuffs)

                                                    return scope:DarkGrayBlock({
                                                        Size = UDim2.new(0.5, -4, 1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.None,
                                                        FillDirection = Enum.FillDirection.Horizontal,
                                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                                        Padding = UDim.new(0, 16),
                                                        CornerRadius = UDim.new(0, 8),

                                                        Content = {
                                                            scope:New "UIPadding" {
                                                                PaddingTop = UDim.new(0, 8),
                                                                PaddingBottom = UDim.new(0, 8),
                                                                PaddingLeft = UDim.new(0, 8),
                                                                PaddingRight = UDim.new(0, 8)
                                                            },
                                                            scope:Slot({
                                                                Size = UDim2.fromScale(1, 1),
                                                                DisplayType = "Textless",
                                                                Asset = assetName,
                                                                Disabled = scope:Not(isActive)
                                                            }),
                                                            scope:Block({
                                                                Size = UDim2.fromScale(1, 1),
                                                                AutomaticSize = Enum.AutomaticSize.None,
                                                                FillDirection = Enum.FillDirection.Horizontal,
                                                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                                Padding = UDim.new(0, 8),
                                                                Wraps = true,
                                                                LayoutOrder = 20,

                                                                [Children] = {
                                                                    scope:New "UIFlexItem" {
                                                                        FlexMode = Enum.UIFlexMode.Fill
                                                                    },
                                                                    scope:ForPairs(scope:StableKeys(buffs), function(
                                                                        use,
                                                                        scope: typeof(scope),
                                                                        index: number
                                                                    )
                                                                        local buff = scope:KeyOf(buffs, index)
                                                                        local value = scope:KeyOf(buff, "Value")

                                                                        return index,
                                                                            scope:GrayLabel({
                                                                                Size = UDim2.new(0.5, -4, 0, 36),
                                                                                Stat = scope:KeyOf(buff, "Stat"),
                                                                                Value = scope:Computed(function(
                                                                                    use,
                                                                                    scope: typeof(scope)
                                                                                )
                                                                                    local statValue = use(value) or 0
                                                                                    local formattedValue =
                                                                                        Utils.formatNumber(
                                                                                            statValue * 100
                                                                                        )
                                                                                    local prefix = if statValue < 0
                                                                                        then ""
                                                                                        else "+"
                                                                                    return `{prefix}{formattedValue}%`
                                                                                end),
                                                                                LayoutOrder = scope:Computed(function(
                                                                                    use,
                                                                                    scope: typeof(scope)
                                                                                )
                                                                                    local statValue = use(value) or 0
                                                                                    return -statValue
                                                                                end)
                                                                            })
                                                                    end)
                                                                }
                                                            }),
                                                            scope:PrimaryButton({
                                                                Size = UDim2.new(0, 56, 1, 0),
                                                                Icon = scope:Switch(isActive)({
                                                                    [true] = Images.Icons_26px.Check,
                                                                    [false] = Images.Icons_26px.Close
                                                                }),
                                                                Gradient = Colors.Gradients.Green,
                                                                Disabled = scope:Not(isActive),
                                                                Interactable = false,
                                                                LayoutOrder = 30
                                                            })
                                                        },
                                                        Overlay = {
                                                            Selected = scope:Computed(function(
                                                                use,
                                                                scope: typeof(scope)
                                                            )
                                                                if use(isActive) then
                                                                    return scope:Stroke({
                                                                        Thickness = 2,
                                                                        Inset = 2,
                                                                        Color = Colors.White,
                                                                        Transparency = 0.75,
                                                                        CornerRadius = Constants.CornerRadius.Tooltip
                                                                    })
                                                                end
                                                            end)
                                                        }
                                                    })
                                                end
                                            end)
                                    end)
                                }
                            })
                        end
                    })
                }
            }),
            Footer = scope:PromptFooter({
                Content = {
                    Cancel = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 64),
                        Text = "Close",
                        Color = Colors.Gray,
                        TextSize = 24,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = function()
                            promptScope:doCleanup()
                        end
                    })
                }
            })
        }
    })
    return scope
end
