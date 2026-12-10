local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

const RESULT_TIME = 0.75

local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    Prompt = require(Package.Components.Base.Prompt),
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Slot = require(Package.Components.Base.Slot),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Burst = require(Package.Components.Effects.Burst),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PortalProcessor = require(Package.Components.Processors.Asset.Portal)
}

type Properties = Prompt.Properties & {
    Title: Fusion.UsedAs<string>?,
    Text: Fusion.UsedAs<string>,
    Portals: Fusion.UsedAs<{}>,
    SelectionAmount: Fusion.UsedAs<number>?,

    Result: Fusion.UsedAs<any>,
    EndTime: Fusion.UsedAs<number>,
    FastMode: Fusion.UsedAs<boolean>?,

    OnResponse: (index: number) -> (),
    OnReroll: () -> (),
    [any]: any
}
local DefaultProperties: Properties = {
    Text = "Select a portal to receive!",
    SelectionAmount = 1,
    BackgroundTransparency = 0.25
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local promptScope = scope

    return scope:Prompt(Utils.merge(props, {
        Constructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)
            local props = Utils.merge(DefaultProperties, props)

            -- States
            local portals = scope:Fallback(props.Portals, {})
            local localSelections = scope:Value({})
            local displayedSelections = scope:Fallback(props.Result, localSelections)

            local selectionCount = scope:Length(localSelections)
            local requiredCount = props.SelectionAmount

            local hasText = scope:IsValid(props.Text, "string")
            local hasEndTime = scope:IsValid(props.EndTime, "number")
            local hasResult = scope:IsValid(props.Result)
            local _hasSufficientSelections = scope:IsEqual(selectionCount, requiredCount)

            -- Returns nil if different portal assets exist
            local displayData = scope:Computed(function(use)
                local portals = use(portals)
                local output

                for _, portalData in portals do
                    if output == nil or output.Tier < portalData.Tier then
                        output = portalData
                    end
                    if output.Asset ~= portalData.Asset then
                        return
                    end
                end
                return output
            end)

            local portalStates = scope:PortalProcessor({ Data = displayData })
            local title = scope:Computed(function(use)
                local displayName = use(portalStates.DisplayName)
                local hasPortal = use(portalStates.HasAsset)
                if hasPortal then
                    local rarity = use(portalStates.Rarity)
                    if rarity == "Secret" then
                        return `Secret {displayName}`
                    end
                    local tier = use(portalStates.Tier)
                    return `Tier {tier} {displayName}`
                end
                return `Portal Selection`
            end)

            -- Styling
            local intro = scope:Intro(12)
            local outro = scope:Intro(24, nil, RESULT_TIME, hasResult)
            local alpha = scope:Lerp(intro, 0, outro)

            local deviceScale = scope:DeviceScale()
            local gradient = portalStates.Gradient
            local brightGradient = scope:Output(Utils.overlay, gradient, Colors.White, 0.5)

            -- Functions
            local function onSendResponse()
                task.spawn(props.OnResponse, peek(localSelections))
            end

            local function onSelection(index: number)
                if peek(hasResult) then
                    return
                end

                local currentSelections = peek(localSelections)
                local requiredCount = peek(requiredCount) or 1
                local currentIndex = table.find(currentSelections, index)

                if currentIndex then
                    table.remove(currentSelections, currentIndex)
                elseif requiredCount == 1 then
                    currentSelections = { index }
                else
                    table.insert(currentSelections, index)
                end

                localSelections:set(currentSelections)

                if #currentSelections >= requiredCount then
                    onSendResponse()
                end
            end

            scope:Observer(hasResult):onChange(function()
                task.wait(RESULT_TIME + 0.1)
                promptScope:doCleanup()
            end)

            return scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,

                [Children] = {
                    props[Children],

                    scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = scope:Lerp(UDim.new(), UDim.new(0, 64), alpha),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = scope:InsetPadding("Top", UDim.new(), true),
                                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(), true),
                                PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 64), true),
                                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 64), true)
                            },
                            Header = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.None,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Bottom,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    Title = scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = title,
                                        TextSize = 48,
                                        TextGradient = brightGradient
                                    }),
                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasText) then
                                            return scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = props.Text,
                                                TextSize = 24,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                LayoutOrder = 10
                                            })
                                        end
                                    end),
                                    Padding = scope:New "Frame" {
                                        Size = UDim2.fromOffset(0, 24),
                                        BackgroundTransparency = 1,
                                        LayoutOrder = 20
                                    },
                                    Timer = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasEndTime) then
                                            local osTime = scope:ServerTime()
                                            local startTime = peek(osTime) or os.time()

                                            local duration = scope:Computed(function(use, scope: typeof(scope))
                                                local endTime = use(props.EndTime)
                                                local startTime = use(startTime)
                                                return endTime - startTime
                                            end)
                                            local timeLeft = scope:Computed(function(use, scope: typeof(scope))
                                                local endTime = use(props.EndTime)
                                                local osTime = use(osTime) or osTime
                                                return math.max(endTime - osTime, 0)
                                            end)

                                            return scope:LabeledBar({
                                                Size = UDim2.fromOffset(800, 16),
                                                Gradient = gradient,
                                                Progress = scope:Computed(function(use, scope: typeof(scope))
                                                    local duration = use(duration)
                                                    local startTime = use(startTime)
                                                    local osTime = use(osTime) or startTime
                                                    return 1 - (osTime - startTime) / duration
                                                end),
                                                Text = scope:Output(string.format, "Auto-selecting in %is", timeLeft),
                                                TextSize = 20,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                                LayoutOrder = 30
                                            })
                                        end
                                    end)
                                }
                            }),

                            Portals = scope:Block({
                                Size = UDim2.new(1, 0, 0, 320),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                HorizontalFlex = Enum.UIFlexAlignment.SpaceEvenly,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:ForPairs(
                                        portals,
                                        function(use, scope: typeof(scope), index: number, portalData)
                                            -- States
                                            local portalStates = scope:PortalProcessor({ Data = portalData })

                                            local isSelected = scope:Computed(function(use)
                                                local displayedSelections = use(displayedSelections) or {}
                                                return table.find(displayedSelections, index) ~= nil
                                            end)
                                            local isDisabled = scope:Computed(function(use)
                                                return use(hasResult) and not use(isSelected)
                                            end)

                                            -- Styling
                                            local selectSpring = scope:Spring(scope:Value(0), 10, 0.5)
                                            local brightGradient = scope:Output(Utils.overlay, portalStates.Gradient)

                                            scope:Observer(isSelected):onChange(function()
                                                selectSpring:addVelocity(6)
                                            end)

                                            return index,
                                                scope:Frame({
                                                    Size = UDim2.fromOffset(180, 180),
                                                    LayoutOrder = index,

                                                    [Children] = {
                                                        scope:New "UIScale" {
                                                            Scale = scope:Computed(function(use)
                                                                local selectSpring = use(selectSpring)
                                                                local alpha = use(alpha)
                                                                local baseScale = 240 / 180
                                                                return math.lerp(
                                                                    0,
                                                                    baseScale * (1 + selectSpring),
                                                                    alpha
                                                                )
                                                            end)
                                                        },
                                                        scope:Slot({
                                                            Size = UDim2.fromOffset(180, 180),
                                                            Position = UDim2.fromScale(0.5, 0.5),
                                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                                            AssetStates = portalStates,
                                                            PortalStates = portalStates,
                                                            Selected = isSelected,
                                                            Outlined = isSelected,
                                                            Shining = isSelected,
                                                            Disabled = isDisabled,
                                                            Interactable = scope:Not(hasResult),

                                                            [OnEvent("Activated")] = function()
                                                                onSelection(index)
                                                            end,

                                                            [Children] = {
                                                                Selected = scope:Computed(function(
                                                                    use,
                                                                    scope: typeof(scope)
                                                                )
                                                                    if not use(isSelected) then
                                                                        return
                                                                    end

                                                                    return {
                                                                        scope:Burst({
                                                                            Size = UDim2.fromScale(2, 2),
                                                                            Position = UDim2.fromScale(0.5, 0.5),
                                                                            Gradient = brightGradient,
                                                                            Count = 8,
                                                                            Lifetime = 1.5,
                                                                            ZIndex = 10,

                                                                            [Children] = scope:New "UIScale" {
                                                                                Scale = 2
                                                                            }
                                                                        }),
                                                                        scope:SparkleRing({
                                                                            Size = UDim2.fromScale(1.5, 1.5),
                                                                            Position = UDim2.fromScale(0.5, 0.5),
                                                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                                                            Gradient = brightGradient,
                                                                            GradientRotation = 45,
                                                                            ImageTransparency = 0.25,
                                                                            ZIndex = 100
                                                                        })
                                                                    }
                                                                end)
                                                            }
                                                        })
                                                    }
                                                })
                                        end
                                    )
                                }
                            }),

                            Footer = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.None,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Top,
                                LayoutOrder = 100,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }
                            })
                        },
                        Styling = {
                            scope:Image({
                                Size = UDim2.fromScale(1, 1),
                                Image = Images.VignetteOverlay,
                                ImageTransparency = 0.5,
                                ImageGradient = gradient,
                                GradientRotation = 45,
                                ScaleType = Enum.ScaleType.Stretch
                            })
                        },
                        [Children] = {
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill,
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            }
                        }
                    })
                }
            })
        end
    }))
end
