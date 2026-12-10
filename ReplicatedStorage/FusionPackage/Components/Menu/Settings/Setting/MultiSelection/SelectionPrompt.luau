local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local PromptWindow = require(Package.Components.Base.Prompt.Window)
local Components = {
    Container = require(Package.Components.Base.Container),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Background = require(Package.Components.Base.Menu.Background),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

type Properties = PromptWindow.Properties & {
    Values: Fusion.UsedAs<{}>?,
    Selections: Fusion.UsedAs<{}>?,
    Icons: Fusion.UsedAs<{}>?,
    Gradients: Fusion.UsedAs<{}>?,
    DisplayNames: Fusion.UsedAs<{}>?,
    IconSize: Fusion.UsedAs<UDim2>?,
    MaxSelections: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    StackOrder: number?,
    [any]: any
}
local DefaultProperties: Properties = {
    MaxSelections = math.huge,
    HideCloseButton = true,

    Title = "Selections",
    ForcedFilters = {},
    NextStackOrder = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local values = scope:Value()
    local isEqual = scope:Output(Utils.isDeepEqual, values, props.Selections)

    -- Initial Values
    scope:Observer(props.Selections):onBind(function()
        local initialValues = Utils.deepCopy(Utils.deepPeek(props.Selections) or {})
        values:set(initialValues)
    end)

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = props.Gradient or Colors.Gradients.BrightBlue
    local brightGradient = scope:Output(Utils.overlay, gradient, Colors.White, 0.5)

    -- Functions
    local function selectValue(value: any)
        local currentValues = peek(values) or {}
        local maxSelections = peek(props.MaxSelections) or 1

        if maxSelections > 1 then
            local index = table.find(currentValues, value)
            if index then
                table.remove(currentValues, index)
            else
                table.insert(currentValues, value)
            end
        else
            currentValues = { value }
        end
        values:set(currentValues)
    end

    scope:PromptWindow(Utils.merge(props, {
        Size = UDim2.fromOffset(880, 640),
        AutomaticSize = Enum.AutomaticSize.None,
        Gradient = brightGradient,

        [Children] = {
            props[Children],

            Header = scope:PromptHeader({
                Text = props.Title
            }),
            Filters = scope:DarkGrayScrollingFrame({
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                VerticalAlignment = Enum.VerticalAlignment.Top,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                Padding = UDim.new(0, 16),
                LayoutOrder = 20,

                Content = {
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Top,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        Padding = UDim.new(0, 8),
                        Wraps = true,
                        LayoutOrder = 10,

                        [Children] = {
                            scope:ForPairs(
                                scope:StableKeys(props.Values),
                                function(use, scope: typeof(scope), index: number)
                                    -- States
                                    local value = scope:KeyOf(props.Values, index)

                                    local padding = if index % 3 ~= 0 then -1 else 0

                                    local selectionIndex = scope:Computed(function(use, scope: typeof(scope))
                                        local values = use(values) or {}
                                        local value = use(value)
                                        return table.find(values, value)
                                    end)
                                    local isSelected = scope:IsValid(selectionIndex)

                                    return index,
                                        scope:PrimaryButton({
                                            Size = UDim2.new(1 / 3, -16 / 3 + padding, 0, 56),
                                            Text = scope:Computed(function(use)
                                                local value = use(value)
                                                local displayNames = use(props.DisplayNames) or {}
                                                local displayValue = displayNames[value] or value
                                                local output = displayValue

                                                local selectionIndex = use(selectionIndex)
                                                if selectionIndex then
                                                    output ..= Utils.transparency(` ({selectionIndex})`, 0.25)
                                                end
                                                return output
                                            end),
                                            TextSize = 22,
                                            Gradient = scope:Switch(isSelected)({
                                                [false] = Colors.Gradients.DarkGrey,
                                                [true] = gradient
                                            }),
                                            Icon = scope:Switch(value)(props.Icons),
                                            IconGradient = scope:Switch(value)(props.Gradients),
                                            IconSize = props.IconSize,
                                            LayoutOrder = index,

                                            [OnEvent("Activated")] = function()
                                                selectValue(peek(value))
                                            end
                                        })
                                end
                            )
                        }
                    })
                },
                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    }
                }
            }),
            Footer = scope:PromptFooter({
                Content = {
                    Confirm = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 64),
                        Text = "Save Selections",
                        Color = Colors.Green,
                        TextSize = 24,
                        Disabled = isEqual,
                        LayoutOrder = 1,

                        [OnEvent("Activated")] = function()
                            scope:doCleanup()

                            if props.OnConfirm then
                                props.OnConfirm(peek(values))
                            end
                        end
                    }),
                    Clear = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 64),
                        Text = "Reset Selections",
                        Color = Colors.Red,
                        TextSize = 24,
                        Disabled = isEqual,
                        LayoutOrder = 2,

                        [OnEvent("Activated")] = function()
                            local initialValues = Utils.deepCopy(peek(props.Selections) or {})
                            values:set(initialValues)
                        end
                    }),
                    Close = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 64),
                        Text = "Cancel",
                        Color = Colors.Gray,
                        TextSize = 24,
                        LayoutOrder = 3,

                        [OnEvent("Activated")] = function()
                            scope:doCleanup()
                        end
                    })
                }
            })
        }
    }))
    return scope
end
