local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Background = require(Package.Components.Base.Menu.Background),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    Layout = require(script.Layout)
}

type Properties = {
    Filters: any,
    StackOrder: number?,
    [any]: any
}

local function getDefaultFilters()
    return {
        Rarity = {},
        SortBy = nil,
        Trait = {},
        -- Typing = {}, Element = {},
        DamageStat = {},
        RangeStat = {},
        SPAStat = {},
        Extra = {}
    }
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local layout = scope:Layout()
    local intro = scope:Intro(12)
    local filters = scope:Value(peek(props.Filters) or getDefaultFilters())

    scope:PromptWindow({
        Size = UDim2.fromOffset(800, 0),
        Gradient = props.Gradient,
        HideCloseButton = true,
        StackOrder = props.StackOrder,

        [Children] = {
            Header = scope:PromptHeader({
                Text = "Unit Filters"
            }),
            Filters = scope:New "ScrollingFrame" {
                Size = UDim2.new(1, -4, 0, 480),
                CanvasSize = UDim2.new(1, 0),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                ScrollingDirection = Enum.ScrollingDirection.Y,
                ScrollBarThickness = 8,
                ScrollBarImageColor3 = Colors.White,
                BackgroundTransparency = 1,
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = scope:Lerp(UDim.new(0, 64), UDim.new(0, 12), intro),
                        PaddingBottom = UDim.new(0, 64),
                        PaddingLeft = UDim.new(0, 24),
                        PaddingRight = UDim.new(0, 24)
                    },
                    scope:New "UIListLayout" {
                        FillDirection = Enum.FillDirection.Vertical,
                        VerticalAlignment = Enum.VerticalAlignment.Top,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 16)
                    },
                    scope:ForPairs(
                        scope:KeyOf(layout, "Order"),
                        function(use, scope: typeof(scope), index: number, filter: string)
                            local filterValues = scope:KeyOf(layout, "Values", filter)
                            local selectedValues = scope:KeyOf(filters, filter)

                            return index,
                                scope:Block({
                                    Size = UDim2.new(1, 0, 0, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Vertical,
                                    VerticalAlignment = Enum.VerticalAlignment.Top,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                    Padding = UDim.new(0, 8),
                                    LayoutOrder = index,

                                    [Children] = {
                                        scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = scope:Fallback(scope:KeyOf(layout, "DisplayNames", filter), filter),
                                            TextSize = 22,
                                            TextWrapped = true,
                                            RichText = true,
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            TextYAlignment = Enum.TextYAlignment.Center
                                        }),
                                        scope:StyledBlock({
                                            Size = UDim2.new(1, 0, 0, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            VerticalAlignment = Enum.VerticalAlignment.Top,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                            Padding = UDim.new(0, 8),
                                            Wraps = true,
                                            LayoutOrder = 10,

                                            [Children] = {},
                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 12),
                                                    PaddingBottom = UDim.new(0, 12),
                                                    PaddingLeft = UDim.new(0, 12),
                                                    PaddingRight = UDim.new(0, 12)
                                                },
                                                scope:ForPairs(filterValues, function(
                                                    use,
                                                    scope: typeof(scope),
                                                    index: number,
                                                    option: string
                                                )
                                                    local padding = if index % 3 ~= 0 then -1 else 0
                                                    local isSelected = scope:Computed(
                                                        function(use, scope: typeof(scope))
                                                            local selectedValues = use(selectedValues)
                                                            if type(selectedValues) == "table" then
                                                                return selectedValues[option] ~= nil
                                                            end
                                                            return selectedValues == option
                                                        end
                                                    )

                                                    return index,
                                                        scope:PrimaryButton({
                                                            Size = UDim2.new(1 / 3, -16 / 3 + padding, 0, 48),
                                                            Text = option,
                                                            Color = scope:Computed(function(use, scope: typeof(scope))
                                                                return if use(isSelected)
                                                                    then Colors.Yellow
                                                                    else Colors.Gray
                                                            end),
                                                            TextSize = 22,
                                                            LayoutOrder = index,

                                                            [OnEvent("Activated")] = function()
                                                                local currentFilters = peek(filters)
                                                                local currentValues = currentFilters[filter]

                                                                if type(currentValues) == "table" then
                                                                    if currentValues[option] then
                                                                        currentValues[option] = nil
                                                                    else
                                                                        currentValues[option] = true
                                                                    end
                                                                else
                                                                    if currentFilters[filter] == option then
                                                                        currentFilters[filter] = nil
                                                                    else
                                                                        currentFilters[filter] = option
                                                                    end
                                                                end

                                                                filters:set(currentFilters)
                                                            end
                                                        })
                                                end)
                                            },
                                            Styling = {
                                                Fill = scope:New "Frame" {
                                                    Size = UDim2.fromScale(1, 1),
                                                    BackgroundTransparency = 0,
                                                    BackgroundColor3 = Colors.DarkerGray,

                                                    [Children] = {
                                                        scope:New "UICorner" {
                                                            CornerRadius = UDim.new(0, 8)
                                                        }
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
                        end
                    )
                }
            },
            Footer = scope:PromptFooter({
                Content = {
                    Confirm = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 56),
                        Text = "Apply Filter",
                        Color = Colors.Green,
                        TextSize = 22,
                        LayoutOrder = 1,

                        [OnEvent("Activated")] = function()
                            scope:doCleanup()

                            if props.OnConfirm then
                                props.OnConfirm(peek(filters))
                            end
                        end
                    }),
                    Close = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 56),
                        Text = "Cancel",
                        Color = Colors.Gray,
                        TextSize = 22,
                        LayoutOrder = 3,

                        [OnEvent("Activated")] = function()
                            scope:doCleanup()
                        end
                    }),
                    Reset = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 56),
                        Text = "Reset Filter",
                        Color = Colors.Red,
                        TextSize = 22,
                        LayoutOrder = 2,

                        [OnEvent("Activated")] = function()
                            filters:set(getDefaultFilters())
                        end
                    })
                }
            })
        }
    })
    return scope
end
