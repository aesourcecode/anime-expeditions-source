local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
require("@game/ReplicatedStorage/FusionPackage/Dependencies")
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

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

const FilterSelectionTypes = require("./FilterSelectionTypes")
type Properties = FilterSelectionTypes.Properties
local DefaultProperties: Properties = {
    Title = "Filter Settings",
    ForcedFilters = {}
}

const function FilterSelection(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local filters = scope:Value()
    local isEqual = scope:Output(Utils.isDeepEqual, filters, props.Filters)
    local isDefault = scope:Output(Utils.isDeepEqual, filters, props.ForcedFilters)

    local layoutConstructor = scope:ChildOf(script, props.FilterType)
    local layout = scope:Computed(function(use, scope: typeof(scope))
        local layoutConstructor = use(layoutConstructor)
        if not layoutConstructor then
            return {}
        end

        local success, result = pcall(require, layoutConstructor)
        if not success then
            warn(result)
            return {}
        end

        local constructor = result
        local success, result = pcall(constructor, scope, props)
        if not success then
            warn(result)
            return {}
        end
        return result
    end)

    -- Initial Filter
    scope:Observer(props.Filters):onBind(function()
        local initialFilters = Utils.deepCopy(Utils.deepPeek(props.Filters) or {})
        local forcedFilters = Utils.deepCopy(Utils.deepPeek(props.ForcedFilters) or {})
        filters:set(Utils.merge(initialFilters, forcedFilters))
    end)

    -- Styling
    local intro = scope:Intro(12)
    local gradient = props.Gradient or Colors.Gradients.BrightBlue
    local brightGradient = scope:Output(Utils.overlay, gradient, Colors.White, 0.5)

    -- Functions
    local function selectFilterValue(filter: string, value: any)
        local currentFilters = peek(filters) or {}
        local layout = peek(layout)
        local filterInfo = layout[filter]
        local maxSelections = filterInfo.MaxSelections or 1

        if maxSelections > 1 then
            local currentValues = currentFilters[filter]
            if not currentValues then
                currentValues = {}
                currentFilters[filter] = currentValues
            end

            if not currentValues[value] then
                currentValues[value] = true
            else
                currentValues[value] = nil

                if not next(currentValues) then
                    currentFilters[filter] = nil
                end
            end
        else
            if currentFilters[filter] == value then
                currentFilters[filter] = nil
            else
                currentFilters[filter] = value
            end
        end
        filters:set(currentFilters)
    end
    local function promptAssetSelection(filterName, filterInfo)
        const UnitSelectionPrompt = require("./UnitSelectionPresentation")

        UnitSelectionPrompt(scope, {
            Title = filterInfo.DisplayName,
            Assets = filterInfo.Values,
            StackOrder = 20,
            OnSelect = function(unitName: string)
                selectFilterValue(filterName, unitName)
            end
        }, FilterSelection)
    end

    scope:PromptWindow({
        Size = UDim2.fromOffset(880, 640),
        AutomaticSize = Enum.AutomaticSize.None,
        Gradient = brightGradient,
        HideCloseButton = true,
        StackOrder = props.StackOrder,

        [Children] = {
            Header = scope:PromptHeader({
                Text = props.Title,
                Icon = Images.Icons_26px.Filter
            }),
            Filters = scope:DarkGrayScrollingFrame({
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                VerticalAlignment = Enum.VerticalAlignment.Top,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                Padding = UDim.new(0, 16),
                LayoutOrder = 20,

                Content = {
                    scope:ForPairs(layout, function(use, scope: typeof(scope), filter: string, filterInfo)
                        local selectedValues = scope:KeyOf(filters, filter)
                        local filterType = scope:KeyOf(filterInfo, "Type")

                        local isSorter = scope:KeyOf(filterInfo, "Sorter")
                        local isDisabled = scope:And(props.DisableSorters, isSorter)
                        local hasValues = scope:IsFilled(filterInfo.Values)

                        local forcedValue = scope:KeyOf(props.ForcedFilters, filter)
                        local isForced = scope:IsValid(forcedValue)

                        return filter,
                            scope:Container({
                                Constructor = function(scope: typeof(scope), content: Fusion.Child)
                                    return scope:Block({
                                        Size = UDim2.new(1, 0, 0, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Vertical,
                                        VerticalAlignment = Enum.VerticalAlignment.Top,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = filterInfo.LayoutOrder,

                                        [Children] = {
                                            Label = scope:GlowTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = scope:Computed(function(use)
                                                    local displayName = use(filterInfo.DisplayName)
                                                    if use(isForced) then
                                                        return `{displayName} (Locked)`
                                                    end
                                                    return displayName
                                                end),
                                                TextSize = 20,
                                                TextGradient = brightGradient,
                                                GradientRotation = 90,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                TextYAlignment = Enum.TextYAlignment.Center,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                            }),
                                            Content = scope:DarkGrayBlock({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                VerticalAlignment = Enum.VerticalAlignment.Top,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                                Padding = UDim.new(0, 8),
                                                Wraps = true,
                                                LayoutOrder = 10,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 12),
                                                        PaddingBottom = UDim.new(0, 12),
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 12)
                                                    },
                                                    content
                                                }
                                            })
                                        }
                                    })
                                end,
                                Content = {
                                    Options = scope:Computed(function(use, scope: typeof(scope))
                                        if
                                            use(isDisabled)
                                            or not use(hasValues)
                                            or use(filterType) == "AssetSelection"
                                        then
                                            return
                                        end

                                        return scope:ForPairs(
                                            scope:StableKeys(filterInfo.Values),
                                            function(use, scope: typeof(scope), index: number)
                                                -- States
                                                local option = scope:KeyOf(filterInfo.Values, index)
                                                local padding = if index % 3 ~= 0 then -1 else 0

                                                local isSelected = scope:Computed(function(use, scope: typeof(scope))
                                                    local selectedValues = use(selectedValues)
                                                    local option = use(option)

                                                    if type(selectedValues) == "table" then
                                                        return selectedValues[option] == true
                                                    end
                                                    return selectedValues == option
                                                end)

                                                return index,
                                                    scope:PrimaryButton({
                                                        Size = UDim2.new(1 / 3, -16 / 3 + padding, 0, 56),
                                                        Text = scope:Switch(option)(filterInfo.DisplayNames, option),
                                                        TextSize = 22,
                                                        Gradient = scope:Switch(isSelected)({
                                                            [false] = Colors.Gradients.DarkGrey,
                                                            [true] = gradient
                                                        }),
                                                        Icon = scope:Switch(option)(filterInfo.Icons),
                                                        IconGradient = scope:Switch(option)(filterInfo.Gradients),
                                                        IconSize = filterInfo.IconSize,
                                                        Disabled = scope:And(isForced, scope:Not(isSelected)),
                                                        LayoutOrder = index,

                                                        [OnEvent("Activated")] = function()
                                                            if peek(isForced) then
                                                                return
                                                            end
                                                            selectFilterValue(filter, peek(option))
                                                        end
                                                    })
                                            end
                                        )
                                    end),
                                    Unit = scope:Computed(function(use, scope: typeof(scope))
                                        if
                                            use(isDisabled)
                                            or not use(hasValues)
                                            or use(filterType) ~= "AssetSelection"
                                        then
                                            return
                                        end

                                        local assetStates = scope:AssetDataProcessor({ Asset = selectedValues })
                                        local hasSelection = scope:IsValid(selectedValues)

                                        return scope:PrimaryButton({
                                            Size = UDim2.new(1 / 3, -16 / 3, 0, 56),
                                            Text = scope:Fallback(assetStates.Name, "No Selection"),
                                            Gradient = scope:Switch(hasSelection)({
                                                [false] = Colors.Gradients.DarkGrey,
                                                [true] = gradient
                                            }),
                                            TextSize = 22,

                                            [OnEvent("Activated")] = function()
                                                if peek(assetStates.HasAsset) then
                                                    selectFilterValue(filter, peek(assetStates.Asset))
                                                else
                                                    promptAssetSelection(filter, filterInfo)
                                                end
                                            end
                                        })
                                    end)
                                }
                            })
                    end)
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
                        Text = "Apply Filter",
                        Color = Colors.Green,
                        TextSize = 24,
                        Disabled = isEqual,
                        LayoutOrder = 1,

                        [OnEvent("Activated")] = function()
                            scope:doCleanup()

                            if props.OnConfirm then
                                props.OnConfirm(peek(filters))
                            end
                        end
                    }),
                    Reset = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 64),
                        Text = "Reset Filter",
                        Color = Colors.Red,
                        TextSize = 24,
                        Disabled = isDefault,
                        LayoutOrder = 2,

                        [OnEvent("Activated")] = function()
                            local forcedFilters = Utils.deepCopy(Utils.deepPeek(props.ForcedFilters) or {})
                            filters:set(forcedFilters)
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
    })
    return scope
end

return FilterSelection
