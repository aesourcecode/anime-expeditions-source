local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local AssetGrid = require(Package.Components.Base.AssetGrid)
local PromptMenu = require(Package.Components.Base.Prompt.Menu)

local Components = {
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    FilterButton = require(Package.Components.Base.PrimaryButton.Filters),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PromptMenu = require(Package.Components.Base.Prompt.Menu),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    AssetGrid = require(Package.Components.Base.AssetGrid),
    AssetPreview = require(Package.Components.Base.AssetPreview),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe)
}

export type Properties = AssetGrid.Properties & PromptMenu.Properties & {
    Title: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    SelectionCount: Fusion.UsedAs<number | NumberRange>?,
    ClearSelectionsOnClose: boolean?,
    Busy: Fusion.UsedAs<boolean>?,
    SelectText: Fusion.UsedAs<string>?,
    ButtonHeight: number?,
    ButtonTextSize: number?,
    FooterChildren: Fusion.Child?,

    -- Returning false keeps the prompt open for a retry; nil preserves the default close.
    OnSelect: ((result: any) -> boolean?)?,
    OnRemove: (() -> boolean?)?,
    OnClose: (() -> ())?,
    [any]: any
}
local DefaultProperties: Properties = {
    Title = "Selection",
    Gradient = Colors.Gradients.BrightBlue,
    AssetType = "Unit",
    SelectionCount = 1,

    Size = Constants.Size.Menu + UDim2.fromOffset(0, 20),
    AutomaticSize = Enum.AutomaticSize.None,
    HeaderHeight = 64,
    SinkInput = false,
    HideUI = true,
    UniqueID = "AssetSelection",
    StackOrder = 1,
    ClearSelectionsOnClose = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local promptScope = scope

    -- States
    local currentSelection = props.Selection or scope:Value()
    local isAssetSelected = scope:IsValid(currentSelection)

    local selectedAssetStates = scope:AssetDataProcessor({
        ID = currentSelection,
        Data = scope:KeyOf(props.Assets, currentSelection),
        AssetType = props.AssetType
    })
    local displayType = scope:Switch(props.AssetType)(Constants.AssetTypeDisplayNames, props.AssetType)
    local title = scope:Fallback(props.Title, scope:Output(string.format, "%s Selection", displayType))

    -- Selections
    local selections = props.SelectedIDs or scope:Value({})
    local selectionCount = scope:Length(selections)
    local allowedSelectionCount = scope:Computed(function(use, scope: typeof(scope))
        local allowedCount = use(props.SelectionCount) or DefaultProperties.SelectionCount
        if typeof(allowedCount) == "number" then
            return NumberRange.new(1, allowedCount)
        end
        return allowedCount
    end)

    local minSelections, maxSelections =
        scope:KeyOf(allowedSelectionCount, "Min"), scope:KeyOf(allowedSelectionCount, "Max")
    local _hasMinimumSelections = scope:IsGreaterThan(minSelections, 1)
    local isSingleSelection = scope:IsEqual(minSelections, maxSelections, 1)
    local isInfiniteSelection = scope:Output(math.isinf, maxSelections)
    local disableUnselected = scope:Fallback(props.DisableUnselected, scope:Not(isSingleSelection))

    local isCountAllowed = scope:Computed(function(use, scope: typeof(scope))
        local minSelections = use(minSelections) or DefaultProperties.SelectionCount
        local maxSelections = use(maxSelections) or DefaultProperties.SelectionCount
        local selectionCount = use(selectionCount) or 0
        return selectionCount == math.clamp(selectionCount, minSelections, maxSelections)
    end)

    scope:Observer(currentSelection):onBind(function()
        if not peek(isSingleSelection) then
            return
        end

        local currentSelection = peek(currentSelection)
        if currentSelection then
            selections:set({ [currentSelection] = true })
        else
            selections:set({})
        end
    end)

    local closed = false
    local function onClose()
        if closed then
            return
        end
        closed = true
        if props.ClearSelectionsOnClose then
            selections:set({})
        end
        if props.OnClose then
            props.OnClose()
        end
    end

    -- Filters
    local searchText = scope:Value("")
    local filters = scope:Value(peek(props.Filters) or {})

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = props.Gradient or Colors.Gradients.BrightBlue

    local function onSlotActivated(assetStates: AssetDataProcessor.State)
        if peek(props.Busy) or peek(isSingleSelection) then
            return
        end

        local assetId = peek(assetStates.ID)
        local currentSelections = peek(selections)

        if currentSelections[assetId] then
            currentSelections[assetId] = nil
        else
            currentSelections[assetId] = true
        end

        selections:set(currentSelections)
    end
    local function onSlotDragSelected(assetId: string, assetData: {}, isSelected: boolean)
        if peek(props.Busy) or peek(isSingleSelection) then
            return
        end

        local currentSelections = peek(selections)
        currentSelections[assetId] = isSelected or nil
        selections:set(currentSelections)
    end

    scope:PromptMenu(Utils.merge(props, {
        Title = title,
        Gradient = gradient,

        HideCloseButton = scope:Or(props.HideCloseButton, props.Busy),
        OnClose = onClose,

        HeaderChildren = {
            props.HeaderChildren,

            Header = scope:Block({
                Size = UDim2.fromScale(1, 1),
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:TextBox({
                        Size = UDim2.new(1, 0, 0, 48),
                        Text = searchText,
                        TextSize = 20,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }
                    }),
                    scope:FilterButton({
                        Size = UDim2.fromOffset(160, 48),
                        Filters = filters,
                        ForcedFilters = props.Filters,
                        FilterType = props.AssetType,
                        Gradient = gradient,
                        Disabled = props.Busy,
                        StackOrder = props.StackOrder + 5,
                        ZIndex = 10
                    })
                }
            })
        },

        [Children] = {
            props[Children],

            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 4),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8)
                    },
                    Grid = scope:Block({
                        Size = UDim2.fromScale(0, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:DarkGrayVirtualGrid(Utils.merge(props, {
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                BackgroundColor3 = Colors.Black,
                                SlotSize = 125,
                                Selection = currentSelection,
                                SelectedIDs = selections,
                                Filters = filters,
                                SearchText = searchText,
                                Gradient = Colors.Gradients.SolidWhite,
                                DisableUnselected = disableUnselected,
                                DisableSelection = scope:Or(props.DisableSelection, props.Busy),
                                ScrollingFrameConstructor = Components.AssetGrid,
                                LayoutOrder = 10,

                                OnSlotActivated = onSlotActivated,
                                OnSlotDragSelected = onSlotDragSelected,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })),
                            SelectionCount = scope:Computed(function(use, scope: typeof(scope))
                                if not use(isSingleSelection) then
                                    local styling = scope:Value()

                                    scope:Observer(selectionCount):onChange(function()
                                        scope:ShineSwipe({
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.DarkGray,
                                            Lifetime = 1,
                                            Rotation = 0,
                                            CornerRadius = Constants.CornerRadius.Block,
                                            ZIndex = 4,
                                            Parent = styling
                                        })
                                    end)

                                    return scope:DarkGrayBlock({
                                        Size = UDim2.new(1, 0, 0, 40),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        LayoutOrder = 100,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 18),
                                                PaddingRight = UDim.new(0, 18)
                                            },
                                            scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = scope:Computed(function(use, scope: typeof(scope))
                                                    local isInfiniteSelection = use(isInfiniteSelection)
                                                    local selectionCount: number = use(selectionCount)
                                                    local suffix = if selectionCount == 1 then "" else "s"

                                                    if not isInfiniteSelection then
                                                        local maxSelections = use(maxSelections)
                                                        return string.format(
                                                            `%i/%i Selection{suffix}`,
                                                            selectionCount,
                                                            maxSelections
                                                        )
                                                    end
                                                    return string.format(`%i Selection{suffix}`, selectionCount)
                                                end),
                                                TextSize = 24
                                            })
                                        },
                                        Styling = styling:set(scope:New "Folder" {})
                                    })
                                end
                            end)
                        }
                    }),
                    Right = scope:Block({
                        Size = UDim2.new(0, 400, 1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.None,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:AssetPreview({
                                        Size = UDim2.fromScale(1, 1),
                                        AssetStates = selectedAssetStates,
                                        AssetType = props.AssetType,
                                        HideActions = true
                                    })
                                }
                            }),
                            props.FooterChildren,
                            Footer = scope:StyledBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 100,

                                Content = {
                                    Select = scope:PrimaryButton({
                                        Size = UDim2.fromOffset(0, props.ButtonHeight or 64),
                                        Text = scope:Fallback(
                                            props.SelectText,
                                            scope:Switch(isSingleSelection)({
                                                [true] = "Select",
                                                [false] = scope:Computed(function(use, scope: typeof(scope))
                                                    if not use(isCountAllowed) then
                                                        local selectionCount = use(selectionCount)
                                                        local minSelections = use(minSelections)

                                                        if selectionCount < minSelections then
                                                            local suffix = if minSelections == 1 then "" else "s"
                                                            return `Minimum {minSelections} Selection{suffix}`
                                                        end

                                                        local maxSelections = use(maxSelections)
                                                        if selectionCount > maxSelections then
                                                            local suffix = if maxSelections == 1 then "" else "s"
                                                            return `Maximum {maxSelections} Selection{suffix}`
                                                        end
                                                    end
                                                    local suffix = if selectionCount == 1 then "" else "s"
                                                    return `Confirm Selection{suffix}`
                                                end)
                                            })
                                        ),
                                        TextSize = props.ButtonTextSize or 24,
                                        Gradient = Colors.Gradients.Green,
                                        TextTransparency = scope:Switch(isAssetSelected)({
                                            [true] = 0,
                                            [false] = 0.5
                                        }),
                                        Disabled = scope:Or(
                                            props.Busy,
                                            scope:Not(isAssetSelected),
                                            scope:Not(isCountAllowed)
                                        ),
                                        LayoutOrder = 10,

                                        [OnEvent("Activated")] = function()
                                            if
                                                peek(props.Busy)
                                                or not peek(isAssetSelected)
                                                or not peek(isCountAllowed)
                                            then
                                                return
                                            end
                                            if props.OnSelect then
                                                local result = if peek(isSingleSelection)
                                                    then peek(currentSelection)
                                                    else peek(selections)
                                                if props.OnSelect(result) == false then
                                                    return
                                                end
                                            end
                                            if not closed then
                                                promptScope:doCleanup()
                                            end
                                        end
                                    }),
                                    Remove = scope:Computed(function(use, scope: typeof(scope))
                                        local onRemove = use(props.OnRemove)
                                        if onRemove then
                                            return scope:PrimaryButton({
                                                Size = UDim2.fromOffset(0, props.ButtonHeight or 64),
                                                Text = "Remove",
                                                TextSize = props.ButtonTextSize or 24,
                                                Gradient = Colors.Gradients.Red,
                                                Disabled = props.Busy,
                                                LayoutOrder = 10,

                                                [OnEvent("Activated")] = function()
                                                    if peek(props.Busy) then
                                                        return
                                                    end
                                                    if onRemove() == false then
                                                        return
                                                    end
                                                    if not closed then
                                                        promptScope:doCleanup()
                                                    end
                                                end
                                            })
                                        end
                                    end)
                                }
                            })
                        }
                    })
                }
            })
        }
    }))

    return scope
end
