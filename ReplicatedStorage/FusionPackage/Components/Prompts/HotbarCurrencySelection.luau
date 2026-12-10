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
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local PromptWindow = require(Package.Components.Base.Prompt.Window)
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
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    AssetCount = require(Package.Components.Processors.Asset.AssetCount),
    AssetSearcher = require(Package.Components.Processors.Searchers.Assets)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope
    promptScope = PromptWindow(scope, {
        Size = UDim2.fromOffset(800, 560),
        AutomaticSize = Enum.AutomaticSize.None,
        Gradient = props.Gradient,
        Padding = UDim.new(0, 12),
        StackOrder = props.StackOrder,
        HideCloseButton = true,

        ContentConstructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            -- States
            local searchText = scope:Value()
            local hotbarCurrencies = scope:KeyOf(Dependencies.PlayerData, "Settings", "HotbarCurrencies")
            local maxAmount = Dependencies.Information.MaxHotbarCurrencies or 5
            local currentAmount = scope:Length(hotbarCurrencies)
            local isFull = scope:IsEqual(currentAmount, maxAmount)

            local allowedCurrencies = scope:Computed(function(use, scope: typeof(scope))
                local items = Dependencies.Information.Items
                local output = {}

                for itemName, itemInfo in items do
                    if itemInfo.Hidden or not itemInfo.HotbarDisplayable then
                        continue
                    end

                    output[itemName] = true
                end
                return output
            end)
            local searchedCurrencies = scope:AssetSearcher({
                Assets = allowedCurrencies,
                Text = searchText
            })
            local currencyAmounts = scope:ForPairs(
                scope:StableKeys(searchedCurrencies),
                function(use, scope: typeof(scope), itemName: string)
                    return itemName, scope:AssetCount({
                        Asset = itemName
                    })
                end
            )
            local orderedCurrencies = scope:Computed(function(use, scope: typeof(scope))
                local currencyAmounts = use(currencyAmounts) or {}
                local hotbarCurrencies = use(hotbarCurrencies) or {}
                local output = {}

                for itemName in currencyAmounts do
                    table.insert(output, itemName)
                end
                table.sort(output, function(a, b)
                    local indexA = table.find(hotbarCurrencies, a)
                    local indexB = table.find(hotbarCurrencies, b)

                    if indexA and indexB then
                        return indexA < indexB
                    elseif indexA or indexB then
                        return indexA ~= nil
                    end

                    local amountA = use(currencyAmounts[a]) or 0
                    local amountB = use(currencyAmounts[b]) or 0

                    if amountA ~= amountB then
                        return amountA > amountB
                    end
                    return a < b
                end)
                return output
            end)
            local rows = scope:Computed(function(use, scope: typeof(scope))
                local orderedCurrencies = use(orderedCurrencies)
                return math.ceil(#orderedCurrencies / 2)
            end)

            -- Styling
            local _intro = scope:Intro(12)

            -- Functions
            local function onSelectCurrency(currency: string)
                Actions.ToggleHotbarCurrency(currency)
            end

            return {

                Header = scope:PromptHeader({
                    Text = scope:Output(string.format, "Displayed Items (%i/%i)", currentAmount, maxAmount),
                    Icon = Images.Icons_26px.Settings
                }),
                Content = scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Padding = UDim.new(0, 8),

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12)
                        },
                        scope:TextBox({
                            Size = UDim2.new(1, 0, 0, 44),
                            Text = searchText
                        }),
                        scope:DarkGrayVirtualScroller({
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 1,
                            ItemCount = rows,
                            ItemHeight = 80,
                            ItemPadding = 8,
                            ScrollBarThickness = 10,
                            LayoutOrder = 10,

                            RenderItem = function(scope: typeof(scope), rowIndex: Fusion.UsedAs<number>)
                                return scope:Block({
                                    Size = UDim2.new(1, 0, 0, 80),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    Padding = UDim.new(0, 8),

                                    [Children] = {
                                        scope:ForPairs(
                                            { 1, 2 },
                                            function(use, scope: typeof(scope), columnIndex: number)
                                                local index = scope:Computed(function(use, scope: typeof(scope))
                                                    local rowIndex = use(rowIndex) or 1
                                                    return (rowIndex - 1) * 2 + columnIndex
                                                end)
                                                local currency = scope:KeyOf(orderedCurrencies, index)
                                                local hasCurrency = scope:IsValid(currency)

                                                return index,
                                                    scope:Computed(function(use, scope: typeof(scope))
                                                        if use(hasCurrency) then
                                                            local currentIndex =
                                                                scope:Output(table.find, hotbarCurrencies, currency)
                                                            local isSelected = scope:IsValid(currentIndex)

                                                            local itemStates = scope:ItemProcessor({
                                                                Asset = currency
                                                            })

                                                            return scope:DarkGrayBlock({
                                                                Size = UDim2.new(0.5, -4, 1, 0),
                                                                AutomaticSize = Enum.AutomaticSize.None,
                                                                FillDirection = Enum.FillDirection.Horizontal,
                                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                                Padding = UDim.new(0, 16),
                                                                CornerRadius = UDim.new(0, 8),
                                                                LayoutOrder = index,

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
                                                                        Asset = currency,
                                                                        Disabled = scope:Not(isSelected)
                                                                    }),
                                                                    scope:Block({
                                                                        Size = UDim2.fromScale(1, 1),
                                                                        AutomaticSize = Enum.AutomaticSize.None,
                                                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                                                        LayoutOrder = 20,

                                                                        [Children] = {
                                                                            scope:New "UIFlexItem" {
                                                                                FlexMode = Enum.UIFlexMode.Fill
                                                                            },
                                                                            Name = scope:StyledTextLabel({
                                                                                Size = UDim2.fromScale(1, 0),
                                                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                                                Text = itemStates.Name,
                                                                                TextSize = 24,
                                                                                TextColor3 = scope:Switch(isSelected)({
                                                                                    [false] = Colors.Gray,
                                                                                    [true] = Colors.White
                                                                                }),
                                                                                TextGradient = scope:Switch(isSelected)({
                                                                                    [false] = Colors.Gradients.SolidWhite,
                                                                                    [true] = scope:ScrollingGradient({
                                                                                        ColorSequence = itemStates.Gradient,
                                                                                        Disabled = scope:Not(
                                                                                            isSelected
                                                                                        )
                                                                                    })
                                                                                }),
                                                                                GradientRotation = 0,
                                                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                                                TextWrapped = true
                                                                            }),
                                                                            Amount = scope:StyledTextLabel({
                                                                                Size = UDim2.fromScale(1, 0),
                                                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                                                Text = scope:Output(
                                                                                    string.format,
                                                                                    "%sx Owned",
                                                                                    scope:Output(
                                                                                        Utils.formatNumber,
                                                                                        itemStates.OwnedAmount
                                                                                    )
                                                                                ),
                                                                                TextSize = 18,
                                                                                TextTransparency = 0.25,
                                                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                                                TextWrapped = true,
                                                                                FontFace = Font.fromName(
                                                                                    "Montserrat",
                                                                                    Enum.FontWeight.Bold
                                                                                ),
                                                                                LayoutOrder = 10
                                                                            })
                                                                        }
                                                                    }),
                                                                    scope:PrimaryButton({
                                                                        Size = UDim2.new(0, 56, 1, 0),
                                                                        Icon = scope:Switch(isSelected)({
                                                                            [true] = Images.Icons_26px.Close,
                                                                            [false] = Images.Icons_26px.Add
                                                                        }),
                                                                        Gradient = scope:Switch(isSelected)({
                                                                            [true] = Colors.Gradients.Red,
                                                                            [false] = Colors.Gradients.Grey
                                                                        }),
                                                                        Disabled = scope:And(
                                                                            isFull,
                                                                            scope:Not(isSelected)
                                                                        ),
                                                                        LayoutOrder = 30,

                                                                        [Keys.Tooltip] = scope:Switch(isSelected)({
                                                                            [true] = "Hide from Hotbar",
                                                                            [false] = "Display on Hotbar"
                                                                        }),
                                                                        [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                                                        [OnEvent("Activated")] = function()
                                                                            onSelectCurrency(peek(currency))
                                                                        end
                                                                    })
                                                                },
                                                                Overlay = {
                                                                    Selected = scope:Computed(function(
                                                                        use,
                                                                        scope: typeof(scope)
                                                                    )
                                                                        if use(isSelected) then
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
                                            end
                                        )
                                    }
                                })
                            end,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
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
        end
    })
    return promptScope
end
