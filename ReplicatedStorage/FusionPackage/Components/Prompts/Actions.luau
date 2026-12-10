local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local PromptWindow = require(Package.Components.Base.Prompt.Window)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit)
}

export type Properties = PromptWindow.Properties & {
    Size: Fusion.UsedAs<UDim2>?,
    Title: Fusion.UsedAs<string>,
    Text: Fusion.UsedAs<string>,
    SubText: Fusion.UsedAs<string>?,
    Icon: Fusion.UsedAs<string>?,

    UnitID: Fusion.UsedAs<string>?,
    Assets: Fusion.UsedAs<{}>?,
    AssetDisplayType: Fusion.UsedAs<string>?,

    Actions: Fusion.UsedAs<{
        [number]: {
            Text: Fusion.UsedAs<string>,
            Icon: Fusion.UsedAs<string>?,
            Color: Fusion.UsedAs<Color3>?,
            Gradient: Fusion.UsedAs<ColorSequence>?,
            Disabled: Fusion.UsedAs<boolean>?,
            CurrencyAmount: Fusion.UsedAs<number>?,
            DelayTime: Fusion.UsedAs<number>?,
            IconMirrorXAxis: boolean?,
            IconMirrorYAxis: boolean?,
            OnActivated: (() -> ())?
        }
    }>?,
    OnActionActivated: ((index: number) -> ())?,
    OnClose: (() -> ())?,
    HideCancel: Fusion.UsedAs<boolean>?,
    StackOrder: number?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local promptScope = scope

    -- States
    local start = os.clock()
    local osClock = scope:OsClock(1 / 10)
    local hasText = scope:IsValid(props.Text, "string")
    local hasSubText = scope:IsValid(props.SubText, "string")
    local hasUnitID = scope:IsValid(props.UnitID, "string")
    local hasAssets = scope:IsValid(props.Assets)

    local actions = scope:Computed(function(use, scope: typeof(scope))
        local actions = use(props.Actions) or {}

        if use(props.HideCancel) ~= true then
            table.insert(actions, {
                Text = props.CancelText or "Cancel",
                Color = Colors.Gray
            })
        end
        return actions
    end)

    -- Styling
    local _intro = scope:Intro(12)

    scope:PromptWindow(Utils.merge(props, {
        Size = props.Size or UDim2.fromOffset(560, 0),
        HideCloseButton = true,

        [Children] = {
            Header = scope:PromptHeader({
                Text = scope:Fallback(props.Title, "Actions"),
                Icon = props.Icon,
                Gradient = props.Gradient
            }),
            Description = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 4),
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16),
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16)
                    },
                    Text = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasText) then
                            return scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = props.Text,
                                TextColor3 = Colors.White,
                                TextSize = 22,
                                TextTransparency = 0.1,
                                TextXAlignment = Enum.TextXAlignment.Center,
                                TextWrapped = true,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                            })
                        end
                    end),
                    SubText = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasSubText) then
                            return scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = props.SubText,
                                TextColor3 = Colors.White,
                                TextSize = 20,
                                TextTransparency = 0.5,
                                TextXAlignment = Enum.TextXAlignment.Center,
                                TextWrapped = true,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                LayoutOrder = 10
                            })
                        end
                    end),
                    Unit = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasUnitID) then
                            local unitStates = scope:UnitProcessor({
                                ID = props.UnitID
                            })
                            local isValid = scope:IsValid(unitStates.Data)

                            return scope:Computed(function(use, scope: typeof(scope))
                                if use(isValid) then
                                    return {
                                        Padding = scope:New "Frame" {
                                            Size = UDim2.fromOffset(0, 4),
                                            BackgroundTransparency = 1,
                                            LayoutOrder = 15
                                        },
                                        scope:Slot({
                                            Asset = unitStates.Asset,
                                            Data = unitStates.Data,
                                            DisplayType = "Inventory",
                                            LayoutOrder = 20
                                        })
                                    }
                                end
                            end)
                        end
                    end),
                    Assets = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasAssets) then
                            return {
                                Padding = scope:New "Frame" {
                                    Size = UDim2.fromOffset(0, 4),
                                    BackgroundTransparency = 1,
                                    LayoutOrder = 15
                                },
                                scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 8),
                                    Wraps = true,
                                    LayoutOrder = 20,

                                    [Children] = {
                                        scope:ForPairs(
                                            scope:StableKeys(props.Assets),
                                            function(use, scope: typeof(scope), index: any)
                                                local data = scope:KeyOf(props.Assets, index)

                                                return index,
                                                    scope:Slot({
                                                        Data = data,
                                                        DisplayType = props.AssetDisplayType or "Inventory"
                                                    })
                                            end
                                        )
                                    }
                                })
                            }
                        end
                    end)
                }
            }),
            Footer = scope:PromptFooter({
                Gradient = props.Gradient,
                ContentPadding = UDim.new(0, 8),

                Content = {
                    scope:ForPairs(actions, function(use, scope: typeof(scope), index: number, info)
                        local price = info.Price
                        local hasPrice = scope:IsValid(price)

                        local timeLeft = scope:Computed(function(use, scope: typeof(scope))
                            local delayTime = use(info.DelayTime) or 0
                            local osClock = use(osClock)
                            return math.max(start + delayTime - osClock, 0)
                        end)
                        local isDisabled = scope:Computed(function(use, scope: typeof(scope))
                            local timeLeft = use(timeLeft)
                            return timeLeft > 0
                        end)

                        return index,
                            scope:Computed(function(use, scope: typeof(scope))
                                local ButtonComponent = if use(hasPrice)
                                    then Components.BuyButton
                                    else Components.PrimaryButton

                                return ButtonComponent(scope, {
                                    Size = UDim2.fromOffset(0, 56),
                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                        local timeLeft = use(timeLeft)
                                        if timeLeft > 0 then
                                            return `{math.round(timeLeft * 10) / 10}s`
                                        end
                                        return use(info.Text)
                                    end),
                                    TextSize = 22,

                                    Price = info.Price,
                                    Currency = info.Currency,
                                    CurrencyAmount = info.CurrencyAmount,
                                    BuyText = info.BuyText,

                                    Icon = info.Icon,
                                    Color = info.Color,
                                    Gradient = info.Gradient,
                                    Disabled = scope:Or(isDisabled, info.Disabled),
                                    IconMirrorXAxis = info.IconMirrorXAxis,
                                    IconMirrorYAxis = info.IconMirrorYAxis,
                                    LayoutOrder = index,

                                    [OnEvent("Activated")] = function()
                                        if info.OnActivated then
                                            info.OnActivated()
                                        end
                                        if props.OnActionActivated then
                                            props.OnActionActivated(index)
                                        end

                                        promptScope:doCleanup()
                                    end
                                })
                            end)
                    end)
                }
            })
        }
    }))
    return scope
end
