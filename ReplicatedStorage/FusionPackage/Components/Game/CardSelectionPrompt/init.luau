local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    Prompt = require(Package.Components.Base.Prompt),
    Block = require(Package.Components.Base.Block),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Burst = require(Package.Components.Effects.Burst),
    Cards = require(script.Cards)
}

type Properties = Prompt.Properties & {
    Title: Fusion.UsedAs<string>?,
    Text: Fusion.UsedAs<string>,
    Cards: Fusion.UsedAs<{}>,
    SelectionAmount: Fusion.UsedAs<number>?,
    RerollAmount: number?,
    PlayerRerollsUsed: Fusion.UsedAs<{
        [Player]: number
    }>?,
    -- RerollPerCard: number?,

    Players: Fusion.UsedAs<{ Player }>,
    PlayerResponses: Fusion.UsedAs<{
        [Player]: any
    }>,
    Result: Fusion.UsedAs<any>,
    EndTime: Fusion.UsedAs<number>,
    FastMode: Fusion.UsedAs<boolean>?,

    OnResponse: (index: number) -> (),
    OnReroll: () -> (),
    [any]: any
}
local DefaultProperties: Properties = {
    Title = "Card Selection",
    SelectionAmount = 1,
    RerollAmount = 0,
    -- RerollPerCard = 0,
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
            local localSelections = scope:Value({})
            local displayedSelections = scope:Fallback(props.Result, localSelections)
            local personalResponse = scope:KeyOf(props.PlayerResponses, Players.LocalPlayer)
            local _hasResponded = scope:IsValid(personalResponse)
            local hasResult = scope:IsValid(props.Result)

            local selectionCount = scope:Length(localSelections)
            local requiredCount = props.SelectionAmount
            local _hasSufficientSelections = scope:IsEqual(selectionCount, requiredCount)

            local rerollsUsed = scope:KeyOf(props.PlayerRerollsUsed, Players.LocalPlayer)
            local rerollsLeft = scope:Computed(function(use)
                local rerollAmount = use(props.RerollAmount) or 0
                local rerollsUsed = use(rerollsUsed) or 0
                return rerollAmount - rerollsUsed
            end)

            local hasText = scope:IsValid(props.Text, "string")
            local hasEndTime = scope:IsValid(props.EndTime, "number")

            -- Rerolling local hasNoRerolls = scope:IsLessThan(props.RerollAmount, 1)

            -- Styling
            local intro = scope:Intro(12)
            local deviceScale = scope:DeviceScale()
            local _viewportSize = scope:ViewportSize()

            local gradient = Colors.Gradients.BrightBlue
            local scrollingGradient = scope:ScrollingGradient({
                ColorSequence = gradient
            })

            -- Functions
            local function onSendResponse()
                task.spawn(props.OnResponse, peek(localSelections))
            end
            -- local function onCardSelected(index: number) local currentSelections =
            -- peek(localSelections) local requiredCount = peek(requiredCount) local
            -- isSingleSelection = requiredCount == 1 local currentIndex =
            -- table.find(currentSelections, index)

            --  if requiredCount == 1 then if currentIndex then
            --  table.remove(currentSelections, currentIndex) else
            --  table.clear(currentSelections) table.insert(currentSelections, index) end
            --  else if currentIndex then table.remove(currentSelections, currentIndex)
            --  else table.insert(currentSelections, index) end end
            --  localSelections:set(currentSelections) end

            local function onCardSelected(index: number)
                if peek(hasResult) then
                    return
                end

                local currentSelections = peek(localSelections)
                local requiredCount = peek(requiredCount)
                local currentIndex = table.find(currentSelections, index)

                if currentIndex then
                    table.remove(currentSelections, currentIndex)
                else
                    if requiredCount == 1 then
                        table.clear(currentSelections)
                    elseif #currentSelections >= requiredCount then
                        return
                    end

                    table.insert(currentSelections, index)
                end

                if #currentSelections >= requiredCount then
                    localSelections:set(currentSelections)
                    onSendResponse()
                end
            end

            scope:Observer(hasResult):onChange(function()
                task.wait(if peek(props.FastMode) then 0.4 else 1)
                promptScope:doCleanup()
            end)

            return scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = scope:Lerp(1, 0.5, intro),

                [Children] = {
                    scope:New "UIGradient" {
                        Color = gradient,
                        Transparency = NumberSequence.new(1, 0),
                        Rotation = 90
                    },

                    scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 160),

                        [Children] = {
                            props[Children],

                            scope:New "UIScale" {
                                Scale = deviceScale
                            },

                            Header = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,

                                [Children] = {
                                    Title = scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = props.Title,
                                        TextSize = 48,
                                        TextGradient = gradient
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

                            scope:New "Frame" {
                                Size = UDim2.fromOffset(1500, 320),
                                BackgroundTransparency = 1,
                                LayoutOrder = 10,
                                ZIndex = 10,

                                [Children] = scope:Cards({
                                    Cards = props.Cards,
                                    Selections = displayedSelections,
                                    RerollAmount = rerollsLeft,
                                    PlayerResponses = props.PlayerResponses,
                                    Confirmed = hasResult,
                                    OnCardSelected = onCardSelected,
                                    OnReroll = props.OnReroll,
                                    FastMode = props.FastMode
                                })
                            },

                            Padding = scope:New "Frame" {
                                Size = UDim2.fromOffset(0, 64),
                                BackgroundTransparency = 1,
                                LayoutOrder = 20
                            }
                            -- Actions = scope:Block { Size = UDim2.fromScale(1, 0),
                            -- AutomaticSize = Enum.AutomaticSize.Y, FillDirection =
                            -- Enum.FillDirection.Horizontal, HorizontalAlignment =
                            -- Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 16),
                            -- LayoutOrder = 20,

                            --  [Children] = { Confirm = scope:PrimaryButton { Size =
                            --  UDim2.fromOffset(240, 64), Text =
                            --  scope:Switch(hasSufficientSelections) { [false] =
                            --  scope:Output(string.format, "%i / %i Selected",
                            --  selectionCount, requiredCount), [true] = "Confirm", },
                            --  TextSize = 24, Gradient = scope:Computed(function(use,
                            --  scope: typeof(scope)) if use(hasSufficientSelections) and
                            --  not use(hasResponded) and not use(hasResult) then return
                            --  use(gradient) end return Colors.Gradients.Grey end),
                            --  Disabled = scope:Or(scope:Not(hasSufficientSelections),
                            --  hasResponded, hasResult),

                            --          [OnEvent "Activated"] = onSendResponse,
                            --      },
                            --  }, },
                        }
                    })
                }
            }
        end
    }))
end
